import '../../core/docker/docker.dart';
import '../../core/maintenance/maintenance.dart';
import '../maintenance/live_backend.dart';
import '../maintenance/target.dart';
import '../ssh/ssh_session.dart';

/// Docker on managed systems. Implemented for real systems and for the demo.
///
/// Uses the ways of the maintenance backend and has its contract: reading
/// may be repeated; [act] and [start] are sent once, and a lost answer is
/// *unknown*, never a reason to send again. The state of a started job is
/// read with `MaintenanceBackend.status`, like that of a package update.
abstract interface class DockerBackend {
  /// With [updates] the system asks the registries about newer images.
  Future<DockerInventory> inventory(MaintenanceTarget target, {bool updates = false, SshPrompter? prompter});

  Future<Map<String, DockerStats>> stats(MaintenanceTarget target);

  Future<List<String>> logs(MaintenanceTarget target, String containerId, {int lines = 300});

  Future<DockerActionResult> act(
    MaintenanceTarget target,
    DockerUnit unit,
    DockerAction action, {
    required String ident,
    SshPrompter? prompter,
  });

  /// What updating [unit], or with [restore] going back, would do.
  Future<DockerPlan> plan(MaintenanceTarget target, DockerUnit unit, {bool restore = false, SshPrompter? prompter});

  Future<StartResult> start(
    MaintenanceTarget target,
    DockerUnit unit, {
    required String jobId,
    required DockerPlan plan,
    bool restore = false,
    SshPrompter? prompter,
  });
}

/// Finds the way to a system, and proves that it is the right one.
typedef RunnerFor = Future<ScriptRunner> Function(MaintenanceTarget target, SshPrompter? prompter);

final class LiveDockerBackend implements DockerBackend {
  const LiveDockerBackend(this._runner, {RunnerFor? reader}) : _reader = reader ?? _runner;
  final RunnerFor _runner;

  /// For scripts that only look; may ask once more.
  final RunnerFor _reader;

  Future<ScriptOutput> _read(MaintenanceTarget target, String script, Duration timeout, [SshPrompter? prompter]) async {
    final run = await _reader(target, prompter);
    // Lines of the inventory are JSON; a cut one could not be read.
    return ScriptOutput.parse(await run(script, timeout: timeout), maxLine: 16384);
  }

  @override
  Future<DockerInventory> inventory(MaintenanceTarget target, {bool updates = false, SshPrompter? prompter}) async =>
      DockerInventory.fromOutput(
        await _read(
          target,
          buildDockerInventoryScript(updates: updates),
          updates ? const Duration(minutes: 5) : const Duration(minutes: 1),
          prompter,
        ),
      );

  @override
  Future<Map<String, DockerStats>> stats(MaintenanceTarget target) async =>
      DockerStats.fromOutput(await _read(target, buildDockerStatsScript(), const Duration(seconds: 45)));

  @override
  Future<List<String>> logs(MaintenanceTarget target, String containerId, {int lines = 300}) async {
    final o = await _read(target, buildDockerLogsScript(containerId, lines: lines), const Duration(seconds: 45));
    if (!o.complete) throw const FormatException('incomplete docker log');
    return o.section('log');
  }

  @override
  Future<DockerActionResult> act(
    MaintenanceTarget target,
    DockerUnit unit,
    DockerAction action, {
    required String ident,
    SshPrompter? prompter,
  }) async {
    final script = buildDockerActionScript(unit: unit, action: action, ident: ident);
    final run = await _runner(target, prompter);
    try {
      return DockerActionResult.fromOutput(ScriptOutput.parse(await run(script, timeout: const Duration(minutes: 4))));
    } on MaintenanceException catch (e) {
      // Certainly not run – except when the agent failed to answer in time.
      if (LiveMaintenanceBackend.isTimeout(e.detail)) return const DockerActionResult(DockerActionOutcome.unknown);
      rethrow;
    } on Object {
      return const DockerActionResult(DockerActionOutcome.unknown);
    }
  }

  @override
  Future<DockerPlan> plan(
    MaintenanceTarget target,
    DockerUnit unit, {
    bool restore = false,
    SshPrompter? prompter,
  }) async => DockerPlan.fromOutput(
    await _read(target, buildDockerPlanScript(unit, restore: restore), const Duration(minutes: 4), prompter),
  );

  @override
  Future<StartResult> start(
    MaintenanceTarget target,
    DockerUnit unit, {
    required String jobId,
    required DockerPlan plan,
    bool restore = false,
    SshPrompter? prompter,
  }) async {
    final script = buildDockerJobScript(
      unit: unit,
      jobId: jobId,
      ident: plan.ident,
      planDigest: plan.digest,
      restore: restore,
    );
    final run = await _runner(target, prompter);
    try {
      return StartResult.fromOutput(ScriptOutput.parse(await run(script, timeout: const Duration(seconds: 60))));
    } on MaintenanceException catch (e) {
      if (LiveMaintenanceBackend.isTimeout(e.detail)) return const StartResult(StartOutcome.unknown);
      rethrow;
    } on Object {
      return const StartResult(StartOutcome.unknown);
    }
  }
}
