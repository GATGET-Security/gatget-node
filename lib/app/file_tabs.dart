import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'container_files.dart';
import 'file_browser.dart';
import 'providers.dart';

/// One open directory of the file manager. Where it is now and what is
/// selected is known to its [FileBrowser].
final class FileTab {
  const FileTab(this.id, this.hostId, this.start);

  /// From 1 on; 0 is the page above the tabs.
  final int id;
  final String hostId;

  /// Where it began; the home directory without it.
  final String? start;

  FilesAt get at => (host: hostId, tab: id);
}

final class FileTabs {
  const FileTabs({this.all = const [], this.active = 0, this.beside, this.pending});
  final List<FileTab> all;

  /// The one the user works in.
  final int active;

  /// Shown next to it where there is room.
  final int? beside;

  /// A file to open in a tab as soon as its directory is there.
  final ({int tab, String file})? pending;

  FileTab? byId(int? id) => all.where((t) => t.id == id).firstOrNull;
  FileTab? get current => byId(active);
}

/// The open tabs. They stay while the user is elsewhere in the app, and end
/// when the server is switched, like all connections of the file manager.
final fileTabsProvider = NotifierProvider<FileTabsController, FileTabs>(FileTabsController.new);

class FileTabsController extends Notifier<FileTabs> {
  /// Each one keeps the list of a directory in memory.
  static const limit = 8;

  int _next = 1;

  /// Keeps the browsers alive while no page shows them.
  final _alive = <int, ProviderSubscription<BrowserState>>{};

  /// Ids, the one used last at the end.
  final _used = <int>[];

  @override
  FileTabs build() {
    ref
      ..watch(activeServerProvider.select((s) => s?.id))
      ..listen(fileHostsProvider, (_, hosts) {
        final ids = {for (final h in hosts) h.id};
        for (final t in state.all) {
          if (!ids.contains(t.hostId)) close(t.id);
        }
      });
    _next = 1;
    _alive.clear();
    _used.clear();
    return const FileTabs();
  }

  /// Where a tab is right now.
  String? pathOf(FileTab t) => ref.read(fileBrowserProvider(t.at)).path ?? t.start;

  /// Shows [path] of a host: in the tab that is there already, or in a new
  /// one. Without a path any tab of the host will do. [file] opens in it.
  FileTab open(String hostId, {String? path, String? file, bool fresh = false}) {
    // The home directory has no name yet: a tab that began there and was not
    // moved since.
    bool fits(FileTab t) =>
        t.hostId == hostId &&
        (path == null ||
            pathOf(t) == path ||
            path == '~' && (t.start == null || t.start == '~') && ref.read(fileBrowserProvider(t.at)).history.isEmpty);
    FileTab? found;
    if (!fresh) {
      final active = state.current;
      found = active != null && fits(active) ? active : _used.reversed.map(state.byId).nonNulls.where(fits).firstOrNull;
    }
    var all = state.all;
    var beside = state.beside;
    if (found == null) {
      if (all.length >= limit) {
        // The one that was not used for longest makes room.
        final oldest = _used.first;
        _forget(oldest);
        all = [...all.where((t) => t.id != oldest)];
        if (beside == oldest) beside = null;
      }
      found = FileTab(_next++, hostId, path);
      _alive[found.id] = ref.listen(fileBrowserProvider(found.at), (_, _) {});
      all = [...all, found];
    }
    _touch(found.id);
    state = FileTabs(
      all: all,
      active: found.id,
      beside: beside == found.id ? null : beside,
      pending: file == null ? null : (tab: found.id, file: file),
    );
    return found;
  }

  void _touch(int id) => _used
    ..remove(id)
    ..add(id);

  void select(int id) {
    if (id == state.active || state.byId(id) == null) return;
    _touch(id);
    // Tapping the one next to it moves the focus, not the panes.
    final beside = id == state.beside ? state.active : state.beside;
    state = FileTabs(all: state.all, active: id, beside: beside, pending: state.pending);
  }

  /// Puts [id] next to the active one, or shows only that again.
  void besides(int? id) {
    if (id == state.active || id != null && state.byId(id) == null) return;
    state = FileTabs(all: state.all, active: state.active, beside: id, pending: state.pending);
  }

  void _forget(int id) {
    _alive.remove(id)?.close();
    _used.remove(id);
  }

  void close(int id) {
    if (state.byId(id) == null) return;
    _forget(id);
    final all = [...state.all.where((t) => t.id != id)];
    var active = state.active, beside = state.beside;
    if (beside == id) beside = null;
    if (active == id) {
      active = beside ?? _used.lastOrNull ?? 0;
      if (active == beside) beside = null;
    }
    state = FileTabs(all: all, active: active, beside: beside, pending: state.pending);
  }

  /// The file to open in [tab], once.
  String? takePending(int tab) {
    final p = state.pending;
    if (p == null || p.tab != tab) return null;
    state = FileTabs(all: state.all, active: state.active, beside: state.beside);
    return p.file;
  }
}
