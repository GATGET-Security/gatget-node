import 'package:flutter_test/flutter_test.dart';
import 'package:gatget_node/core/files/files.dart';

void main() {
  test('what a system depends on is recognized, and only that', () {
    for (final p in [
      ...['/etc/passwd', '/etc/ssh/sshd_config', '/etc/ssh', '/root/.ssh/authorized_keys', '/home/a/.ssh', '/boot/x'],
      ...[
        '/etc/pve/lxc/105.conf',
        '/usr/lib/systemd/system/a.service',
        '/etc/systemd/system/b',
        '/var/lib/dpkg/status',
      ],
    ]) {
      expect(CriticalPath.matches(p), isTrue, reason: p);
    }
    for (final p in [
      ...['/', '/etc', '/root/notes.md', '/srv/etc/passwd', '/etc/passwd.d/x', '/etc/sshx', '/bootx', '/var/www/bin/a'],
      ...['/etc/nginx/nginx.conf', '/home/a/ssh'],
    ]) {
      expect(CriticalPath.matches(p), isFalse, reason: p);
    }
  });

  test('and what holds something of it', () {
    for (final p in ['/', '/etc', '/usr', '/var', '/var/lib', '/etc/docker', '/var/spool']) {
      expect(CriticalPath.contains(p), isTrue, reason: p);
    }
    for (final p in ['/srv', '/etc/ho', '/etc/hosts', '/home']) {
      expect(CriticalPath.contains(p), isFalse, reason: p);
    }
  });

  test('names and numbers of accounts', () {
    final a = Accounts.parse(
      'root:x:0:0:root:/root:/bin/sh\n#c:x:5\nbad\ntoor:x:0:0\nwww-data:x:33:33::\nno:x:-1\n7:x:9:9',
    );
    expect(a.names, {0: 'root', 33: 'www-data', 9: '7'});
    expect(a.find(' www-data '), 33);
    expect(a.find('7'), 7, reason: 'a number is a number');
    expect(a.find('1000'), 1000);
    expect(a.find('nobody'), isNull);
    for (final bad in ['', '-1', '4294967295', '99999999999', '0x1', '1 2', r'$(id)']) {
      expect(Accounts.numberOf(bad), isNull, reason: bad);
    }
    expect(Accounts.numberOf('4294967294'), 4294967294);
  });
}
