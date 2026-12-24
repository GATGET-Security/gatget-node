import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/ssh/ssh_session.dart';
import 'file_connections.dart';
import 'file_places.dart';
import 'providers.dart';
import 'ssh_providers.dart';

/// How lists of files are shown, everywhere and remembered.
final class FileView {
  const FileView({this.sort = FileSort.name, this.descending = false, this.hidden = false});
  final FileSort sort;
  final bool descending;
  final bool hidden;

  FileView copyWith({FileSort? sort, bool? descending, bool? hidden}) =>
      FileView(sort: sort ?? this.sort, descending: descending ?? this.descending, hidden: hidden ?? this.hidden);
}

final fileViewProvider = NotifierProvider<FileViewController, FileView>(FileViewController.new);

class FileViewController extends Notifier<FileView> {
  static const _key = 'files.view';

  @override
  FileView build() {
    try {
      final j = jsonDecode(ref.read(keyValueStoreProvider).getString(_key) ?? '{}') as Map<String, dynamic>;
      return FileView(
        sort: FileSort.values.asNameMap()[j['sort']] ?? FileSort.name,
        descending: j['descending'] == true,
        hidden: j['hidden'] == true,
      );
    } on Object {
      return const FileView();
    }
  }

  Future<void> set(FileView view) async {
    state = view;
    await ref
        .read(keyValueStoreProvider)
        .setString(_key, jsonEncode({'sort': view.sort.name, 'descending': view.descending, 'hidden': view.hidden}));
  }
}

/// Directories the user marked on a host, in the order they were added.
final fileFavoritesProvider = NotifierProvider.family<FileFavorites, List<String>, String>(FileFavorites.new);

class FileFavorites extends Notifier<List<String>> {
  FileFavorites(this.hostId);
  final String hostId;

  static String keyOf(String hostId) => 'files.favorites.$hostId';

  @override
  List<String> build() {
    try {
      final saved = ref.read(keyValueStoreProvider).getString(keyOf(hostId));
      return [
        if (saved != null)
          for (final p in jsonDecode(saved) as List)
            if (p is String && p.startsWith('/')) p,
      ];
    } on Object {
      return const [];
    }
  }

  Future<void> toggle(String path) async {
    state = state.contains(path) ? [...state.where((p) => p != path)] : [...state, path];
    final store = ref.read(keyValueStoreProvider);
    await (state.isEmpty ? store.remove(keyOf(hostId)) : store.setString(keyOf(hostId), jsonEncode(state)));
  }
}

/// Files waiting to be put somewhere else.
final class FileClipboard {
  const FileClipboard(this.files, {required this.move});
  final List<RemoteFile> files;
  final bool move;
}

final class BrowserState {
  const BrowserState({
    this.path,
    this.files,
    this.loading = false,
    this.error,
    this.filter = '',
    this.selected = const {},
    this.clipboard,
    this.found,
    this.searching = false,
    this.space,
  });

  /// `null` until the first directory is known.
  final String? path;
  final List<RemoteFile>? files;
  final bool loading;

  /// Why [path] could not be read; older [files] may still be shown.
  final Object? error;
  final String filter;
  final Set<String> selected;
  final FileClipboard? clipboard;

  /// Results of looking through the directories below, `null` when only
  /// this one is filtered.
  final List<RemoteFile>? found;
  final bool searching;
  final FileSystemInfo? space;

  BrowserState copyWith({
    String? path,
    List<RemoteFile>? Function()? files,
    bool? loading,
    Object? Function()? error,
    String? filter,
    Set<String>? selected,
    FileClipboard? Function()? clipboard,
    List<RemoteFile>? Function()? found,
    bool? searching,
    FileSystemInfo? Function()? space,
  }) => BrowserState(
    path: path ?? this.path,
    files: files == null ? this.files : files(),
    loading: loading ?? this.loading,
    error: error == null ? this.error : error(),
    filter: filter ?? this.filter,
    selected: selected ?? this.selected,
    clipboard: clipboard == null ? this.clipboard : clipboard(),
    found: found == null ? this.found : found(),
    searching: searching ?? this.searching,
    space: space == null ? this.space : space(),
  );

  /// What the list shows, in order.
  List<RemoteFile> visible(FileView view) {
    if (found != null) return found!;
    final needle = filter.toLowerCase();
    return sortFiles(
      (files ?? const []).where(
        (f) => (view.hidden || !f.isHidden) && (needle.isEmpty || f.name.toLowerCase().contains(needle)),
      ),
      view.sort,
      descending: view.descending,
    );
  }
}

/// Where a file manager is shown: in the tab "Files", or above the tabs,
/// opened from a system or the terminal. Both can show the same host, and
/// neither moves the other one.
typedef FilesAt = ({String host, bool tab});

/// Looks around on one host. Ends with the page that shows it.
final fileBrowserProvider = NotifierProvider.autoDispose.family<FileBrowser, BrowserState, FilesAt>(FileBrowser.new);

class FileBrowser extends Notifier<BrowserState> {
  FileBrowser(this.at);
  final FilesAt at;
  String get hostId => at.host;

  late FileConnections _connections;
  RemoteFs? _fs;
  Future<RemoteFs>? _opening;
  int _turn = 0;

  /// Whether the host was asked for its important places.
  bool _looked = false;
  CancelToken? _search;

  /// Set by the page, for questions while signing in.
  SshPrompter? prompter;

  @override
  BrowserState build() {
    final connections = _connections = ref.watch(fileConnectionsProvider);
    // Changed to lead to another machine, nothing seen or taken on the
    // former one may be used there.
    ref.watch(sshHostsProvider.select((all) => all.where((h) => h.id == hostId).firstOrNull?.credentialBinding));
    // The same when the user forgets its host key: whatever answers next may
    // be another machine.
    ref.listen(sshHostsProvider.select((all) => all.where((h) => h.id == hostId).firstOrNull?.hostKeyFingerprint), (
      before,
      now,
    ) {
      if (before == null || before == now) return;
      _turn++;
      ref.invalidateSelf();
    });
    _turn++;
    _fs = null;
    _opening = null;
    _looked = false;
    connections.hold(hostId);
    ref.onDispose(() {
      _search?.cancel();
      unawaited(_fs?.close());
      connections.release(hostId);
    });
    return const BrowserState();
  }

  Future<RemoteFs> _session() async {
    final fs = _fs;
    if (fs != null && !fs.isClosed) return fs;
    return _opening ??= _connections
        .open(hostId, prompter: prompter)
        .then((fs) {
          if (!ref.mounted) unawaited(fs.close());
          return _fs = fs;
        })
        .whenComplete(() => _opening = null);
  }

  /// Runs [action] with the rules of the file manager. A connection that
  /// broke earlier is opened again; one that breaks now is not: whether a
  /// change took effect must be looked at first.
  Future<T> run<T>(Future<T> Function(FileOperations ops) action) async =>
      action(_connections.operations(hostId, await _session()));

  /// Shows [path], or the home directory.
  Future<void> open([String? path]) async {
    final turn = ++_turn;
    _search?.cancel();
    state = state.copyWith(
      path: path,
      files: path != null && path == state.path ? null : () => null,
      loading: true,
      error: () => null,
      filter: path == state.path ? null : '',
      selected: const {},
      found: () => null,
      searching: false,
      space: path == state.path ? null : () => null,
    );
    try {
      final fs = await _session();
      final at = path ?? await fs.home();
      if (!ref.mounted || turn != _turn) return;
      if (path == null) state = state.copyWith(path: at);
      final files = await fs.list(at);
      if (!ref.mounted || turn != _turn) return;
      state = state.copyWith(files: () => files, loading: false);
      final space = await fs.fileSystem(at);
      if (ref.mounted && turn == _turn) state = state.copyWith(space: () => space);
      if (ref.mounted && !_looked) {
        _looked = true;
        unawaited(ref.read(filePlacesProvider(hostId).notifier).look(fs));
      }
    } on Object catch (e) {
      if (!ref.mounted || turn != _turn) return;
      // Free space is only an extra.
      state = state.loading ? state.copyWith(loading: false, error: () => e) : state;
    }
  }

  Future<void> refresh() => open(state.path);

  /// After an action: the list again, keeping filter and scroll position.
  Future<void> changed() async {
    if (ref.mounted) await refresh();
  }

  void filter(String text) {
    _search?.cancel();
    state = state.copyWith(filter: text, found: () => null, searching: false, selected: const {});
  }

  /// Looks for the filter in everything below as well.
  Future<void> searchBelow() async {
    final at = state.path;
    final query = state.filter.trim();
    if (at == null || query.isEmpty) return;
    _search?.cancel();
    final cancel = _search = CancelToken();
    state = state.copyWith(found: () => const [], searching: true, selected: const {}, error: () => null);
    final found = <RemoteFile>[];
    try {
      final hidden = ref.read(fileViewProvider).hidden;
      await run((ops) async {
        await for (final f in ops.search(at, query, hidden: hidden, cancel: cancel)) {
          if (cancel.isCancelled || !ref.mounted) return;
          found.add(f);
          state = state.copyWith(found: () => [...found]);
          if (found.length >= maxFound) return;
        }
      });
    } on Object catch (e) {
      if (!cancel.isCancelled && ref.mounted) state = state.copyWith(error: () => e);
    }
    if (!cancel.isCancelled && ref.mounted) state = state.copyWith(searching: false);
  }

  static const maxFound = 500;

  void stopSearch() {
    _search?.cancel();
    state = state.copyWith(searching: false);
  }

  void toggle(RemoteFile f) {
    if (f.hasUnreadableName) return;
    final s = {...state.selected};
    if (!s.remove(f.path)) s.add(f.path);
    state = state.copyWith(selected: s);
  }

  void selectAll(FileView view) => state = state.copyWith(
    selected: {
      for (final f in state.visible(view))
        if (!f.hasUnreadableName) f.path,
    },
  );

  void clearSelection() => state = state.copyWith(selected: const {});

  List<RemoteFile> get selection => [
    for (final f in state.found ?? state.files ?? const <RemoteFile>[])
      if (state.selected.contains(f.path)) f,
  ];

  void take(List<RemoteFile> files, {required bool move}) => state = state.copyWith(
    clipboard: () => FileClipboard(files, move: move),
    selected: const {},
  );

  void dropClipboard() => state = state.copyWith(clipboard: () => null);
}
