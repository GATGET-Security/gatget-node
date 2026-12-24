import 'package:intl/intl.dart';

/// Locale-aware number formatting. Sizes use binary units (KiB, MiB, GiB …)
/// like the Proxmox web UI, so values can be compared 1:1.
final class Fmt {
  const Fmt(this.locale);

  final String locale;

  static const _units = ['B', 'KiB', 'MiB', 'GiB', 'TiB', 'PiB'];

  String bytes(num value, {int? decimals}) {
    var v = value.toDouble();
    var unit = 0;
    while (v.abs() >= 1024 && unit < _units.length - 1) {
      v /= 1024;
      unit++;
    }
    // MiB and below: integers. Larger: one decimal below 10, else integer.
    final d = decimals ?? (unit <= 2 ? 0 : (v < 10 && v != v.roundToDouble() ? 1 : 0));
    final f = NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: d);
    return '${f.format(v)} ${_units[unit]}';
  }

  /// `used / total` with a shared unit where sensible: "420 MiB / 1 GiB".
  String bytesOf(num used, num total) => '${bytes(used)} / ${bytes(total)}';

  /// Fraction (0–1) as percent. Below 10 % one decimal ("0,2 %"), else
  /// integers ("42 %").
  String percent(double fraction, {int? decimals}) {
    final p = fraction * 100;
    final d = decimals ?? (p < 10 && p > 0 ? 1 : 0);
    return NumberFormat.decimalPercentPattern(locale: locale, decimalDigits: d).format(fraction);
  }

  String number(num value, {int decimals = 0}) =>
      NumberFormat.decimalPatternDigits(locale: locale, decimalDigits: decimals).format(value);

  String rate(num bytesPerSecond) => '${bytes(bytesPerSecond)}/s';

  /// How long something still takes, with the signs of the SI.
  String duration(Duration d) => d.inSeconds < 60
      ? '${d.inSeconds} s'
      : d.inMinutes < 60
      ? '${d.inMinutes} min'
      : '${d.inHours} h ${d.inMinutes % 60} min';

  String time(DateTime t) => DateFormat.Hm(locale).format(t);
  String date(DateTime t) => DateFormat.yMd(locale).format(t);
  String shortDate(DateTime t) => DateFormat.Md(locale).format(t);

  /// Month and year: support periods are not announced to the day.
  String month(DateTime t) => DateFormat.yMMM(locale).format(t);
  String dateTime(DateTime t) => DateFormat.yMd(locale).add_Hm().format(t);
}

/// Calendar-day difference (0 = today, 1 = yesterday).
int daysAgo(DateTime t, DateTime now) {
  final a = DateTime(t.year, t.month, t.day);
  final b = DateTime(now.year, now.month, now.day);
  return b.difference(a).inDays;
}
