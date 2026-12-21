import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

import 'fixtures.dart';

final now = DateTime(2026, 12, 21, 12);

String readiness({
  String os = osDebian12,
  int pending = 0,
  int free = 9000000,
  String sources = '''
|Debian|Debian|bookworm|stable|bookworm|main|http://deb.debian.org/debian
|Debian|Debian-Security|bookworm-security|stable-security|bookworm-security|main|http://security.debian.org/debian-security''',
  String extra = '',
}) =>
    '''
@proto=1
@uid=0
@ident=$digestA
@container=1
@@os
$os
@@space
|/dev/loop0 12000000 3000000 $free 25% /
@sim=0
@pending=$pending
@@held
@@audit
@@sources
$sources
$extra
@@end
''';

ReadinessFacts facts(String raw) => ReadinessFacts.fromOutput(ScriptOutput.parse(raw));

UpgradePath path(String id, String to) => upgradePaths.singleWhere((p) => p.id == id && p.to == to);

UpgradeReadiness evaluate(ReadinessFacts f, {BackupFacts? backup, UpgradePath? to, String? pct = '6.0.18'}) =>
    evaluateUpgrade(
      UpgradeContext(
        path: to ?? path('debian', '13'),
        facts: f,
        now: now,
        backup: backup ?? BackupFacts(latest: now.subtract(const Duration(hours: 1)), verified: true),
        isContainer: true,
        unprivileged: true,
        nesting: true,
        pveContainerVersion: pct,
      ),
    );

CheckLevel level(UpgradeReadiness r, UpgradeCheckKind k) => r.checks.singleWhere((c) => c.kind == k).level;

void main() {
  group('release upgrade paths', () {
    OsRelease os(String id, String v) => OsRelease(id: id, version: v);

    test('only the next supported release, never a jump', () {
      expect(nextUpgrade(os('debian', '11'))!.to, '12');
      expect(nextUpgrade(os('debian', '12'))!.to, '13');
      expect(nextUpgrade(os('debian', '13')), isNull);
      expect(nextUpgrade(os('ubuntu', '22.04'))!.to, '24.04');
      expect(nextUpgrade(os('ubuntu', '25.10')), isNull);
      expect(nextUpgrade(os('alpine', '3.20.1')), isNull);
      expect(nextUpgrade(const OsRelease(id: 'debian')), isNull, reason: 'testing/sid has no version');
    });

    test('support phases', () {
      SupportPhase at(String id, String v, DateTime t) => osSupportPhase(os(id, v), t);
      expect(at('debian', '12', DateTime(2026)), SupportPhase.supported);
      expect(at('debian', '12.13', now), SupportPhase.extended);
      expect(at('debian', '10', now), SupportPhase.ended);
      expect(at('alpine', '3.21.4', now), SupportPhase.ended);
      expect(at('proxmox', '8.4', now), SupportPhase.ended);
      expect(at('proxmox', '9.1', now), SupportPhase.unknown);
      expect(at('ubuntu', '22.04', DateTime(2027, 4)), SupportPhase.endingSoon);
      expect(at('arch', 'rolling', now), SupportPhase.unknown);
    });

    test('container support per pve-container major release', () {
      final p = path('debian', '13');
      expect(p.containerSupported('5.3.0'), isFalse);
      expect(p.containerSupported('5.3.1'), isTrue);
      expect(p.containerSupported('6.0.9'), isFalse);
      expect(p.containerSupported('6.0.18'), isTrue);
      expect(p.containerSupported('7.0.1'), isTrue);
      expect(p.containerSupported('4.4.6'), isFalse);
      expect(p.containerSupported(null), isNull);
    });
  });

  test('a prepared system passes', () {
    final r = evaluate(facts(readiness()));
    expect(r.blocked, isFalse, reason: r.at(CheckLevel.blocker).map((c) => c.kind.name).join(', '));
    expect(r.at(CheckLevel.warning), isEmpty);
  });

  test('blocks on pending updates, space, broken packages, locks and pending restart', () {
    final r = evaluate(
      facts(readiness(pending: 4, free: 1000000, extra: '@busy=apt-get\n@reboot=flag\n@@audit\n|half configured: x')),
    );
    for (final k in [
      UpgradeCheckKind.pendingUpdates,
      UpgradeCheckKind.rootSpace,
      UpgradeCheckKind.brokenPackages,
      UpgradeCheckKind.busy,
      UpgradeCheckKind.rebootPending,
    ]) {
      expect(level(r, k), CheckLevel.blocker, reason: k.name);
    }
  });

  test('mixed or missing distribution sources block, third-party sources warn', () {
    final mixed = evaluate(
      facts(readiness(sources: '|Debian|Debian|trixie|stable|trixie|main|http://deb.debian.org/debian')),
    );
    expect(level(mixed, UpgradeCheckKind.sources), CheckLevel.blocker);
    final none = evaluate(facts(readiness(sources: '')));
    expect(level(none, UpgradeCheckKind.sources), CheckLevel.blocker);

    final f = facts(
      readiness(
        extra: '''
@@sources
|Docker|Docker CE|bookworm|bookworm|bookworm|stable|https://download.docker.example/linux/debian
|\$(ORIGIN)|\$(LABEL)|\$(CODENAME)|\$(SUITE)|./|\$(COMPONENT)|file:/repo
|Debian Backports|Debian Backports|bookworm-backports|stable-backports|bookworm-backports|main|http://deb.debian.org/debian''',
      ),
    );
    expect(f.thirdParty.map((s) => s.host), ['download.docker.example', 'file:/repo']);
    final r = evaluate(f);
    expect(r.blocked, isFalse);
    expect(level(r, UpgradeCheckKind.thirdPartySources), CheckLevel.warning);
    expect(level(r, UpgradeCheckKind.backports), CheckLevel.warning);
  });

  test('progress is judged by the system, not by what the app did', () {
    final p = path('debian', '13');
    const trixie = '|Debian|Debian|trixie|stable|trixie|main|http://deb.debian.org/debian';
    final os13 = osDebian12.replaceAll('12', '13').replaceAll('bookworm', 'trixie');
    expect(upgradeProgress(p, facts(readiness())), UpgradeProgress.notStarted);
    // Seen in a real upgrade that broke off: new sources, old system.
    expect(upgradeProgress(p, facts(readiness(sources: trixie, pending: 160))), UpgradeProgress.unfinished);
    expect(upgradeProgress(p, facts(readiness(os: os13, sources: trixie, pending: 3))), UpgradeProgress.unfinished);
    expect(upgradeProgress(p, facts(readiness(os: os13, sources: trixie))), UpgradeProgress.finished);
  });

  test('backup gate', () {
    BackupFacts b({int hours = 1, bool failed = false, bool? verified}) => BackupFacts(
      latest: now.subtract(Duration(hours: hours)),
      lastRunFailed: failed,
      verified: verified,
    );
    final f = facts(readiness());
    CheckLevel gate(BackupFacts b) => level(evaluate(f, backup: b), UpgradeCheckKind.backup);
    expect(gate(const BackupFacts()), CheckLevel.blocker);
    expect(gate(b(hours: 30)), CheckLevel.blocker);
    expect(gate(b(failed: true)), CheckLevel.blocker);
    expect(gate(b()), CheckLevel.ok);
    expect(
      level(evaluate(f, backup: b(verified: false)), UpgradeCheckKind.backupVerified),
      CheckLevel.blocker,
      reason: 'a backup that failed verification is no safety net',
    );
    expect(level(evaluate(f, backup: b()), UpgradeCheckKind.backupVerified), CheckLevel.info);
  });

  test('container checks', () {
    final f = facts(readiness());
    expect(level(evaluate(f, pct: '6.0.1'), UpgradeCheckKind.containerSupport), CheckLevel.blocker);
    expect(level(evaluate(f, pct: null), UpgradeCheckKind.containerSupport), CheckLevel.warning);
  });

  test('wrong release for the path blocks', () {
    final r = evaluate(facts(readiness()), to: path('ubuntu', '24.04'));
    expect(level(r, UpgradeCheckKind.systemKnown), CheckLevel.blocker);
  });

  test('guided commands are constants without prompts answered', () {
    for (final p in upgradePaths) {
      final steps = upgradeSteps(p, releaseUpgrader: false);
      expect(steps, isNotEmpty);
      for (final s in steps) {
        expect(s.command, isNot(contains('\n')));
        expect(s.command, isNot(matches(RegExp(r'(^| )(-y|--yes|--assume-yes)( |$)'))));
        expect(s.command, isNot(contains('reboot')));
      }
    }
    expect(upgradeSteps(path('debian', '13'), releaseUpgrader: false)[1].command, contains('s/bookworm/trixie/g'));
  });

  test('Proxmox checklist', () {
    final c = ProxmoxChecklist.fromOutput(
      ScriptOutput.parse('''
@proto=1
@ident=$digestA
@pve=pve-manager/8.4.14/b502d23c55afcba1 (running kernel: 6.8.12-15-pve)
@tool=pve8to9
@@checklist
|= CHECKING VERSION INFORMATION FOR PVE PACKAGES =
|
|Checking for package updates..
|\x1b[32mPASS: all packages up-to-date
|\x1b[0m
|\x1b[33mWARN: 2 running guest(s) detected - consider migrating or stopping them.
|\x1b[0mFAIL: systemd-boot meta-package installed.
|    details
|= SUMMARY =
|TOTAL:    3
@@end'''),
    );
    expect(c.finished, isTrue);
    expect(c.count(ChecklistLevel.pass), 1);
    expect(c.count(ChecklistLevel.warn), 1);
    expect(c.lines.last.text, 'systemd-boot meta-package installed.\ndetails');
    expect(
      ProxmoxChecklist.fromOutput(ScriptOutput.parse('@proto=1\n@ident=$digestA\n@tool=none\n@@end')).tool,
      isNull,
    );
  });

  test('machine identity', () {
    final m = MachineIdentity.fromOutput(
      ScriptOutput.parse(
        '@proto=1\n@uid=0\n@host=pve\n@ident=$digestA\n@@certs\n|AB:CD:EF\n@@macs\n|BC:24:11:AA:BB:CC\n@@end',
      ),
    );
    expect(m.certificates, ['abcdef']);
    expect(m.macs, ['bc:24:11:aa:bb:cc']);
  });
}
