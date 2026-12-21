import 'model.dart';

final _aptInst = RegExp(r'^Inst (\S+)(?: \[([^\]]*)\])? \(([^\s)]+)([^)]*)\)');
final _aptRemv = RegExp(r'^Remv (\S+)(?: \[([^\]]*)\])?');

/// Parses the `Inst`/`Remv` lines of `apt-get -s`:
///
/// `Inst libssl3 [3.0.11-1] (3.0.13-1 Debian-Security:12/stable-security [amd64])`
List<PackageUpdate> parseAptPlan(List<String> lines, {List<String> titles = const []}) {
  final names = <String, String>{};
  for (final t in titles) {
    final tab = t.indexOf('\t');
    if (tab > 0) names[t.substring(0, tab)] = t.substring(tab + 1).trim();
  }
  final result = <PackageUpdate>[];
  for (final line in lines) {
    final inst = _aptInst.firstMatch(line);
    if (inst != null) {
      final sources = (inst.group(4) ?? '').replaceAll(RegExp(r'\[[^\]]*\]'), '').trim();
      final name = inst.group(1)!;
      result.add(
        PackageUpdate(
          name: name,
          from: inst.group(2),
          to: inst.group(3),
          title: names[name.split(':').first],
          origin: sources.isEmpty ? null : sources.split(',').first.trim(),
          security: aptSourceIsSecurity(sources),
        ),
      );
      continue;
    }
    final remv = _aptRemv.firstMatch(line);
    if (remv != null) result.add(PackageUpdate(name: remv.group(1)!, from: remv.group(2), removed: true));
  }
  return result;
}

/// Whether an apt source list (`Label:Version/Suite, …`) contains the
/// distribution's security archive: Debian's `Debian-Security` label or a
/// `…-security` suite.
bool aptSourceIsSecurity(String sources) => sources
    .split(',')
    .map((s) => s.trim())
    .any((s) => s.startsWith('Debian-Security:') || RegExp(r'^[^/]+/\S*-security(\s|$)').hasMatch(s));

/// `Need to get 12.3 MB of archives.` / `Need to get 3,456 kB/12.3 MB of
/// archives.` (the second number includes files already downloaded).
int? parseAptDownloadSize(List<String> lines) {
  for (final line in lines) {
    final m = RegExp(r'^Need to get ([\d.,]+) ?([kMGT]?)B').firstMatch(line);
    if (m != null) return _aptSize(m.group(1)!, m.group(2)!);
  }
  return null;
}

/// Disk space used (positive) or freed (negative) after the update.
int? parseAptDiskDelta(List<String> lines) {
  for (final line in lines) {
    final m = RegExp(
      r'^After this operation, ([\d.,]+) ?([kMGT]?)B (of additional disk space will be used|disk space will be freed)',
    ).firstMatch(line);
    if (m != null) {
      final size = _aptSize(m.group(1)!, m.group(2)!);
      return size == null ? null : (m.group(3)!.startsWith('of') ? size : -size);
    }
  }
  return null;
}

/// apt prints decimal units with `,` as thousands separator (LC_ALL=C).
int? _aptSize(String number, String unit) {
  final v = double.tryParse(number.replaceAll(',', ''));
  if (v == null) return null;
  const factors = {'': 1, 'k': 1000, 'M': 1000000, 'G': 1000000000, 'T': 1000000000000};
  return (v * factors[unit]!).round();
}

/// Lines `name.arch version repo` of `dnf check-update`, joined with the
/// installed versions and the advisories marked as security.
List<PackageUpdate> parseDnfPlan(
  List<String> lines, {
  List<String> titles = const [],
  List<String> security = const [],
}) {
  final installed = <String, (String, String)>{};
  for (final t in titles) {
    final f = t.split('\t');
    if (f.length >= 3) installed[f[0]] = (f[1], f[2]);
  }
  final advisories = {
    for (final s in security)
      for (final w in s.trim().split(RegExp(r'\s+'))) w,
  };
  return [
    for (final line in lines)
      if (line.trim().split(RegExp(r'\s+')) case [final id, final version, final repo])
        () {
          final dot = id.lastIndexOf('.');
          final name = dot > 0 ? id.substring(0, dot) : id;
          final arch = dot > 0 ? id.substring(dot + 1) : '';
          // Advisories name packages as name-[epoch:]version.arch.
          final evr = version.contains(':') ? version.substring(version.indexOf(':') + 1) : version;
          return PackageUpdate(
            name: name,
            from: installed[id]?.$1.replaceFirst('(none):', ''),
            to: version,
            title: installed[id]?.$2,
            origin: repo,
            security: advisories.contains('$name-$evr.$arch') || advisories.contains('$name-$version.$arch'),
          );
        }(),
  ];
}

final _apkUpgrade = RegExp(r'^(?:Upgrading|Reinstalling|Downgrading|Replacing) (\S+) \((\S+) -> (\S+?)\)');
final _apkInstall = RegExp(r'^Installing (\S+) \((\S+)\)');
final _apkPurge = RegExp(r'^Purging (\S+) \((\S+)\)');

/// `apk upgrade --simulate` lines without their `(1/3)` counter. Alpine
/// publishes no security marking per package, so none is claimed.
List<PackageUpdate> parseApkPlan(List<String> lines) => [
  for (final line in lines)
    if (_apkUpgrade.firstMatch(line) case final m?)
      PackageUpdate(name: m.group(1)!, from: m.group(2), to: m.group(3))
    else if (_apkInstall.firstMatch(line) case final m?)
      PackageUpdate(name: m.group(1)!, to: m.group(2))
    else if (_apkPurge.firstMatch(line) case final m?)
      PackageUpdate(name: m.group(1)!, from: m.group(2), removed: true),
];
