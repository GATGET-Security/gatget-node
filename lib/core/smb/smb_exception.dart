/// What went wrong, with a stable name for the user interface.
enum SmbFailure {
  // --- The way to the server ------------------------------------------------
  /// No route, no such host, or nothing listens there.
  notReachable,
  timeout,

  /// Something answers, but it does not speak SMB.
  notSmb,

  /// The server answered in SMB1, which this app never speaks.
  smb1Only,

  /// None of the versions from 2.1 to 3.1.1. A server that has only SMB1
  /// mostly hangs up at the offer without a word, and that looks the same.
  dialectRefused,

  // --- Its safety -----------------------------------------------------------
  /// An answer without a right signature, or proof that somebody changed the
  /// negotiation. The connection is ended.
  integrity,

  /// The server or the share takes only encrypted connections, and this one
  /// cannot be encrypted.
  encryptionRequired,

  /// Encryption was demanded here, but the server cannot do it.
  encryptionUnsupported,

  // --- Signing in -----------------------------------------------------------
  authFailed,

  /// No NTLMv2: the server takes only Kerberos, or only something older.
  authUnsupported,
  accountLocked,
  accountDisabled,
  accountExpired,
  passwordExpired,

  /// Right name and password, but not from here, not now or not this way.
  accountRestricted,

  /// The server let us in as a guest although a password was given. It does
  /// not know the user, and a guest's connection cannot be protected.
  guestRefused,

  // --- Afterwards -----------------------------------------------------------
  shareNotFound,
  accessDenied,

  /// The connection broke. Whether the last change took effect is unknown.
  lost,

  /// The answer breaks the rules of the protocol.
  protocol,

  /// Something this client does not do (DFS, links of the server).
  unsupported,

  /// Any other refusal; [SmbException.status] says which.
  refused,
}

/// The only exception this library throws. It never holds the password.
final class SmbException implements Exception {
  const SmbException(this.kind, {this.status, this.detail});

  const SmbException.protocol(String this.detail) : kind = SmbFailure.protocol, status = null;

  final SmbFailure kind;

  /// The NTSTATUS of the server, if it gave one.
  final int? status;

  /// For a report of an error, in English. Nothing the server wrote.
  final String? detail;

  @override
  String toString() {
    final code = status == null ? '' : ', 0x${status!.toRadixString(16).toUpperCase().padLeft(8, '0')}';
    return 'SmbException(${kind.name}$code${detail == null ? '' : ', $detail'})';
  }
}

/// The NTSTATUS values (MS-ERREF) this client acts on.
abstract final class NtStatus {
  static const success = 0;
  static const pending = 0x00000103;
  static const bufferOverflow = 0x80000005;
  static const noMoreFiles = 0x80000006;
  static const stoppedOnSymlink = 0x8000002D;
  static const invalidParameter = 0xC000000D;
  static const noSuchFile = 0xC000000F;
  static const invalidDeviceRequest = 0xC0000010;
  static const endOfFile = 0xC0000011;
  static const moreProcessingRequired = 0xC0000016;
  static const accessDenied = 0xC0000022;
  static const objectNameInvalid = 0xC0000033;
  static const objectNameNotFound = 0xC0000034;
  static const objectNameCollision = 0xC0000035;
  static const objectPathInvalid = 0xC0000039;
  static const objectPathNotFound = 0xC000003A;
  static const objectPathSyntaxBad = 0xC000003B;
  static const sharingViolation = 0xC0000043;
  static const quotaExceeded = 0xC0000044;
  static const fileLockConflict = 0xC0000054;
  static const lockNotGranted = 0xC0000055;
  static const deletePending = 0xC0000056;
  static const noSuchUser = 0xC0000064;
  static const wrongPassword = 0xC000006A;
  static const logonFailure = 0xC000006D;
  static const accountRestriction = 0xC000006E;
  static const invalidLogonHours = 0xC000006F;
  static const invalidWorkstation = 0xC0000070;
  static const passwordExpired = 0xC0000071;
  static const accountDisabled = 0xC0000072;
  static const diskFull = 0xC000007F;
  static const insufficientResources = 0xC000009A;
  static const mediaWriteProtected = 0xC00000A2;
  static const fileIsADirectory = 0xC00000BA;
  static const notSupported = 0xC00000BB;
  static const networkNameDeleted = 0xC00000C9;
  static const badNetworkName = 0xC00000CC;
  static const requestNotAccepted = 0xC00000D0;
  static const notSameDevice = 0xC00000D4;
  static const fileRenamed = 0xC00000D5;
  static const directoryNotEmpty = 0xC0000101;
  static const notADirectory = 0xC0000103;
  static const nameTooLong = 0xC0000106;
  static const cannotDelete = 0xC0000121;
  static const fileDeleted = 0xC0000123;
  static const fileClosed = 0xC0000128;
  static const noTrustSamAccount = 0xC000018B;
  static const trustedDomainFailure = 0xC000018C;
  static const accountExpired = 0xC0000193;
  static const userSessionDeleted = 0xC0000203;
  static const passwordMustChange = 0xC0000224;
  static const notFound = 0xC0000225;
  static const accountLockedOut = 0xC0000234;
  static const pathNotCovered = 0xC0000257;
  static const networkSessionExpired = 0xC000035C;
  static const logonTypeNotGranted = 0xC000015B;
  static const reparseTagNotHandled = 0xC0000279;
  static const volumeDismounted = 0xC000026E;
  static const diskQuotaExceeded = 0xC0000802;

  static bool isError(int status) => status >= 0xC0000000;
}

/// What [status] means for whoever called.
SmbException refusal(int status, [String? detail]) => SmbException(
  switch (status) {
    NtStatus.logonFailure || NtStatus.wrongPassword || NtStatus.noSuchUser => SmbFailure.authFailed,
    NtStatus.accountLockedOut => SmbFailure.accountLocked,
    NtStatus.accountDisabled => SmbFailure.accountDisabled,
    NtStatus.accountExpired => SmbFailure.accountExpired,
    NtStatus.passwordExpired || NtStatus.passwordMustChange => SmbFailure.passwordExpired,
    NtStatus.accountRestriction ||
    NtStatus.invalidLogonHours ||
    NtStatus.invalidWorkstation ||
    NtStatus.logonTypeNotGranted ||
    NtStatus.noTrustSamAccount ||
    NtStatus.trustedDomainFailure => SmbFailure.accountRestricted,
    NtStatus.badNetworkName => SmbFailure.shareNotFound,
    NtStatus.accessDenied => SmbFailure.accessDenied,
    NtStatus.userSessionDeleted || NtStatus.networkSessionExpired => SmbFailure.lost,
    NtStatus.pathNotCovered || NtStatus.stoppedOnSymlink => SmbFailure.unsupported,
    _ => SmbFailure.refused,
  },
  status: status,
  detail:
      detail ??
      switch (status) {
        NtStatus.pathNotCovered => 'DFS',
        NtStatus.stoppedOnSymlink => 'link',
        _ => null,
      },
);
