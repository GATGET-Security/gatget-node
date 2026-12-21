import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';
import 'package:gatget_node/data/diagnostics/error_summary.dart';
import 'package:gatget_node/data/ssh/ssh_host.dart';

void main() {
  test('keeps only allowlisted fields, never the message', () {
    const leaky = 'pve.example.invalid 10.0.0.5 root@pam secret-ish /etc/pve/qemu-server/100.conf';
    final cases = <Object, String>{
      const ProxmoxApiException(leaky, statusCode: 500, fieldErrors: {'vmid': leaky, 'Bad Key!': 'x'}):
          'ProxmoxApiException(status=500, fields=vmid)',
      const ProxmoxConnectionException(leaky, isTimeout: true): 'ProxmoxConnectionException(timeout=true)',
      const ProxmoxAuthException(leaky): 'ProxmoxAuthException',
      const ProxmoxPermissionException(leaky): 'ProxmoxPermissionException',
      const ProxmoxProtocolException(leaky): 'ProxmoxProtocolException',
      const ProxmoxCertificateException(leaky, pinnedFingerprint: 'AA'): 'ProxmoxCertificateException(pinned=true)',
      const SshException(SshFailure.authFailed, leaky): 'SshException(kind=authFailed)',
      const SocketException(leaky, osError: OSError(leaky, 111)): 'SocketException(os=111)',
      const HandshakeException(leaky): 'HandshakeException',
      TimeoutException(leaky): 'TimeoutException',
      const HttpException(leaky): 'HttpException',
      const FormatException(leaky): 'FormatException',
      StateError(leaky): 'StateError',
      Exception(leaky): '_Exception',
    };
    cases.forEach((error, expected) {
      final text = describeError(error);
      expect(text, expected);
      for (final word in ['example', '10.0.0.5', 'root', 'secret', '/etc']) {
        expect(text, isNot(contains(word)));
      }
    });
  });

  test('type errors keep only type names', () {
    Object? caught;
    try {
      final Object value = 'text';
      // ignore: unused_local_variable
      final n = value as int;
    } on TypeError catch (e) {
      caught = e;
    }
    expect(describeError(caught!), "TypeError(detail=type 'String' is not a subtype of type 'int')");
  });
}
