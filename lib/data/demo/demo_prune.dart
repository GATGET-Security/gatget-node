import '../../core/proxmox/proxmox.dart';

/// Simulates retention rules for the demo, per guest: protected archives
/// are never touched; `keep-last` keeps the newest archives; every period
/// rule keeps the newest archive of each of its newest periods that is not
/// kept yet; everything else is marked for removal.
///
/// The real server computes this itself (`GET …/prunebackups`); the live app
/// only shows its answer.
Map<String, PruneMark> simulatePrune(List<BackupEntry> archives, RetentionPolicy policy) {
  final marks = <String, PruneMark>{};
  final byGuest = <int?, List<BackupEntry>>{};
  for (final a in archives) {
    byGuest.putIfAbsent(a.vmid, () => []).add(a);
  }
  for (final group in byGuest.values) {
    group.sort((a, b) => b.created.compareTo(a.created));
    for (final a in group) {
      if (a.protected) marks[a.volid] = PruneMark.protected;
    }
    if (policy.keepAll) {
      for (final a in group) {
        marks.putIfAbsent(a.volid, () => PruneMark.keep);
      }
      continue;
    }
    String two(int v) => v.toString().padLeft(2, '0');
    final rules = <(int?, String Function(DateTime))>[
      (policy.last, (t) => t.microsecondsSinceEpoch.toString()),
      (policy.hourly, (t) => '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}'),
      (policy.daily, (t) => '${t.year}-${two(t.month)}-${two(t.day)}'),
      (policy.weekly, _isoWeek),
      (policy.monthly, (t) => '${t.year}-${two(t.month)}'),
      (policy.yearly, (t) => '${t.year}'),
    ];
    for (final (count, period) in rules) {
      if (count == null || count <= 0) continue;
      final covered = {
        for (final a in group)
          if (marks[a.volid] == PruneMark.keep) period(a.created),
      };
      final added = <String>{};
      for (final a in group) {
        if (marks.containsKey(a.volid)) continue;
        final p = period(a.created);
        if (covered.contains(p) || added.contains(p)) continue;
        if (added.length >= count) break;
        added.add(p);
        marks[a.volid] = PruneMark.keep;
      }
    }
    for (final a in group) {
      marks.putIfAbsent(a.volid, () => PruneMark.remove);
    }
  }
  return marks;
}

String _isoWeek(DateTime t) {
  final day = DateTime.utc(t.year, t.month, t.day);
  final thursday = day.add(Duration(days: 4 - day.weekday));
  final week = (thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7) + 1;
  return '${thursday.year}-W$week';
}
