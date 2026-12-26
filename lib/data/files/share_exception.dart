/// Why a share could not be opened. Never carries a secret or an address:
/// those stay with the page that shows it.
enum ShareFailure {
  /// Nothing answers there: address, network, VPN or a firewall.
  unreachable,
  timeout,

  /// Something answers, but it does not speak the protocol.
  wrongService,

  /// Only SMB1, which this app does not speak.
  outdated,

  /// Neither side could agree on a safe way to talk.
  unsafe,

  /// Encryption was asked for, and the server has none.
  notEncrypted,

  /// What arrived is not what was sent.
  tampered,
  signIn,

  /// There is no saved password, and nobody to ask for it.
  passwordRequired,

  /// The account is locked, switched off or has to change its password.
  account,

  /// The server let in a guest instead of the user.
  guest,
  forbidden,

  /// The share or the address on the server does not exist.
  notFound,

  /// The certificate is not trusted, or not the one that was confirmed.
  certificate,

  /// The server sends the app somewhere else.
  redirected,
  tooManyRequests,
  maintenance,

  /// Android took the permission for the folder away, or it is gone.
  folderGone,

  /// The connection broke.
  lost,
  other,
}

final class ShareException implements Exception {
  const ShareException(this.kind, [this.detail]);
  final ShareFailure kind;

  /// Technical and short, such as a status number.
  final String? detail;

  @override
  String toString() => 'ShareException(${kind.name}${detail == null ? '' : ': $detail'})';
}
