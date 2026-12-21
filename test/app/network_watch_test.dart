import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/network_watch.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';

void main() {
  test('IPv6 privacy addresses on the same network count as the same', () {
    expect(networkIdentity(InternetAddress('192.0.2.7')), '192.0.2.7');
    final a = networkIdentity(InternetAddress('2001:db8:1:2:aaaa::1'));
    final b = networkIdentity(InternetAddress('2001:db8:1:2:bbbb::2'));
    expect(a, b);
    expect(a, isNot(networkIdentity(InternetAddress('2001:db8:9:2::1'))));
  });

  test('changes are detected between checks, offline when nothing is left', () async {
    var current = {'wlan0|192.0.2.7'};
    final container = ProviderContainer(overrides: [networkProbeProvider.overrideWithValue(() async => current)]);
    addTearDown(container.dispose);
    final ctrl = container.read(networkStatusProvider.notifier);

    expect(await ctrl.check(), isFalse, reason: 'first check is the baseline');
    expect(await ctrl.check(), isFalse);

    current = {'rmnet0|198.51.100.4'}; // Wi-Fi → mobile data
    expect(await ctrl.check(), isTrue);
    expect(container.read(networkStatusProvider).online, isTrue);

    current = {'rmnet0|198.51.100.4', 'tun0|10.8.0.2'}; // VPN up
    expect(await ctrl.check(), isTrue);

    current = {};
    expect(await ctrl.check(), isTrue);
    expect(container.read(networkStatusProvider).online, isFalse);
    expect(container.read(networkStatusProvider).changes, 3);
  });

  test('only connection problems trigger an automatic reconnect', () {
    expect(isConnectionProblem(const ProxmoxConnectionException('down')), isTrue);
    expect(isConnectionProblem(const ProxmoxAuthException('expired')), isFalse);
  });
}
