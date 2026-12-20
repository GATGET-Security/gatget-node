/// How the app authenticates against Proxmox VE.
sealed class ProxmoxCredentials {
  const ProxmoxCredentials();
}

/// API token (`user@realm!tokenname` + secret UUID). Recommended: can be
/// scoped with privilege separation and revoked independently, needs no
/// CSRF token and never expires unless configured to.
final class ApiTokenCredentials extends ProxmoxCredentials {
  const ApiTokenCredentials({required this.tokenId, required this.secret});

  /// Full token id, e.g. `root@pam!gatget`.
  final String tokenId;
  final String secret;

  /// `user@realm` part of the token id.
  String get userId {
    final i = tokenId.indexOf('!');
    return i < 0 ? tokenId : tokenId.substring(0, i);
  }

  String get authorizationHeader => 'PVEAPIToken=$tokenId=$secret';

  static bool isValidTokenId(String id) => RegExp(r'^[^@!\s]+@[^@!\s]+![A-Za-z][A-Za-z0-9._-]*$').hasMatch(id.trim());
}

/// Classic ticket login with user name, realm and password (+ optional TFA).
final class PasswordCredentials extends ProxmoxCredentials {
  const PasswordCredentials({required this.username, required this.realm, required this.password});

  final String username;
  final String realm;
  final String password;

  /// `root` + `pam` → `root@pam`. A username that already carries a realm
  /// (`admin@pve`) is used as-is.
  String get userId => joinUserId(username, realm);

  static String joinUserId(String username, String realm) {
    final u = username.trim();
    if (u.contains('@')) return u;
    return '$u@${realm.trim().isEmpty ? 'pam' : realm.trim()}';
  }
}

/// An authenticated ticket session.
final class ProxmoxTicket {
  const ProxmoxTicket({required this.userId, required this.ticket, required this.csrfToken, required this.issuedAt});

  final String userId;
  final String ticket;
  final String csrfToken;
  final DateTime issuedAt;

  /// PVE tickets are valid for 2 hours; renew well before that.
  static const lifetime = Duration(hours: 2);
  static const renewAfter = Duration(minutes: 60);

  bool shouldRenew(DateTime now) => now.difference(issuedAt) >= renewAfter;
  bool isExpired(DateTime now) => now.difference(issuedAt) >= lifetime;
}

/// Second factor requested by the server after a password login.
final class TfaChallenge {
  const TfaChallenge({
    required this.userId,
    required this.ticket,
    this.totp = true,
    this.recovery = false,
    this.webauthn = false,
    this.yubico = false,
  });

  final String userId;

  /// Partial ticket that must be sent back as `tfa-challenge`.
  final String ticket;
  final bool totp;
  final bool recovery;
  final bool webauthn;
  final bool yubico;
}

enum TfaMethod {
  totp('totp'),
  recovery('recovery'),
  yubico('yubico');

  const TfaMethod(this.wireName);
  final String wireName;
}
