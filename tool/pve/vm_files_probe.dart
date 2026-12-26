// What the QEMU guest agent can do for the files of a VM, measured
// (docs/research/vm-files.md). An experiment, not a part of the app: it runs
// against the disposable VM of disposable_pve.sh and nothing else.
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:gatget_node/core/proxmox/json.dart';
import 'package:gatget_node/core/proxmox/proxmox.dart';

/// One request of SFTP version 3, with its length in front.
Uint8List _packet(int type, List<List<int>> parts) {
  final body = [type, for (final p in parts) ...p];
  return Uint8List.fromList([..._u32(body.length), ...body]);
}

List<int> _u32(int v) => [v >> 24 & 255, v >> 16 & 255, v >> 8 & 255, v & 255];
List<int> _u64(int v) => [..._u32(v >> 32), ..._u32(v & 0xffffffff)];
List<int> _str(List<int> b) => [..._u32(b.length), ...b];
List<int> _text(String s) => _str(utf8.encode(s));

/// An answer: its type, the number of its request, and the rest.
typedef _Reply = ({int type, int id, Uint8List body});

List<_Reply> _replies(Uint8List all) {
  final out = <_Reply>[];
  final data = ByteData.sublistView(all);
  for (var at = 0; at + 9 <= all.length;) {
    final length = data.getUint32(at);
    if (at + 4 + length > all.length) break;
    out.add((type: all[at + 4], id: data.getUint32(at + 5), body: Uint8List.sublistView(all, at + 9, at + 4 + length)));
    at += 4 + length;
  }
  return out;
}

Uint8List _handle(_Reply r) {
  if (r.type != 102) throw StateError('no handle: type ${r.type}, ${r.body}');
  return Uint8List.sublistView(r.body, 4);
}

/// Keeps `sftp-server` alive between the calls: two pipes in a directory only
/// root can enter. Ends by itself two minutes after the last step.
const _start = r'''
umask 077
d=/run/gatget-probe-$1
mkdir "$d" && cd "$d" && mkfifo in out && : >alive || exit 90
for p in /usr/lib/openssh/sftp-server /usr/libexec/openssh/sftp-server /usr/lib/ssh/sftp-server; do
  [ -x "$p" ] && s=$p
done
[ -n "$s" ] || exit 84
setsid /bin/sh -c '
  exec 3<>in 4<>out
  "$1" <&3 >&4 2>/dev/null 3>&- 4>&- &
  child=$!
  while [ -e alive ] && [ -n "$(find alive -mmin -2 2>/dev/null)" ] && kill -0 $child 2>/dev/null; do sleep 2; done
  kill $child 2>/dev/null
  rm -f in out alive; cd /; rmdir "$2"
' sh "$s" "$d" </dev/null >/dev/null 2>&1 &
''';

/// One step: hands over the requests and waits for as many answers.
const _step = r'''
use strict; use Fcntl; use IO::Select;
# Minimal systems have no MIME::Base64.
sub dec { my $b = shift; my $o = ""; $b =~ tr#A-Za-z0-9+/##cd; $b =~ tr#A-Za-z0-9+/# -_#;
  $o .= unpack("u", chr(32 + int(length($1) * 3 / 4)) . $1) while $b =~ /(.{1,60})/gs; $o }
sub enc { my $t = ""; while ($_[0] =~ /(.{1,45})/gs) { $t .= substr(pack("u", $1), 1); chop $t; }
  $t =~ tr#` -_#AA-Za-z0-9+/#; my $p = (3 - length($_[0]) % 3) % 3; $t =~ s/.{$p}$/"=" x $p/e if $p; $t }
my ($d, $want) = @ARGV; chdir $d or exit 91; utime undef, undef, "alive";
local $/; my $in = dec(<STDIN>); $/ = "\n";
sysopen(my $w, "in", O_RDWR | O_NONBLOCK) or exit 92; sysopen(my $r, "out", O_RDWR | O_NONBLOCK) or exit 93;
my ($out, $at, $n, $sr, $sw, $end) = ("", 0, 0, IO::Select->new($r), IO::Select->new($w), time + 30);
while ($n < $want && time < $end) {
  my ($can, $may) = IO::Select->select($sr, length($in) ? $sw : undef, undef, 1);
  if ($may && @$may) { my $k = syswrite($w, $in, 65536); substr($in, 0, $k) = "" if $k; }
  if ($can && @$can) { sysread($r, $out, 262144, length $out); }
  while (length($out) >= $at + 4 && length($out) >= $at + 4 + unpack("N", substr($out, $at, 4))) {
    $at += 4 + unpack("N", substr($out, $at, 4)); $n++;
  }
}
print enc($out); exit($n < $want ? 94 : 0);
''';

final class _Agent {
  _Agent(this.client, this.vm);
  final ProxmoxClient client;
  final GuestRef vm;
  int polls = 0;

  Future<AgentExecStatus> run(List<String> command, {String? input, int waitMs = 40}) async {
    final pid = await client.agentExec(vm, command, input: input);
    final end = DateTime.now().add(const Duration(seconds: 90));
    while (true) {
      polls++;
      final s = await client.agentExecStatus(vm, pid);
      if (s.exited) return s;
      if (DateTime.now().isAfter(end)) throw StateError('timeout');
      await Future<void>.delayed(Duration(milliseconds: waitMs));
    }
  }

  Future<AgentExecStatus> shell(String script, {String? input, List<String> args = const []}) =>
      run(['/bin/sh', '-c', script, 'sh', ...args], input: input);
}

/// `sftp-server` that stays, seen from here.
final class _Session {
  _Session(this.agent) : id = List.generate(16, (_) => Random.secure().nextInt(16).toRadixString(16)).join();
  final _Agent agent;
  final String id;
  int _next = 1;
  int steps = 0;

  Future<void> open() async {
    final s = await agent.shell(_start, args: [id]);
    if (s.exitCode != 0) throw StateError('start: ${s.exitCode} ${s.stderr}');
    await _exchange([
      _packet(1, [_u32(3)]),
    ]);
  }

  Uint8List request(int type, List<List<int>> parts) => _packet(type, [_u32(_next++), ...parts]);

  Future<List<_Reply>> _exchange(List<Uint8List> packets) async {
    steps++;
    final s = await agent.run([
      '/usr/bin/perl',
      '-e',
      _step,
      '/run/gatget-probe-$id',
      '${packets.length}',
    ], input: base64.encode([for (final p in packets) ...p]));
    if (s.exitCode != 0) throw StateError('step: ${s.exitCode} ${s.stderr}');
    return _replies(base64.decode(s.stdout));
  }

  Future<List<_Reply>> ask(List<Uint8List> packets) => _exchange(packets);

  Future<int> list(String path) async {
    final h = _handle(
      (await ask([
        request(11, [_text(path)]),
      ])).single,
    );
    var n = 0;
    for (var end = false; !end;) {
      for (final r in await ask([
        for (var i = 0; i < 16; i++) request(12, [_str(h)]),
      ])) {
        if (r.type == 104) {
          n += ByteData.sublistView(r.body).getUint32(0);
        } else {
          end = true;
        }
      }
    }
    await ask([
      request(4, [_str(h)]),
    ]);
    return n;
  }

  Future<Uint8List> read(String path, int size, {int batch = 16}) async {
    const chunk = 32 * 1024;
    final h = _handle(
      (await ask([
        request(3, [_text(path), _u32(1), _u32(0)]),
      ])).single,
    );
    final out = BytesBuilder(copy: false);
    while (out.length < size) {
      final from = out.length;
      final count = min(batch, ((size - from) / chunk).ceil());
      final got = await ask([
        for (var i = 0; i < count; i++) request(5, [_str(h), _u64(from + i * chunk), _u32(chunk)]),
      ]);
      for (final r in got..sort((a, b) => a.id.compareTo(b.id))) {
        if (r.type != 103) throw StateError('read: type ${r.type}');
        out.add(Uint8List.sublistView(r.body, 4));
      }
    }
    await ask([
      request(4, [_str(h)]),
    ]);
    return out.takeBytes();
  }

  Future<void> write(String path, Uint8List data, {int perStep = 44 * 1024}) async {
    // Write, create, only if it is not there.
    final h = _handle(
      (await ask([
        request(3, [_text(path), _u32(2 | 8 | 32), _u32(0)]),
      ])).single,
    );
    for (var at = 0; at < data.length; at += perStep) {
      final part = Uint8List.sublistView(data, at, min(at + perStep, data.length));
      final r = (await ask([
        request(6, [_str(h), _u64(at), _str(part)]),
      ])).single;
      if (r.type != 101 || ByteData.sublistView(r.body).getUint32(0) != 0) throw StateError('write: ${r.body}');
    }
    await ask([
      request(4, [_str(h)]),
    ]);
  }

  Future<void> close() => agent.shell(r'rm -f "/run/gatget-probe-$1/alive"', args: [id]);
}

/// Measures and says what it found; [say] prints one line.
Future<void> probeVmFiles(ProxmoxClient client, GuestRef vm, void Function(String) say) async {
  final agent = _Agent(client, vm);
  String ms(Stopwatch w, [int n = 1]) => '${(w.elapsedMilliseconds / n).toStringAsFixed(0)} ms';
  String speed(int bytes, Stopwatch w) => '${(bytes / 1024 / max(1, w.elapsedMilliseconds) * 1000).round()} KiB/s';
  Future<void> attempt(String what, Future<String> Function() f) async {
    try {
      say('$what: ${await f()}');
    } on Object catch (e) {
      say('$what: FAILED ${'$e'.replaceAll('\n', ' ')}');
    }
  }

  final all = Uint8List.fromList(List.generate(256, (i) => i));
  await attempt('all bytes, input as text', () async {
    final s = await agent.run(['/usr/bin/od', '-An', '-v', '-tx1'], input: String.fromCharCodes(all));
    final got = s.stdout.split(RegExp(r'\s+')).where((x) => x.isNotEmpty).toList();
    return '${got.length} bytes arrived, first ones after 7f: ${got.skip(128).take(6).join(' ')}';
  });
  await attempt('all bytes, output as text', () async {
    final s = await agent.run(['/usr/bin/base64', '-d'], input: base64.encode(all));
    final c = s.stdout.codeUnits;
    return '${c.length} units, unchanged: ${c.length == 256 && Iterable<int>.generate(256).every((i) => c[i] == i)}';
  });
  await attempt('text with umlauts, output', () async {
    final s = await agent.run(['/usr/bin/printf', r'\303\244']);
    return '${s.stdout.codeUnits}';
  });

  await attempt('nothing, 20 times', () async {
    agent.polls = 0;
    final w = Stopwatch()..start();
    for (var i = 0; i < 20; i++) {
      await agent.run(['/bin/true']);
    }
    return '${ms(w, 20)} each, ${agent.polls / 20} looks';
  });

  for (final kib in [16, 48, 64, 65, 256, 1024, 1500]) {
    await attempt('input of $kib KiB', () async {
      final w = Stopwatch()..start();
      final s = await agent.run(['/usr/bin/wc', '-c'], input: 'a' * (kib * 1024));
      return '${s.stdout.trim()} bytes in ${ms(w)}';
    });
  }
  await attempt('answer asked for twice', () async {
    final pid = await client.agentExec(vm, ['/bin/echo', 'x']);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final first = await client.agentExecStatus(vm, pid);
    try {
      return 'first ${first.exited}, second ${(await client.agentExecStatus(vm, pid)).exited}';
    } on ProxmoxException catch (e) {
      return 'first ${first.exited}, then gone: $e';
    }
  });
  await attempt('8 at once', () async {
    final w = Stopwatch()..start();
    final r = await Future.wait([
      for (var i = 0; i < 8; i++)
        agent.run(['/bin/echo', '$i']).then((s) => s.stdout.trim() == '$i', onError: (Object e) => false),
    ]);
    return '${r.where((x) => x).length} right in ${ms(w)}';
  });
  // The way the investigation proposed: everything in one call.
  final batch = base64.encode([
    ..._packet(1, [_u32(3)]),
    ..._packet(11, [_u32(1), _text('/etc')]),
    for (var i = 0; i < 6; i++) ..._packet(12, [_u32(2 + i), _str(_u32(0))]),
  ]);
  const server = '/usr/lib/openssh/sftp-server';
  for (final (name, feed) in [('input closed', 'base64 -d'), ('input held for 1 s', '{ base64 -d; sleep 1; }')]) {
    await attempt('one batch of 8 requests, $name, 5 times', () async {
      final counts = <int>[];
      for (var i = 0; i < 5; i++) {
        final s = await agent.shell('$feed | $server | base64 -w0', input: batch);
        counts.add(_replies(base64.decode(s.stdout)).length);
      }
      return 'answers $counts';
    });
  }

  // A server that stays, one call for each step.
  await agent.shell(
    'head -c 20971520 /dev/urandom >/root/probe-20m; mkdir -p /root/many; cd /root/many; '
    r'i=0; while [ $i -lt 2000 ]; do : >"file $i"; i=$((i+1)); done',
  );
  final s = _Session(agent);
  await attempt('session: start', () async {
    final w = Stopwatch()..start();
    await s.open();
    return ms(w);
  });
  for (final path in ['/etc', '/root/many', '/usr/bin']) {
    await attempt('session: list $path', () async {
      final from = s.steps;
      final w = Stopwatch()..start();
      final n = await s.list(path);
      return '$n entries, ${s.steps - from} steps, ${ms(w)}';
    });
  }
  for (final batch in [8, 16, 24, 32]) {
    await attempt('session: read 20 MiB, $batch blocks a step', () async {
      final w = Stopwatch()..start();
      final data = await s.read('/root/probe-20m', 20 * 1024 * 1024, batch: batch);
      w.stop();
      final sum = (await agent.run(['/usr/bin/sha256sum', '/root/probe-20m'])).stdout.split(' ').first;
      return '${ms(w)}, ${speed(data.length, w)}, right: ${'${crypto.sha256.convert(data)}' == sum}';
    });
  }
  await attempt('session: write 2 MiB', () async {
    final random = Random(1);
    final data = Uint8List.fromList(List.generate(2 * 1024 * 1024, (_) => random.nextInt(256)));
    final w = Stopwatch()..start();
    await s.write('/root/probe-up', data);
    w.stop();
    final sum = (await agent.run(['/usr/bin/sha256sum', '/root/probe-up'])).stdout.split(' ').first;
    return '${ms(w)}, ${speed(data.length, w)}, right: ${'${crypto.sha256.convert(data)}' == sum}';
  });
  await attempt('session: 100 small steps', () async {
    final w = Stopwatch()..start();
    for (var i = 0; i < 100; i++) {
      await s.ask([
        s.request(17, [_text('/etc/hostname')]),
      ]);
    }
    return '${ms(w, 100)} each';
  });
  await attempt('file systems frozen (as while a backup starts)', () async {
    await client.post('${vm.path}/agent/fsfreeze-freeze');
    try {
      final w = Stopwatch()..start();
      try {
        await s.ask([
          s.request(17, [_text('/etc/hostname')]),
        ]);
        return 'worked, ${ms(w)}';
      } on Object catch (e) {
        return 'refused: $e';
      }
    } finally {
      await client.post('${vm.path}/agent/fsfreeze-thaw');
    }
  });
  await attempt(
    'session: after the thaw',
    () async =>
        '${(await s.ask([
          s.request(17, [_text('/etc')]),
        ])).single.type}',
  );
  await attempt('session: closed, what is left', () async {
    await s.close();
    await Future<void>.delayed(const Duration(seconds: 5));
    return '"${(await agent.shell('ls -d /run/gatget-probe-*; pgrep -a sftp-server')).stdout.trim()}"';
  });
  await attempt('session: abandoned, what is left after 150 s', () async {
    await _Session(agent).open();
    await Future<void>.delayed(const Duration(seconds: 150));
    return '"${(await agent.shell('ls -d /run/gatget-probe-*; pgrep -a sftp-server')).stdout.trim()}"';
  });

  // What the agent itself has for files.
  for (final kib in [40, 59, 60, 61, 100]) {
    await attempt('file-write of $kib KiB', () async {
      final w = Stopwatch()..start();
      await client.post('${vm.path}/agent/file-write', body: {'file': '/root/probe-w', 'content': 'b' * (kib * 1024)});
      return ms(w);
    });
  }
  await attempt('file-write onto a link of mode 0644', () async {
    await agent.shell('cd /root; echo old >t; chown 1000:1000 t; chmod 640 t; ln -sf t probe-l');
    await client.post('${vm.path}/agent/file-write', body: {'file': '/root/probe-l', 'content': 'new'});
    return (await agent.shell('cd /root; stat -c "%N %u %a" probe-l t; cat t')).stdout.replaceAll('\n', ' | ');
  });
  await attempt('file-read of 20 MiB', () async {
    final w = Stopwatch()..start();
    final r = asMap(await client.get('${vm.path}/agent/file-read', query: {'file': '/root/probe-20m'}));
    return '${(asString(r['content']) ?? '').length} units, truncated: ${r['truncated']}, ${ms(w)}';
  });
  await attempt('who the agent is', () async => (await agent.run(['/usr/bin/id'])).stdout.trim());
  await attempt('tasks the log of Proxmox keeps of it', () async {
    final t = await client.nodeTasks(vm.node);
    return '${t.where((t) => t.type.contains('agent') || t.type.contains('exec')).length} of ${t.length}';
  });

  // Last, because it takes the agent away for a while.
  Future<String> back() async {
    final w = Stopwatch()..start();
    while (w.elapsed < const Duration(minutes: 3)) {
      try {
        await agent.run(['/bin/true']);
        return 'agent answers again after ${ms(w)}';
      } on Object {
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    return 'AGENT GONE for three minutes';
  }

  for (final kib in [1024, 1536, 2048, 3072, 4096, 8192, 17408]) {
    await attempt('output of $kib KiB', () async {
      final w = Stopwatch()..start();
      try {
        final s = await agent.run(['/usr/bin/head', '-c', '${kib * 1024}', '/dev/zero']);
        return '${s.stdout.length} bytes, truncated: ${s.truncated}, ${ms(w)}, ${speed(s.stdout.length, w)}';
      } on Object catch (e) {
        final first = ms(w);
        return 'failed after $first: $e; ${await back()}';
      }
    });
  }
}
