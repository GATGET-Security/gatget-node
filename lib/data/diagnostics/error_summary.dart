import 'dart:async';
import 'dart:io';

import '../../core/proxmox/proxmox.dart';
import '../files/share_exception.dart';
import '../ssh/ssh_host.dart';

/// Describes [error] for the diagnostics log with explicitly allowed,
/// technical fields only: the error type plus things like an HTTP status,
/// an OS error number or a stable failure kind.
///
/// Free-form messages are never included. They can carry server replies,
/// host names, paths, user names or shell output, and no filter reliably
/// catches all of those.
String describeError(Object error) {
  final fields = <String, Object>{};
  final String type;
  switch (error) {
    case ProxmoxConnectionException(:final isTimeout):
      type = 'ProxmoxConnectionException';
      if (isTimeout) fields['timeout'] = true;
    case ProxmoxCertificateException(:final presented, :final pinnedFingerprint):
      type = 'ProxmoxCertificateException';
      fields['pinned'] = pinnedFingerprint != null;
      if (presented != null) {
        fields['selfSigned'] = presented.isSelfSigned;
        if (presented.isExpired(DateTime.now())) fields['expired'] = true;
      }
    case ProxmoxAuthException():
      type = 'ProxmoxAuthException';
    case ProxmoxPermissionException():
      type = 'ProxmoxPermissionException';
    case ProxmoxApiException(:final statusCode, :final fieldErrors):
      type = 'ProxmoxApiException';
      fields['status'] = statusCode;
      final names = fieldErrors.keys.where(_apiName.hasMatch).toList()..sort();
      if (names.isNotEmpty) fields['fields'] = names.take(8).join('|');
    case ProxmoxProtocolException():
      type = 'ProxmoxProtocolException';
    case SshException(:final kind):
      type = 'SshException';
      fields['kind'] = kind.name;
    case ShareException(:final kind):
      type = 'ShareException';
      fields['kind'] = kind.name;
    case SocketException(:final osError):
      type = 'SocketException';
      if (osError != null) fields['os'] = osError.errorCode;
    case TlsException(:final osError):
      type = error is HandshakeException ? 'HandshakeException' : 'TlsException';
      if (osError != null) fields['os'] = osError.errorCode;
    case TimeoutException():
      type = 'TimeoutException';
    case HttpException():
      type = 'HttpException';
    case WebSocketException():
      type = 'WebSocketException';
    case FormatException():
      type = 'FormatException';
    case TypeError():
      type = 'TypeError';
      final m = _typeMessage.firstMatch('$error');
      if (m != null) fields['detail'] = m[0]!;
    default:
      type = _typeName(error);
  }
  if (fields.isEmpty) return type;
  return '$type(${fields.entries.map((e) => '${e.key}=${e.value}').join(', ')})';
}

/// Proxmox parameter names such as `vmid` or `prune-backups`.
final _apiName = RegExp(r'^[a-z][a-z0-9_-]{0,31}$');

/// Type errors name only types (`type 'Null' is not a subtype of type
/// 'String'`) or the null-check operator: safe to keep.
final _typeMessage = RegExp(
  r"^(Null check operator used on a null value|type '[\w<>?, ]{1,60}' is not a subtype of type '[\w<>?, ]{1,60}')",
);

/// The runtime type, reduced to identifier characters (class names are
/// code, not data).
String _typeName(Object error) {
  final name = error.runtimeType.toString().replaceAll(RegExp(r'[^\w<>, ]'), '');
  if (name.isEmpty) return 'Error';
  return name.length > 60 ? name.substring(0, 60) : name;
}
