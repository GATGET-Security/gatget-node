import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/maintenance/backend.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';
import 'package:gatget_node/data/storage/stores.dart';

import '../helpers/test_app.dart';

final target = MaintenanceTarget.node('pve');
MaintenanceTarget ssh(int i) =>
    MaintenanceTarget.ssh(SshHost(id: 'h$i', name: 'h$i', host: 'h$i.invalid', username: 'root'));

final digestA = 'a' * 64;
final digestB = 'b' * 64;

SystemReport report({String? digest, int updates = 2}) => SystemReport(
  checkedAt: DateTime(2026, 12, 21),
  ident: digestA,
  os: const OsRelease(id: 'debian', version: '12'),
  packageManager: PackageManager.apt,
  planDigest: digest,
  updates: [for (var i = 0; i < updates; i++) PackageUpdate(name: 'p$i', from: '1', to: '2')],
);

/// Records calls; every answer is decided by the test.
final class FakeBackend implements MaintenanceBackend {
  final starts = <String>[];
  final checks = <String>[];
  int running = 0;
  int maxRunning = 0;
  Future<StartResult> Function() onStart = () async => const StartResult(StartOutcome.started);
  Future<JobStatus> Function(String jobId) onStatus = (_) async => const JobStatus(result: JobResult.running);
  Future<SystemReport> Function() onCheck = () async => report(updates: 0);

  @override
  Future<StartResult> start(
    MaintenanceTarget target, {
    required String jobId,
    required String ident,
    required String planDigest,
    SshPrompter? prompter,
  }) {
    starts.add(jobId);
    return onStart();
  }

  @override
  Future<SystemReport> check(MaintenanceTarget target, {required bool refresh, SshPrompter? prompter}) async {
    checks.add('${target.key} $refresh');
    running++;
    maxRunning = running > maxRunning ? running : maxRunning;
    try {
      return await onCheck();
    } finally {
      running--;
    }
  }

  @override
  Future<JobStatus> status(MaintenanceTarget target, String jobId, {SshPrompter? prompter}) => onStatus(jobId);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

ServerProfile server(String id) =>
    ServerProfile(id: id, name: id, host: '$id.invalid', authMethod: AuthMethod.apiToken, tokenId: 'a@pve!t');

void main() {
  late FakeBackend backend;
  late MemoryKeyValueStore kv;

  ProviderContainer container() {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(kv),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        serverConnectorProvider.overrideWithValue(FakeConnector()),
        maintenanceBackendProvider.overrideWithValue(backend),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  setUp(() {
    backend = FakeBackend();
    kv = MemoryKeyValueStore({
      'servers': ServerProfile.encodeList([server('one'), server('two')]),
      'servers.active': 'one',
    });
  });

  MaintenanceController controller(ProviderContainer c) => c.read(maintenanceProvider.notifier);
  MaintenanceRecords records(ProviderContainer c, [String scope = 'one']) => c.read(maintenanceRecordsProvider(scope));
  MaintenanceRecords stored([String scope = 'one']) => MaintenanceStore(kv).load(scope);

  test('the job is stored before the request is sent', () async {
    final c = container();
    late MaintenanceRecords atSend;
    backend.onStart = () async {
      atSend = stored();
      return const StartResult(StartOutcome.started);
    };
    final job = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    expect(atSend.jobs.single.id, job.id);
    expect(atSend.jobs.single.result, JobResult.unknown);
    expect(job.result, JobResult.running);
    expect(stored().jobs.single.result, JobResult.running);
  });

  test('a double tap sends one request', () async {
    final c = container();
    final gate = Completer<StartResult>();
    backend.onStart = () => gate.future;
    final first = controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    await pumpEventQueue();
    final second = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    gate.complete(const StartResult(StartOutcome.started));
    expect((await first).id, second.id);
    expect(backend.starts, hasLength(1));
  });

  test('a lost answer stays unknown, survives an app restart and is looked up, never resent', () async {
    var c = container();
    backend.onStart = () async => const StartResult(StartOutcome.unknown);
    final job = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    expect(job.result, JobResult.unknown);

    // New app process.
    c = container();
    final restored = records(c).openJobOf(target.key)!;
    expect(restored.id, job.id);
    // Starting again leads to the same job.
    expect((await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one')).id, job.id);
    expect(backend.starts, hasLength(1));

    // Right after sending, "no such job" proves nothing yet.
    backend.onStatus = (_) async => const JobStatus(result: JobResult.notStarted);
    expect((await controller(c).refreshJob(target, job.id)).result, JobResult.unknown);
    expect(records(c).openJobOf(target.key), isNotNull);

    backend.onStatus = (_) async => const JobStatus(result: JobResult.succeeded, remaining: 0);
    await controller(c).refreshJob(target, job.id);
    await pumpEventQueue();
    expect(records(c).jobs.single.result, JobResult.succeeded);
    expect(backend.checks, ['node/pve false'], reason: 'the finished system is checked again');
    expect(records(c).reports[target.key]!.updateCount, 0);
  });

  test('"no such job" counts once the request cannot be on its way any more', () async {
    await MaintenanceStore(kv).save(
      'one',
      const MaintenanceRecords().putJob(
        UpdateJob(
          id: '0123456789abcdef',
          targetKey: target.key,
          targetName: 'pve',
          startedAt: DateTime.now().subtract(const Duration(minutes: 5)),
        ),
      ),
    );
    final c = container();
    backend.onStatus = (_) async => const JobStatus(result: JobResult.notStarted);
    expect((await controller(c).refreshJob(target, '0123456789abcdef')).result, JobResult.notStarted);
  });

  test('a confirmed job that disappears is lost, not "never started"', () async {
    final c = container();
    final job = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    expect(job.result, JobResult.running);
    backend.onStatus = (_) async => JobStatus(result: JobResult.notStarted, ident: digestA);
    expect((await controller(c).refreshJob(target, job.id)).result, JobResult.lost);
    await pumpEventQueue();
    expect(records(c).openJobOf(target.key), isNull);
    expect(records(c).job(job.id)!.result, JobResult.lost);

    // Later it turns up again: what the system says counts.
    backend.onStatus = (_) async => JobStatus(result: JobResult.failed, ident: digestA);
    expect((await controller(c).refreshJob(target, job.id)).result, JobResult.failed);
  });

  test('another machine cannot decide the outcome of a job', () async {
    final c = container();
    backend.onStart = () async => const StartResult(StartOutcome.unknown);
    final job = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    for (final result in [JobResult.notStarted, JobResult.succeeded, JobResult.failed]) {
      backend.onStatus = (_) async => JobStatus(result: result, ident: digestB);
      expect((await controller(c).refreshJob(target, job.id)).result, JobResult.unknown);
    }
    expect(records(c).openJobOf(target.key)!.id, job.id);
    expect(stored().openJobOf(target.key)!.ident, digestA, reason: 'known after an app restart');
  });

  test('a job can be given up; that sends nothing', () async {
    final c = container();
    backend.onStart = () async => const StartResult(StartOutcome.unknown);
    final job = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    await controller(c).giveUpJob(job);
    expect(records(c).openJobOf(target.key), isNull);
    expect(records(c).job(job.id)!.result, JobResult.lost);
    expect(backend.starts, hasLength(1));
    expect(backend.checks, isEmpty);
    // A known result is not thrown away.
    final done = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    backend.onStatus = (_) async => JobStatus(result: JobResult.succeeded, ident: digestA);
    await controller(c).refreshJob(target, done.id);
    await controller(c).giveUpJob(done);
    expect(records(c).job(done.id)!.result, JobResult.succeeded);
  });

  test('the package lists are not refreshed while an installation is open', () async {
    final c = container();
    await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    await controller(c).check(target);
    expect(backend.checks, ['node/pve false']);
  });

  test('refusals leave no job behind', () async {
    final c = container();
    for (final (outcome, matcher) in [
      (StartOutcome.wrongSystem, isA<UpdateNotStarted>()),
      (StartOutcome.active, isA<UpdateNotStarted>()),
      (StartOutcome.refused, isA<UpdateNotStarted>()),
      (StartOutcome.notRoot, isA<MaintenanceException>()),
    ]) {
      backend.onStart = () async => StartResult(outcome);
      await expectLater(
        controller(c).startUpdate(target, report(digest: digestB), serverId: 'one'),
        throwsA(matcher),
        reason: outcome.name,
      );
      expect(records(c).jobs, isEmpty);
      expect(c.read(maintenanceProvider).starting, isEmpty);
    }
    backend.onStart = () => throw const MaintenanceException(AccessProblem.wrongMachine);
    await expectLater(
      controller(c).startUpdate(target, report(digest: digestB), serverId: 'one'),
      throwsA(isA<MaintenanceException>()),
    );
    expect(records(c).jobs, isEmpty);
  });

  test('a job that already runs on the system is followed instead', () async {
    final c = container();
    backend.onStart = () async => const StartResult(StartOutcome.active, activeJobId: 'fedcba9876543210');
    final job = await controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    expect(job.id, 'fedcba9876543210');
    expect(records(c).jobs.single.id, job.id);
  });

  test('without a plan or on another server nothing is sent', () async {
    final c = container();
    await expectLater(
      controller(c).startUpdate(target, report(), serverId: 'one'),
      throwsA(isA<UpdateNotStarted>().having((e) => e.reason, 'reason', NotStartedReason.checkAgain)),
    );
    await c.read(serversProvider.notifier).setActive('two');
    await expectLater(
      controller(c).startUpdate(target, report(digest: digestB), serverId: 'one'),
      throwsA(isA<UpdateNotStarted>().having((e) => e.reason, 'reason', NotStartedReason.serverChanged)),
    );
    expect(backend.starts, isEmpty);
  });

  test('switching the server while a start is on its way keeps the job with its server', () async {
    final c = container();
    c.listen(maintenanceProvider, (_, _) {});
    final gate = Completer<StartResult>();
    backend.onStart = () => gate.future;
    final started = controller(c).startUpdate(target, report(digest: digestB), serverId: 'one');
    await pumpEventQueue();
    await c.read(serversProvider.notifier).setActive('two');
    await pumpEventQueue();
    gate.complete(const StartResult(StartOutcome.started));
    final job = await started;
    expect(records(c).jobs.single.id, job.id);
    expect(stored().jobs.single.result, JobResult.running);
    expect(records(c, 'two').jobs, isEmpty);
    expect(c.read(maintenanceViewProvider).jobs, isEmpty);
    expect(c.read(maintenanceProvider).starting, isEmpty);
  });

  test('"check all" runs two at a time, goes on after errors and can be stopped', () async {
    final c = container();
    c.listen(maintenanceProvider, (_, _) {});
    var n = 0;
    backend.onCheck = () async {
      await Future<void>.delayed(const Duration(milliseconds: 1));
      if (++n == 2) throw const MaintenanceException(AccessProblem.notRoot);
      return report();
    };
    await controller(c).checkAll([for (var i = 0; i < 6; i++) ssh(i)]);
    expect(backend.checks, hasLength(6));
    expect(backend.maxRunning, 2);
    final view = c.read(maintenanceViewProvider);
    expect(view.reports, hasLength(5));
    expect(view.failures.values.single.problem, AccessProblem.notRoot);
    expect(c.read(maintenanceProvider).batch, isNull);

    backend.checks.clear();
    final all = controller(c).checkAll([for (var i = 0; i < 6; i++) ssh(i)]);
    controller(c).cancelBatch();
    await all;
    expect(backend.checks.length, lessThanOrEqualTo(2));
  });

  test('a failed check keeps the last result and stores no error text', () async {
    final c = container();
    await controller(c).check(target);
    backend.onCheck = () => throw const SshException(SshFailure.connection, 'secret-host.invalid refused');
    await controller(c).check(target);
    expect(records(c).reports[target.key], isNotNull);
    expect(records(c).failures[target.key], isNotNull);
    expect(kv.getString('maintenance.one'), isNot(contains('secret-host')));
  });

  test('removing a server or SSH host removes its records', () async {
    final c = container();
    await controller(c).check(target);
    await controller(c).check(ssh(1));
    expect(stored('ssh').reports.keys, ['ssh/h1']);
    await c.read(serversProvider.notifier).remove('one');
    expect(kv.getString('maintenance.one'), isNull);
    expect(records(c).reports, isEmpty);
  });

  test('unreadable or foreign stored data is ignored', () {
    expect(MaintenanceRecords.decode('nonsense').jobs, isEmpty);
    expect(MaintenanceRecords.decode('{"jobs":[{"id":"../x","key":"a","at":1},5],"reports":{"a":5}}').jobs, isEmpty);
  });

  test('history is limited, open jobs are never dropped', () {
    UpdateJob job(int i, JobResult r) => UpdateJob(
      id: i.toRadixString(16).padLeft(16, '0'),
      targetKey: 'node/pve',
      targetName: 'pve',
      startedAt: DateTime(2026).add(Duration(minutes: i)),
      result: r,
    );
    var r = const MaintenanceRecords().putJob(job(0, JobResult.running));
    for (var i = 1; i <= 80; i++) {
      r = r.putJob(job(i, JobResult.succeeded));
    }
    expect(r.jobs, hasLength(MaintenanceRecords.historyLimit + 1));
    expect(r.openJobOf('node/pve'), isNotNull);
  });
}
