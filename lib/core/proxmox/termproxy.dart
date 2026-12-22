import 'dart:convert';

import 'json.dart';

/// Answer of `POST …/termproxy` and `…/vncproxy`.
final class TermProxyTicket {
  const TermProxyTicket({required this.port, required this.ticket, required this.user, this.upid, this.password});

  factory TermProxyTicket.fromJson(JsonMap j) => TermProxyTicket(
    port: asInt(j['port']) ?? 0,
    ticket: asString(j['ticket']) ?? '',
    user: asString(j['user']) ?? '',
    upid: asString(j['upid']),
    password: asString(j['password']),
  );

  final int port;
  final String ticket;

  /// User (or API token id) the ticket was issued for.
  final String user;
  final String? upid;

  /// Random password of a graphical console, where Proxmox supports it.
  final String? password;
}

/// Framing of Proxmox's `termproxy` protocol, spoken over `vncwebsocket`
/// (same protocol as the web UI's xterm.js console):
///
/// 1. client → `<user>:<ticket>\n`
/// 2. server → `OK`, then raw terminal output
/// 3. client → `0:<byte length>:<data>` (input), `1:<cols>:<rows>:` (resize),
///    `2` every 30 s (keep-alive)
abstract final class TermProxyProtocol {
  static const keepAliveInterval = Duration(seconds: 30);
  static const keepAlive = '2';
  static const accepted = 'OK';

  static String login(String user, String ticket) => '$user:$ticket\n';

  static List<int> input(String data) {
    final bytes = utf8.encode(data);
    return [...utf8.encode('0:${bytes.length}:'), ...bytes];
  }

  static String resize(int cols, int rows) => '1:$cols:$rows:';
}
