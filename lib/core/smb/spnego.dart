import 'dart:typed_data';

import 'bytes.dart';
import 'smb_exception.dart';

/// The envelope around NTLM (RFC 4178, MS-SPNG): only as much of it as one
/// known way to sign in needs.
abstract final class Spnego {
  static final _spnego = Uint8List.fromList([0x06, 6, 0x2b, 6, 1, 5, 5, 2]);
  static final _ntlm = Uint8List.fromList([0x06, 10, 0x2b, 6, 1, 4, 1, 0x82, 0x37, 2, 2, 10]);

  static Uint8List _wrap(int tag, List<int> content) {
    final n = content.length;
    return Uint8List.fromList([
      tag,
      if (n < 0x80) n else if (n < 0x100) ...[0x81, n] else ...[0x82, n >> 8, n & 0xff],
      ...content,
    ]);
  }

  /// What the two sides choose from; the signature at the end is about it.
  static final offers = _wrap(0x30, _ntlm);

  static Uint8List first(Uint8List token) => _wrap(0x60, [
    ..._spnego,
    ..._wrap(0xa0, _wrap(0x30, [..._wrap(0xa0, offers), ..._wrap(0xa2, _wrap(0x04, token))])),
  ]);

  static Uint8List second(Uint8List token, Uint8List signature) => _wrap(
    0xa1,
    _wrap(0x30, [
      ..._wrap(0xa0, [0x0a, 1, 1]),
      ..._wrap(0xa2, _wrap(0x04, token)),
      ..._wrap(0xa3, _wrap(0x04, signature)),
    ]),
  );

  /// Tag and content of the element at [at], and where the next one begins.
  static (int, Uint8List, int) _element(ByteReader r, int at) {
    final tag = r.u8(at);
    var size = r.u8(at + 1), start = at + 2;
    if (size >= 0x80) {
      final n = size & 0x7f;
      if (n == 0 || n > 3) throw const SmbException.protocol('SPNEGO');
      size = 0;
      for (var i = 0; i < n; i++) {
        size = size << 8 | r.u8(start++);
      }
    }
    return (tag, r.slice(start, size), start + size);
  }

  static Uint8List _inside(Uint8List bytes, int tag) {
    final (t, content, _) = _element(ByteReader(bytes), 0);
    if (t != tag) throw const SmbException.protocol('SPNEGO');
    return content;
  }

  static Map<int, Uint8List> _fields(Uint8List sequence) {
    final r = ByteReader(sequence);
    final out = <int, Uint8List>{};
    for (var at = 0; at < r.length;) {
      final (tag, content, next) = _element(r, at);
      out[tag] = content;
      at = next;
    }
    return out;
  }

  /// Whether the server takes NTLM, by what it said in the negotiation. A
  /// server that says nothing leaves it to the attempt.
  static bool offersNtlm(Uint8List token) {
    if (token.isEmpty) return true;
    final whole = ByteReader(_inside(token, 0x60));
    final (_, _, after) = _element(whole, 0);
    final init = _inside(whole.slice(after, whole.length - after), 0xa0);
    final kinds = _fields(_inside(init, 0x30))[0xa0];
    if (kinds == null) return true;
    final list = ByteReader(_inside(kinds, 0x30));
    for (var at = 0; at < list.length;) {
      final (_, _, next) = _element(list, at);
      if (sameSecret(list.slice(at, next - at), _ntlm)) return true;
      at = next;
    }
    return false;
  }

  /// The NTLM message in an answer. Some servers leave the envelope out.
  static Uint8List token(Uint8List bytes) {
    if (bytes.isNotEmpty && bytes[0] == 0x4e) return bytes;
    final inner = _fields(_inside(_inside(bytes, 0xa1), 0x30))[0xa2];
    if (inner == null) throw const SmbException(SmbFailure.authUnsupported, detail: 'the server wants something else');
    return _inside(inner, 0x04);
  }
}
