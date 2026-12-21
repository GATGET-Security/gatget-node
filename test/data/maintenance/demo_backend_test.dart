import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

/// The demo must behave like a real system, or the UI tests prove nothing.
void main() {
  late DemoProxmoxRepository repo;
  late DemoMaintenanceBackend backend;
  late MaintenanceTarget fileserver;

  Future<MaintenanceTarget> guest(int vmid) async =>
      MaintenanceTarget.guest((await repo.overview()).guests.firstWhere((g) => g.vmid == vmid));

  setUp(() async {
    repo = DemoProxmoxRepository(latency: Duration.zero, taskDuration: const Duration(milliseconds: 20));
    backend = DemoMaintenanceBackend(repo, jobDuration: Duration.zero);
    fileserver = await guest(100);
  });
  tearDown(() => repo.dispose());

  Future<StartResult> start(MaintenanceTarget t, SystemReport r, {String? id, String? ident, String? plan}) =>
      backend.start(t, jobId: id ?? newJobId(), ident: ident ?? r.ident, planDigest: plan ?? r.planDigest!);

  test('seeded results are older checks of real demo systems', () {
    final seeds = backend.seedReports();
    expect(seeds, isNotEmpty);
    for (final MapEntry(:key, value: r) in seeds.entries) {
      expect(repo.systems, contains(key));
      expect(r.checkedAt.isBefore(repo.now), isTrue);
      expect(isSha256(r.ident) && isSha256(r.planDigest!), isTrue);
    }
  });

  test('an installation changes the system once it ended', () async {
    final before = await backend.check(fileserver, refresh: false);
    expect(before.updates, isNotEmpty);
    final id = newJobId();
    expect((await start(fileserver, before, id: id)).outcome, StartOutcome.started);
    final status = await backend.status(fileserver, id);
    expect(status.result, JobResult.succeeded);
    expect((await backend.check(fileserver, refresh: false)).updates, isEmpty);
    // The same request again is recognised, not repeated.
    expect((await start(fileserver, before, id: id)).outcome, StartOutcome.duplicate);
  });

  test('another system, another plan and an unknown job are told apart', () async {
    final r = await backend.check(fileserver, refresh: false);
    expect((await start(fileserver, r, ident: 'a' * 64)).outcome, StartOutcome.wrongSystem);
    final id = newJobId();
    await start(fileserver, r, id: id, plan: 'b' * 64);
    expect((await backend.status(fileserver, id)).result, JobResult.planChanged);
    expect((await backend.check(fileserver, refresh: false)).updates, hasLength(r.updates.length));
    expect((await backend.status(fileserver, newJobId())).result, JobResult.notStarted);
  });

  test('only one job runs at a time', () async {
    backend.jobDuration = const Duration(hours: 1);
    final r = await backend.check(fileserver, refresh: false);
    final id = newJobId();
    await start(fileserver, r, id: id);
    final second = await start(fileserver, r);
    expect(second.outcome, StartOutcome.active);
    expect(second.activeJobId, id);
    expect((await backend.status(fileserver, id)).result, JobResult.running);
  });

  test('stopped guests and a lost connection are errors, not results', () async {
    final stopped = (await repo.overview()).guests.firstWhere((g) => !g.isRunning);
    await expectLater(
      backend.check(MaintenanceTarget.guest(stopped), refresh: false),
      throwsA(isA<MaintenanceException>().having((e) => e.problem, 'problem', AccessProblem.guestStopped)),
    );
    backend.offline = true;
    await expectLater(backend.check(fileserver, refresh: false), throwsA(isA<SshException>()));
  });
}
