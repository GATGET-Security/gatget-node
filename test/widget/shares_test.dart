import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/share_providers.dart';
import 'package:gatget_node/core/proxmox/tls.dart';
import 'package:gatget_node/data/demo/demo_files.dart';
import 'package:gatget_node/data/files/device_fs.dart';
import 'package:gatget_node/data/files/file_connection.dart';
import 'package:gatget_node/data/files/file_host.dart';
import 'package:gatget_node/data/files/share_exception.dart';
import 'package:gatget_node/data/files/share_setup.dart';
import 'package:gatget_node/features/files/files_page.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/files_app.dart';
import 'backup_flows_test.dart' show settle;

const _pin = 'AA:BB';

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f.last);
  await settle(tester, steps: 2);
  await tester.tap(f.last);
  await settle(tester);
}

/// Servers that know one user, `anna` with `right`.
final class _Setup implements ShareSetup {
  final asked = <String>[];
  Completer<({String user, String password})>? browser;

  @override
  Future<DavSite> find(Uri address, {String? certificate}) async {
    asked.add('$address $certificate');
    return DavSite(
      host: address.host,
      port: address.port,
      path: '/',
      nextcloud: true,
      pinned: certificate,
      untrusted: certificate == _pin
          ? null
          : CertificateInfo(
              sha256: _pin,
              subject: 'CN=cloud',
              issuer: 'CN=cloud',
              validFrom: DateTime(2026),
              validUntil: DateTime(2030),
            ),
    );
  }

  @override
  Future<BrowserSignIn> signIn(DavSite site) async => _SignIn((browser = Completer()).future);

  @override
  Future<ShareHost> settle(ShareHost host, String password) async => host.copyWith(path: '/dav/${host.username}');

  @override
  Future<void> revoke(ShareHost host, String password) async => asked.add('revoke ${host.host} $password');

  @override
  Stream<ShareDiagnosis> diagnose(ShareHost host, String password) async* {
    var d = const ShareDiagnosis([ShareStep.name, ShareStep.port, ShareStep.safe, ShareStep.signIn, ShareStep.files]);
    yield d = d.passed(ShareStep.name);
    yield d = d.passed(ShareStep.port);
    yield d = d.passed(ShareStep.safe, link: (dialect: 'SMB 3.1.1', encrypted: true, signed: true));
    yield password == 'right' ? d.passed(ShareStep.signIn) : d.stoppedAt(ShareStep.signIn, ShareFailure.signIn);
  }
}

final class _SignIn implements BrowserSignIn {
  _SignIn(this.done);
  @override
  final Future<({String user, String password})> done;
  @override
  Uri get page => Uri.parse('https://cloud.invalid/login');
  @override
  void cancel() {}
}

final class _Folders implements DeviceFolders {
  final released = <String>[];
  @override
  Future<String?> pick() async => 'content://storage/tree/primary%3ADocuments%2FNotes';
  @override
  Future<Set<String>> held() async => const {};
  @override
  Future<void> release(String folder) async => released.add(folder);
  @override
  Future<FileConnection> open(String folder) async => throw const ShareException(ShareFailure.folderGone);
}

void main() {
  late _Setup setup;
  late _Folders folders;
  late List<(ShareHost, String)> opened;
  Object? refuse;

  Future<ProviderContainer> start(WidgetTester tester) async {
    setup = _Setup();
    folders = _Folders();
    opened = [];
    refuse = null;
    Future<FileConnection> open(ShareHost host, String password) async {
      opened.add((host, password));
      if (refuse case final e?) throw e;
      if (password != 'right') throw const ShareException(ShareFailure.signIn);
      return DemoFiles.share(host.kind, latency: Duration.zero, bytesPerSecond: 0);
    }

    final t = await realFilesApp(
      tester,
      connections: [
        browserProvider.overrideWithValue((_) async => true),
        shareSetupProvider.overrideWithValue(setup),
        deviceFoldersProvider.overrideWithValue(folders),
        shareOpenersProvider.overrideWithValue({
          FileHostKind.smb: open,
          FileHostKind.webdav: open,
          FileHostKind.device: (host, _) => folders.open(host.path),
        }),
      ],
    );
    await _tap(tester, find.text('Data'));
    return t.app;
  }

  Future<void> add(WidgetTester tester, String kind) async {
    await _tap(tester, find.text('Add connection'));
    await _tap(tester, find.text(kind));
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);
  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.ensureVisible(field(label));
    await tester.enterText(field(label), text);
    await tester.pump();
  }

  testWidgets('a share is saved once it was seen to work, its password apart', (tester) async {
    final app = await start(tester);
    await add(tester, 'Network share (SMB)');
    await type(tester, 'Server', r'\\nas.invalid\media');
    await type(tester, 'User name', 'anna');
    await type(tester, 'Password', 'wrong');
    await _tap(tester, find.text('Connect and save'));
    expect(find.text('The server refuses this user name with this password.'), findsOneWidget);
    expect(find.text('Save without a connection'), findsNothing);
    expect(app.read(shareHostsProvider), isEmpty);

    await type(tester, 'Password', 'right');
    await _tap(tester, find.text('Connect and save'));
    final host = app.read(shareHostsProvider).single;
    expect(
      (host.host, host.port, host.shares.join(), host.username, host.guest),
      ('nas.invalid', 445, 'media', 'anna', false),
    );
    expect(await app.read(boundSecretsProvider).read(host.secretKey, host.credentialBinding), 'right');
    expect(app.read(keyValueStoreProvider).getString('files.shares'), isNot(contains('right')));
    expect(find.byType(FilePane), findsOneWidget);

    // At another address the password is not used.
    final moved = host.copyWith(host: 'other.invalid');
    await app.read(shareHostsProvider.notifier).save(moved);
    expect(await app.read(boundSecretsProvider).has(host.secretKey, host.credentialBinding), isFalse);
    expect(await app.read(boundSecretsProvider).has(moved.secretKey, moved.credentialBinding), isFalse);
  });

  testWidgets('a server that does not answer now can be saved for later', (tester) async {
    final app = await start(tester);
    await add(tester, 'Network share (SMB)');
    refuse = const ShareException(ShareFailure.unreachable);
    await type(tester, 'Server', 'nas.invalid:4450');
    await type(tester, 'User name', 'anna');
    await type(tester, 'Password', 'right');
    await _tap(tester, find.text('Connect and save'));
    await _tap(tester, find.text('Save without a connection'));
    final host = app.read(shareHostsProvider).single;
    expect(host.port, 4450);
    expect(await app.read(boundSecretsProvider).has(host.secretKey, host.credentialBinding), isTrue);
  });

  testWidgets('a cloud: certificate first, then the browser, never http', (tester) async {
    final app = await start(tester);
    await add(tester, 'Nextcloud or WebDAV');
    await type(tester, 'Address', 'http://cloud.invalid');
    await _tap(tester, find.text('Next'));
    expect(find.textContaining('Only https://'), findsOneWidget);
    expect(setup.asked, isEmpty);

    await type(tester, 'Address', 'cloud.invalid');
    await _tap(tester, find.text('Next'));
    // Nobody vouches for it: the user has to look.
    expect(find.textContaining(_pin), findsWidgets);
    expect(opened, isEmpty);
    await _tap(tester, find.byType(FilledButton));
    await _tap(tester, find.text('Sign in in the browser'));
    expect(find.textContaining('Waiting for you'), findsOneWidget);
    setup.browser!.complete((user: 'anna', password: 'right'));
    await settle(tester);
    final host = app.read(shareHostsProvider).single;
    expect((host.path, host.username, host.nextcloud, host.certificate), ('/dav/anna', 'anna', true, _pin));
    expect({for (final o in opened) o.$2}, {'right'});

    // The server made this password for the app: it ends with the connection.
    expect(host.issued, isTrue);
    await app.read(shareHostsProvider.notifier).remove(host.id);
    await settle(tester);
    expect(setup.asked.last, 'revoke cloud.invalid right');
  });

  testWidgets('a folder of the phone: added, named and given back', (tester) async {
    final app = await start(tester);
    await add(tester, 'Folder on this phone');
    final host = app.read(shareHostsProvider).single;
    expect((host.name, host.address), ('Notes', 'Documents/Notes'));
    expect(find.text('The folder cannot be reached'), findsOneWidget);
    app.read(routerProvider).go(Routes.files);
    await settle(tester);
    expect(find.text('This phone'), findsNothing, reason: 'the only group needs no name');
    await _tap(tester, find.byTooltip('Actions for Notes'));
    final items = find.byType(PopupMenuItem<void>);
    expect(find.descendant(of: items, matching: find.textContaining('Terminal')), findsNothing);
    await _tap(tester, find.text('Remove folder'));
    await _tap(tester, find.text('Remove folder'));
    expect(app.read(shareHostsProvider), isEmpty);
    expect(folders.released, [host.path]);
  });

  testWidgets('the check names the step that fails', (tester) async {
    final app = await start(tester);
    await app
        .read(shareHostsProvider.notifier)
        .save(
          const ShareHost(
            id: 'n',
            kind: FileHostKind.smb,
            name: 'NAS',
            host: 'nas.invalid',
            port: 445,
            username: 'anna',
          ),
          password: 'old',
        );
    await settle(tester);
    await _tap(tester, find.byTooltip('Actions for NAS'));
    await _tap(tester, find.text('Check connection'));
    expect(find.text('The server refuses this user name with this password.'), findsOneWidget);
    expect(find.textContaining('SMB 3.1.1, encrypted'), findsOneWidget);
  });
}
