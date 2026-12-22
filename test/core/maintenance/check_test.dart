import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

import 'fixtures.dart';

SystemReport report(String raw) => SystemReport.fromOutput(ScriptOutput.parse(raw));

void main() {
  group('marker protocol', () {
    test('ignores banners, strips control sequences and needs the end marker', () {
      final o = ScriptOutput.parse('hi\n@proto=1\n@host=\x1b[31mweb\x1b[0m\n@@log\n|5%\r|99%\rdone\r\n@@end\n@late=1');
      expect(o.complete, isTrue);
      expect(o['host'], 'web');
      expect(o.section('log'), ['done']);
      expect(o['late'], isNull);
      expect(ScriptOutput.parse('@proto=1\n@host=web').complete, isFalse);
      expect(ScriptOutput.parse('@host=web\n@@end').complete, isFalse, reason: 'unknown protocol');
    });

    test('lines of a section cannot inject values', () {
      final o = ScriptOutput.parse('@proto=1\n@@log\n|@reboot=flag\n|@@end\n@sim=0\n@@end');
      expect(o['reboot'], isNull);
      expect(o['sim'], '0');
      expect(o.section('log'), ['@reboot=flag', '@@end']);
    });

    test('bidirectional overrides are removed', () {
      expect(plainText('a\u202eb\u2066c\x07'), 'abc');
    });
  });

  group('apt check', () {
    test('reads versions, security sources, sizes and hints', () {
      final r = report(aptCheck());
      expect(r.os.displayName, 'Ubuntu 24.04.3 LTS');
      expect(r.packageManager, PackageManager.apt);
      expect(r.updateCount, 3);
      expect(r.securityCount, 1);
      expect(r.updates.first.name, 'libc6', reason: 'security first');
      expect(r.updates.first.from, '2.39-0ubuntu8.5');
      expect(r.updates.first.to, '2.39-0ubuntu8.13');
      expect(r.updates.first.title, 'GNU C Library: Shared libraries');
      expect(r.updates.where((u) => u.isNew).single.name, 'linux-image-new');
      expect(r.keptBack, ['phased-one', 'phased-two']);
      expect(r.held, ['docker-ce']);
      expect(r.downloadSize, 22500000);
      expect(r.diskDelta, 60400);
      expect(r.planDigest, digestB);
      expect(r.spaceOf('/boot')!.free, 322577 * 1024);
      expect(r.enoughSpace, isTrue);
      expect(r.staleProcesses, ['nginx', 'sshd']);
      expect(r.macs, contains('bc:24:11:00:00:01'));
      // A container whose programs use replaced libraries.
      expect(r.reboot, RebootNeed.services);
      expect(r.reboot.advice, RestartAdvice.recommended);
      expect(r.problems, isEmpty);
    });

    test('truncated output is an error, never "no updates"', () {
      expect(() => report(aptCheck(end: false)), throwsFormatException);
      expect(() => report('@proto=1\n@pm=apt\n@@plan\n@@end'), throwsFormatException);
    });

    test('a plan that cannot be made or read is not installable', () {
      final failed = report(aptCheck(sim: 100));
      expect(failed.planDigest, isNull);
      expect(failed.problems, contains(CheckProblem.planFailed));
      final odd = report(aptCheck(plan: '|Inst something unexpected'));
      expect(odd.planDigest, isNull);
      expect(odd.problems, contains(CheckProblem.planFailed));
    });

    test('reports removals, locks, refresh errors and broken packages', () {
      final r = report(
        aptCheck(
          plan: '|Remv old-lib [1.0]\n|Inst base-files [1] (2 Debian:12.13/stable [amd64])',
          extra: '@busy=apt-get\n@reboot=flag',
          refresh: 100,
          audit: '|half configured:\n| gn-broken  test package',
        ),
      );
      expect(r.removals.single.name, 'old-lib');
      expect(r.updateCount, 1);
      expect(r.busyWith, 'apt-get');
      expect(r.reboot, RebootNeed.flagged);
      expect(r.problems, {CheckProblem.busy, CheckProblem.refreshFailed, CheckProblem.brokenPackages});
      expect(r.brokenDetails, contains('gn-broken'));
    });

    test('a newer installed kernel means a restart, another flavour does not', () {
      RebootNeed need(String values, {String stale = ''}) =>
          RebootNeed.fromOutput(ScriptOutput.parse('@proto=1\n@kernel=6.8.12-4-pve\n$values\n@@stale\n$stale\n@@end'));
      const checked = '@container=0\n@reboot_checked=1\n';
      expect(need('$checked@kernel_newest=6.8.12-10-pve'), RebootNeed.newerKernel);
      expect(need('$checked@kernel_newest=6.8.12-4-pve'), RebootNeed.none);
      expect(need('$checked@kernel_newest=6.12.0-1-amd64'), RebootNeed.none);
      // Pinned kernels: what counts is what starts next.
      expect(need('$checked@kernel_newest=6.8.12-10-pve\n@kernel_pin=running'), RebootNeed.none);
      expect(need('$checked@kernel_newest=6.8.12-4-pve\n@kernel_pin=other'), RebootNeed.newerKernel);
      expect(need('@container=0\n@kernel_replaced=1'), RebootNeed.newerKernel);
      // Single services do not call for a restart of a whole machine.
      expect(need(checked, stale: '|nginx'), RebootNeed.none);
      expect(need(checked, stale: '|nginx\n|systemd'), RebootNeed.services);
      expect(need('@container=1\n@reboot_checked=1', stale: '|nginx'), RebootNeed.services);
      expect(need('@container=1\n@reboot_checked=1'), RebootNeed.none);
      expect(isNewerKernel('6.8.12-3-pve', '6.8.12-10-pve'), isFalse);
    });

    test('what could not be determined is unknown, not "no restart needed"', () {
      RebootNeed need(String values) => RebootNeed.fromOutput(ScriptOutput.parse('@proto=1\n$values\n@@end'));
      expect(need('@container=0\n@kernel=6.12.0-rpi'), RebootNeed.unknown);
      expect(need('@container=1'), RebootNeed.unknown);
      expect(RebootNeed.parse('something new'), RebootNeed.unknown);
      expect(RebootNeed.unknown.advice, RestartAdvice.unknown);
    });

    test('results stored by 0.4 keep only what was certain', () {
      Map<String, dynamic> stored(String reboot, {bool api = false}) =>
          (report(aptCheck()).toJson()..remove('rv'))..addAll({'reboot': reboot, if (api) 'api': true});
      expect(SystemReport.fromJson(stored('none')).reboot, RebootNeed.unknown);
      expect(SystemReport.fromJson(stored('flagged')).reboot, RebootNeed.flagged);
      expect(SystemReport.fromJson(stored('newerKernel')).reboot, RebootNeed.newerKernel);
      expect(SystemReport.fromJson(stored('newerKernel', api: true)).reboot, RebootNeed.kernelListed);
      for (final n in RebootNeed.values) {
        expect(SystemReport.fromJson(stored(n.name)..['rv'] = 1).reboot, n);
      }
    });

    test('storage round trip drops the plan digest, addresses and logs', () {
      final r = report(aptCheck());
      final json = r.toJson();
      expect(json.toString(), isNot(contains('bc:24:11')));
      final back = SystemReport.fromJson(json);
      expect(back.updateCount, 3);
      expect(back.securityCount, 1);
      expect(back.os.version, '24.04');
      expect(back.planDigest, isNull);
      expect(back.checkedAt.millisecondsSinceEpoch, r.checkedAt.millisecondsSinceEpoch);
    });
  });

  test('security sources of Debian and Ubuntu', () {
    expect(aptSourceIsSecurity('Debian-Security:12/stable-security'), isTrue);
    expect(aptSourceIsSecurity('Ubuntu:24.04/noble-updates, Ubuntu:24.04/noble-security'), isTrue);
    expect(aptSourceIsSecurity('Debian:12.13/stable'), isFalse);
    expect(aptSourceIsSecurity('localhost'), isFalse);
  });

  test('Proxmox products are recognised and never offered the Debian upgrade', () {
    final debian = report(aptCheck(os: osDebian12));
    expect(debian.product, isNull);
    expect(debian.upgradePath!.to, '13');
    for (final p in ProxmoxProduct.values) {
      final r = report(aptCheck(os: osDebian12, extra: '@product=${p.name}'));
      expect(r.product, p);
      expect(r.upgradePath, isNull);
      expect(SystemReport.fromJson(r.toJson()).upgradePath, isNull);
    }
  });

  test('a system cannot fill the storage of the phone', () {
    final long = 'x' * 100000;
    final many = List.generate(5000, (i) => 'package-$i').join(' ');
    final r = report(aptCheck(audit: '|$long', extra: '@@held\n|$long\n|$many\n@@kept\n|$many'));
    expect(r.held.length, lessThanOrEqualTo(400));
    expect(r.keptBack.length, lessThanOrEqualTo(400));
    expect(jsonEncode(r.toJson()).length, lessThan(100000));
    final update = PackageUpdate(name: long, from: long, to: long, title: long, origin: long);
    expect(jsonEncode(update.toJson()).length, lessThan(1200));
  });

  test('a failed dnf query is not "up to date"', () {
    String dnf(int sim, [String plan = '']) =>
        '@proto=1\n@uid=0\n@ident=$digestA\n@pm=dnf\n@@os\n|ID=fedora\n|VERSION_ID=43\n@sim=$sim\n@@plan\n$plan\n@@end\n';
    final failed = report(dnf(1));
    expect(failed.updateCount, 0);
    expect(failed.problems, contains(CheckProblem.planFailed));
    expect(report(dnf(0)).problems, isEmpty);
    final updates = report(dnf(0, '|openssl.x86_64 1:3.2.4-1.fc43 updates'));
    expect(updates.updateCount, 1);
    expect(updates.planDigest, isNull, reason: 'installed in the console only');
    expect(updates.packageManager.installable, isFalse);
  });

  test('dnf plan joins installed versions and advisories', () {
    final updates = parseDnfPlan(
      ['kernel-core.x86_64 6.11.4-301.fc41 updates', 'openssl-libs.x86_64 1:3.2.4-1.fc41 updates'],
      titles: ['openssl-libs.x86_64\t1:3.2.2-1.fc41\tA general purpose cryptography library'],
      security: ['FEDORA-2026-1 Important/Sec. openssl-libs-3.2.4-1.fc41.x86_64'],
    );
    expect(updates.first.name, 'kernel-core');
    expect(updates.first.isNew, isTrue);
    expect(updates.last.from, '1:3.2.2-1.fc41');
    expect(updates.last.security, isTrue);
    expect(updates.first.security, isFalse);
  });

  test('apk plan', () {
    final updates = parseApkPlan([
      'Upgrading busybox (1.36.1-r28 -> 1.36.1-r29)',
      'Installing libfoo (1.0-r0)',
      'Purging old (0.9-r1)',
    ]);
    expect(updates.map((u) => (u.name, u.from, u.to, u.removed)), [
      ('busybox', '1.36.1-r28', '1.36.1-r29', false),
      ('libfoo', null, '1.0-r0', false),
      ('old', '0.9-r1', null, true),
    ]);
  });

  test('a package manager the app does not manage is a result, not an error', () {
    for (final pm in ['zypper', 'pacman', 'none']) {
      final out = '@proto=1\n@uid=0\n@ident=${'a' * 64}\n@pm=$pm\n\n@@os\nID=arch\n\n@@end\n';
      final report = SystemReport.fromOutput(ScriptOutput.parse(out));
      expect(report.updates, isEmpty, reason: pm);
      expect(report.packageManager.managed, isFalse, reason: pm);
    }
  });
}
