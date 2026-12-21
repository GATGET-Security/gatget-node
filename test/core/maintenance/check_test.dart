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
      expect(r.reboot, RebootNeed.none);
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
      expect(report(aptCheck(extra: '@kernel_newest=6.8.12-10-pve')).reboot, RebootNeed.newerKernel);
      expect(report(aptCheck(extra: '@kernel_newest=6.8.12-4-pve')).reboot, RebootNeed.none);
      expect(report(aptCheck(extra: '@kernel_newest=6.12.0-1-amd64')).reboot, RebootNeed.none);
      expect(isNewerKernel('6.8.12-3-pve', '6.8.12-10-pve'), isFalse);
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

  test('apt sizes', () {
    expect(parseAptDownloadSize(['Need to get 3,456 kB/12.3 MB of archives.']), 3456000);
    expect(parseAptDownloadSize(['Need to get 0 B of archives.']), 0);
    expect(parseAptDiskDelta(['After this operation, 1,024 B disk space will be freed.']), -1024);
    expect(parseAptDownloadSize(const []), isNull);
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
}
