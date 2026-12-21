import 'model.dart';
import 'os_release.dart';
import 'report.dart';

/// One configured package source (`apt-get indextargets`).
final class PackageSource {
  const PackageSource({this.origin, this.label, this.codename, this.suite, this.component, required this.site});

  /// `ORIGIN|LABEL|CODENAME|SUITE|RELEASE|COMPONENT|SITE`; `null` for
  /// anything else.
  static PackageSource? parse(String line) {
    final f = line.split('|');
    if (f.length != 7 || f[6].isEmpty) return null;
    // apt leaves the placeholder in place when a source does not say.
    String? v(int i) => f[i].isEmpty || f[i].startsWith(r'$(') ? null : f[i];
    return PackageSource(origin: v(0), label: v(1), codename: v(2) ?? v(4), suite: v(3), component: v(5), site: f[6]);
  }

  final String? origin;
  final String? label;
  final String? codename;
  final String? suite;
  final String? component;

  /// Base URL without credentials.
  final String site;

  /// Host name, or the path of a local source.
  String get host {
    final uri = Uri.tryParse(site);
    return uri == null || uri.host.isEmpty ? site : uri.host;
  }

  /// Published by the distribution itself, judged by the signed `Origin`
  /// of its index – not by host name, which mirrors change.
  bool isOfficial(OsRelease os) => switch (os.id) {
    'debian' => const {'debian', 'debian backports'}.contains(origin?.toLowerCase()),
    'ubuntu' => origin?.toLowerCase() == 'ubuntu',
    'proxmox' || 'raspbian' => const {'debian', 'proxmox', 'raspbian'}.contains(origin?.toLowerCase()),
    _ => false,
  };

  bool get isBackports => (suite ?? codename ?? '').contains('backports');
}

/// Raw facts from the readiness script.
final class ReadinessFacts {
  const ReadinessFacts({
    required this.ident,
    required this.os,
    this.isRoot = true,
    this.product,
    this.inContainer = false,
    this.space = const [],
    this.busyWith,
    this.simulationFailed = false,
    this.pending = 0,
    this.held = const [],
    this.brokenDetails,
    this.sources = const [],
    this.foreignPackages = const [],
    this.services = const [],
    this.failedUnits = const [],
    this.releaseUpgrader = false,
    this.releasePrompt,
    this.multiplexer,
    this.reboot = RebootNeed.none,
  });

  factory ReadinessFacts.fromOutput(ScriptOutput o) {
    if (!o.complete || !isSha256(o['ident'] ?? '')) throw const FormatException('incomplete readiness output');
    final kernel = o['kernel'];
    final newest = o['kernel_newest'];
    List<String> lines(String section) => [
      for (final l in o.section(section))
        if (l.trim().isNotEmpty) l.trim(),
    ];
    final audit = lines('audit').join('\n');
    return ReadinessFacts(
      ident: o['ident']!,
      os: OsRelease.parse(o.section('os')),
      isRoot: o['uid'] == '0',
      product: ProxmoxProduct.parse(o['product']),
      inContainer: o['container'] == '1',
      space: parseFreeSpace(o.section('space')),
      busyWith: o['busy'],
      simulationFailed: (o.integer('sim') ?? 1) != 0,
      pending: o.integer('pending') ?? 0,
      held: lines('held'),
      brokenDetails: audit.isEmpty ? null : audit,
      sources: [for (final l in lines('sources')) ?PackageSource.parse(l)],
      foreignPackages: lines('foreign'),
      services: lines('services'),
      failedUnits: lines('failed_units'),
      releaseUpgrader: o['release_upgrader'] == '1',
      releasePrompt: o['release_prompt'],
      multiplexer: switch (o['multiplexer']) {
        'tmux' => 'tmux',
        'screen' => 'screen',
        _ => null,
      },
      reboot: o['reboot'] != null
          ? RebootNeed.flagged
          : (newest != null && kernel != null && isNewerKernel(newest, kernel))
          ? RebootNeed.newerKernel
          : RebootNeed.none,
    );
  }

  final String ident;
  final OsRelease os;
  final bool isRoot;
  final ProxmoxProduct? product;
  final bool inContainer;
  final List<FreeSpace> space;
  final String? busyWith;
  final bool simulationFailed;

  /// Regular updates that are still outstanding.
  final int pending;
  final List<String> held;
  final String? brokenDetails;
  final List<PackageSource> sources;

  /// Installed packages no configured source offers.
  final List<String> foreignPackages;

  /// Databases and runtimes with their own upgrade steps (`name version`).
  final List<String> services;
  final List<String> failedUnits;

  /// Whether Ubuntu's `do-release-upgrade` is installed.
  final bool releaseUpgrader;

  /// `lts`, `normal` or `never` in Ubuntu's release-upgrades file.
  final String? releasePrompt;

  /// `tmux` or `screen`, so a console upgrade survives a lost connection.
  final String? multiplexer;
  final RebootNeed reboot;

  FreeSpace? spaceOf(String mount) => space.where((s) => s.mount == mount).firstOrNull;

  /// Sources of other publishers, one entry per host.
  List<PackageSource> get thirdParty {
    final seen = <String>{};
    return [
      for (final s in sources)
        if (!s.isOfficial(os) && seen.add('${s.origin}|${s.host}')) s,
    ];
  }
}

/// One line of the official Proxmox VE checklist.
enum ChecklistLevel { pass, info, skip, notice, warn, fail }

final class ChecklistLine {
  const ChecklistLine(this.level, this.text);
  final ChecklistLevel level;
  final String text;
}

/// Result of `pve8to9 --full` (or its predecessor/successor).
final class ProxmoxChecklist {
  const ProxmoxChecklist({
    required this.ident,
    this.tool,
    this.pveVersion,
    this.lines = const [],
    this.finished = false,
  });

  factory ProxmoxChecklist.fromOutput(ScriptOutput o) {
    if (!o.complete || !isSha256(o['ident'] ?? '')) throw const FormatException('incomplete checklist output');
    final lines = <ChecklistLine>[];
    var finished = false;
    for (final raw in o.section('checklist')) {
      final l = raw.trimRight();
      final m = RegExp(r'^(PASS|INFO|SKIP|NOTICE|WARN|FAIL): (.*)$').firstMatch(l);
      if (m != null) {
        lines.add(ChecklistLine(ChecklistLevel.values.byName(m.group(1)!.toLowerCase()), m.group(2)!));
      } else if (l.startsWith('TOTAL:')) {
        finished = true;
      } else if (l.startsWith('  ') && l.trim().isNotEmpty && lines.isNotEmpty) {
        final last = lines.removeLast();
        lines.add(ChecklistLine(last.level, '${last.text}\n${l.trim()}'));
      }
    }
    return ProxmoxChecklist(
      ident: o['ident']!,
      tool: o['tool'] == 'none' ? null : o['tool'],
      pveVersion: o['pve'],
      lines: lines,
      finished: finished,
    );
  }

  final String ident;

  /// `pve8to9`, …; `null` when the installed version ships no checklist.
  final String? tool;
  final String? pveVersion;
  final List<ChecklistLine> lines;

  /// Whether the tool ran to its summary. Without it, missing problems
  /// prove nothing.
  final bool finished;

  int count(ChecklistLevel level) => lines.where((l) => l.level == level).length;
}

/// Identity of a machine reached over SSH.
final class MachineIdentity {
  const MachineIdentity({
    required this.ident,
    required this.isRoot,
    this.hostname,
    this.pveVersion,
    this.certificates = const [],
    this.macs = const [],
  });

  factory MachineIdentity.fromOutput(ScriptOutput o) {
    if (!o.complete || !isSha256(o['ident'] ?? '')) throw const FormatException('incomplete identity output');
    return MachineIdentity(
      ident: o['ident']!,
      isRoot: o['uid'] == '0',
      hostname: o['host'],
      pveVersion: o['pve'],
      certificates: [for (final c in o.section('certs')) normalizeCertificateDigest(c)],
      macs: [for (final m in o.section('macs')) m.trim().toLowerCase()],
    );
  }

  final String ident;
  final bool isRoot;
  final String? hostname;
  final String? pveVersion;

  /// SHA-256 digests (hex, lower case) of the node's API certificates.
  final List<String> certificates;
  final List<String> macs;
}

String normalizeCertificateDigest(String v) => v.replaceAll(RegExp(r'[^0-9a-fA-F]'), '').toLowerCase();
