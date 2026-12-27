import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/file_connections.dart';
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
import 'package:gatget_node/features/files/share_page.dart';
import 'package:gatget_node/ui/widgets/area_page.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_shares.dart';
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

  /// Holds back the page to sign in on.
  Completer<void>? gate;
  Object? noAnswer;
  final settled = <String>[];

  @override
  Future<DavSite> find(Uri address, {String? certificate}) async {
    asked.add('$address $certificate');
    if (noAnswer case final e?) throw e;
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
  Future<BrowserSignIn> signIn(DavSite site) async {
    await gate?.future;
    return _SignIn((browser = Completer()).future);
  }

  @override
  Future<ShareHost> settle(ShareHost host, String password) async {
    settled.add('${host.host} ${host.certificate} $password');
    return host.copyWith(path: '/dav/${host.username}');
  }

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

  Future<ProviderContainer> start(WidgetTester tester, {FakeShareFinder? finder}) async {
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
      finder: finder,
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

  group('found on the systems of Proxmox', () {
    String typed(WidgetTester tester, String label) => tester.widget<TextFormField>(field(label)).controller!.text;

    testWidgets('SMB: only running systems are asked, address and name are filled in, nothing else', (tester) async {
      final finder = FakeShareFinder();
      finder.gate = Completer();
      final app = await start(tester, finder: finder);
      expect(finder.looked, isEmpty, reason: 'nobody has asked for it yet');
      await add(tester, 'Network share (SMB)');
      expect(find.text('Checking your running Proxmox systems …'), findsOneWidget);
      // The fields can be used all the time.
      await type(tester, 'User name', 'anna');
      tester.testTextInput.hide();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      final overview = (await app.read(repositoryProvider).overview());
      final off = {
        for (final g in overview.guests)
          if (!g.isRunning) g.name,
      };
      expect(off, isNotEmpty);
      final name = finder.looked.keys.last;
      finder.there[name] = [FakeShareFinder.smb(name, '192.0.2.20')];
      finder.gate!.complete();
      await settle(tester);
      expect(finder.looked.keys.toSet().intersection(off), isEmpty);
      expect(finder.looked[name], isNotEmpty, reason: 'the addresses Proxmox reports');
      await _tap(tester, find.text(name));
      expect((typed(tester, 'Server'), typed(tester, 'Display name')), ('192.0.2.20', name));
      expect((typed(tester, 'User name'), typed(tester, 'Password')), ('anna', ''));
      expect(opened, isEmpty, reason: 'only the user connects');
      await type(tester, 'Password', 'right');
      await _tap(tester, find.text('Connect and save'));
      expect(app.read(shareHostsProvider).single.host, '192.0.2.20');
      expect(find.byType(FilePane), findsOneWidget);
      expect(find.text('Media'), findsWidgets, reason: 'the shares of the server');
    });

    testWidgets('a cloud that is not confirmed says so, and its certificate is still looked at', (tester) async {
      final finder = FakeShareFinder();
      await start(tester, finder: finder);
      finder.there['Pi-hole'] = [
        FakeShareFinder.cloud('proxy', 'cloud.example'),
        FakeShareFinder.cloud('old cloud', '192.0.2.30', confirmed: false),
      ];
      await add(tester, 'Nextcloud or WebDAV');
      expect(find.text('2 found in Proxmox'), findsOneWidget);
      expect(find.textContaining('Not confirmed'), findsOneWidget);
      await _tap(tester, find.text('proxy'));
      expect((typed(tester, 'Address'), typed(tester, 'Display name')), ('https://cloud.example', 'Nextcloud'));
      // Another choice replaces the name it filled in itself.
      await _tap(tester, find.text('2 found in Proxmox'));
      await _tap(tester, find.text('old cloud'));
      expect((typed(tester, 'Address'), typed(tester, 'Display name')), ('https://192.0.2.30', 'old cloud'));
      await _tap(tester, find.text('Next'));
      expect(find.textContaining(_pin), findsWidgets);
      expect(setup.settled, isEmpty);
    });

    testWidgets('results do not move the fields while somebody types, and a typed name stays', (tester) async {
      final finder = FakeShareFinder()..gate = Completer();
      finder.there['Pi-hole'] = [FakeShareFinder.smb('Pi-hole', '192.0.2.40')];
      await start(tester, finder: finder);
      await add(tester, 'Network share (SMB)');
      await type(tester, 'Display name', 'Mine');
      final before = tester.getTopLeft(field('Server'));
      finder.gate!.complete();
      await settle(tester);
      expect(find.text('1 found in Proxmox'), findsOneWidget);
      expect(find.text('Pi-hole'), findsNothing);
      expect(tester.getTopLeft(field('Server')), before);
      await _tap(tester, find.text('1 found in Proxmox'));
      await _tap(tester, find.text('Pi-hole'));
      expect((typed(tester, 'Server'), typed(tester, 'Display name')), ('192.0.2.40', 'Mine'));
    });

    testWidgets('nothing is asked away from home, and by hand it always goes', (tester) async {
      final finder = FakeShareFinder(near: false);
      final app = await start(tester, finder: finder);
      await add(tester, 'Network share (SMB)');
      expect(find.textContaining('only if it reaches Proxmox at a private address'), findsOneWidget);
      expect(finder.looked, isEmpty);
      await type(tester, 'Server', 'nas.invalid');
      await type(tester, 'User name', 'anna');
      await type(tester, 'Password', 'right');
      await _tap(tester, find.text('Connect and save'));
      expect(app.read(shareHostsProvider).single.host, 'nas.invalid');
    });
  });

  testWidgets('the button is right below the tabs', (tester) async {
    await start(tester);
    final bar = tester.getRect(find.byType(AreaTabBar));
    final button = tester.getRect(find.widgetWithText(FilledButton, 'Add connection'));
    expect(button.top - bar.bottom, inInclusiveRange(0, 24));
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

  testWidgets('a password a server made goes to no other server', (tester) async {
    final app = await start(tester);
    await add(tester, 'Nextcloud or WebDAV');
    await type(tester, 'Address', 'a.invalid');
    await _tap(tester, find.text('Next'));
    await _tap(tester, find.byType(FilledButton));
    setup.gate = Completer();
    await _tap(tester, find.text('Sign in in the browser'));
    // The first server takes its time, and the user turns to another one.
    await type(tester, 'Address', 'b.invalid');
    setup.gate!.complete();
    await settle(tester);
    setup.browser!.complete((user: 'anna', password: 'right'));
    await settle(tester);
    expect(setup.settled, isEmpty);
    expect(opened, isEmpty);
    expect(app.read(shareHostsProvider), isEmpty);
  });

  group('a cloud whose password was made in the browser', () {
    Future<ProviderContainer> edit(WidgetTester tester, {String certificate = _pin}) async {
      final app = await start(tester);
      final host = ShareHost(
        id: 'c',
        kind: FileHostKind.webdav,
        name: 'Cloud',
        host: 'cloud.invalid',
        port: 443,
        username: 'anna',
        path: '/dav/anna',
        nextcloud: true,
        issued: true,
        certificate: certificate,
      );
      await app.read(shareHostsProvider.notifier).save(host, password: 'made');
      await settle(tester);
      unawaited(openSharePage(tester.element(find.byType(Scaffold).last), kind: host.kind, host: host));
      await settle(tester);
      return app;
    }

    testWidgets('one the user types instead is never taken back', (tester) async {
      final app = await edit(tester);
      setup.noAnswer = const ShareException(ShareFailure.unreachable);
      await type(tester, 'App password', 'my own');
      await _tap(tester, find.text('Connect and save'));
      await _tap(tester, find.text('Save without a connection'));
      final host = app.read(shareHostsProvider).single;
      expect(host.issued, isFalse);
      expect(setup.asked.last, 'revoke cloud.invalid made', reason: 'nobody uses that one any more');
      await app.read(shareHostsProvider.notifier).remove(host.id);
      await settle(tester);
      expect(setup.asked, isNot(contains(contains('my own'))));
    });

    testWidgets('a new certificate that was confirmed is the one that counts', (tester) async {
      final app = await edit(tester, certificate: 'OLD');
      await type(tester, 'App password', 'right');
      await _tap(tester, find.text('Connect and save'));
      expect(setup.settled, isEmpty, reason: 'first the user looks at the certificate');
      await _tap(tester, find.byType(FilledButton));
      expect(setup.settled.single, 'cloud.invalid $_pin right');
      expect(app.read(shareHostsProvider).single.certificate, _pin);
    });
  });

  testWidgets('a stricter setting ends the connection that is open', (tester) async {
    final app = await start(tester);
    const host = ShareHost(id: 'n', kind: FileHostKind.smb, name: 'NAS', host: 'nas.invalid', port: 445);
    await app.read(shareHostsProvider.notifier).save(host, password: 'right');
    final connections = app.read(fileConnectionsProvider)..hold('n');
    await connections.open('n', prompter: null);
    await app.read(shareHostsProvider.notifier).save(host.copyWith(encrypted: true), password: 'right');
    await settle(tester);
    await connections.open('n', prompter: null);
    expect([for (final o in opened) o.$1.encrypted], [false, true]);
    connections.release('n');
    await tester.pump(const Duration(minutes: 2));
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
