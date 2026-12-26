import 'dart:convert';
import 'dart:io' show HttpDate, HttpException;
import 'dart:typed_data';

import 'package:xml/xml.dart' show XmlException;
import 'package:xml/xml_events.dart';

import 'webdav_address.dart';
import 'webdav_exception.dart';

/// What a server says about one address.
final class DavEntry {
  const DavEntry({
    required this.href,
    this.isDirectory = false,
    this.size,
    this.modified,
    this.etag,
    this.available,
    this.used,
    this.permissions,
    this.principal,
    this.status = 200,
    this.refused = const {},
  });

  /// As it was sent. Only good for comparing: no request goes there.
  final String href;
  final bool isDirectory;
  final int? size;

  /// UTC, in whole seconds.
  final DateTime? modified;

  /// Without the `W/` of a weak one: Apache takes that away a second after
  /// the change, and the file is still the same.
  final String? etag;

  /// Bytes. Nextcloud says -1 to -3 for "not known" and "no limit".
  final int? available;
  final int? used;

  /// `oc:permissions` of Nextcloud: a letter for each thing that is allowed.
  final String? permissions;
  final String? principal;

  /// Of the whole entry, if the server gives one.
  final int status;

  /// Properties that were not set or not given, and why.
  final Map<String, int> refused;
}

/// Reads `207 Multi-Status` (RFC 4918, 13).
///
/// What arrives may be hostile: there is a limit for its size (at the one who
/// reads it), its depth and each value, and a document that declares entities
/// (DTD) is refused as a whole. `package:xml` never loads anything.
Iterable<DavEntry> parseMultistatus(Uint8List body) sync* {
  const bad = WebDavException(WebDavFailure.protocol, detail: 'xml');
  final String text;
  try {
    text = utf8.decode(body);
  } on FormatException {
    throw bad;
  }
  final path = <String>[];
  var entry = _Building(), prop = _Building();
  final value = StringBuffer();
  var top = false;
  try {
    final events = parseEvents(
      text.startsWith('\uFEFF') ? text.substring(1) : text,
      validateNesting: true,
      validateNamespace: true,
      withNamespace: true,
    );
    for (final e in events) {
      switch (e) {
        case XmlDoctypeEvent():
          throw const WebDavException(WebDavFailure.protocol, detail: 'dtd');
        case XmlStartElementEvent():
          final name = _name(e);
          if (path.isEmpty) {
            if (top || name != 'multistatus') throw const WebDavException(WebDavFailure.notWebDav);
            top = true;
          }
          if (path.length >= _maxDepth) throw bad;
          value.clear();
          if (name == 'response') entry = _Building();
          if (name == 'propstat') prop = _Building();
          if (name == 'collection' && path.lastOrNull == 'resourcetype') prop.isDirectory = true;
          if (path.lastOrNull == 'prop') prop.values[name] = '';
          if (e.isSelfClosing) continue;
          path.add(name);
        case XmlTextEvent():
          if (value.length + e.value.length > _maxValue) throw bad;
          value.write(e.value);
        case XmlCDATAEvent():
          if (value.length + e.value.length > _maxValue) throw bad;
          value.write(e.value);
        case XmlEndElementEvent():
          final name = path.removeLast();
          final above = path.lastOrNull;
          final said = value.toString().trim();
          value.clear();
          if (above == 'prop') {
            // A property with elements in it has its value in one of them.
            if (said.isNotEmpty) prop.values[name] = said;
          } else if (name == 'href' && above == 'response') {
            entry.href ??= said;
          } else if (name == 'href' && above == 'current-user-principal') {
            prop.principal = said;
          } else if (name == 'status' && above == 'propstat') {
            prop.status = _status(said);
          } else if (name == 'status' && above == 'response') {
            entry.status = _status(said);
          } else if (name == 'propstat') {
            entry.take(prop);
          } else if (name == 'response') {
            if (entry.href case final href?) yield entry.build(href);
          }
        default:
      }
    }
  } on XmlException {
    throw bad;
  }
  if (!top) throw const WebDavException(WebDavFailure.notWebDav);
}

const _maxDepth = 32;

/// Longer than any address or date.
const _maxValue = 16 * 1024;

/// The plain name for what this client knows, else one that matches nothing.
String _name(XmlStartElementEvent e) => switch (e.namespaceUri) {
  'DAV:' => e.localName,
  'http://owncloud.org/ns' => 'oc:${e.localName}',
  _ => '?',
};

/// `HTTP/1.1 200 OK`
int _status(String line) => int.tryParse(RegExp(r'^HTTP/\S+\s+(\d{3})').firstMatch(line)?[1] ?? '') ?? 0;

final class _Building {
  String? href;
  int? status;
  bool isDirectory = false;
  String? principal;
  final values = <String, String>{};
  final refused = <String, int>{};

  /// Only what the server gives with success counts.
  void take(_Building prop) {
    final status = prop.status ?? 200;
    if (status ~/ 100 != 2) {
      for (final name in prop.values.keys) {
        refused[name] = status;
      }
      return;
    }
    isDirectory = isDirectory || prop.isDirectory;
    principal ??= prop.principal;
    values.addAll(prop.values);
  }

  DavEntry build(String href) => DavEntry(
    href: href,
    isDirectory: isDirectory,
    size: switch (int.tryParse(values['getcontentlength'] ?? '')) {
      final n? when n >= 0 => n,
      _ => null,
    },
    modified: _date(values['getlastmodified']),
    etag: plainEtag(values['getetag']),
    available: int.tryParse(values['quota-available-bytes'] ?? ''),
    used: int.tryParse(values['quota-used-bytes'] ?? ''),
    permissions: values['oc:permissions'],
    principal: principal,
    status: status ?? 200,
    refused: refused,
  );
}

DateTime? _date(String? text) {
  if (text == null || text.isEmpty) return null;
  DateTime? at;
  try {
    at = HttpDate.parse(text);
  } on HttpException {
    at = DateTime.tryParse(text);
  }
  return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at.millisecondsSinceEpoch ~/ 1000 * 1000, isUtc: true);
}

/// See [DavEntry.etag].
String? plainEtag(String? etag) {
  final plain = etag != null && etag.startsWith('W/') ? etag.substring(2) : etag;
  return plain == null || plain.isEmpty ? null : plain;
}

/// The answer to a PROPFIND: the address that was asked for, and what lies
/// directly in it by name.
final class DavListing {
  const DavListing(this.self, this.children, this.odd);
  final DavEntry self;
  final Map<String, DavEntry> children;

  /// Entries that are left out: not directly below, `..`, or twice.
  final int odd;

  /// Sorts out what belongs to the address with the names [asked].
  ///
  /// Behind a proxy a server may not know the path it is reached by, so its
  /// addresses can begin differently. The one that was asked for is always
  /// among them; the others have to lie directly below exactly that one.
  /// What the server calls them only gives their name, never a place to go.
  static DavListing sort(List<String> asked, List<(List<String>, DavEntry)> found) {
    String key(Iterable<String> names) => names.join('/');
    final below = <String, int>{};
    for (final (names, _) in found) {
      if (names.isNotEmpty) below.update(key(names.take(names.length - 1)), (n) => n + 1, ifAbsent: () => 1);
    }
    (List<String>, DavEntry)? self;
    // The one with everything below it; else exactly the one asked for. A
    // file in it may have the same name.
    var best = -1;
    for (final f in found) {
      final (names, _) = f;
      if (!_endsWith(asked, names) && !_endsWith(names, asked)) continue;
      final score = 2 * (below[key(names)] ?? 0) + (_equal(names, asked) ? 1 : 0);
      if (score > best || score == best && names.length < self!.$1.length) (self, best) = (f, score);
    }
    if (self == null) throw const WebDavException(WebDavFailure.protocol, detail: 'other address');
    final children = <String, DavEntry>{};
    var odd = 0;
    for (final (names, entry) in found) {
      if (identical(entry, self.$2)) continue;
      final direct = names.length == self.$1.length + 1 && _equal(names.sublist(0, names.length - 1), self.$1);
      if (!direct || children.containsKey(names.last)) {
        odd++;
      } else {
        children[names.last] = entry;
      }
    }
    return DavListing(self.$2, children, odd);
  }

  static bool _equal(List<String> a, List<String> b) => a.length == b.length && _endsWith(a, b);

  /// Capitals do not count: some servers correct them.
  static bool _endsWith(List<String> long, List<String> end) {
    final from = long.length - end.length;
    if (from < 0) return false;
    for (var i = 0; i < end.length; i++) {
      if (long[from + i] != end[i] && long[from + i].toLowerCase() != end[i].toLowerCase()) return false;
    }
    return true;
  }

  /// The names in [href]: an address or only its path, encoded in whatever
  /// way. `null` if it holds `.` or `..`.
  ///
  /// What no path here can name (a slash or a control character in a name)
  /// gets U+FFFD in its place: it is shown, and nothing can be done to it.
  static List<String>? namesOf(String href) {
    final path = href.replaceFirst(RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://[^/]*'), '');
    final out = <String>[];
    for (final part in path.split('/')) {
      if (part.isEmpty) continue;
      final name = WebDavAddress.decodeSegment(part);
      if (name == '.' || name == '..') return null;
      out.add(name.replaceAll(_unusable, '\uFFFD'));
    }
    return out;
  }

  static final _unusable = RegExp(r'[/\x00-\x1f\x7f]');
}
