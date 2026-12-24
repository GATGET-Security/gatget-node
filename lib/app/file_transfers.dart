import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/demo/demo_device_files.dart';
import '../data/files/device_files.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import 'file_connections.dart';
import 'ssh_providers.dart';

final deviceFilesProvider = Provider<DeviceFiles>(
  (ref) => ref.watch(demoModeProvider) ? const DemoDeviceFiles() : const PlatformDeviceFiles(),
);

enum TransferKind { upload, download, copy }

enum TransferStatus {
  waiting,
  running,

  /// The connection broke; what is there already is kept.
  interrupted,
  done,
  failed,
  cancelled;

  bool get isActive => this == waiting || this == running;
  bool get isOver => this == done || this == failed || this == cancelled;
}

/// One upload, download or copy the user started.
final class Transfer {
  Transfer._(this.id, this.host, this.kind, this.name, this.place, this._job);

  final int id;
  final SshHost host;
  final TransferKind kind;
  final String name;

  /// The remote directory it comes from or goes to.
  final String place;
  final _Job _job;

  TransferStatus status = TransferStatus.waiting;

  /// `null` while unknown.
  int? total;
  int bytes = 0;
  Object? error;

  /// Special files that were left out.
  int skipped = 0;

  /// The source changed while it was read.
  bool sourceChanged = false;

  /// Averaged over the last seconds.
  double speed = 0;
  final _cancel = CancelToken();
  final _samples = <(DateTime, int)>[];

  double? get progress => total == null || total == 0 ? null : (bytes / total!).clamp(0, 1).toDouble();

  void _advance(int now) {
    bytes = now;
    final t = DateTime.now();
    _samples.add((t, now));
    while (_samples.length > 2 && t.difference(_samples.first.$1) > const Duration(seconds: 4)) {
      _samples.removeAt(0);
    }
    final span = t.difference(_samples.first.$1).inMilliseconds;
    if (span > 200) speed = max(0, (now - _samples.first.$2) * 1000 / span);
  }
}

/// A step that can continue where it was interrupted, or not at all.
abstract class _Job {
  bool get resumable;
  Future<void> run(FileOperations ops, DeviceFiles device, Transfer t, void Function() changed);

  /// Removes what an ended attempt left on the phone.
  Future<void> discard(DeviceFiles device) async {}

  /// What the running attempt has on the server.
  HiddenFiles? hidden;

  /// Told about each hidden file as soon as it is there: until the transfer
  /// is over, nobody else may tidy it away.
  void Function(String? former, String now)? onTemporary;
}

final class _Upload extends _Job {
  _Upload(this.file, this.target, {required this.overwrite});
  final DeviceFile file;
  final String target;
  final bool overwrite;

  /// The complete file, once it was about to take its place.
  RemoteFile? _written;

  /// Without a size nobody could tell whether the rest fits.
  @override
  bool get resumable => file.size != null;

  @override
  Future<void> run(FileOperations ops, DeviceFiles device, Transfer t, void Function() changed) async {
    t.total = file.size;
    if (hidden != null && await device.modified(file) != file.modified) {
      throw RemoteFsException(FileFailure.changed, file.name);
    }
    if (hidden case final left? when await ops.isGone(left)) {
      // Did it take its place, and just the answer was lost? Size alone
      // would not tell it from the old file.
      final written = _written;
      if (written != null && FileOperations.isSame(await ops.fs.stat(target, followLinks: false), written)) {
        return await ops.discard(left);
      }
      throw RemoteFsException(FileFailure.changed, target);
    }
    await ops.writeFile(
      target: target,
      open: (offset) => device.read(file, offset: offset),
      size: file.size,
      overwrite: overwrite,
      resume: hidden,
      onStarted: (now) {
        onTemporary?.call(hidden?.path, now.path);
        hidden = now;
      },
      onFinishing: (written) => _written = written,
      onProgress: (n) {
        t._advance(n);
        changed();
      },
      cancel: t._cancel,
    );
  }
}

final class _Download extends _Job {
  _Download(this.root, this.place, {required this.folder});
  final RemoteFile root;

  /// The file itself, or with [folder] the folder it goes into.
  final DevicePlace place;
  final bool folder;

  TreeScan? _scan;
  int _index = 0;
  int _before = 0;
  int _offset = 0;
  DevicePlace? _file;
  DeviceWriter? _writer;

  /// Whether the file on the phone was emptied for this download.
  bool _opened = false;
  final _folders = <String, DevicePlace>{};

  @override
  bool get resumable => true;

  @override
  Future<void> run(FileOperations ops, DeviceFiles device, Transfer t, void Function() changed) async {
    final fs = ops.fs;
    if (_scan == null) {
      // A link the user picked is followed; links inside a folder are not:
      // they could lead anywhere.
      final real = root.type == RemoteFileType.link ? await fs.stat(await fs.resolve(root.path)) : root;
      _scan = await ops.scan([real], cancel: t._cancel);
    }
    final scan = _scan!;
    t.total = scan.bytes;
    final top = scan.roots.single.path;
    for (; _index < scan.entries.length; _index++) {
      t._cancel.check();
      final f = scan.entries[_index];
      final name = f.path == top ? root.name : f.name;
      final parent = f.path == top ? place : _folders[RemotePath.parent(f.path)];
      switch (f.type) {
        case RemoteFileType.directory:
          _folders[f.path] ??= await device.createFolder(parent!, shown(name));
        case RemoteFileType.link || RemoteFileType.special:
          t.skipped++;
        case RemoteFileType.file:
          await _fetch(
            ops,
            device,
            t,
            f,
            () => folder ? device.createFile(parent!, shown(name)) : Future.value(place),
            changed,
          );
      }
    }
  }

  Future<void> _fetch(
    FileOperations ops,
    DeviceFiles device,
    Transfer t,
    RemoteFile f,
    Future<DevicePlace> Function() create,
    void Function() changed,
  ) async {
    final fs = ops.fs;
    if (_offset > 0 && _offset < f.size && !await _isStill(fs, f)) {
      throw RemoteFsException(FileFailure.changed, f.path);
    }
    // Opening empties the file on the phone: only once there is content.
    Future<DeviceWriter> writer() async {
      if (_writer case final w?) return w;
      final file = _file ??= await create();
      final w = await device.write(file);
      _opened = true;
      return _writer = w;
    }

    // Files of the kernel claim to be empty: those are read to their end.
    final rest = f.size == 0 ? null : f.size - _offset;
    if (rest != 0) {
      await for (final chunk in fs.read(f.path, offset: _offset, length: rest)) {
        t._cancel.check();
        await (await writer()).add(chunk);
        _offset += chunk.length;
        t._advance(_before + _offset);
        changed();
      }
    }
    if (_offset < f.size) throw RemoteFsException(FileFailure.incomplete, f.path);
    // Everything is here. That the original is gone by now, as with rotated
    // logs, is no reason to give it up.
    if (!await _isStill(fs, f)) t.sourceChanged = true;
    await (await writer()).close();
    _before += _offset;
    _offset = 0;
    _file = null;
    _writer = null;
    _opened = false;
  }

  Future<bool> _isStill(RemoteFs fs, RemoteFile f) async {
    try {
      final now = await fs.stat(f.path);
      return (now.size == f.size || f.size == 0) && now.modified == f.modified;
    } on RemoteFsException catch (e) {
      if (e.kind == FileFailure.lost) rethrow;
      return false;
    }
  }

  @override
  Future<void> discard(DeviceFiles device) async {
    try {
      await _writer?.close();
    } on RemoteFsException {
      // It is deleted anyway.
    }
    if (_file case final file?) {
      await device.delete(file, onlyEmpty: !_opened);
    } else if (!folder && _index == 0) {
      // Made by the picker. If the user picked an existing one, it keeps
      // its content.
      await device.delete(place, onlyEmpty: true);
    }
    _writer = null;
    _file = null;
  }
}

final class _Copy extends _Job {
  _Copy(this.root, this.to, {required this.overwrite, required this.keepAccess});
  final RemoteFile root;
  final String to;
  final bool overwrite;
  final bool keepAccess;

  @override
  bool get resumable => false;

  @override
  Future<void> run(FileOperations ops, DeviceFiles device, Transfer t, void Function() changed) async {
    final scan = await ops.scan([root], cancel: t._cancel);
    t.total = scan.bytes;
    changed();
    t.skipped = await ops.copy(
      root,
      scan,
      to,
      overwrite: overwrite,
      keepAccess: keepAccess,
      cancel: t._cancel,
      onStarted: (now) => hidden = now,
      onProgress: (n) {
        t._advance(n);
        changed();
      },
    );
  }
}

/// All transfers, one after the other. They go on while the user looks at
/// something else in the app, and end when the server is switched.
final fileTransfersProvider = NotifierProvider<FileTransfers, List<Transfer>>(FileTransfers.new);

class FileTransfers extends Notifier<List<Transfer>> {
  late FileConnections _connections;
  late DeviceFiles _device;
  final _all = <Transfer>[];
  bool _busy = false;
  int _next = 0;
  Timer? _tick;

  /// Pages that can ask: continuing may need the password. The one opened
  /// last does.
  final _prompters = <SshPrompter>[];
  void attach(SshPrompter prompter) => _prompters.add(prompter);
  void detach(SshPrompter prompter) => _prompters.remove(prompter);

  /// Called when something arrived in a remote directory.
  final arrived = StreamController<Transfer>.broadcast();

  /// Waiting times before a broken connection is tried again.
  static const retries = [Duration(seconds: 1), Duration(seconds: 4), Duration(seconds: 10)];

  @override
  List<Transfer> build() {
    _connections = ref.watch(fileConnectionsProvider);
    final device = _device = ref.watch(deviceFilesProvider);
    _busy = false;
    ref.onDispose(() {
      final awake = _busy;
      _tick?.cancel();
      _tick = null;
      // The hosts of the other server are out of reach from here on.
      for (final t in _all) {
        t._cancel.cancel();
        if (!t.status.isOver) unawaited(_discard(t, device));
      }
      _all.clear();
      if (awake) unawaited(device.keepAwake(enabled: false));
    });
    return const [];
  }

  void _emit() {
    if (ref.mounted) state = [..._all];
  }

  /// Progress comes far more often than anyone can see.
  void _progress() => _tick ??= Timer(const Duration(milliseconds: 150), () {
    _tick = null;
    _emit();
  });

  Transfer _add(SshHost host, TransferKind kind, String name, String place, _Job job, {int? total}) {
    final t = Transfer._(_next++, host, kind, name, place, job)..total = total;
    _all.add(t);
    _emit();
    unawaited(_work());
    return t;
  }

  void upload(SshHost host, DeviceFile file, String target, {bool overwrite = false}) => _add(
    host,
    TransferKind.upload,
    RemotePath.name(target),
    RemotePath.parent(target),
    _Upload(file, target, overwrite: overwrite),
    total: file.size,
  );

  void download(SshHost host, RemoteFile file, DevicePlace place, {required bool folder}) => _add(
    host,
    TransferKind.download,
    file.name,
    RemotePath.parent(file.path),
    _Download(file, place, folder: folder),
    total: file.isDirectory ? null : file.size,
  );

  void copy(SshHost host, RemoteFile file, String to, {bool overwrite = false, bool keepAccess = false}) => _add(
    host,
    TransferKind.copy,
    RemotePath.name(to),
    RemotePath.parent(to),
    _Copy(file, to, overwrite: overwrite, keepAccess: keepAccess),
    total: file.isDirectory ? null : file.size,
  );

  Future<void> _work() async {
    if (_busy) return;
    _busy = true;
    final connections = _connections;
    final device = _device;
    bool current() => ref.mounted && identical(connections, _connections);
    await device.keepAwake(enabled: true);
    while (current()) {
      final t = _all.where((t) => t.status == TransferStatus.waiting).firstOrNull;
      if (t == null) break;
      connections.hold(t.host.id);
      try {
        await _run(t, connections, device, current);
      } finally {
        connections.release(t.host.id);
      }
      if (current()) _emit();
    }
    if (!current()) return;
    _busy = false;
    await device.keepAwake(enabled: false);
  }

  Future<void> _run(Transfer t, FileConnections connections, DeviceFiles device, bool Function() current) async {
    t
      ..status = TransferStatus.running
      ..error = null
      .._samples.clear();
    _emit();
    var attempt = 0;
    while (true) {
      final before = t.bytes;
      RemoteFs? fs;
      try {
        t._cancel.check();
        fs = await connections.open(
          t.host.id,
          prompter: attempt == 0 ? _prompters.lastOrNull : null,
          binding: t.host.credentialBinding,
        );
        t._job.onTemporary = (former, now) {
          if (former != null) connections.forget(former);
          connections.need(t.host.id, now);
        };
        await t._job.run(connections.operations(t.host.id, fs), device, t, _progress);
        t.status = TransferStatus.done;
        if (t.total != null) t.bytes = t.total!;
        _settle(t, connections);
        if (current() && t.kind != TransferKind.download) arrived.add(t);
        return;
      } on Object catch (e) {
        if (!current()) return;
        if (t._cancel.isCancelled || e is RemoteFsException && e.kind == FileFailure.cancelled) {
          t.status = TransferStatus.cancelled;
          await _discard(t, device);
          _giveUp(t, connections);
          return;
        }
        final lost =
            e is RemoteFsException && e.kind == FileFailure.lost ||
            e is SshException && (e.kind == SshFailure.connection || e.kind == SshFailure.timeout) ||
            attempt > 0 && e is SshException;
        t.error = e;
        if (!lost || !t._job.resumable) {
          t.status = TransferStatus.failed;
          await _discard(t, device);
          _settle(t, connections);
          return;
        }
        if (t.bytes > before) attempt = 0;
        if (attempt >= retries.length || e is SshException && e.kind == SshFailure.authFailed) {
          t.status = TransferStatus.interrupted;
          return;
        }
        t.speed = 0;
        _emit();
        await Future.any([Future<void>.delayed(retries[attempt++]), t._cancel.whenCancelled]);
      } finally {
        unawaited(fs?.close());
      }
    }
  }

  void _settle(Transfer t, FileConnections connections) {
    t.speed = 0;
    if (t._job.hidden case final hidden?) connections.forget(hidden.path);
  }

  /// After the user cancelled. What is still on the server goes now, or with
  /// the next connection.
  void _giveUp(Transfer t, FileConnections connections) {
    _settle(t, connections);
    final hidden = t._job.hidden;
    if (hidden != null && connections.giveUp(t.host.id, hidden)) {
      unawaited(_removeRemote(connections, t.host, hidden));
    }
  }

  Future<void> _discard(Transfer t, DeviceFiles device) async {
    try {
      await t._job.discard(device);
    } on Object {
      // An incomplete file stays on the phone; the transfer says it failed.
    }
  }

  /// Goes on with an interrupted transfer.
  void resume(Transfer t) {
    if (t.status != TransferStatus.interrupted) return;
    t.status = TransferStatus.waiting;
    _emit();
    unawaited(_work());
  }

  Future<void> cancel(Transfer t) async {
    t._cancel.cancel();
    if (t.status == TransferStatus.waiting || t.status == TransferStatus.interrupted) {
      t.status = TransferStatus.cancelled;
      await _discard(t, _device);
      _giveUp(t, _connections);
    }
    _emit();
  }

  /// The hidden half of an upload the user gave up. If the host is out of
  /// reach, it goes with the next connection.
  Future<void> _removeRemote(FileConnections connections, SshHost host, HiddenFiles hidden) async {
    connections.hold(host.id);
    try {
      final fs = await connections.open(host.id, prompter: null, binding: host.credentialBinding);
      try {
        await connections.operations(host.id, fs).discard(hidden, undo: true);
      } finally {
        unawaited(fs.close());
      }
    } on Object {
      // See above.
    } finally {
      connections.release(host.id);
    }
  }

  void clearFinished() {
    _all.removeWhere((t) => t.status.isOver);
    _emit();
  }
}
