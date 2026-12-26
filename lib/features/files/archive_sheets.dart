import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/app_sheet.dart';
import 'file_sheets.dart';

typedef CompressWish = ({ArchiveFormat format, String name});

/// Name and format for a new archive in the directory whose names are [taken].
Future<CompressWish?> showCompressSheet(BuildContext context, List<RemoteFile> files, {required Set<String> taken}) =>
    showAppSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => _CompressSheet(files: files, taken: taken),
    );

class _CompressSheet extends StatefulWidget {
  const _CompressSheet({required this.files, required this.taken});
  final List<RemoteFile> files;
  final Set<String> taken;

  @override
  State<_CompressSheet> createState() => _CompressSheetState();
}

class _CompressSheetState extends State<_CompressSheet> {
  var _format = ArchiveFormat.tarGz;
  late final _name = TextEditingController(text: _suggest(_format));

  String _suggest(ArchiveFormat format) {
    final files = widget.files;
    final parent = RemotePath.name(RemotePath.parent(files.first.path));
    final base = files.length == 1 ? files.single.name : (parent == '/' ? 'archive' : parent);
    return RemotePath.free('$base${format.ending}', widget.taken.contains);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _choose(ArchiveFormat? format) {
    if (format == null) return;
    setState(() {
      final now = _name.text;
      final old = _format.ending;
      _format = format;
      _name.text = now.endsWith(old)
          ? '${now.substring(0, now.length - old.length)}${format.ending}'
          : _suggest(format);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final muted = context.text.bodyMedium?.copyWith(color: context.colors.textMuted);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(l.fmCompress, style: context.text.titleLarge),
              ),
              RadioGroup<ArchiveFormat>(
                groupValue: _format,
                onChanged: _choose,
                child: Column(
                  children: [
                    for (final f in const [ArchiveFormat.tarGz, ArchiveFormat.zip, ArchiveFormat.tar])
                      RadioListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                        value: f,
                        title: Text(f.ending.substring(1).toUpperCase()),
                        subtitle: Text(f == ArchiveFormat.zip ? l.fmCompressZipHint : l.fmCompressTarHint),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: ListenableBuilder(
                  listenable: _name,
                  builder: (context, _) {
                    final name = _name.text.trim();
                    final problem = name.isEmpty
                        ? null
                        : !RemotePath.isValidName(name) || ArchiveFormat.of(name) != _format
                        ? l.fmNameInvalid
                        : widget.taken.contains(name)
                        ? l.fmNameTaken
                        : null;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _name,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(labelText: l.name, errorText: problem),
                        ),
                        const SizedBox(height: 12),
                        Text(l.fmCompressHint, style: muted),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: name.isEmpty || problem != null
                              ? null
                              : () => Navigator.of(context).pop((format: _format, name: name)),
                          child: Text(l.fmCompressDo),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [to] is a directory that does not exist yet.
typedef ExtractWish = ({String to, bool keepAccess});

/// What an archive holds, and where to put it.
Future<ExtractWish?> showExtractPage(
  BuildContext context,
  String name,
  ArchiveListing listing, {
  required String directory,
  required String folder,
  required FileHost host,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => ExtractPage(name: name, listing: listing, directory: directory, folder: folder, host: host),
  ),
);

class ExtractPage extends StatefulWidget {
  const ExtractPage({
    super.key,
    required this.name,
    required this.listing,
    required this.directory,
    required this.folder,
    required this.host,
  });
  final String name;
  final ArchiveListing listing;
  final String directory;
  final String folder;

  /// Where it is unpacked.
  final FileHost host;

  @override
  State<ExtractPage> createState() => _ExtractPageState();
}

class _ExtractPageState extends State<ExtractPage> {
  late final _directory = TextEditingController(text: widget.directory);
  late final _folder = TextEditingController(text: widget.folder);
  bool _keepAccess = false;

  /// What is left out comes first: that is what one has to know.
  late final _entries = [
    ...widget.listing.entries.where((e) => e.problem != null),
    ...widget.listing.entries.where((e) => e.problem == null),
  ];

  @override
  void dispose() {
    _directory.dispose();
    _folder.dispose();
    super.dispose();
  }

  Widget _entry(BuildContext context, ArchiveEntry e) {
    final l = context.l10n;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    final problem = switch (e.problem) {
      null => null,
      ArchiveProblem.unsafePath => l.fmArchiveUnsafePath,
      ArchiveProblem.unsafeLink => l.fmArchiveUnsafeLink,
      ArchiveProblem.special => l.fmKindSpecial,
      ArchiveProblem.duplicate => l.fmArchiveDuplicate,
      ArchiveProblem.unsupported => l.fmArchiveUnsupported,
    };
    return ListTile(
      dense: true,
      leading: Icon(
        problem != null
            ? LucideIcons.triangleAlert
            : switch (e.kind) {
                ArchiveKind.directory => LucideIcons.folder,
                ArchiveKind.link || ArchiveKind.hardLink => LucideIcons.fileSymlink,
                _ => LucideIcons.file,
              },
        size: 20,
        color: problem != null ? context.colors.warning : null,
      ),
      title: Text(shown(e.path), maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: problem != null
          ? Text(problem, style: TextStyle(color: context.colors.warning))
          : e.target != null
          ? Text('→ ${shown(e.target!)}', style: muted)
          : null,
      trailing: e.kind == ArchiveKind.file ? Text(context.fmt.bytes(e.size), style: muted) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final a = widget.listing;
    final muted = context.text.bodyMedium?.copyWith(color: context.colors.textMuted);
    return ListenableBuilder(
      listenable: Listenable.merge([_directory, _folder]),
      builder: (context, _) {
        final at = _directory.text.trim(), folder = _folder.text.trim();
        final badPath = at.isNotEmpty && !at.startsWith('/');
        final badName = folder.isNotEmpty && !RemotePath.isValidName(folder);
        final ready = at.isNotEmpty && folder.isNotEmpty && !badPath && !badName && a.files + a.directories > 0;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.fmExtract),
                Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                ),
              ],
            ),
          ),
          body: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                sliver: SliverList.list(
                  children: [
                    HostLine(widget.host),
                    const SizedBox(height: 14),
                    Text(
                      l.fmArchiveHolds(l.fmFiles(a.files), context.fmt.bytes(a.bytes)),
                      style: context.text.titleMedium,
                    ),
                    if (a.refused > 0) ...[
                      const SizedBox(height: 6),
                      Text(l.fmArchiveLeftOut(a.refused), style: TextStyle(color: context.colors.warning)),
                    ],
                    const SizedBox(height: 16),
                    TextField(
                      controller: _directory,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l.fmExtractInto,
                        errorText: badPath ? l.fmPathInvalid : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _folder,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l.fmExtractFolder,
                        errorText: badName ? l.fmNameInvalid : null,
                      ),
                    ),
                    if (widget.host.traits.rights)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l.fmExtractKeep),
                        subtitle: Text(l.fmExtractKeepHint),
                        value: _keepAccess,
                        onChanged: (v) => setState(() => _keepAccess = v),
                      ),
                    Text(l.fmExtractHint, style: muted),
                    const Divider(height: 24),
                  ],
                ),
              ),
              SliverList.builder(itemCount: _entries.length, itemBuilder: (context, i) => _entry(context, _entries[i])),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                onPressed: !ready
                    ? null
                    : () =>
                          Navigator.of(context)
                              .pop((to: RemotePath.join(RemotePath.normalize(at), folder), keepAccess: _keepAccess)),
                child: Text(l.fmExtract),
              ),
            ),
          ),
        );
      },
    );
  }
}
