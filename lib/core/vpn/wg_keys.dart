import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pinenacl/tweetnacl.dart';

/// WireGuard keys: 32 bytes, written as Base64.
abstract final class WgKeys {
  static const length = 32;
  static final _pattern = RegExp(r'^[A-Za-z0-9+/]{42}[AEIMQUYcgkosw048]=$');

  static bool isValid(String key) =>
      _pattern.hasMatch(key) && base64.decode(key).length == length && base64.decode(key).any((b) => b != 0);

  static String generatePrivate([Random? random]) {
    final r = random ?? Random.secure();
    final key = Uint8List.fromList([for (var i = 0; i < length; i++) r.nextInt(256)]);
    // As `wg genkey` does (RFC 7748).
    key[0] &= 248;
    key[31] = (key[31] & 127) | 64;
    return base64.encode(key);
  }

  static String generatePreshared([Random? random]) {
    final r = random ?? Random.secure();
    return base64.encode([for (var i = 0; i < length; i++) r.nextInt(256)]);
  }

  /// The public key of [privateKey], or `null` when that is no key.
  static String? publicOf(String privateKey) {
    if (!isValid(privateKey)) return null;
    final public = Uint8List(length);
    TweetNaCl.crypto_scalarmult_base(public, base64.decode(privateKey));
    return base64.encode(public);
  }
}
