import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'stores.dart';

/// Secrets tied to the identity (address, port, user, sign-in method) they
/// were entered for.
///
/// Each value is stored together with a digest of that identity. Reading
/// with a different identity – because the profile now points to another
/// host, port, user or sign-in method – yields `null`, so a saved password
/// or token can never be sent to a target it was not entered for.
///
/// Values written by older versions (without a digest) are adopted for the
/// identity they are first read with; back then they could only be saved
/// after a successful sign-in to exactly that target.
final class BoundSecrets {
  const BoundSecrets(this._store);

  final SecretStore _store;

  static const _prefix = 'gnb1:';

  /// Digest of the identity [parts]. Order matters; values are separated
  /// by a character that cannot appear in host names or user names.
  static String binding(List<Object?> parts) =>
      sha256.convert(utf8.encode(parts.map((p) => '${p ?? ''}').join('\u0000'))).toString();

  Future<void> write(String key, String binding, String secret) => _store.write(key, '$_prefix$binding:$secret');

  Future<void> delete(String key) => _store.delete(key);

  /// The secret under [key] if it was stored for [binding], else `null`.
  /// With [purgeStale], a secret bound to another identity is deleted.
  Future<String?> read(String key, String binding, {bool purgeStale = false}) async {
    final raw = await _store.read(key);
    if (raw == null) return null;
    final parsed = _parse(raw);
    if (parsed == null) {
      // Legacy value without a digest: adopt it for this identity.
      if (raw.isEmpty) return null;
      await write(key, binding, raw);
      return raw;
    }
    if (parsed.$1 == binding) return parsed.$2.isEmpty ? null : parsed.$2;
    if (purgeStale) await _store.delete(key);
    return null;
  }

  /// Whether a secret is stored under [key] for [binding] (without
  /// returning it).
  Future<bool> has(String key, String binding) async => (await read(key, binding)) != null;

  static (String, String)? _parse(String raw) {
    if (!raw.startsWith(_prefix)) return null;
    final rest = raw.substring(_prefix.length);
    if (rest.length < 65 || rest[64] != ':') return null;
    final digest = rest.substring(0, 64);
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) return null;
    return (digest, rest.substring(65));
  }
}
