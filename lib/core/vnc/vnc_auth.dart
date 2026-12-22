import 'dart:convert';
import 'dart:typed_data';

import 'package:pointycastle/api.dart';
import 'package:pointycastle/block/desede_engine.dart';

/// Answer to the challenge of "VNC authentication" (RFC 6143, 7.2.2).
///
/// DES is long broken. That does not matter here: the console runs inside
/// the verified TLS connection to the server, and the password is a random
/// one that is valid for this console only.
Uint8List vncResponse(Uint8List challenge, String password) {
  final key = Uint8List(8);
  final bytes = utf8.encode(password);
  for (var i = 0; i < key.length && i < bytes.length; i++) {
    // VNC reads the bits of every key byte backwards.
    var b = bytes[i], r = 0;
    for (var n = 0; n < 8; n++) {
      r = r << 1 | (b & 1);
      b >>= 1;
    }
    key[i] = r;
  }
  // Triple DES with three equal keys is single DES.
  final des = DESedeEngine()..init(true, KeyParameter(Uint8List.fromList([...key, ...key, ...key])));
  final out = Uint8List(challenge.length);
  for (var i = 0; i + 8 <= challenge.length; i += 8) {
    des.processBlock(challenge, i, out, i);
  }
  return out;
}
