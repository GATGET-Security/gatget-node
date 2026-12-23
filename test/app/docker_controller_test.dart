import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/app/data_providers.dart';
import 'package:gatget_node/app/docker_providers.dart';
import 'package:gatget_node/app/maintenance_providers.dart';
import 'package:gatget_node/app/maintenance_summary.dart';
import 'package:gatget_node/app/providers.dart';
import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/demo/demo_docker.dart';
import 'package:gatget_node/data/demo/demo_maintenance.dart';
import 'package:gatget_node/data/demo/demo_repository.dart';
import 'package:gatget_node/data/maintenance/records.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/servers/server_profile.dart';
import 'package:gatget_node/data/storage/stores.dart';

import '../helpers/faulty_docker.dart';
import '../helpers/test_app.dart';

void main() {
  late ProviderContainer c;
  late DemoMaintenanceBackend maintenance;
  late FaultyDocker docker;
  late MaintenanceTarget target;
  final server = ServerProfile.demo.id;

  setUp(() async {
    c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        keyValueStoreProvider.overrideWithValue(MemoryKeyValueStore({'settings': '{"refresh":0}'})),
        secretStoreProvider.overrideWithValue(MemorySecretStore()),
        serverConnectorProvider.overrideWithValue(FakeConnector()),
        maintenanceBackendProvider.overrideWith(
          (ref) => maintenance = DemoMaintenanceBackend(
            ref.watch(repositoryProvider) as DemoProxmoxRepository,
            jobDuration: Duration.zero,
          ),
        ),
        dockerBackendProvider.overrideWith((ref) {
          final m = ref.watch(maintenanceBackendProvider);
          return docker = FaultyDocker(DemoDockerBackend(ref.watch(repositoryProvider) as DemoProxmoxRepository, m));
        }),
      ],
    );
    addTearDown(c.dispose);
    await c.read(serversProvider.notifier).addDemo();
    c
      ..listen(maintenanceViewProvider, (_, _) {})
      ..listen(maintenanceSummaryProvider, (_, _) {})
      ..listen(dockerProvider, (_, _) {});
    final o = await c.read(overviewProvider.future);
    target = MaintenanceTarget.guest(o.value.guestById(100)!);
    c.read(dockerBackendProvider);
  });

  DockerController controller() => c.read(dockerProvider.notifier);
  DockerInventory inventory() => c.read(dockerViewProvider(target.key)).inventory!;
  DockerUnit named(String name) => DockerUnit.container(inventory().containers.firstWhere((x) => x.name == name).id);

  Future<UpdateJob> change(DockerUnit unit, {bool restore = false}) async => c
      .read(maintenanceProvider.notifier)
      .startDocker(
        target,
        unit,
        await docker.plan(target, unit, restore: restore),
        name: unit.id,
        serverId: server,
        restore: restore,
      );
  Future<UpdateJob> ended(UpdateJob job) async {
    await c.read(maintenanceProvider.notifier).refreshJob(target, job.id);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return c.read(maintenanceViewProvider).jobs.firstWhere((j) => j.id == job.id);
  }

  test('a look counts, asks the registries only on request and forgets nothing they said', () async {
    await controller().load(target, updates: true);
    expect(inventory().summary.updates, 4);
    await controller().load(target);
    expect(docker.asked, [true, false]);
    expect(inventory().updatesAt, isNotNull);
    expect(c.read(maintenanceViewProvider).docker[target.key]!.updates, 4);
    expect(c.read(maintenanceSummaryProvider).value!.imageUpdates, 6);
  });

  test('a failed look keeps the old picture and says so', () async {
    await controller().load(target);
    docker.error = const FormatException('cut off');
    await controller().load(target);
    final view = c.read(dockerViewProvider(target.key));
    expect((view.inventory == null, view.error, view.loading), (false, docker.error, false));
  });

  test('actions are sent once; a lost answer stays unknown and the state is read again', () async {
    await controller().load(target);
    docker.loseAnswer = true;
    final r = await controller().act(target, named('syncthing'), DockerAction.stop, serverId: server);
    expect((r.outcome, docker.acts), (DockerActionOutcome.unknown, 1));
    expect(docker.asked, hasLength(2));
    expect(c.read(dockerViewProvider(target.key)).busy, isEmpty);
  });

  test('nothing is sent to another server, without a look first, or next to a running update', () async {
    final unit = DockerUnit.container('a' * 64);
    await expectLater(
      controller().act(target, unit, DockerAction.stop, serverId: server),
      throwsA(isA<UpdateNotStarted>()),
    );
    await controller().load(target);
    await expectLater(
      controller().act(target, unit, DockerAction.stop, serverId: 'another'),
      throwsA(isA<ServerChangedException>()),
    );
    maintenance.jobDuration = const Duration(hours: 1);
    await change(named('uptime-kuma'));
    final r = await controller().act(target, named('syncthing'), DockerAction.stop, serverId: server);
    expect(r.outcome, DockerActionOutcome.busy);
    expect(docker.acts, 0);
    // Another unit does not lead to the job of this one.
    await expectLater(change(named('syncthing')), throwsA(isA<UpdateNotStarted>()));
    await expectLater(change(const DockerUnit.project('immich')), throwsA(isA<UpdateNotStarted>()));
  });

  test('update, then back again: one job each, and both versions stay', () async {
    await controller().load(target, updates: true);
    final before = inventory().containers.firstWhere((x) => x.name == 'uptime-kuma');
    final done = await ended(await change(DockerUnit.container(before.id)));
    expect((done.result, done.kind, done.packages), (JobResult.succeeded, JobKind.dockerUpdate, 1));
    // Read again without being asked.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final after = inventory().containers.firstWhere((x) => x.name == 'uptime-kuma');
    expect(after.imageId, isNot(before.imageId));
    expect(after.hasUpdate, isFalse);
    expect(inventory().keptOf(after)!.imageId, before.imageId);
    // Kept: another update has to wait until the user removes it.
    expect((await docker.plan(target, DockerUnit.container(after.id))).blocks, contains(DockerBlock.kept));

    final back = await ended(await change(DockerUnit.container(after.id), restore: true));
    expect((back.result, back.kind), (JobResult.succeeded, JobKind.dockerRestore));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final again = inventory().containers.firstWhere((x) => x.name == 'uptime-kuma');
    expect(again.imageId, before.imageId);
    expect(inventory().keptOf(again)!.imageId, after.imageId);
    expect(c.read(maintenanceViewProvider).jobs.where((j) => j.kind.isDocker), hasLength(2));
  });

  test('new software that does not run properly is a failure', () async {
    await controller().load(target, updates: true);
    final job = await ended(await change(const DockerUnit.project('paperless')));
    expect((job.result, job.failure), (JobResult.failed, JobFailure.unhealthy));
    final state = c.read(maintenanceSummaryProvider).value!.systems.firstWhere((s) => s.target.key == target.key);
    expect(state.status, MaintenanceStatus.failed);
    expect(state.needsAttention, isTrue);
  });

  test('records keep the kind of a job; older and unknown ones are read as packages', () {
    final job = UpdateJob(
      id: '0123456789abcdef',
      targetKey: 'guest/100',
      targetName: 'x',
      startedAt: DateTime.fromMillisecondsSinceEpoch(1),
      kind: JobKind.dockerRestore,
      subject: 'immich',
      packages: 2,
    );
    final back = UpdateJob.tryParse(job.toJson())!;
    expect((back.kind, back.subject), (JobKind.dockerRestore, 'immich'));
    final old = UpdateJob.tryParse({...job.toJson()}..removeWhere((_, v) => v == 'immich' || v == 'dockerRestore'))!;
    expect((old.kind, old.subject), (JobKind.packages, null));
  });

  test('a restart that is due outranks image updates; packages keep their own state', () {
    SystemState state({SystemReport? report, AccessProblem? known}) => SystemState(
      target: target,
      report: report,
      known: known,
      docker: DockerSummary(at: DateTime.now(), containers: 3, running: 3, updates: 2),
    );
    expect(state().status, MaintenanceStatus.updates);
    expect(state().packageStatus, MaintenanceStatus.notChecked);
    expect(state(known: AccessProblem.guestStopped).imageUpdates, 0);
    final restart = state(
      report: SystemReport(
        checkedAt: DateTime.now(),
        ident: 'a' * 64,
        os: const OsRelease(id: 'debian', version: '13'),
        packageManager: PackageManager.apt,
        updates: const [],
        reboot: RebootNeed.flagged,
      ),
    );
    expect(restart.status, MaintenanceStatus.restart);
    expect(restart.imageUpdates, 2);
  });
}
