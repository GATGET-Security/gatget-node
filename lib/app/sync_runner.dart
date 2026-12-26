import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../core/files/files.dart';
import '../core/sync/sync.dart';
import '../data/files/container_command.dart';
import '../data/files/file_host.dart';
import '../data/files/share_exception.dart';
import '../data/ssh/ssh_host.dart';
import '../data/ssh/ssh_session.dart';
import '../data/sync/sync_files.dart';
import '../data/sync/sync_pair.dart';
import '../data/sync/sync_platform.dart';
import 'connection_errors.dart';
import 'file_connections.dart';

/// Another run is going on, maybe one that Android started.
final class SyncBusyException implements Exception {
  const SyncBusyException();
}

/// One of the two connections is not there (now).
final class SyncHostException implements Exception {
  const SyncHostException();
}

/// Carries out the runs, for the open app and for the one Android woke.
final class SyncRunner {
  SyncRunner({
    required this.connections,
    required this.host,
    required this.files,
    required this.platform,
    this.pause = const Duration(seconds: 3),
  });

  final FileConnections connections;
  final FileHost? Function(String id) host;
  final SyncFiles files;
  final SyncPlatform platform;

  /// Before a broken connection is tried again.
  final Duration pause;

  /// How often in one run. Each time both sides are compared anew: nothing
  /// is written twice without looking.
  static const attempts = 3;

  static String _identity(FileHost host, String path) =>
      sha256.convert(utf8.encode('${host.credentialBinding}\n$path')).toString();

  Future<T> _with<T>(
    SyncPair pair,
    SshPrompter? prompter,
    _Hold hold,
    Future<T> Function(SyncEngine engine) action,
  ) async {
    final left = host(pair.left.hostId), right = host(pair.right.hostId);
    if (left == null || right == null) throw const SyncHostException();
    connections
      ..hold(left.id)
      ..hold(right.id);
    final open = <RemoteFs>[];
    try {
      for (final h in [left, right]) {
        hold.check();
        final fs = await connections.open(h.id, prompter: prompter, binding: h.credentialBinding);
        open.add(fs);
        hold._open.add(fs);
      }
      hold.check();
      final state = (await files.state(pair.id))
          .forFolders((_identity(left, pair.left.path), _identity(right, pair.right.path)));
      return await action(
        SyncEngine(left: open[0], right: open[1], state: state, save: () => files.writeState(pair.id, state)),
      );
    } finally {
      for (final fs in open) {
        hold._open.remove(fs);
        unawaited(fs.close());
      }
      connections
        ..release(left.id)
        ..release(right.id);
    }
  }

  Future<T> _alone<T>(Future<T> Function() action) async {
    if (!await platform.acquire()) throw const SyncBusyException();
    try {
      return await action();
    } finally {
      await platform.release();
    }
  }

  /// What a run would do now. Only tidies up after a broken one.
  Future<SyncPlan> compare(
    SyncPair pair, {
    required SshPrompter? prompter,
    required SyncStopper stopper,
    void Function(int left, int right)? onProgress,
  }) => _alone(
    () => _with(
      pair,
      prompter,
      stopper._hold,
      (engine) => engine.prepare(
        pair.left.path,
        pair.right.path,
        pair.rules,
        cancel: stopper._hold.cancel,
        onProgress: onProgress,
      ),
    ),
  );

  /// Compares, if there is no [seen] plan yet, and does it. Without one,
  /// something alarming ends the run before it begins.
  Future<SyncRun> run(
    SyncPair pair, {
    SyncPlan? seen,
    Map<String, SyncChoice> choices = const {},
    bool scheduled = false,
    required SshPrompter? prompter,
    required SyncStopper stopper,
    void Function(int left, int right)? onCompare,
    void Function(SyncProgress progress)? onProgress,
    void Function(Object error)? onError,
  }) => _alone(() async {
    final start = DateTime.now();
    final hold = stopper._hold;
    final total = SyncReport();
    var plan = seen, wishes = choices, began = false;
    // What the user saw, or what nobody had to be asked about.
    Set<String>? deletions;
    SyncRun done({SyncStop? stop, Set<SyncAlarm> alarms = const {}}) => SyncRun(
      at: start,
      took: DateTime.now().difference(start),
      scheduled: scheduled,
      stop: stop,
      alarms: alarms,
      report: began ? total : null,
    );
    Future<SyncRun> finish(SyncRun run) async {
      await files.addRun(pair.id, run);
      return run;
    }

    for (var attempt = 1; ; attempt++) {
      try {
        final result = await _with(pair, prompter, hold, (engine) async {
          final last = plan;
          final now = plan = attempt == 1 && last != null
              ? last
              : await engine.prepare(
                  pair.left.path,
                  pair.right.path,
                  pair.rules,
                  cancel: hold.cancel,
                  onProgress: onCompare,
                );
          final gone = {
            for (final i in now.items)
              if (i.act == SyncAct.delete) i.key,
          };
          final more = !(deletions ??= gone).containsAll(gone);
          if (now.alarms.difference(seen?.alarms ?? const {}).isNotEmpty ||
              more && SyncRules.isMany(total.deleted + gone.length, now.known)) {
            return done(stop: SyncStop.alarm, alarms: {...now.alarms, if (more) SyncAlarm.manyDeletions});
          }
          if (last != null && !identical(last, now)) wishes = stillMeant(wishes, last, now);
          began = true;
          final report = await engine.run(now, choices: wishes, cancel: hold.cancel, onProgress: onProgress);
          total
            ..toRight += report.toRight
            ..toLeft += report.toLeft
            ..deleted += report.deleted
            ..bytes += report.bytes
            ..open = report.open
            ..more = report.more
            ..stopped = report.stopped
            ..trouble.clear()
            ..trouble.addAll(report.trouble);
          return report.stopped == FileFailure.lost && attempt < attempts && !hold.isStopped
              ? null
              : done(stop: hold.isStopped ? SyncStop.cancelled : SyncStop.of(report.stopped));
        });
        if (result != null) return await finish(result);
      } on Object catch (e) {
        final again = began && isConnectionLoss(e) && attempt < attempts && !hold.isStopped;
        if (!again) {
          onError?.call(e);
          return await finish(done(stop: hold.isStopped ? SyncStop.cancelled : stopOf(e, began: began)));
        }
      }
      await Future<void>.delayed(pause);
    }
  });

  /// The user decided about two certain versions. If one of them is another
  /// one by now, they are asked again.
  static Map<String, SyncChoice> stillMeant(Map<String, SyncChoice> choices, SyncPlan before, SyncPlan now) {
    final old = {for (final i in before.conflicts) i.key: i};
    return {
      for (final i in now.conflicts)
        if ((old[i.key], choices[i.key]) case (final was?, final choice?)
            when SyncMark.of(was.left!).matches(i.left!) && SyncMark.of(was.right!).matches(i.right!))
          i.key: choice,
    };
  }

  static SyncStop stopOf(Object e, {bool began = false}) {
    if (e is SyncHostException) return SyncStop.noHost;
    if (isConnectionLoss(e)) return began ? SyncStop.lost : SyncStop.offline;
    return switch (e) {
      SshException(kind: SshFailure.hostKeyMismatch || SshFailure.hostKeyRejected) => SyncStop.trust,
      ShareException(kind: ShareFailure.certificate) => SyncStop.trust,
      ShareException(kind: ShareFailure.folderGone || ShareFailure.notFound) => SyncStop.gone,
      ShareException(kind: ShareFailure.forbidden) => SyncStop.permission,
      SshException() => SyncStop.signIn,
      ShareException() when isWrongPassword(e) => SyncStop.signIn,
      ContainerException(:final mayPass) => mayPass ? SyncStop.offline : SyncStop.other,
      RemoteFsException(:final kind) => SyncStop.of(kind)!,
      _ => SyncStop.other,
    };
  }
}

/// Ends a run in a way that the next one can go on: the connections are
/// closed, and what was on its way stays where it is.
final class SyncStopper {
  final _hold = _Hold();
  bool get isStopped => _hold.isStopped;
  void stop() => _hold.stop();
}

final class _Hold {
  final cancel = CancelToken();
  final _open = <RemoteFs>{};
  bool isStopped = false;

  void check() {
    if (isStopped) throw const RemoteFsException(FileFailure.cancelled);
  }

  void stop() {
    isStopped = true;
    // First the connections: what is on its way then counts as broken, and
    // goes on the next time.
    for (final fs in _open.toList()) {
      unawaited(fs.close());
    }
    cancel.cancel();
  }
}
