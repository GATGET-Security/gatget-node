import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/app/remote_access.dart';
import 'package:gatget_node/app/vpn_profiles.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/storage/stores.dart';
import 'package:gatget_node/data/vpn/vpn_platform.dart';
import 'package:gatget_node/data/vpn/vpn_profile.dart';

import '../helpers/fake_vpn.dart';
import '../helpers/test_app.dart';

const ms = Duration(milliseconds: 1);
RemoteAccessTiming timingWith({Duration otherGone = const Duration(milliseconds: 15)}) => RemoteAccessTiming(
  settle: const Duration(milliseconds: 5),
  probe: const Duration(milliseconds: 50),
  retry: const Duration(milliseconds: 2),
  tunnelUp: const Duration(milliseconds: 20),
  hold: const Duration(milliseconds: 30),
  flapHold: const Duration(milliseconds: 90),
  flapWindow: const Duration(milliseconds: 60),
  busyRecheck: const Duration(milliseconds: 10),
  retries: const [Duration(milliseconds: 15), Duration(milliseconds: 15)],
  serverRecheck: const Duration(milliseconds: 10),
  serverRechecks: 5,
  blockedPoll: const Duration(milliseconds: 10),
  otherGone: otherGone,
  lost: const [Duration(milliseconds: 5), Duration(milliseconds: 5)],
  idleStop: const Duration(milliseconds: 20),
  busyStop: const Duration(milliseconds: 120),
  fresh: Duration.zero,
);

const s1 = ServerProfile(id: 's1', name: 'Home', host: '192.168.178.10', pinnedFingerprint: 'AA');
const s2 = ServerProfile(id: 's2', name: 'Parents', host: '192.168.178.10', pinnedFingerprint: 'BB');
const s3 = ServerProfile(id: 's3', name: 'Office', host: 'pve.example.org');

/// A key store that can refuse, as Android's does now and then.
final class _Secrets implements SecretStore {
  final _store = MemorySecretStore();
  Map<String, String> get data => _store.data;
  bool broken = false;
  @override
  Future<String?> read(String key) async => broken ? throw PlatformException(code: 'keystore') : _store.read(key);
  @override
  Future<void> write(String key, String value) => _store.write(key, value);
  @override
  Future<void> delete(String key) => _store.delete(key);
}

void main() {
  late FakeVpn phone;
  late ProviderContainer container;
  late _Secrets secrets;
  late MemoryKeyValueStore kv;
  var busy = false;

  Future<void> start({bool auto = true, Duration? gone, List<ServerProfile> servers = const [s1, s2, s3]}) async {
    busy = false;
    kv = MemoryKeyValueStore({'servers': ServerProfile.encodeList(servers), 'servers.active': 's1'});
    secrets = _Secrets();
    container = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(kv),
        secretStoreProvider.overrideWithValue(secrets),
        serverConnectorProvider.overrideWithValue(FakeConnector()),
        vpnPlatformProvider.overrideWithValue(phone),
        routeProbeProvider.overrideWithValue(phone.route),
        remoteAccessTimingProvider.overrideWithValue(gone == null ? timingWith() : timingWith(otherGone: gone)),
        connectionBusyProvider.overrideWithValue(() => busy),
      ],
    );
    addTearDown(container.dispose);
    final import = sampleConfig();
    await container.read(vpnProfilesProvider.notifier).save(sampleProfile(import, auto: auto), keys: import.secrets);
    container.listen(remoteAccessProvider, (_, _) {});
  }

  RemoteAccess state() => container.read(remoteAccessProvider);
  RemoteAccessController access() => container.read(remoteAccessProvider.notifier);
  Future<void> until(bool Function() done, [String? reason]) async {
    for (var i = 0; i < 400 && !done(); i++) {
      await Future<void>.delayed(ms);
    }
    expect(done(), isTrue, reason: '${reason ?? 'timeout'}: ${state().path.name} ${state().problem?.name}');
  }

  Future<void> path(ServerPath p, [PathProblem? problem]) =>
      until(() => state().path == p && state().problem == problem, 'expected ${p.name} ${problem?.name}');
  Future<void> quiet([int millis = 60]) => Future<void>.delayed(ms * millis);

  setUp(() => phone = FakeVpn());

  group('which way', () {
    test('at home the VPN stays off', () async {
      await start();
      await path(ServerPath.local);
      await quiet();
      expect(phone.starts, 0);
    });

    test('mobile data starts it, and coming home stops it', () async {
      await start();
      await path(ServerPath.local);
      phone.goMobile();
      await path(ServerPath.tunnel);
      expect(phone.tunnel, 'vpn1');
      final route = state().route;
      phone.goHome(key: 'home again');
      await path(ServerPath.local);
      expect(phone.tunnel, isNull);
      expect(state().route, greaterThan(route));
    });

    test('a stranger with the same private address is not home', () async {
      await start();
      await path(ServerPath.local);
      phone.goForeignWifi(behind: Behind.stranger);
      await path(ServerPath.tunnel);
    });

    test('a stranger behind the VPN gets nothing, and the user is told', () async {
      phone
        ..here = Behind.nobody
        ..home = Behind.stranger;
      await start();
      await path(ServerPath.unreachable, PathProblem.foreignBehindTunnel);
      // The sign-in shows the certificate; it is pinned.
      await access().prepare(s1);
    });

    test('a server that is off at home is not searched through the VPN', () async {
      await start();
      await path(ServerPath.local);
      phone.here = Behind.nobody;
      await access().check();
      expect(state().path, ServerPath.unreachable);
      expect(state().problem, isNull);
      expect(phone.starts, 0);
    });

    test('a public server on mobile data needs no VPN', () async {
      await start(
        servers: [ServerProfile(id: 's1', name: 'x', host: 'pve.example.org')],
      );
      await path(ServerPath.direct);
      phone
        ..goMobile()
        ..here = Behind.server;
      await quiet();
      expect(state().path, ServerPath.direct);
      expect(phone.starts, 0);
    });

    test('no network: no attempts', () async {
      await start();
      await path(ServerPath.local);
      phone.goOffline();
      await path(ServerPath.unreachable, PathProblem.offline);
      await quiet();
      expect(phone.starts, 0);
    });
  });

  group('other VPNs', () {
    test('one that leads to the server is used', () async {
      await start();
      await path(ServerPath.local);
      phone
        ..goMobile()
        ..startOther(leadsHome: true);
      await path(ServerPath.otherVpn);
      expect(phone.starts, 0);
      expect(phone.displacedOther, isFalse);
    });

    test('one that does not is left alone, and the own VPN waits for its end', () async {
      phone
        ..goMobile()
        ..startOther();
      await start();
      await path(ServerPath.blocked, PathProblem.otherVpn);
      await quiet();
      await access().check();
      expect(phone.starts, 0);
      expect(phone.displacedOther, isFalse);
      phone.stopOther();
      await path(ServerPath.tunnel);
    });

    test('its end is noticed even if Android does not report it', () async {
      phone
        ..goMobile()
        ..startOther(coversApp: false);
      await start();
      await path(ServerPath.blocked, PathProblem.otherVpn);
      phone.stopOther(silent: true);
      await path(ServerPath.tunnel);
    });

    test('one that covers other apps only does not disturb at home', () async {
      phone.startOther(coversApp: false);
      await start();
      await path(ServerPath.local);
    });

    test('taking over the tunnel: used if it leads home', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      phone.startOther(leadsHome: true);
      await path(ServerPath.otherVpn);
      expect(container.read(vpnProfilesProvider).single.paused, isFalse);
    });

    test('taking over the tunnel: explained if not, continued afterwards', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      phone.startOther();
      await path(ServerPath.blocked, PathProblem.displaced);
      await quiet();
      expect(phone.starts, 1);
      phone.stopOther();
      await path(ServerPath.tunnel);
      expect(phone.starts, 2);
    });

    test('Android asks again afterwards: the app explains and does not open the question', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      phone.startOther(revokesConsent: true);
      await path(ServerPath.blocked, PathProblem.displaced);
      phone.stopOther();
      await path(ServerPath.unreachable, PathProblem.consent);
      expect(phone.consentDialogs, 0);
      expect(await access().resume(), VpnConsent.granted);
      await path(ServerPath.tunnel);
      expect(phone.consentDialogs, 1);
    });

    test('is replaced only on request', () async {
      phone
        ..goMobile()
        ..startOther();
      await start();
      await path(ServerPath.blocked, PathProblem.otherVpn);
      expect(await access().connect(), VpnConsent.otherVpn);
      expect(await access().resume(), VpnConsent.otherVpn);
      expect(phone.displacedOther, isFalse);
      expect(await access().connect(replaceOther: true), VpnConsent.granted);
      await path(ServerPath.tunnel);
      expect(phone.displacedOther, isTrue);
    });
  });

  group('the user decides', () {
    test('without the automatic connection nothing starts', () async {
      phone.goMobile();
      await start(auto: false);
      await path(ServerPath.unreachable, PathProblem.autoOff);
      expect(phone.starts, 0);
      await access().connect();
      await path(ServerPath.tunnel);
    });

    test('disconnecting holds until the user connects again', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      await access().disconnect();
      expect(state().problem, PathProblem.paused);
      expect(phone.tunnel, isNull);
      phone.goForeignWifi();
      await quiet();
      expect(phone.tunnel, isNull);
      // Also after a restart of the app.
      expect(container.read(vpnProfileStoreProvider).load().single.paused, isTrue);
      await access().resume();
      await path(ServerPath.tunnel);
    });

    test('ending it in the settings of Android counts as well', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      phone.stopInSettings();
      await path(ServerPath.unreachable, PathProblem.paused);
      await quiet();
      expect(phone.starts, 1);
    });

    test('a tunnel started by hand stays at home until it is stopped', () async {
      await start();
      await path(ServerPath.local);
      await access().connect();
      await path(ServerPath.tunnel);
      await quiet(80);
      expect(phone.tunnel, 'vpn1');
      await access().disconnect();
      await path(ServerPath.local);
      expect(container.read(vpnProfilesProvider).single.paused, isFalse);
    });

    test('a refused consent is no loop', () async {
      phone
        ..goMobile()
        ..consented = false
        ..consentAnswer = false;
      await start();
      await path(ServerPath.unreachable, PathProblem.consent);
      expect(await access().resume(), VpnConsent.denied);
      await quiet();
      expect(phone.consentDialogs, 1);
      expect(state().problem, PathProblem.consent);
    });
  });

  group('without a fuss', () {
    test('a failing VPN is tried three times, then rests until something changes', () async {
      phone
        ..goMobile()
        ..wireguardAnswers = false;
      await start();
      await path(ServerPath.unreachable, PathProblem.handshake);
      await quiet(200);
      expect(phone.starts, 3);
      expect(phone.tunnel, isNull);
      await quiet(100);
      expect(phone.starts, 3);
      phone.wireguardAnswers = true;
      phone.goForeignWifi();
      await path(ServerPath.tunnel);
    });

    test('a server that restarts behind the VPN keeps the tunnel', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      phone.home = Behind.nobody;
      await access().check();
      expect(state().problem, PathProblem.behindTunnel);
      expect(phone.tunnel, isNotNull);
      phone.home = Behind.server;
      await path(ServerPath.tunnel);
      expect(phone.starts, 1);
    });

    test('coming home waits for running work, unless the tunnel is dead', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      busy = true;
      phone.goHome(key: 'h2');
      await quiet(100);
      expect(state().path, ServerPath.tunnel);
      busy = false;
      await path(ServerPath.local);

      phone.goMobile();
      await path(ServerPath.tunnel);
      busy = true;
      phone
        ..wireguardAnswers = false
        ..goHome(key: 'h3');
      await path(ServerPath.local);
    });

    test('Wi-Fi at the edge of the garden does not flap', () async {
      await start();
      await path(ServerPath.local);
      for (var i = 0; i < 5; i++) {
        phone.goMobile();
        await quiet(20);
        phone.goHome(key: 'edge $i');
        await quiet(20);
      }
      expect(phone.starts, 1);
      await path(ServerPath.local);
    });

    test('in the background the tunnel ends, except for running work', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      final foreground = container.read(appForegroundProvider);
      busy = true;
      foreground.value = false;
      await quiet(60);
      expect(phone.tunnel, isNotNull);
      busy = false;
      await until(() => phone.tunnel == null);
      final probes = phone.probes;
      phone.goForeignWifi();
      await quiet(50);
      expect(phone.probes, probes, reason: 'nothing runs in the pocket');
      foreground.value = true;
      await path(ServerPath.tunnel);
    });

    test('forgotten work does not keep it for ever', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      busy = true;
      container.read(appForegroundProvider).value = false;
      await until(() => phone.tunnel == null);
    });
  });

  group('several servers', () {
    test('the tunnel of one never serves another', () async {
      phone.goMobile();
      await start();
      final other = sampleConfig(endpoint: 'parents.example:51820');
      await container
          .read(vpnProfilesProvider.notifier)
          .save(
            sampleProfile(other, id: 'vpn2', servers: {'s2'}),
            keys: other.secrets,
          );
      await path(ServerPath.tunnel);
      expect(phone.tunnel, 'vpn1');
      await container.read(serversProvider.notifier).setActive('s2');
      await until(() => phone.tunnel == 'vpn2' && state().path == ServerPath.tunnel);
      expect(phone.config, contains('parents.example'));
      await container.read(serversProvider.notifier).setActive('s3');
      await until(() => phone.tunnel == null && state().path == ServerPath.none);
    });

    test('a server belongs to one profile, and leaves it when deleted', () async {
      await start();
      final other = sampleConfig();
      final profiles = container.read(vpnProfilesProvider.notifier);
      await profiles.save(
        sampleProfile(other, id: 'vpn2', servers: {'s1', 's2'}),
        keys: other.secrets,
      );
      expect(profiles.byId('vpn1')!.serverIds, isEmpty);
      await container.read(serversProvider.notifier).remove('s1');
      expect(profiles.byId('vpn2')!.serverIds, {'s2'});
    });
  });

  group('sign-in', () {
    test('waits for the way, and says why there is none', () async {
      phone.goMobile();
      await start();
      await access().prepare(s1);
      expect(state().path, ServerPath.tunnel);
      phone.startOther();
      await path(ServerPath.blocked, PathProblem.displaced);
      await expectLater(
        access().prepare(s1),
        throwsA(isA<ServerPathException>().having((e) => e.problem, 'problem', PathProblem.displaced)),
      );
      // Servers without a VPN are none of its business.
      await access().prepare(s3);
    });
  });

  group('test', () {
    test('goes through the VPN even at home, and leaves it off', () async {
      await start();
      await path(ServerPath.local);
      final vpn = container.read(vpnProfilesProvider).single;
      expect((await access().test(vpn, s1)).ok, isTrue);
      expect(phone.starts, 1);
      await path(ServerPath.local);
      await until(() => phone.tunnel == null);
    });

    test('tells apart what is wrong', () async {
      phone.goMobile();
      await start(auto: false);
      final vpn = container.read(vpnProfilesProvider).single;
      phone.wireguardAnswers = false;
      expect((await access().test(vpn, s1)).handshake, isFalse);
      phone
        ..wireguardAnswers = true
        ..home = Behind.nobody;
      final off = await access().test(vpn, s1);
      expect((off.ok, off.handshake), (false, true));
      phone.dnsWorks = false;
      expect((await access().test(vpn, s1)).start, TunnelStart.dns);
      expect(phone.tunnel, isNull);
      await secrets.delete(vpn.secretKey);
      expect((await access().test(vpn, s1)).problem, PathProblem.keysMissing);
    });
  });

  group('after the review:', () {
    Future<void> rest([int n = 60]) => Future<void>.delayed(Duration(milliseconds: n));
    VpnProfile vpn() => container.read(vpnProfilesProvider).single;
    VpnProfilesController profiles() => container.read(vpnProfilesProvider.notifier);

    test('new settings replace a running tunnel, and a new name does not', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      await profiles().save(vpn().copyWith(name: 'Other name'));
      await rest();
      expect(phone.starts, 1);
      final changed = sampleConfig(endpoint: 'new.example.org:51820');
      await profiles().save(vpn().copyWith(config: changed.config), keys: changed.secrets);
      await until(() => phone.starts == 2);
      expect(phone.config, contains('new.example.org'));
      expect((await access().test(vpn(), s1)).ok, isTrue);
      expect(phone.config, contains('new.example.org'));
    });

    test('the consent to replace a VPN is for one attempt', () async {
      phone.goOffline();
      await start(auto: false);
      await access().connect(replaceOther: true);
      phone.goMobile();
      phone.startOther();
      await rest();
      expect(phone.displacedOther, isFalse);
      expect(state().path, ServerPath.blocked);
    });

    test('a sign-in elsewhere waits until the tunnel is gone', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      container.read(serversProvider.notifier).setActive('s3').ignore();
      await access().prepare(s3);
      expect(phone.tunnel, isNull);
    });

    test('a broken key store does not block the controller', () async {
      phone.goMobile();
      await start(auto: false);
      secrets.broken = true;
      expect((await access().hold(vpn())).start, TunnelStart.config);
      expect((await access().test(vpn(), s1)).problem, PathProblem.keysMissing);
      secrets.broken = false;
      expect((await access().test(vpn(), s1)).ok, isTrue);
    });

    test('a tunnel ended by the user during a test stays off', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      expect((await access().hold(vpn())).start, TunnelStart.up);
      expect(await access().holds(vpn()), isTrue);
      final starts = phone.starts;
      phone.stopInSettings();
      await rest(5);
      expect(await access().holds(vpn()), isFalse);
      access().release();
      await path(ServerPath.unreachable, PathProblem.paused);
      expect(phone.starts, starts);
    });

    test('a VPN that only connects again keeps its place', () async {
      phone.goMobile();
      phone.startOther();
      await start(gone: const Duration(milliseconds: 80));
      await path(ServerPath.blocked, PathProblem.otherVpn);
      phone.stopOther();
      await rest(30);
      phone.startOther();
      await rest(100);
      expect(phone.starts, 0);
      phone.stopOther();
      await path(ServerPath.tunnel);
    });

    test('another VPN that needs long to connect is no wish of the user', () async {
      phone.goMobile();
      await start();
      await path(ServerPath.tunnel);
      phone.stopInSettings();
      await path(ServerPath.unreachable, PathProblem.paused);
      phone.startOther();
      await path(ServerPath.blocked, PathProblem.displaced);
      phone.stopOther();
      await path(ServerPath.tunnel);
    });
  });

  test('keys are only in the secure store', () async {
    await start();
    final vpn = container.read(vpnProfilesProvider).single;
    final keys = (await container.read(vpnProfileStoreProvider).readKeys(vpn))!;
    final settings = kv.getString('vpn.profiles')!;
    for (final key in [keys.privateKey, ...keys.preshared.values]) {
      expect(settings, isNot(contains(key)));
      expect(secrets.data[vpn.secretKey], contains(key));
    }
    await container.read(vpnProfilesProvider.notifier).remove(vpn.id);
    expect(secrets.data, isEmpty);
  });
}
