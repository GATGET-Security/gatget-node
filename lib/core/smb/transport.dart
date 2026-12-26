import 'dart:typed_data';

import 'smb_exception.dart';

enum SmbEncryption {
  /// Whenever the server can, whether it asks for it or not.
  whenPossible,

  /// Nothing is sent to a server that cannot, not even the sign-in.
  required,
}

/// Commands of SMB2 (MS-SMB2 2.2.1.2), as far as they are used.
abstract final class SmbCommand {
  static const negotiate = 0x00;
  static const sessionSetup = 0x01;
  static const logoff = 0x02;
  static const treeConnect = 0x03;
  static const treeDisconnect = 0x04;
  static const create = 0x05;
  static const close = 0x06;
  static const flush = 0x07;
  static const read = 0x08;
  static const write = 0x09;
  static const ioctl = 0x0b;
  static const echo = 0x0d;
  static const queryDirectory = 0x0e;
  static const queryInfo = 0x10;
  static const setInfo = 0x11;
}

/// Whom to call and as whom to sign in.
final class SmbLogin {
  const SmbLogin({
    required this.host,
    this.port = 445,
    this.user = '',
    this.domain = '',
    this.password = '',
    this.guest = false,
    this.encryption = SmbEncryption.whenPossible,
    this.timeout = const Duration(seconds: 15),
    this.patience = const Duration(seconds: 30),
    this.previousSession = 0,
    this.dialects = SmbDialect.all,
  });

  final String host;
  final int port;

  /// Also `DOMAIN\user` or `user@domain` if there is no [domain].
  final String user;
  final String domain;
  final String password;

  /// Signs in as a guest, without name and password, and accepts a
  /// connection that nothing protects. Without it such a session is refused.
  final bool guest;
  final SmbEncryption encryption;

  /// For finding the server, for reaching it and for signing in, each.
  final Duration timeout;

  /// How long the server may be silent while something is asked of it.
  final Duration patience;

  /// A session of the same user that broke. The server ends it at once,
  /// instead of keeping its files open until it notices by itself.
  final int previousSession;

  final List<int> dialects;

  @override
  String toString() => 'SmbLogin($host:$port)';
}

/// 2.0.2 is left out: only Windows Vista and Server 2008 know nothing newer.
/// It has no large reads and writes, and every version less is one less an
/// attacker can push a server down to.
abstract final class SmbDialect {
  static const v210 = 0x0210;
  static const v300 = 0x0300;
  static const v302 = 0x0302;
  static const v311 = 0x0311;
  static const all = [v210, v300, v302, v311];

  static String name(int dialect) => switch (dialect) {
    v210 => '2.1',
    v300 => '3.0',
    v302 => '3.0.2',
    v311 => '3.1.1',
    _ => '0x${dialect.toRadixString(16)}',
  };
}

/// The way to a session, in this order.
enum SmbStep {
  /// The name has an address.
  name,

  /// Something accepts connections there.
  port,

  /// Both sides agreed on a version and on how to protect it.
  negotiation,
  signIn,
}

/// [step] was done; [fact] is what came out, such as `3.1.1, AES-128-GCM`.
typedef SmbProgress = void Function(SmbStep step, String fact);

/// What was agreed on with the server.
final class SmbSession {
  const SmbSession({
    required this.id,
    required this.dialect,
    required this.protection,
    required this.isEncrypted,
    required this.isGuest,
    required this.maxRead,
    required this.maxWrite,
    required this.maxTransact,
    this.question,
    this.expected,
  });

  final int id;
  final int dialect;

  /// `AES-128-GCM`, `AES-128-CMAC` … or `none`.
  final String protection;
  final bool isEncrypted;

  /// Nothing protects the connection of a guest.
  final bool isGuest;

  final int maxRead;
  final int maxWrite;
  final int maxTransact;

  /// Before 3.1.1 the negotiation is not covered by the keys. The server has
  /// to repeat it over the protected session: [question] and what must come
  /// back.
  final Uint8List? question;
  final Uint8List? expected;

  String get dialectName => SmbDialect.name(dialect);
}

final class SmbReply {
  const SmbReply(this.status, this.message, this.credits);
  final int status;

  /// With the header: places in it are counted from there.
  final Uint8List message;

  /// How much may be asked for at once, in parts of 64 KiB.
  final int credits;
}

/// Sends requests and gives back answers that are known to be the server's.
abstract interface class SmbTransport {
  SmbSession get session;

  /// [body] without the header and [data] right behind it. [answer] is how
  /// much content is expected back at most. Throws only [SmbException]; a
  /// refusal of the server is no exception but the status of the reply.
  Future<SmbReply> send(int command, Uint8List body, {int tree = 0, Uint8List? data, int answer = 0});

  bool get isClosed;

  /// What ended the connection, if it was not [close].
  SmbException? get problem;

  Future<void> close();
}
