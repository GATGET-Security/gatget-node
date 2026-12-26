import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/files/files.dart';
import '../data/files/file_host.dart';
import '../data/ssh/ssh_session.dart';
import 'container_files.dart';
import 'file_clipboard.dart';
import 'file_connections.dart';
import 'file_home.dart';
import 'file_places.dart';
import 'providers.dart';

/// How lists of files are shown, everywhere and remembered.
final class FileView {
  const FileView({this.sort = FileSort.name, this.descending = false, this.hidden = false, this.rights = false});
  final FileSort sort;
  final bool descending;
  final bool hidden;

  /// Permissions and owner in the list, in a line of their own.
  final bool rights;

  FileView copyWith({FileSort? sort, bool? descending, bool? hidden, bool? rights}) => FileView(
    sort: sort ?? this.sort,
    descending: descending ?? this.descending,
    hidden: hidden ?? this.hidden,
    rights: rights ?? this.rights,
  );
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
        rights: j['rights'] == true,
      );
    } on Object {
      return const FileView();
    }
  }

  Future<void> set(FileView view) async {
    state = view;
    await ref
        .read(keyValueStoreProvider)
        .setString(
          _key,
          jsonEncode({
            'sort': view.sort.name,
            'descending': view.descending,
            'hidden': view.hidden,
            'rights': view.rights,
          }),
        );
  }
}

/// A directory the user wants to reach quickly, with a name of its own if
/// it got one.
final class FilePlace {
  const FilePlace(this.path, [this.name]);

  static FilePlace? tryParse(Object? raw) => switch (raw) {
    final String path when path.startsWith('/') => FilePlace(path),
    {'path': final String path, 'name': final String name} when path.startsWith('/') => FilePlace(path, name),
    _ => null,
  };

  final String path;
  final String? name;

  /// Without a name as in former versions.
  Object toJson() => name == null ? path : {'path': path, 'name': name};

  @override
  bool operator ==(Object other) => other is FilePlace && other.path == path && other.name == name;
  @override
  int get hashCode => Object.hash(path, name);
}

/// Directories the user marked on a host, in the order the user gave them.
final fileFavoritesProvider = NotifierProvider.family<FileFavorites, List<FilePlace>, String>(FileFavorites.new);

class FileFavorites extends Notifier<List<FilePlace>> {
  FileFavorites(this.hostId);
  final String hostId;

  static String keyOf(String hostId) => 'files.favorites.$hostId';

  @override
  List<FilePlace> build() {
    try {
      final saved = ref.read(keyValueStoreProvider).getString(keyOf(hostId));
      return [
        if (saved != null)
          for (final p in jsonDecode(saved) as List) ?FilePlace.tryParse(p),
      ];
    } on Object {
      return const [];
    }
  }

  bool contains(String path) => state.any((p) => p.path == path);

  Future<void> toggle(String path) =>
      _save(contains(path) ? [...state.where((p) => p.path != path)] : [...state, FilePlace(path)]);

  /// Replaces [old], or adds [place] at the end. Each path only once.
  Future<void> put(FilePlace place, {FilePlace? old}) {
    final at = old == null ? -1 : state.indexOf(old);
    final others = [...state.where((p) => p != old && p.path != place.path)];
    return _save(others..insert(at < 0 ? others.length : at.clamp(0, others.length), place));
  }

  Future<void> move(int from, int to) {
    final list = [...state];
    return _save(list..insert(to, list.removeAt(from)));
  }

  Future<void> _save(List<FilePlace> next) async {
    state = next;
    final store = ref.read(keyValueStoreProvider);
    await (state.isEmpty ? store.remove(keyOf(hostId)) : store.setString(keyOf(hostId), jsonEncode(state)));
  }
}

final class BrowserState {
  const BrowserState({
    this.path,
    this.files,
    this.loading = false,
    this.error,
    this.filter = '',
    this.selected = const {},
    this.history = const [],
    this.finding = false,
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

  /// The directories before this one, for going back.
  final List<String> history;

  /// Whether the search field is open.
  final bool finding;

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
    List<String>? history,
    bool? finding,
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
    history: history ?? this.history,
    finding: finding ?? this.finding,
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

/// Where a file manager is shown: in one of its tabs (see `FileTab.id`), or
/// with 0 on the page that a system or the terminal opens above everything.
/// Several can show the same host, and none moves the others.
typedef FilesAt = ({String host, int tab});

/// Looks around on one host. Ends with the tab or page that shows it.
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

  /// How far each directory was scrolled.
  final offsets = <String, double>{};

  bool _held = false;
  Timer? _resting;

  /// How long a tab nobody looks at keeps its connection.
  static const rest = Duration(minutes: 10);

  /// Somebody looks at it (again).
  void wake() {
    _resting?.cancel();
    if (_held || !ref.mounted) return;
    _held = true;
    _connections.hold(hostId);
  }

  /// Nobody looks at it. The place stays, the connection ends later.
  void sleep() {
    _resting?.cancel();
    if (!_held) return;
    _resting = Timer(rest, () {
      _held = false;
      unawaited(_fs?.close());
      _connections.release(hostId);
    });
  }

  @override
  BrowserState build() {
    final connections = _connections = ref.watch(fileConnectionsProvider);
    // Changed to lead to another machine, nothing seen or taken on the
    // former one may be used there.
    ref.watch(fileHostsProvider.select((all) => all.where((h) => h.id == hostId).firstOrNull?.credentialBinding));
    // The same when the user forgets its host key: whatever answers next may
    // be another machine.
    ref.listen(fileHostsProvider.select((all) => all.where((h) => h.id == hostId).firstOrNull?.hostKeyFingerprint), (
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
    offsets.clear();
    connections.hold(hostId);
    _held = true;
    ref.onDispose(() {
      _search?.cancel();
      _resting?.cancel();
      unawaited(_fs?.close());
      if (_held) connections.release(hostId);
      _held = false;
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

  /// Whether an action would need no new connection.
  bool get connected => !(_fs?.isClosed ?? true);

  /// Runs [action] with the rules of the file manager. A connection that
  /// broke earlier is opened again; one that breaks now is not: whether a
  /// change took effect must be looked at first.
  Future<T> run<T>(Future<T> Function(FileOperations ops) action) async =>
      action(_connections.operations(hostId, await _session()));

  static String _below(String home, String? path) =>
      path == null || path.length < 3 ? home : RemotePath.join(home, path.substring(2));

  /// Shows [path], or the home directory. `~` stands for that, too.
  Future<void> open([String? path]) async {
    // The home directory of the user who signed in is not known before.
    final home = path != null && path.startsWith('~') ? path : null;
    if (home != null) path = null;
    final turn = ++_turn;
    _search?.cancel();
    state = state.copyWith(
      path: path,
      files: path != null && path == state.path || home != null ? null : () => null,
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
      // In a container the home directory of root is nearly always empty.
      final inside = ref.read(fileHostsProvider).byId(hostId)?.container != null;
      final at = path ?? (inside && home == null ? '/' : _below(await fs.home(), home));
      if (!ref.mounted || turn != _turn) return;
      if (path == null) state = state.copyWith(path: at, files: at == state.path ? null : () => null);
      final files = await fs.list(at);
      if (!ref.mounted || turn != _turn) return;
      state = state.copyWith(files: () => files, loading: false);
      final space = await fs.fileSystem(at);
      if (ref.mounted && turn == _turn) state = state.copyWith(space: () => space);
      if (ref.mounted && !_looked) {
        _looked = true;
        ref.read(fileHomeProvider.notifier).used(hostId);
        unawaited(ref.read(filePlacesProvider(hostId).notifier).look(fs));
      }
    } on Object catch (e) {
      if (!ref.mounted || turn != _turn) return;
      // Free space is only an extra.
      state = state.loading ? state.copyWith(loading: false, error: () => e) : state;
    }
  }

  Future<void> refresh() => open(state.path);

  /// Shows [path], and remembers the way back.
  Future<void> go(String path) {
    final from = state.path;
    state = state.copyWith(
      history: from == null || from == path ? null : [...state.history.skip(max(0, state.history.length - 99)), from],
      finding: false,
    );
    return open(path);
  }

  /// A page that begins here: nothing of the one before it.
  void restart() {
    filter('');
    state = state.copyWith(history: const [], finding: false);
  }

  bool get canGoBack => state.selected.isNotEmpty || state.finding || state.history.isNotEmpty;

  /// Undoes the latest step.
  void back() {
    if (state.selected.isNotEmpty) return clearSelection();
    if (state.finding) return find(on: false);
    if (state.history.isEmpty) return;
    final to = state.history.last;
    state = state.copyWith(history: state.history.sublist(0, state.history.length - 1));
    unawaited(open(to));
  }

  void find({required bool on}) {
    if (!on) filter('');
    state = state.copyWith(finding: on);
  }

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

  void take(List<RemoteFile> files, {required bool move}) {
    final host = ref.read(fileHostsProvider).byId(hostId);
    if (host == null || files.isEmpty) return;
    ref.read(fileClipboardProvider.notifier).take(host, files, move: move);
    clearSelection();
  }
}
