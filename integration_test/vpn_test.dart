import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/diagnostics.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/remote_access.dart';
import 'package:gatget_node/app/router.dart';
import 'package:gatget_node/app/share_providers.dart';
import 'package:gatget_node/app/ssh_providers.dart';
import 'package:gatget_node/app/sync_providers.dart';
import 'package:gatget_node/app/vpn_profiles.dart';
import 'package:gatget_node/core/files/files.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/files/sftp_fs.dart';
import 'package:gatget_node/data/repository.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/data/sync/sync_pair.dart';
import 'package:gatget_node/data/sync/sync_platform.dart';
import 'package:gatget_node/features/terminal/terminal_sessions.dart';
import 'package:gatget_node/main.dart' as gatget;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

/// Remote access with real WireGuard servers, networks that change, and the
/// VPN of another app. Needs tool/emulator/vpn/run.sh, which starts all that
/// next to the emulator; `_lab` tells it what happens to the phone.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> start(WidgetTester tester) async {
    await (await SharedPreferences.getInstance()).clear();
    await const FlutterSecureStorage().deleteAll();
    await SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
    await gatget.main();
  }

  flow('a folder of the phone, also while the app is not looked at', start, _folder, demo: false, minutes: 10);
  flow('remote access from the first setup to all kinds of networks', start, _journey, demo: false, minutes: 30);
}

const _server = '192.168.178.10';
const _secret = '00000000-1111-2222-3333-444444444444';
const _ok = 'android:id/button1', _cancel = 'android:id/button2';

Future<Object?> _lab(String path, [Map<String, String> query = const {}]) async {
  final http = HttpClient();
  try {
    final r = await (await http.getUrl(Uri.http('127.0.0.1:8099', path, query))).close();
    final body = jsonDecode(await utf8.decodeStream(r));
    if (r.statusCode != 200) throw StateError('$path: $body');
    return body;
  } finally {
    http.close(force: true);
  }
}

Future<void> _phone({required String at, required bool wifi}) => _lab('/place', {'at': at, 'wifi': wifi ? '1' : '0'});

Future<List<String>> _vpns() async => (((await _lab('/state'))! as Map)['vpns'] as List).cast<String>();

/// Whether another program of the phone reaches [_server].
Future<bool> _others() async => (await _lab('/outside', {'host': _server, 'port': '8006'}))! as bool;

Future<List<String>> _requests(String of, {bool clear = false}) async =>
    ((await _lab('/requests', {'of': of, 'clear': clear ? '1' : '0'}))! as List).cast<String>();

final class _TrustNew implements SshPrompter {
  @override
  Future<bool> confirmHostKey(SshHost host, SshHostKey key) async => true;
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// A real folder behind Android's own dialogs, and Android's own clock. No
/// Proxmox server is set up.
Future<void> _folder(Robot r) async {
  final l = r.l;
  const name = 'gatget-test';
  await _phone(at: 'home', wifi: true);
  await _lab('/documents', {'name': name});
  await r.press(l.welcomeAlone);
  await r.settle(1500);
  await r.press(l.shAdd);
  final picked = _lab('/pick_folder', {'name': name});
  await r.tap(l.shKindDevice);
  await picked;
  await r.until('folder added', () => r.app.read(shareHostsProvider).isNotEmpty);
  final phone = r.app.read(shareHostsProvider).single;
  expect((phone.name, phone.address), (name, 'Documents/$name'));

  final connection = await r.app.read(deviceFoldersProvider).open(phone.path);
  final fs = await connection.open();
  final ops = FileOperations(fs);
  expect([
    for (final f in await fs.list('/')) (f.name, f.isDirectory, f.size),
  ], unorderedEquals([('one.txt', false, 3), ('sub dir', true, 0)]));
  final large = Uint8List.fromList(List.generate(5 << 20, (i) => i * 31 >> 3 & 0xff));
  Future<List<int>> content(String path, [int from = 0]) async => [
    await for (final c in fs.read(path, offset: from)) ...c,
  ];
  await ops.writeFile(
    target: '/sub dir/large.bin',
    size: large.length,
    open: (at) => Stream.value(Uint8List.sublistView(large, at)),
    verify: true,
  );
  expect(await content('/sub dir/large.bin', 1 << 20), large.sublist(1 << 20));
  await fs.rename('/sub dir/large.bin', '/large.bin');
  await fs.rename('/one.txt', '/One.txt');
  await expectLater(fs.rename('/large.bin', '/One.txt'), throwsA(isA<RemoteFsException>()));
  await fs.makeDirectory('/empty');
  await fs.removeDirectory('/empty');
  await expectLater(fs.removeDirectory('/sub dir'), throwsA(isA<RemoteFsException>()));
  expect(await _lab('/tree', {'name': name}), containsAll(['./One.txt', './large.bin', './sub dir/two.txt']));
  await connection.close();

  debugPrint('=== synchronised when Android says so');
  String? pin;
  final key = (await _lab('/ssh'))! as String;
  const server = SshHost(id: 'nas', name: 'NAS', host: _server, username: 'root', auth: SshAuthMethod.key);
  final ssh = await SftpConnection.connect(
    host: server,
    credentials: SshCredentials(privateKey: key),
    prompter: _TrustNew(),
    onPin: (p) async => pin = p.fingerprint,
  );
  final there = await ssh.open();
  final target = '/tmp/gatget-sync-${DateTime.now().microsecondsSinceEpoch}';
  await there.makeDirectory(target);
  await r.app.read(sshHostsProvider.notifier).save(server.copyWith(hostKeyFingerprint: pin), privateKey: key);
  // The open app is not told, otherwise it might be faster than Android.
  final pair = SyncPair(
    id: 'pair',
    name: 'Pair',
    left: SyncPlace(phone.id, '/'),
    right: SyncPlace('nas', target),
    schedule: const SyncSchedule(every: Duration(hours: 1), unmetered: false),
  );
  await r.app.read(keyValueStoreProvider).setString('sync.pairs', SyncPair.encodeList([pair]));
  await const AndroidSyncPlatform().schedule([pair]);
  Future<List<SyncRun>> runs() => r.app.read(syncFilesProvider).runs('pair');
  expect(await _lab('/synchronise'), 1);
  for (var i = 0; i < 90 && (await runs()).isEmpty; i++) {
    await r.settle(1000);
  }
  if ((await runs()).isEmpty) debugPrint('${await _lab('/job')}');
  final run = (await runs()).single;
  expect((run.stop, run.report?.toRight), (null, 3));
  expect(run.report?.trouble, isEmpty);
  expect([for (final f in await there.list(target)) f.name]..sort(), ['One.txt', 'large.bin', 'sub dir']);
  expect([await for (final c in there.read('$target/large.bin')) ...c], large);
  await ssh.close();
  await const AndroidSyncPlatform().schedule(const []);
  expect(await _lab('/synchronise'), 0, reason: 'nothing is planned any more');
}

extension on Robot {
  RemoteAccess get access => app.read(remoteAccessProvider);

  Future<void> path(ServerPath path, {PathProblem? problem, int seconds = 45}) async {
    final watch = Stopwatch()..start();
    bool there() => access.path == path && access.problem == problem;
    while (!there() && watch.elapsed.inSeconds < seconds) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (!there()) {
      debugPrint('  network ${access.network.key}, busy ${app.read(connectionBusyProvider)()}');
      final log = app.read(diagnosticsLogProvider).events.where((e) => e.category == 'vpn' || e.category == 'app');
      for (final e in log.skip(log.length > 15 ? log.length - 15 : 0)) {
        debugPrint('  ${e.time.toIso8601String()} ${e.message}');
      }
      for (var i = 0; i < 3; i++) {
        final tried = Stopwatch()..start();
        final how = await Socket.connect(_server, 8006, timeout: const Duration(seconds: 3)).then((s) {
          s.destroy();
          return 'answers';
        }, onError: (Object e) => '$e');
        debugPrint('  direct attempt, ${tried.elapsedMilliseconds} ms: $how');
        await tester.pump(const Duration(seconds: 1));
      }
      debugPrint('${await _lab('/why', {'host': _server})}');
    }
    await until('path ${path.name} ${problem?.name ?? ''}', there, seconds: 1);
    debugPrint('  ${path.name} after ${watch.elapsed.inSeconds} s');
  }

  Future<void> connected(String node) => until(
    'signed in at $node',
    () =>
        app.read(sessionProvider) is SessionConnected &&
        (app.read(overviewProvider).value?.value.guests.any((g) => g.name == 'files-$node') ?? false),
  );

  /// Lets time pass, and nothing may change meanwhile.
  Future<void> stays(ServerPath path, int seconds) async {
    for (var i = 0; i < seconds * 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(access.path, path);
    }
  }

  void open(String route) => app.read(routerProvider).go(route);
}

Future<void> _journey(Robot r) async {
  final l = r.l;
  void step(String s) => debugPrint('=== $s');
  r.app.listen(remoteAccessProvider, (a, b) {
    if (a?.path != b.path || a?.problem != b.problem) debugPrint('  … ${b.path.name} ${b.problem?.name ?? ''}');
  });

  step('first setup, away from home, with a file');
  await _phone(at: 'away', wifi: false);
  await _lab('/file', {'name': 'home.conf', 'of': 'home'});
  await r.press(l.welcomeProxmox);
  await r.type(l.addressLabel, _server);
  await r.tap(l.vpnWay);
  var outside = _lab('/pick', {'name': 'home.conf'});
  await r.tap(l.vpnAddFile);
  await outside;
  await r.press(l.save);
  await r.type(l.tokenIdLabel, 'app@pve!phone');
  await r.type(l.tokenSecretLabel, _secret);
  outside = _lab('/press', {'what': _ok}); // Android's question.
  await r.press(l.connect);
  await outside;
  await r.until('review', () => find.text(l.certReviewTitle).evaluate().isNotEmpty);
  expect(await _requests('home'), isEmpty, reason: 'nothing is sent before the certificate is trusted');
  await r.press(l.certTrust);
  await r.until('connected', () => find.byType(NavigationBar).evaluate().isNotEmpty);
  await r.path(ServerPath.tunnel);
  await r.connected('home');
  final home = r.app.read(activeServerProvider)!;
  expect(home.pinnedFingerprint!.replaceAll(':', '').toLowerCase(), await _lab('/pin', {'of': 'home'}));
  expect(r.app.read(vpnProfilesProvider).single.serverIds, {home.id});
  await r.see(l.vpnStTunnel);

  step('only this app goes through the tunnel');
  final state = (await _lab('/state'))! as Map;
  expect(state['vpns'], ['app']);
  // From Android 13 on, every app has a second number for its SDK sandbox.
  final own = state['app'] as int, sandbox = own + 10000;
  final uids = (state['uids'] as List).map((r) => '$r').toSet();
  expect(uids, contains('[$own, $own]'));
  expect(uids.difference({'[$own, $own]', '[$sandbox, $sandbox]'}), isEmpty);
  expect(await _others(), isFalse, reason: 'another program must not reach the home network');
  expect(await _lab('/outside', {'host': '10.0.2.2', 'port': '8099'}), isTrue, reason: 'and keeps its own network');
  for (final prefs = await SharedPreferences.getInstance(); ;) {
    await prefs.reload();
    for (final key in prefs.getKeys()) {
      expect('${prefs.get(key)}', isNot(matches(r'[A-Za-z0-9+/]{43}=.*[A-Za-z0-9+/]{43}=')), reason: key);
      expect('${prefs.get(key)}', isNot(contains(_secret)), reason: key);
    }
    break;
  }

  step('instances, terminal, VM console and SSH through the tunnel');
  final guests = (await r.ask((repo) => repo.overview())).guests;
  final ct = guests.firstWhere((g) => g.type == GuestType.lxc);
  await r.ask((repo) => repo.powerAction(ct.ref, PowerAction.shutdown));
  expect((await r.ask((repo) => repo.overview())).guests.firstWhere((g) => g.vmid == ct.vmid).isRunning, isFalse);
  await r.ask((repo) => repo.powerAction(ct.ref, PowerAction.start));
  r.app.invalidate(overviewProvider);
  await r.connected('home');
  r.open(Routes.instance(ct.vmid));
  await r.settle(1500);
  await r.tap(l.console);
  final text = StringBuffer();
  final terminal = await r.ask((repo) => repo.openTerminal(GuestConsoleTarget(ct)));
  final reading = terminal.output.listen(text.write);
  terminal.write('hello\r');
  await r.until('echo of the container', () => '$text'.contains('<hello@home>'));
  await reading.cancel();
  await terminal.close();
  r.open(Routes.instance(200));
  await r.settle(1500);
  await r.tap(l.console);
  await r.until('screen of the VM', () => find.bySemanticsLabel(l.vncScreen('desktop-home')).evaluate().isNotEmpty);
  // While somebody looks at it, coming home does not cut it off.
  await _phone(at: 'home', wifi: true);
  await r.stays(ServerPath.tunnel, 12);
  expect(find.text(l.vncEnded), findsNothing);
  await _phone(at: 'away', wifi: false);
  await r.back();
  final ssh = SshExecConnection.connect(
    host: const SshHost(id: 'x', name: '', host: _server, username: 'root', auth: SshAuthMethod.key),
    credentials: SshCredentials(privateKey: (await _lab('/ssh'))! as String),
    prompter: _TrustNew(),
    onPin: (_) async {},
  );
  final shell = await ssh;
  expect((await shell.run('cat', input: 'through the tunnel')).stdout, contains('through the tunnel'));
  await shell.close();

  step('files through the tunnel, also when it is cut off');
  final key = SshCredentials(privateKey: (await _lab('/ssh'))! as String);
  Future<FileOperations> files() async {
    final c = await SftpConnection.connect(
      host: const SshHost(id: 'x', name: '', host: _server, username: 'root', auth: SshAuthMethod.key),
      credentials: key,
      prompter: _TrustNew(),
      onPin: (_) async {},
    );
    addTearDown(c.close);
    return FileOperations(await c.open());
  }

  var ops = await files();
  final folder = '/tmp/gatget-vpn-${DateTime.now().microsecondsSinceEpoch}';
  await ops.fs.makeDirectory(folder);
  final content = Uint8List.fromList(List.generate(6 << 20, (i) => i * 31 >> 3 & 0xff));
  HiddenFiles? part;
  await expectLater(
    ops.writeFile(
      target: '$folder/up',
      size: content.length,
      onStarted: (p) => part = p,
      open: (_) async* {
        yield Uint8List.sublistView(content, 0, 2 << 20);
        await _lab('/wireguard', {'of': 'home', 'on': '0'});
        yield Uint8List.sublistView(content, 2 << 20);
      },
    ),
    throwsA(isA<RemoteFsException>().having((e) => e.kind, 'kind', FileFailure.lost)),
  );
  await _lab('/wireguard', {'of': 'home', 'on': '1'});
  await r.path(ServerPath.tunnel, seconds: 90);
  await r.connected('home');
  ops = await files();
  expect(await ops.isGone(part!), isFalse);
  await ops.writeFile(
    target: '$folder/up',
    size: content.length,
    resume: part,
    open: (offset) => Stream.value(Uint8List.sublistView(content, offset)),
  );
  final back = BytesBuilder(copy: false);
  await for (final chunk in ops.fs.read('$folder/up')) {
    back.add(chunk);
  }
  expect(sameBytes(back.takeBytes(), content), isTrue);
  await ops.createText('$folder/f', Uint8List.fromList(utf8.encode('old')));
  await ops.saveText(await ops.openText('$folder/f'), Uint8List.fromList(utf8.encode('new')));
  expect(utf8.decode((await ops.openText('$folder/f')).bytes), 'new');
  await ops.fs.close();
  r.open(Routes.dashboard);
  await r.settle();

  step('home: straight to the server');
  await r.path(ServerPath.tunnel);
  // An open terminal would hold the tunnel (ADR 0024).
  final terminals = r.app.read(terminalSessionsProvider.notifier);
  [for (final t in r.app.read(terminalSessionsProvider).tabs) t.key].forEach(terminals.close);
  expect(r.app.read(connectionBusyProvider)(), isFalse);
  await _phone(at: 'home', wifi: true);
  // Wi-Fi needs its time, then the server has to answer for 30 s.
  await r.path(ServerPath.local, seconds: 90);
  await r.connected('home');
  expect(await _vpns(), isEmpty);
  expect(await _others(), isTrue, reason: 'otherwise the check above proves nothing');

  step('away again: the tunnel starts by itself');
  await _phone(at: 'away', wifi: false);
  await r.path(ServerPath.tunnel);
  await r.connected('home');

  step('a foreign Wi-Fi with the same addresses');
  await _requests('cafe', clear: true);
  await _phone(at: 'cafe', wifi: true);
  await r.stays(ServerPath.tunnel, 15);
  await r.connected('home');
  expect(await _requests('cafe'), isEmpty, reason: 'the server there gets no request');

  step('another VPN takes over');
  await _phone(at: 'away', wifi: false);
  await r.settle(5000);
  await _lab('/other', {'mode': 'all'});
  await r.path(ServerPath.blocked, problem: PathProblem.displaced);
  await r.see(l.vpnPrOtherHint);
  await r.stays(ServerPath.blocked, 15);
  expect(await _vpns(), ['other'], reason: 'it is never replaced');

  step('and ends');
  await _lab('/other', {'mode': 'off'});
  await r.path(ServerPath.tunnel);
  await r.connected('home');

  step('another VPN that leaves the way to the server alone');
  await _phone(at: 'home', wifi: true);
  await r.path(ServerPath.local, seconds: 90);
  await _lab('/other', {'mode': 'some'});
  await r.path(ServerPath.otherVpn);
  await r.connected('home');
  expect(await _vpns(), ['other']);
  await _lab('/other', {'mode': 'off'});
  await r.path(ServerPath.local);

  step('the permission is gone');
  await _lab('/revoke');
  await _phone(at: 'away', wifi: false);
  await r.path(ServerPath.unreachable, problem: PathProblem.consent);
  await r.stays(ServerPath.unreachable, 5);
  outside = _lab('/press', {'what': _cancel});
  await r.press(l.vpnAllow);
  await outside;
  await r.until('explained', () => find.text(l.vpnDenied).evaluate().isNotEmpty);
  await r.path(ServerPath.unreachable, problem: PathProblem.consent);
  outside = _lab('/press', {'what': _ok});
  await r.press(l.vpnAllow);
  await outside;
  await r.path(ServerPath.tunnel);

  step('disconnected by hand: stays so');
  final vpn = r.app.read(vpnProfilesProvider).single;
  r.open(Routes.vpnProfile(vpn.id));
  await r.settle(1000);
  await r.press(l.vpnDisconnect);
  await r.path(ServerPath.unreachable, problem: PathProblem.paused);
  await _phone(at: 'cafe', wifi: true);
  await r.settle(8000);
  expect(await _vpns(), isEmpty);
  expect(r.access.problem, PathProblem.paused);
  expect(await _requests('cafe'), isEmpty);

  step('the VPN server at home does not answer, then does');
  await _phone(at: 'away', wifi: false);
  await _lab('/wireguard', {'of': 'home', 'on': '0'});
  await r.settle(3000);
  await r.press(l.vpnConnect);
  await r.path(ServerPath.unreachable, problem: PathProblem.handshake, seconds: 60);
  expect(await _vpns(), isEmpty);
  await _lab('/wireguard', {'of': 'home', 'on': '1'});
  await r.path(ServerPath.tunnel, seconds: 60);

  step('a second server with the same address, set up by hand');
  final config = (await _lab('/config', {'of': 'office'}))! as String;
  String value(String key) => RegExp('^$key = (.*)\$', multiLine: true).firstMatch(config)![1]!;
  r.open(Routes.dashboard);
  await r.settle();
  unawaited(r.app.read(routerProvider).push(Routes.addServer));
  await r.settle(1000);
  await r.type(l.addressLabel, _server);
  await r.tap(l.vpnWay);
  await r.tap(l.vpnAdd);
  await r.tap(l.vpnAddManual);
  await r.type(l.vpnName, 'Office');
  await r.type(l.vpnPrivateKey, value('PrivateKey'));
  await r.type(l.vpnAddresses, value('Address'));
  await r.type(l.vpnPublicKey, value('PublicKey'));
  await r.type(l.vpnEndpointField, value('Endpoint'));
  await r.type(l.vpnAllowedIps, value('AllowedIPs'));
  await r.type(l.vpnPsk, value('PresharedKey'));
  await r.press(l.save);
  await r.type(l.tokenIdLabel, 'app@pve!phone');
  await r.type(l.tokenSecretLabel, _secret);
  await r.press(l.connect);
  await r.until('review', () => find.text(l.certReviewTitle).evaluate().isNotEmpty);
  await r.press(l.certTrust);
  await r.until('second server', () => r.app.read(activeServerProvider)?.id != home.id);
  final office = r.app.read(activeServerProvider)!;
  expect(office.pinnedFingerprint!.replaceAll(':', '').toLowerCase(), await _lab('/pin', {'of': 'office'}));
  await r.path(ServerPath.tunnel);
  await r.connected('office');

  step('back and forth between both');
  for (final (server, name) in [(home, 'home'), (office, 'office'), (home, 'home')]) {
    final other = name == 'home' ? 'office' : 'home';
    await _requests(name, clear: true);
    await r.app.read(serversProvider.notifier).setActive(server.id);
    await r.until('left', () => r.access.serverId == server.id);
    await r.path(ServerPath.tunnel);
    // Until here it may still have answered what the dashboard had asked.
    await _requests(other, clear: true);
    await r.connected(name);
    await r.settle(3000);
    final got = await _requests(name);
    expect(got, isNotEmpty);
    expect(got, everyElement(allOf(endsWith(' known'), isNot(contains('/nodes/$other/')))));
    expect(await _requests(other), isEmpty);
  }

  step('home again: no VPN is left');
  await r.app.read(serversProvider.notifier).setActive(home.id);
  await _phone(at: 'home', wifi: true);
  await r.path(ServerPath.local, seconds: 90);
  expect(await _vpns(), isEmpty);
}
