import 'package:gatget_node/core/docker/docker.dart';
import 'package:gatget_node/core/maintenance/maintenance.dart';
import 'package:gatget_node/data/demo/demo_docker.dart';
import 'package:gatget_node/data/docker/backend.dart';
import 'package:gatget_node/data/maintenance/target.dart';
import 'package:gatget_node/data/ssh/ssh_session.dart';

/// The simulated Docker with faults a test can switch on.
final class FaultyDocker implements DockerBackend {
  FaultyDocker(this.inner);
  final DemoDockerBackend inner;

  /// Every look: whether it asked the registries.
  final asked = <bool>[];
  int acts = 0;
  int starts = 0;

  Object? error;

  /// The request arrived, its answer got lost.
  bool loseAnswer = false;

  /// Changes what the user is shown, e.g. adds a reason against it.
  DockerPlan Function(DockerPlan)? editPlan;

  @override
  Future<DockerInventory> inventory(MaintenanceTarget target, {bool updates = false, SshPrompter? prompter}) async {
    asked.add(updates);
    if (error case final e?) throw e;
    return inner.inventory(target, updates: updates, prompter: prompter);
  }

  @override
  Future<Map<String, DockerStats>> stats(MaintenanceTarget target) => inner.stats(target);

  @override
  Future<List<String>> logs(MaintenanceTarget target, String containerId, {int lines = 300}) =>
      inner.logs(target, containerId, lines: lines);

  @override
  Future<DockerActionResult> act(
    MaintenanceTarget target,
    DockerUnit unit,
    DockerAction action, {
    required String ident,
    SshPrompter? prompter,
  }) async {
    acts++;
    final r = await inner.act(target, unit, action, ident: ident, prompter: prompter);
    return loseAnswer ? const DockerActionResult(DockerActionOutcome.unknown) : r;
  }

  @override
  Future<DockerPlan> plan(
    MaintenanceTarget target,
    DockerUnit unit, {
    bool restore = false,
    SshPrompter? prompter,
  }) async {
    final p = await inner.plan(target, unit, restore: restore, prompter: prompter);
    return editPlan?.call(p) ?? p;
  }

  @override
  Future<StartResult> start(
    MaintenanceTarget target,
    DockerUnit unit, {
    required String jobId,
    required DockerPlan plan,
    bool restore = false,
    SshPrompter? prompter,
  }) async {
    starts++;
    final r = await inner.start(target, unit, jobId: jobId, plan: plan, restore: restore, prompter: prompter);
    return loseAnswer ? const StartResult(StartOutcome.unknown) : r;
  }
}
