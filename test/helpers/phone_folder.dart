import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// FolderBridge.kt with a directory of this computer behind it: the same
/// calls, answers and errors.
final class PhoneFolder {
  PhoneFolder(this.root);
  final Directory root;
  static const tree = 'content://com.android.externalstorage.documents/tree/primary%3Ax';

  final held = {tree};
  final open = <int, (RandomAccessFile, int)>{};
  var _next = 1;
  final calls = <String>[];

  /// The code Android answers a method with.
  final failing = <String, String>{};

  Never _problem(String code) => throw PlatformException(code: code);
  String _at(String path) => '${root.path}$path';

  Map<String, Object?>? _find(String path) {
    final s = FileStat.statSync(_at(path));
    if (s.type == FileSystemEntityType.notFound) return null;
    return {
      'name': path.split('/').last,
      'directory': s.type == FileSystemEntityType.directory,
      'size': s.size,
      'modified': s.modified.millisecondsSinceEpoch,
    };
  }

  Future<Object?> handle(MethodCall call) async {
    final a = (call.arguments as Map?) ?? const {};
    calls.add(call.method);
    if (failing[call.method] case final code?) _problem(code);
    if (a['tree'] != null && call.method != 'release' && !held.contains(a['tree'])) _problem('gone');
    String path([String n = 'path']) => a[n] as String;
    (RandomAccessFile, int) h() => open[a['id']] ?? _problem('closed');
    switch (call.method) {
      case 'folders':
        return held.toList();
      case 'release':
        held.remove(a['tree']);
      case 'stat':
        return _find(path()) ?? _problem('notFound');
      case 'list':
        final base = path() == '/' ? '' : path();
        return [
          for (final e in Directory(_at(path())).listSync())
            _find('$base/${e.uri.pathSegments.lastWhere((s) => s.isNotEmpty)}'),
        ];
      case 'create':
        if (_find(path()) != null) _problem('exists');
        a['directory'] == true ? Directory(_at(path())).createSync() : File(_at(path())).createSync();
      case 'rename':
        if (_find(path('to')) != null) _problem('exists');
        (_find(path('from')) ?? _problem('notFound'))['directory'] == true
            ? Directory(_at(path('from'))).renameSync(_at(path('to')))
            : File(_at(path('from'))).renameSync(_at(path('to')));
      case 'delete':
        final directory = a['directory'] == true;
        if ((_find(path()) ?? _problem('notFound'))['directory'] != directory) _problem('changed');
        if (directory && Directory(_at(path())).listSync().isNotEmpty) _problem('notEmpty');
        directory ? Directory(_at(path())).deleteSync() : File(_at(path())).deleteSync();
      case 'space':
        return {'total': 1 << 36, 'free': 1 << 35};
      case 'open':
        if (_find(path()) == null) _problem('notFound');
        final file = File(_at(path())).openSync(mode: a['write'] == true ? FileMode.append : FileMode.read);
        open[_next] = (file, a['offset'] as int? ?? 0);
        return _next++;
      case 'read':
        final (file, at) = h();
        final bytes = File(file.path).openSync();
        try {
          bytes.setPositionSync(a['at'] as int? ?? at);
          final chunk = bytes.readSync(a['max'] as int);
          if (a['at'] == null) open[a['id'] as int] = (file, at + chunk.length);
          return chunk;
        } finally {
          bytes.closeSync();
        }
      case 'write':
        final (file, at) = h();
        final bytes = a['bytes'] as Uint8List;
        file
          ..setPositionSync(at)
          ..writeFromSync(bytes);
        open[a['id'] as int] = (file, at + bytes.length);
      case 'seek':
        open[a['id'] as int] = (h().$1, a['offset'] as int);
      case 'setSize':
        h().$1.truncateSync(a['size'] as int);
      case 'sync':
        h().$1.flushSync();
      case 'fstat':
        return _find(h().$1.path.substring(root.path.length));
      case 'close':
        open.remove(a['id'])?.$1.closeSync();
      default:
        throw MissingPluginException();
    }
    return null;
  }

  static const _channel = MethodChannel('dev.gatget.node/folders');
  static final _messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void install() => _messenger.setMockMethodCallHandler(_channel, handle);
  static void uninstall() => _messenger.setMockMethodCallHandler(_channel, null);
}
