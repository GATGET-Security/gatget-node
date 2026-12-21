// Removes anything identifying or secret from diagnostic text before it is
// stored or exported: addresses, host names, URLs, user names, tickets,
// tokens, task ids, fingerprints and long random-looking strings.
//
// The diagnostics log never receives terminal content in the first place;
// this is the second line of defence for error messages, which can quote a
// URL, a host or a server response.

/// Longest message kept per event, after sanitizing.
const maxSanitizedLength = 400;

/// File extensions that look like a top-level domain but are file names in
/// stack traces and error messages ("terminal_page.dart").
const _fileExtensions = {
  'dart', 'kt', 'java', 'json', 'yaml', 'yml', 'xml', 'arb', 'txt', 'log', 'so', 'apk', //
  'png', 'gradle', 'sh', 'py', 'html', 'js', 'iso', 'img', 'zst', 'gz', 'tar', 'xz', 'conf',
};

/// Applied first: secrets, tickets, task ids and URLs.
final List<(RegExp, Object)> _secretRules = [
  // Secrets in key/value form, also inside JSON and headers.
  (
    RegExp(
      r'''(password|passwd|passphrase|secret|token|ticket|cookie|csrf[\w-]*|authorization|api[_-]?key)(["']?\s*[=:]\s*["']?)(bearer\s+|pveapitoken=)?[^\s"',;]+''',
      caseSensitive: false,
    ),
    (Match m) => '${m[1]}${m[2]}<redacted>',
  ),
  (RegExp(r'PVEAPIToken=\S+', caseSensitive: false), '<token>'),
  (RegExp(r'PVEAuthCookie=\S+', caseSensitive: false), '<ticket>'),
  (RegExp(r'PVE(VNC)?:[^\s"]+'), '<ticket>'),
  (RegExp(r'UPID:[^\s"]+'), '<upid>'),
  (RegExp(r'\b(?:https?|wss?|ftp|ssh)://[^\s"<>]+', caseSensitive: false), '<url>'),
];

/// Patterns for identifying details; the known names follow.
final List<(RegExp, Object)> _rules = [
  (RegExp(r'\b[\w.+-]+@[\w-]+(?:\.[\w-]+)+\b'), '<email>'),
  // Proxmox user ids and API token ids: root@pam, admin@pve!automation.
  (RegExp(r'\b[\w.-]+@[\w-]+(?:![\w.-]+)?'), '<user>'),
  (RegExp(r'\bSHA256:[A-Za-z0-9+/=]+'), '<fingerprint>'),
  (RegExp(r'\b(?:[0-9A-Fa-f]{2}:){7,}[0-9A-Fa-f]{2}\b'), '<fingerprint>'),
  (RegExp(r'\b(?:[0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}\b'), '<mac>'),
  (RegExp(r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b'), '<uuid>'),
  (RegExp(r'\b(?:\d{1,3}\.){3}\d{1,3}(?:/\d{1,2})?(?::\d{1,5})?\b'), '<ip>'),
  // IPv6: at least three colons, or a "::" shortcut (times like 12:30:45
  // have only two).
  (
    RegExp(r'(?<![\w:])(?:[0-9A-Fa-f]{0,4}:){2,7}[0-9A-Fa-f]{0,4}(?:/\d{1,3})?(?![\w:])'),
    (Match m) {
      final s = m[0]!;
      final colons = ':'.allMatches(s).length;
      final looksLikeV6 = (s.contains('::') && s.length > 2) || colons >= 3;
      return looksLikeV6 ? '<ip>' : s;
    },
  ),
  (RegExp(r'\b[0-9a-fA-F]{16,}\b'), '<hex>'),
  // Long random-looking strings (base64, keys): letters and digits mixed.
  (
    RegExp(r'[A-Za-z0-9+/=_-]{20,}'),
    (Match m) {
      final s = m[0]!;
      return RegExp(r'\d').hasMatch(s) && RegExp('[A-Za-z]').hasMatch(s) ? '<secret>' : s;
    },
  ),
  // Host names and domains, except file names.
  (
    RegExp(r'\b(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+([A-Za-z][A-Za-z0-9-]{1,62})\b'),
    (Match m) => _fileExtensions.contains(m[1]!.toLowerCase()) ? m[0]! : '<host>',
  ),
];

/// Returns [input] without secrets and identifying details, on one line and
/// at most [maxSanitizedLength] characters long.
String sanitize(String input, {Iterable<String> knownNames = const []}) {
  var out = input.replaceAll(RegExp(r'[\r\n\t]+'), ' ').replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '');
  out = _apply(_secretRules, out);
  out = _apply(_rules, out);
  // Last, the names the app knows (server, node, guest, SSH host names), so
  // a single-label name like "fileserver" is caught too. Whole words only,
  // and never inside a placeholder such as <host>.
  final names = knownNames.map((n) => n.trim()).where((n) => n.length >= 3).toSet().toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final name in names) {
    out = out.replaceAll(
      RegExp('(?<![A-Za-z0-9<])${RegExp.escape(name)}(?![A-Za-z0-9>])', caseSensitive: false),
      '<name>',
    );
  }
  out = out.replaceAll(RegExp(r' {2,}'), ' ').trim();
  if (out.length > maxSanitizedLength) out = '${out.substring(0, maxSanitizedLength)}…';
  return out;
}

String _apply(List<(RegExp, Object)> rules, String input) {
  var out = input;
  for (final (pattern, replacement) in rules) {
    out = switch (replacement) {
      final String s => out.replaceAll(pattern, s),
      final String Function(Match) f => out.replaceAllMapped(pattern, f),
      _ => out,
    };
  }
  return out;
}
