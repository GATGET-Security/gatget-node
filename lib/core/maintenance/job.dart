import 'model.dart';
import 'os_release.dart';
import 'restart.dart';

/// Answer to a start request.
enum StartOutcome {
  started,

  /// This job id already exists: the request arrived earlier after all.
  duplicate,

  /// Another update job of the app is running on the system.
  active,
  wrongSystem,
  notRoot,
  unsupported,

  /// The system could not store the job state.
  refused,

  /// No (complete) answer. The job may or may not run: look it up by id,
  /// never send it again.
  unknown;

  static StartOutcome fromOutput(ScriptOutput o) => !o.complete
      ? unknown
      : switch (o['start']) {
          'ok' => started,
          'duplicate' => duplicate,
          'active' => active,
          'wrong-system' => wrongSystem,
          'not-root' => notRoot,
          'unsupported' => unsupported,
          'no-state-dir' => refused,
          _ => unknown,
        };
}

/// Outcome plus the job that already runs, for [StartOutcome.active].
final class StartResult {
  const StartResult(this.outcome, {this.activeJobId});

  factory StartResult.fromOutput(ScriptOutput o) {
    final active = o['active'];
    return StartResult(StartOutcome.fromOutput(o), activeJobId: active != null && isJobId(active) ? active : null);
  }

  final StartOutcome outcome;
  final String? activeJobId;
}

enum JobPhase { starting, verifying, downloading, installing, checking }

/// How an update ended – or why that is not known.
enum JobResult {
  running,
  succeeded,
  failed,

  /// The updates changed between confirmation and start; nothing installed.
  planChanged,

  /// The system is not the one the plan was made on; nothing installed.
  wrongSystem,

  /// The system restarted or the job was killed before it finished.
  interrupted,

  /// The system has no record of the job: it never started there.
  notStarted,

  /// The system had confirmed the job, but its record is gone, for example
  /// after going back to a snapshot. Only a new check tells what is left.
  lost,

  /// Could not be determined (yet), e.g. no connection.
  unknown;

  bool get isFinal => this != running && this != unknown;
  bool get nothingInstalled => this == planChanged || this == wrongSystem || this == notStarted;
}

/// Known causes of a failed run, derived from the package manager's output.
enum JobFailure {
  locked,
  noSpace,
  network,
  interruptedBefore,
  package,

  // Docker, as the job itself reported it.
  /// The new image could not be downloaded; the containers were not touched.
  imagePull,

  /// Docker could not replace a container.
  recreate,

  /// The new container did not start, and the former one runs again.
  undone,

  /// Replaced, but a container does not run or reports to be unhealthy.
  unhealthy,

  /// Docker itself does not answer.
  daemon,
}

final class JobStatus {
  const JobStatus({
    required this.result,
    this.ident,
    this.phase = JobPhase.starting,
    this.percent,
    this.currentPackage,
    this.startedAt,
    this.endedAt,
    this.log = const [],
    this.failure,
    this.keptConfigs = const [],
    this.broken,
    this.remaining,
    this.reboot = RebootNeed.unknown,
    this.staleProcesses = const [],
    this.units = const [],
    this.stillStarting = false,
    this.docker = false,
  });

  static const unknown = JobStatus(result: JobResult.unknown);

  factory JobStatus.fromOutput(ScriptOutput o) {
    if (!o.complete) throw const FormatException('incomplete job status');
    if (o['job'] != 'present') return JobStatus(result: JobResult.notStarted, ident: o['ident']);
    final state = <String, String>{
      for (final l in o.section('state'))
        if (l.indexOf('=') case final i when i > 0) l.substring(0, i): l.substring(i + 1),
    };
    DateTime? time(String key) => switch (int.tryParse(state[key] ?? '')) {
      final s? => DateTime.fromMillisecondsSinceEpoch(s * 1000),
      null => null,
    };
    final started = time('start');
    final ended = time('end');
    final alive = o['alive'] == '1';
    final sameBoot = state['boot'] == o['boot'];
    final now = o.time('now');
    final JobResult result;
    if (ended != null) {
      result = switch (state['result']) {
        'ok' => JobResult.succeeded,
        'failed' || 'unsupported' => JobResult.failed,
        'plan-changed' => JobResult.planChanged,
        'wrong-system' => JobResult.wrongSystem,
        'interrupted' => JobResult.interrupted,
        _ => JobResult.unknown,
      };
    } else if (alive && sameBoot) {
      result = JobResult.running;
    } else if (!sameBoot || state['pid'] != null) {
      result = JobResult.interrupted;
    } else {
      // Launched, but the worker has not reported in yet.
      final waited = started == null || now == null ? Duration.zero : now.difference(started);
      result = waited < const Duration(seconds: 60) ? JobResult.running : JobResult.interrupted;
    }
    final log = [
      for (final l in o.section('log'))
        if (l.trim().isNotEmpty) l,
    ];
    var (phase, percent, package) = _progress(state['phase'], o.section('progress').lastOrNull);
    // "2/3 web": which of how many containers.
    if (RegExp(r'^(\d+)/(\d+) (.*)$').firstMatch(state['item'] ?? '') case final m? when phase != JobPhase.checking) {
      package = '${m[3]} (${m[1]}/${m[2]})';
    }
    final audit = o.section('audit').where((l) => l.trim().isNotEmpty).join('\n').trim();
    return JobStatus(
      result: result,
      ident: o['ident'],
      phase: phase,
      percent: result == JobResult.running ? percent : null,
      currentPackage: result == JobResult.running ? package : null,
      startedAt: started,
      endedAt: ended,
      log: log,
      failure: result == JobResult.failed ? _reported(state, log) ?? classifyFailure(log) : null,
      keptConfigs: [
        for (final l in o.section('conffiles'))
          if (l.startsWith('/')) l,
      ],
      broken: audit.isEmpty ? null : audit,
      remaining: o.integer('remaining'),
      reboot: RebootNeed.fromOutput(o),
      staleProcesses: [
        for (final l in o.section('stale'))
          if (l.trim().isNotEmpty) l.trim(),
      ],
      units: o.section('units'),
      stillStarting: state['warn'] == 'starting',
      docker: state['pm'] == 'docker',
    );
  }

  /// The cause a Docker job wrote down itself.
  static JobFailure? _reported(Map<String, String> state, List<String> log) => switch (state['cause']) {
    // A full disk or a missing network says more than the failed step.
    'pull' => switch (classifyFailure(log)) {
      JobFailure.noSpace => JobFailure.noSpace,
      _ => JobFailure.imagePull,
    },
    'recreate' => JobFailure.recreate,
    'start' => state['undone'] == '1' ? JobFailure.undone : JobFailure.recreate,
    'unhealthy' => JobFailure.unhealthy,
    'daemon' => JobFailure.daemon,
    _ => null,
  };

  final JobResult result;

  /// Digest of the system that answered; compared with the one the job was
  /// started on.
  final String? ident;
  final JobPhase phase;

  /// 0–100 within the current phase; only when the package manager says so.
  final double? percent;
  final String? currentPackage;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final List<String> log;
  final JobFailure? failure;

  /// New versions of configuration files that were not applied because the
  /// installed ones had been changed.
  final List<String> keptConfigs;
  final String? broken;
  final int? remaining;
  final RebootNeed reboot;
  final List<String> staleProcesses;

  /// Docker: `name|state|health|exit code` of each container afterwards.
  final List<String> units;

  /// Docker: running, but a health check had not finished yet.
  final bool stillStarting;

  /// The job changes containers, not packages.
  final bool docker;

  static (JobPhase, double?, String?) _progress(String? phase, String? line) {
    switch (phase) {
      case 'verify':
        return (JobPhase.verifying, null, null);
      case 'check':
        return (JobPhase.checking, null, null);
      case 'pull':
        return (JobPhase.downloading, null, null);
      case 'recreate':
        return (JobPhase.installing, null, null);
      case 'install':
        final f = line?.split(':') ?? const [];
        if (f.length >= 3) {
          final percent = double.tryParse(f[2])?.clamp(0, 100).toDouble();
          if (f[0] == 'dlstatus') return (JobPhase.downloading, percent, null);
          return (JobPhase.installing, percent, f[1]);
        }
        return (JobPhase.installing, null, null);
      default:
        return (JobPhase.starting, null, null);
    }
  }
}

JobFailure classifyFailure(List<String> log) {
  final text = log.join('\n');
  bool has(String pattern) => RegExp(pattern, caseSensitive: false).hasMatch(text);
  if (has(
    r'could not get lock|unable to acquire the dpkg|is another process using it|waiting for (process|cache lock)',
  )) {
    return JobFailure.locked;
  }
  if (has(r"don't have enough free space|no space left on device")) return JobFailure.noSpace;
  if (has(r'dpkg was interrupted')) return JobFailure.interruptedBefore;
  if (has(
    r'failed to fetch|temporary failure resolving|could not resolve|unable to connect|unable to select packages',
  )) {
    return JobFailure.network;
  }
  return JobFailure.package;
}

/// Severity of a readiness check.
enum CheckLevel { ok, info, warning, blocker }

/// OS support as shown to the user.
SupportPhase osSupportPhase(OsRelease os, DateTime now) => supportPhase(osSupport(os.id, os.version), now);
