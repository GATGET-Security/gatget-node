/// A subset of Proxmox calendar events (`man 7 systemd.time`-like), as used
/// by backup job schedules: `[WEEKDAYS] [HOURS:]MINUTES` with lists (`,`),
/// ranges (`..`), repetitions (`/`) and `*`, plus `minutely`, `hourly` and
/// `daily`.
///
/// Schedules with a date part (`monthly`, `2026-01-01`, `*-*-1 …`) are not
/// evaluated: [tryParse] returns `null` and the app then claims nothing
/// about past runs.
///
/// Proxmox evaluates schedules in the node's local time; all methods take
/// and return UTC instants plus the node's UTC offset.
final class CalendarSchedule {
  const CalendarSchedule._(this.weekdays, this.hours, this.minutes);

  /// ISO weekdays (1 = Monday … 7 = Sunday).
  final Set<int> weekdays;
  final Set<int> hours;
  final Set<int> minutes;

  static const _days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const _fullDays = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];

  static CalendarSchedule? tryParse(String? raw) {
    final text = raw?.trim().toLowerCase() ?? '';
    if (text.isEmpty) return null;
    final all = {for (var d = 1; d <= 7; d++) d};
    switch (text) {
      case 'minutely':
        return CalendarSchedule._(all, _range(0, 23), _range(0, 59));
      case 'hourly':
        return CalendarSchedule._(all, _range(0, 23), {0});
      case 'daily':
        return CalendarSchedule._(all, {0}, {0});
    }
    final parts = text.split(RegExp(r'\s+'));
    var weekdays = all;
    var i = 0;
    if (RegExp(r'^[a-z]').hasMatch(parts.first)) {
      final w = _parseWeekdays(parts.first);
      if (w == null) return null;
      weekdays = w;
      i = 1;
    }
    if (i == parts.length) return CalendarSchedule._(weekdays, {0}, {0});
    if (parts.length - i != 1) return null; // date parts are not supported
    final time = parts[i];
    if (time.contains('-')) return null;
    final fields = time.split(':');
    if (fields.length > 3) return null;
    if (fields.length == 3 && !RegExp(r'^0+$').hasMatch(fields[2])) return null; // seconds
    final Set<int>? hours;
    final Set<int>? minutes;
    if (fields.length == 1) {
      hours = _range(0, 23);
      minutes = _parseField(fields[0], 59);
    } else {
      hours = _parseField(fields[0], 23);
      minutes = _parseField(fields[1], 59);
    }
    if (hours == null || minutes == null || hours.isEmpty || minutes.isEmpty) return null;
    return CalendarSchedule._(weekdays, hours, minutes);
  }

  static Set<int> _range(int a, int b) => {for (var v = a; v <= b; v++) v};

  static Set<int>? _parseWeekdays(String s) {
    final out = <int>{};
    for (final item in s.split(',')) {
      final range = item.split('..');
      int? day(String d) {
        // Three-letter abbreviations or full names only ("monthly" is not
        // a Monday).
        var i = _days.indexOf(d);
        if (i < 0) i = _fullDays.indexOf(d);
        return i < 0 ? null : i + 1;
      }

      if (range.length == 1) {
        final d = day(range[0]);
        if (d == null) return null;
        out.add(d);
      } else if (range.length == 2) {
        final a = day(range[0]);
        final b = day(range[1]);
        if (a == null || b == null) return null;
        // Ranges may wrap (sat..mon).
        for (var d = a; ; d = d % 7 + 1) {
          out.add(d);
          if (d == b) break;
        }
      } else {
        return null;
      }
    }
    return out;
  }

  static Set<int>? _parseField(String s, int max) {
    final out = <int>{};
    for (final item in s.split(',')) {
      final rep = item.split('/');
      if (rep.length > 2) return null;
      int? n(String v) {
        final x = int.tryParse(v);
        return x == null || x < 0 || x > max ? null : x;
      }

      int start;
      int end;
      final base = rep[0];
      if (base == '*') {
        start = 0;
        end = max;
      } else if (base.contains('..')) {
        final r = base.split('..');
        if (r.length != 2) return null;
        final a = n(r[0]);
        final b = n(r[1]);
        if (a == null || b == null || b < a) return null;
        start = a;
        end = b;
      } else {
        final a = n(base);
        if (a == null) return null;
        start = a;
        end = rep.length == 2 ? max : a;
      }
      final step = rep.length == 2 ? int.tryParse(rep[1]) : 1;
      if (step == null || step <= 0) return null;
      for (var v = start; v <= end; v += step) {
        out.add(v);
      }
    }
    return out;
  }

  /// The latest occurrence at or before [nowUtc], searching back [lookback].
  DateTime? previous(DateTime nowUtc, {Duration offset = Duration.zero, Duration lookback = const Duration(days: 8)}) {
    final wall = nowUtc.toUtc().add(offset);
    final hoursDesc = hours.toList()..sort((a, b) => b - a);
    final minutesDesc = minutes.toList()..sort((a, b) => b - a);
    for (var d = 0; d <= lookback.inDays; d++) {
      final day = DateTime.utc(wall.year, wall.month, wall.day - d);
      if (!weekdays.contains(day.weekday)) continue;
      for (final h in hoursDesc) {
        for (final m in minutesDesc) {
          final t = DateTime.utc(day.year, day.month, day.day, h, m);
          if (!t.isAfter(wall)) return t.subtract(offset);
        }
      }
    }
    return null;
  }

  /// The next occurrence strictly after [nowUtc].
  DateTime? next(DateTime nowUtc, {Duration offset = Duration.zero}) {
    final wall = nowUtc.toUtc().add(offset);
    final hoursAsc = hours.toList()..sort();
    final minutesAsc = minutes.toList()..sort();
    for (var d = 0; d <= 8; d++) {
      final day = DateTime.utc(wall.year, wall.month, wall.day + d);
      if (!weekdays.contains(day.weekday)) continue;
      for (final h in hoursAsc) {
        for (final m in minutesAsc) {
          final t = DateTime.utc(day.year, day.month, day.day, h, m);
          if (t.isAfter(wall)) return t.subtract(offset);
        }
      }
    }
    return null;
  }
}

/// `/nodes/{node}/time`: the node's time zone and UTC offset.
final class NodeTime {
  const NodeTime({required this.timezone, required this.offset});

  /// [time] and [localtime] are epoch seconds as Proxmox reports them;
  /// `localtime` is the wall clock in the node's zone, counted as if UTC.
  factory NodeTime.fromEpochs({required String timezone, required int time, required int localtime}) {
    // Offsets are whole quarter hours; rounding absorbs the second between
    // the two reads.
    final minutes = ((localtime - time) / 60 / 15).round() * 15;
    return NodeTime(
      timezone: timezone,
      offset: Duration(minutes: minutes),
    );
  }

  final String timezone;
  final Duration offset;
}
