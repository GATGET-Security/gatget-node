import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/files/file_host.dart';
import 'container_files.dart';
import 'providers.dart';

/// Files waiting to be put somewhere else, on the same system or another.
final class FileClipboard {
  const FileClipboard(this.host, this.files, {required this.move});

  /// Where the files are, as the host was when they were picked.
  final FileHost host;
  final List<RemoteFile> files;

  /// Only within [host]: from one system to another the original stays.
  final bool move;
}

/// One clipboard for all tabs.
final fileClipboardProvider = NotifierProvider<FileClipboardController, FileClipboard?>(FileClipboardController.new);

class FileClipboardController extends Notifier<FileClipboard?> {
  @override
  FileClipboard? build() {
    ref
      ..watch(activeServerProvider.select((s) => s?.id))
      // What was picked on one machine is never looked for on another one.
      ..listen(fileHostsProvider, (_, hosts) {
        final clip = state;
        if (clip == null) return;
        final now = hosts.where((h) => h.id == clip.host.id).firstOrNull;
        final key = clip.host.hostKeyFingerprint;
        if (now == null || !now.sameIdentity(clip.host) || key != null && key != now.hostKeyFingerprint) {
          state = null;
        } else if (key == null && now.hostKeyFingerprint != null) {
          // Confirmed meanwhile: from now on it must stay this one.
          state = FileClipboard(now, clip.files, move: clip.move);
        }
      });
    return null;
  }

  void take(FileHost host, List<RemoteFile> files, {required bool move}) =>
      state = FileClipboard(host, files, move: move);

  void clear() => state = null;
}
