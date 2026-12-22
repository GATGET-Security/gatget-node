import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/choice_segments.dart';
import '../tasks/task_runner.dart';
import 'common_fields.dart';
import 'form_widgets.dart';
import 'provisioning_providers.dart';

Future<void> openDownloadPage(BuildContext context, {required String node, DownloadContent? content}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => DownloadPage(node: node, initialContent: content),
      ),
    );

/// Downloads container templates from the Proxmox appliance index, or ISO
/// images and templates from an HTTPS URL, directly onto a node's storage.
class DownloadPage extends ConsumerWidget {
  const DownloadPage({super.key, required this.node, this.initialContent});

  final String node;
  final DownloadContent? initialContent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return DefaultTabController(
      length: 2,
      initialIndex: initialContent == DownloadContent.iso ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.downloadTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l.templatesTab),
              Tab(text: l.fromUrlTab),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AppliancesTab(node: node),
            _UrlTab(node: node, initialContent: initialContent ?? DownloadContent.iso),
          ],
        ),
      ),
    );
  }
}

class _AppliancesTab extends ConsumerStatefulWidget {
  const _AppliancesTab({required this.node});
  final String node;

  @override
  ConsumerState<_AppliancesTab> createState() => _AppliancesTabState();
}

class _AppliancesTabState extends ConsumerState<_AppliancesTab> {
  /// The server this page was opened for.
  late final String? _serverId;
  String? _storage;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
  }

  Future<void> _download(ApplianceTemplate t) async {
    final l = context.l10n;
    final storage = _storage;
    if (storage == null) return;
    await runTask(
      context,
      ref,
      title: l.downloadingFile(t.template),
      node: widget.node,
      serverId: _serverId,
      start: (repo) => repo.downloadAppliance(widget.node, storage, t.template),
      successMessage: l.downloadDone(t.template),
      onFinished: invalidateContent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final node = widget.node;
    final appliances = ref.watch(appliancesProvider(node));
    final existing = _storage == null
        ? const <String>{}
        : {
            for (final c
                in ref.watch(storageContentProvider((node: node, storage: _storage!, content: 'vztmpl'))).value ??
                    const <StorageContent>[])
              c.fileName,
          };
    final allowed = _storage == null || hasPrivileges(ref, '/storage/$_storage', [Privilege.datastoreAllocateTemplate]);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: StoragePickerField(
            node: node,
            content: 'vztmpl',
            label: l.targetStorage,
            selected: _storage,
            onChanged: (s) => setState(() => _storage = s),
          ),
        ),
        if (!allowed)
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: NoPermissionHint(privilege: Privilege.datastoreAllocateTemplate),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: InputDecoration(
              isDense: true,
              hintText: l.searchTemplates,
              prefixIcon: const Icon(LucideIcons.search, size: 19),
            ),
          ),
        ),
        Expanded(
          child: AsyncView(
            value: appliances,
            onRetry: () => ref.invalidate(appliancesProvider(node)),
            builder: (context, list, banner) {
              final filtered = list
                  .where(
                    (t) =>
                        _query.isEmpty ||
                        t.headline.toLowerCase().contains(_query) ||
                        t.template.toLowerCase().contains(_query),
                  )
                  .toList();
              if (filtered.isEmpty) return EmptyHint(icon: LucideIcons.searchX, text: l.noMatches);
              return RefreshIndicator(
                onRefresh: () => refreshProvider(ref, appliancesProvider(node).future),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 24),
                  itemCount: filtered.length + (banner == null ? 0 : 1),
                  separatorBuilder: (_, _) => const Divider(indent: 16, endIndent: 16),
                  itemBuilder: (context, i) {
                    if (banner != null && i == 0) return banner;
                    final t = filtered[i - (banner == null ? 0 : 1)];
                    final have = existing.contains(t.template);
                    return ListTile(
                      leading: Icon(t.isSystem ? LucideIcons.box : LucideIcons.package),
                      title: Text(t.headline),
                      subtitle: Text(
                        [t.template, if (t.description != null) t.description!].join('\n'),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      isThreeLine: t.description != null,
                      trailing: have
                          ? Tooltip(
                              message: l.alreadyDownloaded,
                              child: Icon(Icons.check_circle_rounded, color: context.colors.success),
                            )
                          : IconButton(
                              tooltip: l.download,
                              icon: const Icon(LucideIcons.download),
                              onPressed: allowed && _storage != null ? () => unawaited(_download(t)) : null,
                            ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _UrlTab extends ConsumerStatefulWidget {
  const _UrlTab({required this.node, required this.initialContent});
  final String node;
  final DownloadContent initialContent;

  @override
  ConsumerState<_UrlTab> createState() => _UrlTabState();
}

class _UrlTabState extends ConsumerState<_UrlTab> {
  /// The server this page was opened for.
  late final String? _serverId;
  final _form = GlobalKey<FormState>();
  final _url = TextEditingController();
  final _file = TextEditingController();
  final _checksum = TextEditingController();
  late DownloadContent _content = widget.initialContent;
  ChecksumAlgorithm _algorithm = ChecksumAlgorithm.sha256;
  String? _storage;
  bool _fileTouched = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
  }

  @override
  void dispose() {
    _url.dispose();
    _file.dispose();
    _checksum.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!_form.currentState!.validate() || _storage == null) {
      Haptics.heavy(ref);
      return;
    }
    final l = context.l10n;
    final repo = ref.read(repositoryProvider);
    setState(() => _busy = true);
    try {
      final storagePerms = await repo.permissions('/storage/$_storage');
      final root = await repo.permissions('/');
      final nodePerms = await repo.permissions('/nodes/${widget.node}');
      final network =
          root.hasAll([Privilege.sysAudit, Privilege.sysModify]) || nodePerms.has(Privilege.sysAccessNetwork);
      if (!mounted) return;
      if (!storagePerms.has(Privilege.datastoreAllocateTemplate)) {
        context.showSnack(l.missingPrivilege(Privilege.datastoreAllocateTemplate), error: true);
        return;
      }
      if (!network) {
        context.showSnack(l.missingPrivilege(Privilege.sysAccessNetwork), error: true);
        return;
      }
      final spec = DownloadSpec(
        node: widget.node,
        storage: _storage!,
        url: _url.text,
        fileName: _file.text,
        content: _content,
        checksum: _checksum.text,
        algorithm: _algorithm,
      );
      final ok = await runTask(
        context,
        ref,
        title: l.downloadingFile(spec.fileName.trim()),
        node: widget.node,
        serverId: _serverId,
        start: (repo) => repo.downloadUrl(spec),
        successMessage: l.downloadDone(spec.fileName.trim()),
        onFinished: invalidateContent,
      );
      if (ok && mounted) {
        _url.clear();
        _file.clear();
        _checksum.clear();
        _fileTouched = false;
      }
    } on ProxmoxException catch (e) {
      if (mounted) await showErrorDetails(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          ChoiceSegments<DownloadContent>(
            choices: [
              Choice(DownloadContent.iso, l.isoImage, icon: LucideIcons.disc3),
              Choice(DownloadContent.vztmpl, l.containerTemplate, icon: LucideIcons.box),
            ],
            selected: _content,
            onChanged: (v) => setState(() {
              _content = v;
              _storage = null;
            }),
          ),
          const SizedBox(height: 16),
          StoragePickerField(
            key: ValueKey(_content),
            node: widget.node,
            content: _content.apiName,
            label: l.targetStorage,
            selected: _storage,
            onChanged: (s) => setState(() => _storage = s),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, validateDownloadUrl),
            onChanged: (v) {
              if (!_fileTouched) _file.text = suggestFileName(v);
            },
            decoration: InputDecoration(
              labelText: l.downloadUrl,
              hintText: 'https://…/image.iso',
              prefixIcon: const Icon(LucideIcons.link, size: 19),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _file,
            autocorrect: false,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, (v) => validateDownloadFileName(v, _content)),
            onChanged: (_) => _fileTouched = true,
            decoration: InputDecoration(labelText: l.fileName, helperText: _content.extensions.join(', ')),
          ),
          const SizedBox(height: 20),
          FormSection(
            title: l.checksumOptional,
            hint: l.checksumHint,
            children: [
              ChoiceSegments<ChecksumAlgorithm>(
                showSelectedIcon: false,
                choices: [for (final a in ChecksumAlgorithm.values) Choice(a, a.name.toUpperCase())],
                selected: _algorithm,
                onChanged: (v) => setState(() => _algorithm = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _checksum,
                autocorrect: false,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: validatorFor(context, (v) => validateChecksum(v, _algorithm)),
                decoration: InputDecoration(labelText: l.checksum),
              ),
            ],
          ),
          FormNotice(text: l.downloadSecurityHint, icon: LucideIcons.shieldCheck),
          FilledButton.icon(
            onPressed: _busy ? null : _start,
            icon: _busy
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(LucideIcons.download, size: 19),
            label: Text(l.startDownload),
          ),
        ],
      ),
    );
  }
}
