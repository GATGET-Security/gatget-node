// Lenient JSON readers for Proxmox VE API payloads.
//
// The PVE API is not strict about types: numbers sometimes arrive as strings
// ("2048", "0.06"), booleans as 0/1 or "1", and optional fields are simply
// missing. These helpers convert defensively and never throw, so a single odd
// field cannot break a whole screen.

typedef JsonMap = Map<String, dynamic>;

int? asInt(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) {
    final s = v.trim();
    return int.tryParse(s) ?? double.tryParse(s)?.round();
  }
  if (v is bool) return v ? 1 : 0;
  return null;
}

double? asDouble(Object? v) {
  if (v == null) return null;
  if (v is double) return v;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

String? asString(Object? v) {
  if (v == null) return null;
  if (v is String) return v;
  return v.toString();
}

bool asBool(Object? v, {bool fallback = false}) {
  if (v == null) return fallback;
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) {
    switch (v.trim().toLowerCase()) {
      case '1':
      case 'true':
      case 'yes':
      case 'on':
        return true;
      case '0':
      case 'false':
      case 'no':
      case 'off':
        return false;
    }
  }
  return fallback;
}

JsonMap asMap(Object? v) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return v.map((k, value) => MapEntry(k.toString(), value));
  return const {};
}

List<JsonMap> asMapList(Object? v) {
  if (v is! List) return const [];
  return [for (final e in v) asMap(e)];
}

DateTime? asEpoch(Object? v) {
  final s = asInt(v);
  if (s == null || s <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(s * 1000);
}

/// Splits PVE property strings like `virtio=AA:BB,bridge=vmbr0,firewall=1`.
///
/// A leading value without `=` (e.g. the volume in
/// `local-zfs:vm-100-disk-0,size=32G`) is stored under [firstKey].
Map<String, String> parsePropertyString(String? raw, {String firstKey = '_'}) {
  final result = <String, String>{};
  if (raw == null || raw.isEmpty) return result;
  final parts = raw.split(',');
  for (var i = 0; i < parts.length; i++) {
    final part = parts[i];
    final eq = part.indexOf('=');
    if (eq < 0) {
      if (i == 0) result[firstKey] = part;
      continue;
    }
    result[part.substring(0, eq).trim()] = part.substring(eq + 1).trim();
  }
  return result;
}

/// Parses PVE size strings such as `32G`, `512M`, `1T`, `8` (GiB default
/// for disks) into bytes.
int? parseSize(String? raw, {String defaultUnit = 'G'}) {
  if (raw == null) return null;
  final m = RegExp(r'^\s*([0-9]+(?:\.[0-9]+)?)\s*([KMGTP]?)\s*$', caseSensitive: false).firstMatch(raw);
  if (m == null) return null;
  final value = double.parse(m.group(1)!);
  final unit = (m.group(2)!.isEmpty ? defaultUnit : m.group(2)!).toUpperCase();
  const exp = {'K': 1, 'M': 2, 'G': 3, 'T': 4, 'P': 5};
  var bytes = value;
  for (var i = 0; i < (exp[unit] ?? 0); i++) {
    bytes *= 1024;
  }
  return bytes.round();
}

/// Proxmox tags are separated by `;`, `,` or spaces.
List<String> parseTags(Object? raw) {
  final s = asString(raw);
  if (s == null || s.trim().isEmpty) return const [];
  return s.split(RegExp(r'[;,\s]+')).map((t) => t.trim()).where((t) => t.isNotEmpty).toList(growable: false);
}

/// [value] as one segment of an API path. `.` and `..` survive the encoding
/// and would address something else (deleting the snapshot `..` deletes its
/// guest), so they are refused. Proxmox has no such names.
String pathSegment(String value) {
  if (value.isEmpty || value == '.' || value == '..') throw ArgumentError.value(value, 'path segment');
  return Uri.encodeComponent(value);
}
