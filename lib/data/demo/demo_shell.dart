import 'dart:async';

import '../../core/proxmox/proxmox.dart';
import '../repository.dart';
import '../terminal_output.dart';
import 'demo_data.dart';
import 'demo_systems.dart';

/// A tiny simulated shell so the terminal can be tried in demo mode.
///
/// Implements just enough line discipline (echo, backspace, Ctrl+C/D/L,
/// ignored escape sequences) and a handful of read-only commands. It never
/// touches the device.
final class DemoShellSession implements TerminalSession {
  DemoShellSession({
    required this.hostname,
    required this.isNode,
    required this._guests,
    DateTime Function()? clock,
    this.system,
    this.silentUntilEnter = false,
    this.directory,
    this.entries,
  }) : _clock = clock ?? DateTime.now {
    if (!silentUntilEnter) scheduleMicrotask(_greet);
  }

  /// Behaves like a container whose getty printed its login prompt before
  /// the console was attached: nothing shows until the first Enter.
  final bool silentUntilEnter;
  bool _awake = false;

  void _greet() {
    _awake = true;
    _emit(
      'GATGET Node demo shell – simulated, nothing is executed.\r\n'
      "Type 'help' to see available commands.\r\n\r\n",
    );
    _prompt();
  }

  final String hostname;

  /// Where it started; the home directory without it.
  final String? directory;

  /// What lies in [directory].
  final List<String>? entries;
  final bool isNode;

  /// Reacts to the commands of the guided release upgrade.
  final DemoSystem? system;
  final List<Guest> Function() _guests;
  final DateTime Function() _clock;
  final _out = TerminalOutput();
  final _done = Completer<void>();
  final _line = StringBuffer();
  String _escape = '';

  @override
  Stream<String> get output => _out.stream;

  @override
  Future<void> get done => _done.future;

  @override
  bool get confirmed => true;

  @override
  bool get lostConnection => false;

  @override
  void checkAlive() {}

  void _emit(String s) {
    if (!_out.isClosed) _out.add(s);
  }

  void _prompt() => _emit('\x1b[1;32mroot@$hostname\x1b[0m:\x1b[1;34m${directory ?? '~'}\x1b[0m# ');

  @override
  void write(String data) {
    if (!_awake) {
      // A sleeping getty answers Enter with a fresh login prompt; the demo
      // then logs in on its own.
      if (data.contains('\r') || data.contains('\n')) {
        _emit(
          '\r\n${system?.os.displayName ?? 'Debian GNU/Linux 12'} $hostname tty1\r\n\r\n$hostname login: root (demo: automatic)\r\n\r\n',
        );
        _greet();
      }
      return;
    }
    for (final rune in data.runes) {
      final ch = String.fromCharCode(rune);
      if (_escape.isNotEmpty) {
        _escape += ch;
        // CSI sequences end with a letter or '~'.
        if (_escape.length > 1 && RegExp(r'[A-Za-z~]').hasMatch(ch) || _escape.length > 8) {
          _escape = '';
        }
        continue;
      }
      switch (rune) {
        case 0x1b:
          _escape = ch;
        case 0x0d:
        case 0x0a:
          _emit('\r\n');
          final cmd = _line.toString().trim();
          _line.clear();
          if (_execute(cmd)) _prompt();
        case 0x7f:
        case 0x08:
          if (_line.isNotEmpty) {
            final s = _line.toString();
            _line
              ..clear()
              ..write(s.substring(0, s.length - 1));
            _emit('\b \b');
          }
        case 0x03:
          _line.clear();
          _emit('^C\r\n');
          _prompt();
        case 0x04:
          if (_line.isEmpty) {
            _emit('logout\r\n');
            unawaited(close());
          }
        case 0x0c:
          _emit('\x1b[2J\x1b[H');
          _prompt();
          _emit(_line.toString());
        case 0x09:
          break;
        default:
          if (rune >= 0x20) {
            _line.write(ch);
            _emit(ch);
          }
      }
    }
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  /// Returns false if the session ended.
  bool _execute(String cmd) {
    if (cmd.isEmpty) return true;
    final now = _clock();
    if (system?.execute(cmd, now) case final output?) {
      _emit(output.replaceAll('\n', '\r\n'));
      return true;
    }
    final parts = cmd.split(RegExp(r'\s+'));
    final out = StringBuffer();
    switch (parts.first) {
      case 'help':
        out.writeln('Available: uptime, df -h, free -h, ls, pwd, whoami, hostname,');
        out.writeln('           date, uname -a, ip a, cat /etc/os-release, echo,');
        out.writeln('           clear, exit${isNode ? ', pct list, qm list, pveversion' : ''}');
      case 'uptime':
        final up = DemoData.nodeUptime;
        out.writeln(
          ' ${_two(now.hour)}:${_two(now.minute)}:${_two(now.second)} up '
          '${up.inDays} days, ${up.inHours % 24}:${_two(up.inMinutes % 60)},  2 users,  '
          'load average: 0.06, 0.08, 0.05',
        );
      case 'df':
        out.writeln('Filesystem      Size  Used Avail Use% Mounted on');
        if (isNode) {
          out.writeln('rpool/ROOT/pve-1   94G   13G   81G  14% /');
          out.writeln('rpool              1.4T  128K  1.4T   1% /rpool');
          out.writeln('//nas/backup      8.0T  3.4T  4.6T  43% /mnt/pve/nas-backup');
        } else {
          out.writeln('rpool/data/subvol 8.0G  3.2G  4.9G  40% /');
          out.writeln('none              492K  4.0K  488K   1% /dev');
          out.writeln('tmpfs              32G     0   32G   0% /dev/shm');
          out.writeln('tmpfs              13G  132K   13G   1% /run');
        }
      case 'free':
        out.writeln('               total        used        free      shared  buff/cache   available');
        if (isNode) {
          out.writeln('Mem:            62Gi        26Gi        30Gi       128Mi       6.2Gi        36Gi');
          out.writeln('Swap:          8.0Gi          0B       8.0Gi');
        } else {
          out.writeln('Mem:           1.0Gi       420Mi       512Mi       4.0Mi        92Mi       604Mi');
          out.writeln('Swap:          512Mi          0B       512Mi');
        }
      case 'ls':
        out.writeln(
          entries?.join('  ') ?? (isNode ? 'backup.sh  iso  notes.txt' : 'data  docker-compose.yml  notes.txt'),
        );
      case 'pwd':
        out.writeln(directory ?? '/root');
      case 'whoami':
        out.writeln('root');
      case 'hostname':
        out.writeln(hostname);
      case 'date':
        out.writeln(now.toUtc().toIso8601String());
      case 'uname':
        out.writeln('Linux $hostname ${DemoData.kernel} #1 SMP PREEMPT_DYNAMIC x86_64 GNU/Linux');
      case 'ip':
        out.writeln('1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536');
        out.writeln('    inet 127.0.0.1/8 scope host lo');
        out.writeln('2: ${isNode ? 'vmbr0' : 'eth0'}: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500');
        out.writeln('    inet ${_ipFor(hostname)}/24 brd 192.168.178.255 scope global');
      case 'cat':
        if (parts.length > 1 && parts[1] == '/etc/os-release') {
          final os = system?.os;
          out.writeln('PRETTY_NAME="${os?.displayName ?? 'Debian GNU/Linux 13 (trixie)'}"');
          out.writeln('VERSION_ID="${os?.version ?? '13'}"');
          out.writeln('ID=${os?.id ?? 'debian'}');
        } else {
          out.writeln('cat: ${parts.length > 1 ? parts[1] : ''}: Permission denied (demo)');
        }
      case 'echo':
        out.writeln(parts.skip(1).join(' '));
      case 'clear':
        _emit('\x1b[2J\x1b[H');
        return true;
      case 'exit':
      case 'logout':
        _emit('logout\r\n');
        unawaited(close());
        return false;
      case 'pct' when isNode:
        out.writeln('VMID       Status     Lock         Name');
        for (final g in _guests().where((g) => g.type == GuestType.lxc)) {
          out.writeln(
            '${g.vmid.toString().padRight(10)} ${(g.isRunning ? 'running' : 'stopped').padRight(10)}'
            '              ${g.name.toLowerCase()}',
          );
        }
      case 'qm' when isNode:
        out.writeln('      VMID NAME                 STATUS     MEM(MB)');
        for (final g in _guests().where((g) => g.type == GuestType.qemu)) {
          out.writeln(
            '${g.vmid.toString().padLeft(10)} ${g.name.padRight(20)} '
            '${(g.isRunning ? 'running' : 'stopped').padRight(10)} ${g.maxmem ~/ (1024 * 1024)}',
          );
        }
      case 'pveversion' when isNode:
        out.writeln(DemoData.pveVersion);
      default:
        out.writeln('bash: ${parts.first}: command not found');
    }
    _emit(out.toString().replaceAll('\n', '\r\n'));
    return true;
  }

  String _ipFor(String host) {
    if (isNode) return '192.168.178.2';
    for (final spec in DemoData.guests) {
      if (spec.name.toLowerCase() == host) return spec.ip ?? '192.168.178.99';
    }
    return '192.168.178.99';
  }

  @override
  void resize(int cols, int rows) {}

  @override
  Future<void> close() async {
    if (!_done.isCompleted) _done.complete();
    _out.close();
  }
}
