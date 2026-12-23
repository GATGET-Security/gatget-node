import 'dart:convert';
import 'dart:typed_data';

/// A text file as the editor sees it. What the editor does not show (byte
/// order mark, Windows line ends) is put back when saving, so that only what
/// the user changed changes.
final class TextFile {
  const TextFile({required this.text, required this.bom, required this.crlf});

  /// Larger files are only shown in part: they would block the editor, and
  /// configuration files are far smaller.
  static const maxSize = 512 * 1024;

  final String text;
  final bool bom;
  final bool crlf;

  /// `null` if [bytes] are not text this editor can write back unchanged:
  /// binary data, another encoding, or mixed line ends.
  static TextFile? decode(Uint8List bytes) {
    final bom = bytes.length >= 3 && bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf;
    final body = bom ? Uint8List.sublistView(bytes, 3) : bytes;
    if (body.contains(0)) return null;
    final String text;
    try {
      text = const Utf8Decoder().convert(body);
    } on FormatException {
      return null;
    }
    final crlf = text.contains('\r\n');
    final file = TextFile(text: crlf ? text.replaceAll('\r\n', '\n') : text, bom: bom, crlf: crlf);
    // The proof that saving without a change would change nothing.
    return _same(file.encode(file.text), bytes) ? file : null;
  }

  Uint8List encode(String edited) {
    final text = crlf ? edited.replaceAll('\n', '\r\n') : edited;
    return Uint8List.fromList([
      if (bom) ...const [0xef, 0xbb, 0xbf],
      ...utf8.encode(text),
    ]);
  }

  static bool _same(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Whether two contents are equal.
bool sameBytes(Uint8List a, Uint8List b) => TextFile._same(a, b);
