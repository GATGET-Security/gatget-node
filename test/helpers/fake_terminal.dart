import 'dart:async';
import 'dart:convert';

import 'package:gatget_node/data/repository.dart';

/// A terminal whose other side follows a script.
class FakeTerminal implements TerminalSession {
  FakeTerminal({this.greeting = 'root@pve:~# ', this.shell = true, this.onRequest});

  final String greeting;

  /// Whether someone answers the probe.
  final bool shell;
  final void Function(FakeTerminal t, String command, String input)? onRequest;
  final typed = <String>[];
  final _out = StreamController<String>();
  final _done = Completer<void>();
  String word = '';
  var _buffer = '';
  bool closed = false;

  void send(String s) => _out.add(s);
  void drop() {
    _done.complete();
    unawaited(_out.close());
  }

  /// Like the program on the other side: `base64`, `cat -n`, end marker.
  List<String> answerLines(String stdout, {int code = 0}) {
    final data = base64.encode(utf8.encode('$stdout\n$code'));
    final lines = [
      for (var i = 0; i < data.length; i += 76) data.substring(i, i + 76 < data.length ? i + 76 : data.length),
      '.',
    ];
    return [for (final (i, l) in lines.indexed) '$word o ${'${i + 1}'.padLeft(6)}\t$l\n', '$word e \n', '$word z\n'];
  }

  void answer(String stdout, {int code = 0}) => answerLines(stdout, code: code).forEach(send);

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
  @override
  void resize(int cols, int rows) => send(greeting);

  @override
  void write(String data) {
    typed.add(data);
    if (data.contains('exec env')) {
      word = RegExp('W=([0-9a-f]{16})').firstMatch(data)![1]!;
      return send('\r\n$word r\n');
    }
    if (data.contains('printf')) {
      send(data);
      if (shell) send('\r\n${RegExp("'([0-9a-f]{8})'").allMatches(data).map((m) => m[1]).join()}\r\n');
      return;
    }
    _buffer += data;
    final m = RegExp(r'^(\d+) [0-9a-f]{64}\n').firstMatch(_buffer);
    if (m == null || _buffer.length < m.end + int.parse(m[1]!)) return;
    final text = utf8.decode(base64.decode(_buffer.substring(m.end)));
    _buffer = '';
    final cut = text.indexOf('\n');
    onRequest?.call(this, text.substring(0, cut), text.substring(cut + 1));
  }

  @override
  Future<void> close() async {
    closed = true;
    if (!_done.isCompleted) _done.complete();
  }
}
