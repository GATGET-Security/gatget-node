import 'model.dart';

/// What is known about a restart of a system.
enum RebootNeed {
  /// The distribution set its "restart required" flag.
  flagged,

  /// An installed kernel will only be used after a restart.
  newerKernel,

  /// The API lists a newer kernel. Whether the node would start it (it may
  /// be pinned to another one) is only visible on the node itself.
  kernelListed,

  /// Central programs, or programs of a container, still run with replaced
  /// libraries. A restart is the simple way to renew all of them.
  services,

  /// Checked, and nothing points to it.
  none,

  /// Could not be determined. Never to be shown as "no restart needed".
  unknown;

  RestartAdvice get advice => switch (this) {
    flagged || newerKernel => RestartAdvice.required,
    kernelListed || services => RestartAdvice.recommended,
    none => RestartAdvice.none,
    unknown => RestartAdvice.unknown,
  };

  static RebootNeed parse(Object? name) => values.where((r) => r.name == name).firstOrNull ?? unknown;

  /// Reads what `reboot_info` and `stale_services` of the scripts found.
  static RebootNeed fromOutput(ScriptOutput o) {
    if (o['reboot'] != null) return flagged;
    if (o['kernel_replaced'] == '1') return newerKernel;
    final running = o['kernel'];
    final newest = o['kernel_newest'];
    switch (o['kernel_pin']) {
      case 'running':
        break;
      case 'other':
        return newerKernel;
      default:
        if (newest != null && running != null && isNewerKernel(newest, running)) return newerKernel;
    }
    final stale = [
      for (final l in o.section('stale'))
        if (l.trim().isNotEmpty) l.trim(),
    ];
    if (o['container'] == '1' ? stale.isNotEmpty : stale.any(_central.contains)) return services;
    return o['reboot_checked'] == '1' ? none : unknown;
  }

  /// Programs everything else depends on; they are not restarted one by one.
  static const _central = {'systemd', 'init', 'dbus-daemon', 'dbus-broker', 'dbus-broker-lau', 'systemd-logind'};
}

enum RestartAdvice { required, recommended, none, unknown }

/// Whether kernel release [candidate] is newer than [running]. Releases of
/// different flavours (e.g. `-pve` vs. `-amd64`) are not compared.
bool isNewerKernel(String candidate, String running) {
  if (candidate == running) return false;
  String flavour(String v) => RegExp(r'[a-z][a-z0-9-]*$').stringMatch(v) ?? '';
  if (flavour(candidate) != flavour(running)) return false;
  List<int> numbers(String v) => [for (final m in RegExp(r'\d+').allMatches(v)) int.parse(m[0]!)];
  final a = numbers(candidate);
  final b = numbers(running);
  for (var i = 0; i < a.length && i < b.length; i++) {
    if (a[i] != b[i]) return a[i] > b[i];
  }
  return a.length > b.length;
}

/// What a system says right before and after a restart.
final class BootState {
  const BootState({
    required this.ident,
    required this.boot,
    this.isRoot = true,
    this.busyWith,
    this.blockedBy,
    this.guestsBusy = false,
  });

  factory BootState.fromOutput(ScriptOutput o) {
    final boot = o['boot'];
    if (!o.complete || !isSha256(o['ident'] ?? '') || boot == null || !isBootId(boot)) {
      throw const FormatException('incomplete boot state');
    }
    return BootState(
      ident: o['ident']!,
      boot: boot,
      isRoot: o['uid'] == '0',
      busyWith: o['busy'],
      blockedBy: o['blocked'],
      guestsBusy: o['guests_busy'] == '1',
    );
  }

  final String ident;

  /// Differs after every start of the system or container.
  final String boot;
  final bool isRoot;

  /// Package manager or update job at work right now.
  final String? busyWith;

  /// Program that asked the system not to shut down.
  final String? blockedBy;

  /// A package manager is at work in a container on this system.
  final bool guestsBusy;
}

enum RestartOutcome {
  /// The system accepted the request and restarts in a moment.
  accepted,

  /// Refused: a package manager or update is running, or a program asked
  /// not to shut down.
  busy,
  notRoot,
  wrongSystem,

  /// Already restarted since the state the request was based on.
  alreadyRestarted,

  /// No answer. The restart may or may not happen; never sent again.
  unknown;

  static RestartOutcome fromOutput(ScriptOutput o) => !o.complete
      ? unknown
      : switch (o['restart']) {
          'ok' => accepted,
          'busy' => busy,
          'not-root' => notRoot,
          'wrong-system' => wrongSystem,
          'other-boot' => alreadyRestarted,
          _ => unknown,
        };
}
