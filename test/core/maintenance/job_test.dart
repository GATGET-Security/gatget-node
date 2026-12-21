import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';

JobStatus status(String raw) => JobStatus.fromOutput(ScriptOutput.parse(raw));

String job({
  String state = '|start=1000\n|boot=b1\n|pid=77\n|phase=install',
  String boot = 'b1',
  int alive = 1,
  int now = 1010,
  String progress = '',
  String log = '',
  String result = '',
}) =>
    '@proto=1\n@job=present\n@now=$now\n@boot=$boot\n@alive=$alive\n@@state\n$state\n'
    '@@progress\n$progress\n@@log\n$log\n$result\n@@end\n';

void main() {
  test('a start request without a complete answer is unknown, not failed', () {
    expect(StartOutcome.fromOutput(ScriptOutput.parse('')), StartOutcome.unknown);
    expect(StartOutcome.fromOutput(ScriptOutput.parse('@proto=1\n@start=ok')), StartOutcome.unknown);
    expect(StartOutcome.fromOutput(ScriptOutput.parse('@proto=1\n@start=ok\n@@end')), StartOutcome.started);
    for (final (token, outcome) in [
      ('duplicate', StartOutcome.duplicate),
      ('active', StartOutcome.active),
      ('wrong-system', StartOutcome.wrongSystem),
      ('not-root', StartOutcome.notRoot),
      ('something', StartOutcome.unknown),
    ]) {
      expect(StartOutcome.fromOutput(ScriptOutput.parse('@proto=1\n@start=$token\n@@end')), outcome);
    }
  });

  test('running job with apt progress', () {
    final s = status(job(progress: '|pmstatus:libc6:42.5:Unpacking libc6'));
    expect(s.result, JobResult.running);
    expect(s.phase, JobPhase.installing);
    expect(s.percent, 42.5);
    expect(s.currentPackage, 'libc6');
    expect(status(job(progress: '|dlstatus:1:12.0:Retrieving file 1 of 9')).phase, JobPhase.downloading);
  });

  test('finished jobs', () {
    final ok = status(
      job(
        state: '|start=1000\n|boot=b1\n|pid=77\n|phase=check\n|result=ok\n|end=1100',
        alive: 0,
        result:
            '@@audit\n@@conffiles\n|/etc/app.conf.dpkg-dist\n@remaining=2\n'
            '@kernel=6.8.12-4-pve\n@kernel_newest=6.8.12-5-pve\n@@stale\n|nginx',
      ),
    );
    expect(ok.result, JobResult.succeeded);
    expect(ok.keptConfigs, ['/etc/app.conf.dpkg-dist']);
    expect(ok.remaining, 2);
    expect(ok.reboot, RebootNeed.newerKernel);
    expect(ok.staleProcesses, ['nginx']);
    expect(ok.endedAt!.difference(ok.startedAt!), const Duration(seconds: 100));

    final changed = status(job(state: '|start=1\n|boot=b1\n|result=plan-changed\n|end=2', alive: 0));
    expect(changed.result, JobResult.planChanged);
    expect(changed.result.nothingInstalled, isTrue);
  });

  test('a restart or a killed worker is "interrupted", not success or failure', () {
    expect(status(job(boot: 'b2')).result, JobResult.interrupted);
    expect(status(job(alive: 0)).result, JobResult.interrupted);
  });

  test('a job that has not reported in yet counts as running for a minute', () {
    const fresh = '|start=1000\n|boot=b1\n|phase=starting';
    expect(status(job(state: fresh, alive: 0)).result, JobResult.running);
    expect(status(job(state: fresh, alive: 0, now: 1100)).result, JobResult.interrupted);
  });

  test('missing and incomplete answers', () {
    expect(status('@proto=1\n@job=missing\n@@end').result, JobResult.notStarted);
    expect(() => status('@proto=1\n@job=present\n@@state'), throwsFormatException);
  });

  test('failure causes', () {
    expect(classifyFailure(['E: Could not get lock /var/lib/dpkg/lock-frontend.']), JobFailure.locked);
    expect(classifyFailure(["E: You don't have enough free space in /var/cache/apt/archives/."]), JobFailure.noSpace);
    expect(classifyFailure(['E: Failed to fetch http://deb.example.invalid/x']), JobFailure.network);
    expect(classifyFailure(['E: dpkg was interrupted, you must manually run']), JobFailure.interruptedBefore);
    expect(
      classifyFailure(['dpkg: error processing package gn-broken (--configure):', 'exit status 1']),
      JobFailure.package,
    );
  });
}
