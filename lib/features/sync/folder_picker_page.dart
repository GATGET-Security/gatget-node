import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/file_connections.dart';
import '../../app/ssh_providers.dart';
import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../data/sync/sync_pair.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../../ui/widgets/host_badge.dart';
import '../files/add_connection.dart';
import '../files/file_sheets.dart';
import '../terminal/ssh_prompts.dart';

/// Lets the user choose a connection and a folder on it. Only the chosen
/// connection is opened.
Future<SyncPlace?> pickSyncFolder(BuildContext context, WidgetRef ref, {SyncPlace? at}) async {
  final host = await _pickHost(context, ref);
  if (host == null || !context.mounted) return null;
  final path = await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<String>(
      builder: (_) => FolderPickerPage(host: host, start: at?.hostId == host.id ? at!.path : null),
    ),
  );
  return path == null ? null : SyncPlace(host.id, path);
}

Future<FileHost?> _pickHost(BuildContext context, WidgetRef ref) async {
  final l = context.l10n;
  final hosts = ref.read(fileHostsProvider);
  if (hosts.isEmpty) return addConnection(context, ref);
  const another = 'another';
  final picked = await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<Object>(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(l.syWhere)),
        body: PageList(
          children: [
            ListCard(
              children: [
                for (final h in hosts)
                  NavRow(
                    leading: HostBadge(h),
                    title: h.nameAmong(hosts),
                    subtitle: h.address,
                    onTap: () => Navigator.of(context).pop(h),
                  ),
              ],
            ),
            if (!ref.read(demoModeProvider)) ...[
              const SizedBox(height: 12),
              ListCard(
                children: [
                  NavRow(icon: LucideIcons.plus, title: l.shAdd, onTap: () => Navigator.of(context).pop(another)),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  );
  if (picked is FileHost) return picked;
  return picked == another && context.mounted ? addConnection(context, ref) : null;
}

class FolderPickerPage extends ConsumerStatefulWidget {
  const FolderPickerPage({super.key, required this.host, this.start});
  final FileHost host;
  final String? start;

  @override
  ConsumerState<FolderPickerPage> createState() => _FolderPickerPageState();
}

class _FolderPickerPageState extends ConsumerState<FolderPickerPage> {
  late final FileConnections _connections = ref.read(fileConnectionsProvider);
  RemoteFs? _fs;
  String _path = '/';
  List<RemoteFile>? _folders;
  Set<String> _taken = const {};
  Object? _error;
  int _wish = 0;

  @override
  void initState() {
    super.initState();
    _connections.hold(widget.host.id);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_go(null)));
  }

  @override
  void dispose() {
    _wish++;
    if (_fs case final fs?) unawaited(fs.close());
    _connections.release(widget.host.id);
    super.dispose();
  }

  /// Shows [path]; `null` for where one starts.
  Future<void> _go(String? path) async {
    final wish = ++_wish;
    setState(() {
      _folders = null;
      _error = null;
      if (path != null) _path = path;
    });
    try {
      var fs = _fs;
      if (fs == null || fs.isClosed) {
        fs = await _connections.open(
          widget.host.id,
          prompter: DialogSshPrompter(() => mounted ? context : null),
          binding: widget.host.credentialBinding,
        );
        if (!mounted) return unawaited(fs.close());
        _fs = fs;
      }
      var at = path ?? widget.start ?? await fs.home();
      List<RemoteFile> all;
      try {
        all = await fs.list(at);
      } on RemoteFsException catch (e) {
        // What was chosen before may be gone.
        if (path != null || e.kind != FileFailure.notFound) rethrow;
        all = await fs.list(at = RemotePath.root);
      }
      if (!mounted || wish != _wish) return;
      setState(() {
        _path = at;
        _taken = {for (final f in all) f.name};
        // A link may lead anywhere, and is not followed later either.
        _folders = [
          for (final f in all)
            if (f.type == RemoteFileType.directory && !f.hasUnreadableName) f,
        ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      });
    } on Object catch (e) {
      if (mounted && wish == _wish) setState(() => _error = e);
    }
  }

  Future<void> _create() async {
    final l = context.l10n;
    final name = await askFileName(
      context,
      title: l.fmNewFolder,
      action: l.create,
      taken: _taken,
      traits: widget.host.traits,
    );
    final fs = _fs;
    if (name == null || fs == null || !mounted) return;
    final path = RemotePath.join(_path, name);
    try {
      await fs.makeDirectory(path);
      await _go(path);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  /// Neither the whole system nor the list of the shares.
  bool get _allowed => _path != RemotePath.root || !widget.host.traits.system && !widget.host.traits.sharesOnTop;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final top = _path == RemotePath.root;
    final folders = _folders;
    return PopScope(
      canPop: top || folders == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) unawaited(_go(RemotePath.parent(_path)));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.host.displayName),
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            icon: const Icon(LucideIcons.x),
            onPressed: () => Navigator.of(context).pop(),
          ),
          actions: [
            if (folders != null && !(top && widget.host.traits.sharesOnTop))
              IconButton(
                tooltip: l.fmNewFolder,
                icon: const Icon(LucideIcons.folderPlus),
                onPressed: () => unawaited(_create()),
              ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _allowed ? shown(_path) : l.syNotWhole,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium,
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _allowed && folders != null ? () => Navigator.of(context).pop(_path) : null,
                  child: Text(l.syUseFolder),
                ),
              ],
            ),
          ),
        ),
        body: _error != null
            ? SingleChildScrollView(
                child: ErrorPanel(error: _error!, onRetry: () => unawaited(_go(_path))),
              )
            : folders == null
            ? const LoadingPanel()
            : ListView(
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  if (!top)
                    NavRow(
                      icon: LucideIcons.cornerLeftUp,
                      title: '..',
                      showChevron: false,
                      onTap: () => unawaited(_go(RemotePath.parent(_path))),
                    ),
                  if (folders.isEmpty) EmptyHint(icon: LucideIcons.folder, text: l.syNoFolders),
                  for (final f in folders)
                    NavRow(icon: LucideIcons.folder, title: shown(f.name), onTap: () => unawaited(_go(f.path))),
                ],
              ),
      ),
    );
  }
}
