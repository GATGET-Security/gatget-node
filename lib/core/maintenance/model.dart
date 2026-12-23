import 'dart:math';

/// Which changes an update run may make.
enum UpdateMode {
  /// Upgrades installed packages and adds new dependencies; never removes a
  /// package (`apt-get upgrade --with-new-pkgs`). For guests and SSH hosts.
  regular('regular'),

  /// Proxmox VE nodes: `apt-get dist-upgrade`, the command `pveupgrade` and
  /// the web UI run. It may replace or remove packages; the plan lists them.
  system('system');

  const UpdateMode(this.token);
  final String token;
}

enum PackageManager {
  apt,
  dnf,
  apk,
  zypper,
  pacman,
  none;

  static PackageManager parse(String? v) => values.where((p) => p.name == v).firstOrNull ?? none;

  /// Whether the app can list updates with it. The others are recognised,
  /// but only offered as a guided console.
  bool get managed => this == apt || this == dnf || this == apk;

  /// Whether the app installs with it. dnf is not among them: what it lists
  /// is not the whole transaction, and it asks about new signing keys. Both
  /// belong in front of the user, so updates are installed in the console.
  bool get installable => this == apt || this == apk;

  /// What a user would type; offered in the guided console, never sent.
  String? get consoleCommand => switch (this) {
    apt => 'apt-get update && apt-get upgrade --with-new-pkgs',
    dnf => 'dnf upgrade --refresh',
    apk => 'apk update && apk upgrade',
    zypper => 'zypper refresh && zypper update',
    pacman => 'pacman -Syu',
    none => null,
  };
}

final _jobId = RegExp(r'^[0-9a-f]{16}$');
final _sha256 = RegExp(r'^[0-9a-f]{64}$');
final _bootId = RegExp(r'^[0-9a-f-]{0,36}-[0-9]{1,20}$');
final _package = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9+._-]{0,127}$');

bool isJobId(String v) => _jobId.hasMatch(v);
bool isSha256(String v) => _sha256.hasMatch(v);

/// `boot_id` of the kernel plus the start time of the first process, which
/// also changes when a container restarts.
bool isBootId(String v) => _bootId.hasMatch(v);
bool isPackageName(String v) => _package.hasMatch(v);

/// Random id that ties a start request to its job. Because the id is chosen
/// before anything is sent, a request whose answer got lost can be looked up
/// instead of repeated.
String newJobId([Random? random]) {
  final r = random ?? Random.secure();
  return [for (var i = 0; i < 16; i++) r.nextInt(16).toRadixString(16)].join();
}

/// Removes terminal control sequences and other control characters: output
/// of managed systems is shown as plain text only.
String plainText(String raw) => raw
    .replaceAll(RegExp(r'\x1b(\[[0-9;?]*[ -/]*[@-~]|\][^\x07\x1b]*(\x07|\x1b\\)?|[@-Z\\-_])'), '')
    .replaceAll(RegExp(r'[\x00-\x08\x0b-\x1f\x7f\u0080-\u009f\u200e\u200f\u202a-\u202e\u2066-\u2069]'), '');

/// Progress displays rewrite a line with carriage returns; only the last
/// version of it was visible.
String _visible(String line) {
  final l = line.replaceFirst(RegExp(r'\r+$'), '');
  return l.substring(l.lastIndexOf('\r') + 1);
}

/// Parsed marker protocol of the maintenance scripts:
///
/// * `@key=value` – one value,
/// * `@@name` – start of a section, whose lines are prefixed with `|`,
/// * `@@end` – the script ran to its end.
///
/// Anything else (login banners, warnings of `pct`) is ignored, so stray
/// output can neither be mistaken for a value nor break the parser.
final class ScriptOutput {
  const ScriptOutput._(this.values, this.sections, {required this.complete});

  factory ScriptOutput.parse(String raw, {int maxLine = _maxLine}) {
    final values = <String, String>{};
    final sections = <String, List<String>>{};
    List<String>? current;
    var complete = false;
    for (final line in raw.split('\n')) {
      if (line.startsWith('@@')) {
        final name = line.substring(2).trim();
        if (name == 'end') {
          complete = true;
          break;
        }
        current = sections.putIfAbsent(name, () => []);
      } else if (line.startsWith('@')) {
        final eq = line.indexOf('=');
        if (eq > 1) values[line.substring(1, eq)] = plainText(line.substring(eq + 1)).trim();
      } else if (line.startsWith('|') && current != null) {
        // Longer lines carry nothing the app needs.
        final text = _visible(line.substring(1));
        current.add(plainText(text.length > maxLine ? text.substring(0, maxLine) : text));
      }
    }
    return ScriptOutput._(values, sections, complete: complete && values['proto'] == '1');
  }

  static const _maxLine = 4096;

  final Map<String, String> values;
  final Map<String, List<String>> sections;

  /// Whether the end marker arrived. Incomplete output is an error, never
  /// "no updates".
  final bool complete;

  String? operator [](String key) {
    final v = values[key];
    return v == null || v.isEmpty ? null : v;
  }

  int? integer(String key) => int.tryParse(values[key] ?? '');
  List<String> section(String name) => sections[name] ?? const [];

  DateTime? time(String key) {
    final s = integer(key);
    return s == null || s <= 0 ? null : DateTime.fromMillisecondsSinceEpoch(s * 1000);
  }
}

/// One planned package change.
final class PackageUpdate {
  const PackageUpdate({
    required this.name,
    this.from,
    this.to,
    this.title,
    this.origin,
    this.security = false,
    this.removed = false,
  });

  factory PackageUpdate.fromJson(Map<String, dynamic> j) => PackageUpdate(
    name: j['n'] as String? ?? '',
    from: j['f'] as String?,
    to: j['t'] as String?,
    title: j['d'] as String?,
    origin: j['o'] as String?,
    security: j['s'] as bool? ?? false,
    removed: j['r'] as bool? ?? false,
  );

  final String name;

  /// Installed version; `null` for a newly installed dependency.
  final String? from;
  final String? to;
  final String? title;
  final String? origin;

  /// Comes from the distribution's security archive. Only set when the
  /// package manager says so.
  final bool security;
  final bool removed;

  bool get isNew => from == null && !removed;

  PackageUpdate copyWith({String? from, String? title, bool? security}) => PackageUpdate(
    name: name,
    from: from ?? this.from,
    to: to,
    title: title ?? this.title,
    origin: origin,
    security: security ?? this.security,
    removed: removed,
  );

  static String? _clip(String? s) => s == null || s.length <= 200 ? s : s.substring(0, 200);

  /// Limited in length: the values come from the managed system.
  Map<String, dynamic> toJson() => {
    'n': _clip(name),
    'f': ?_clip(from),
    't': ?_clip(to),
    'd': ?_clip(title),
    'o': ?_clip(origin),
    if (security) 's': true,
    if (removed) 'r': true,
  };
}
