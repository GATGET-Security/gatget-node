import 'model.dart';
import 'scripts.dart';

/// Looks whether a system has an SSH server and how it is set up. Read-only:
/// it starts, enables and changes nothing.
String buildSshServerScript() => wrapScript('', r'''
kv proto 1
p=$(command -v sshd 2>/dev/null)
if [ -z "$p" ]; then
  for f in /usr/sbin/sshd /usr/local/sbin/sshd /usr/bin/sshd /run/current-system/sw/bin/sshd; do
    if [ -x "$f" ]; then p=$f; break; fi
  done
fi
if [ -n "$p" ]; then kv program openssh
elif has dropbear; then kv program dropbear
else kv program none; fi
r=0
for c in /proc/[0-9]*/comm; do
  n=$(cat "$c" 2>/dev/null)
  case "$n" in sshd|dropbear) r=1; break ;; esac
done
kv running "$r"
if has systemctl && [ -d /run/systemd/system ]; then
  sec units
  for u in ssh.service sshd.service ssh.socket sshd.socket dropbear.service; do
    e=$(systemctl is-enabled "$u" 2>/dev/null | head -n 1)
    a=$(systemctl is-active "$u" 2>/dev/null | head -n 1)
    case "$e" in ''|not-found) ;; *) printf '%s %s %s\n' "$u" "$e" "$a" | out ;; esac
  done
elif has rc-update; then
  sec units
  rc-update show 2>/dev/null | sed -n 's/^ *\(sshd\|dropbear\) *|.*[a-z].*$/\1 enabled unknown/p' | out
  kv openrc 1
fi
if [ -n "$p" ]; then
  sec config
  "$p" -T 2>/dev/null | grep -iE '^(port|passwordauthentication|kbdinteractiveauthentication|pubkeyauthentication|permitrootlogin|subsystem) ' | head -n 20 | out
fi
sec end
''');

enum SshProgram { openssh, dropbear, none, unknown }

/// How `PermitRootLogin` treats root.
enum RootLogin { allowed, keysOnly, never }

/// What [buildSshServerScript] saw. `null` means that it could not tell.
final class SshServerFacts {
  const SshServerFacts({
    required this.program,
    this.running,
    this.enabled,
    this.ports = const {},
    this.password,
    this.keys,
    this.root,
    this.sftp,
  });

  factory SshServerFacts.fromOutput(ScriptOutput o) {
    if (!o.complete) throw const FormatException('incomplete output');
    final program = SshProgram.values.where((p) => p.name == o['program']).firstOrNull ?? SshProgram.unknown;
    final units = [
      for (final line in o.section('units'))
        if (line.split(' ') case [final name, final enabled, final active]) (name: name, on: enabled, active: active),
    ];
    // A socket waits for the first visitor: no process is there before.
    final waiting = units.any((u) => u.name.endsWith('.socket') && u.active == 'active');
    final config = <String, List<String>>{};
    for (final line in o.section('config')) {
      final at = line.indexOf(' ');
      if (at > 0) config.putIfAbsent(line.substring(0, at).toLowerCase(), () => []).add(line.substring(at + 1).trim());
    }
    bool? yes(String key) => switch (config[key]?.firstOrNull?.toLowerCase()) {
      'yes' => true,
      'no' => false,
      _ => null,
    };
    final password = yes('passwordauthentication'), prompt = yes('kbdinteractiveauthentication');
    return SshServerFacts(
      program: program,
      running: o['running'] == '1' || waiting
          ? true
          : o['running'] == '0'
          ? false
          : null,
      enabled: units.isEmpty && o['openrc'] == null
          ? null
          : units.any((u) => const {'enabled', 'enabled-runtime', 'static', 'alias', 'generated'}.contains(u.on)),
      ports: {for (final p in config['port'] ?? const <String>[]) ?int.tryParse(p)},
      // Either of them asks for a password.
      password: password == null && prompt == null ? null : (password ?? false) || (prompt ?? false),
      keys: yes('pubkeyauthentication'),
      root: switch (config['permitrootlogin']?.firstOrNull?.toLowerCase()) {
        'yes' => RootLogin.allowed,
        'no' => RootLogin.never,
        'prohibit-password' || 'without-password' || 'forced-commands-only' => RootLogin.keysOnly,
        _ => null,
      },
      sftp: config.isEmpty ? null : (config['subsystem'] ?? const []).any((s) => s.toLowerCase().startsWith('sftp ')),
    );
  }

  final SshProgram program;
  final bool? running;

  /// Whether it starts with the system.
  final bool? enabled;
  final Set<int> ports;
  final bool? password;
  final bool? keys;
  final RootLogin? root;
  final bool? sftp;
}
