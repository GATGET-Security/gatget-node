import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/choice_segments.dart';
import '../provisioning/common_fields.dart';
import '../provisioning/form_widgets.dart';
import '../tasks/task_runner.dart';
import 'confirm_sheet.dart';
import 'manage_providers.dart';

Future<void> openRestorePage(BuildContext context, Guest guest, BackupEntry backup) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => RestorePage(guest: guest, backup: backup),
      ),
    );

/// Restores a backup as a new guest or over the existing one.
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key, required this.guest, required this.backup});
  final Guest guest;
  final BackupEntry backup;

  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> {
  final _form = GlobalKey<FormState>();
  final _vmid = TextEditingController();
  bool _overwrite = false;
  bool _unique = true;
  bool _start = false;
  bool _sameStorage = true;
  String? _storage;
  bool _busy = false;
  String? _vmidError;
  late final String? _serverId;

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
    unawaited(
      ref.read(repositoryProvider).nextVmid().then((id) {
        if (mounted && _vmid.text.isEmpty) setState(() => _vmid.text = '$id');
      }, onError: (_) {}),
    );
  }

  @override
  void dispose() {
    _vmid.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _vmidError = null);
    if (!_form.currentState!.validate()) {
      Haptics.heavy(ref);
      return;
    }
    final l = context.l10n;
    final g = widget.guest;
    final repo = ref.read(repositoryProvider);
    final serverId = _serverId;
    if (!sameServer(context, ref, serverId)) return;
    final overwrite = _overwrite;
    final targetId = overwrite ? g.vmid : int.parse(_vmid.text.trim());
    // Frozen now: later edits of the form cannot change what runs after the
    // checks and the confirmation below.
    final spec = RestoreSpec(
      node: g.node,
      type: g.type,
      archive: widget.backup.volid,
      vmid: targetId,
      storage: _sameStorage ? null : _storage,
      overwrite: overwrite,
      unique: !overwrite && _unique,
      start: _start,
    );
    setState(() => _busy = true);
    try {
      if (!overwrite && !await repo.isVmidFree(targetId)) {
        setState(() => _vmidError = l.vVmidTaken);
        return;
      }
      final perms = await repo.permissions('/vms/$targetId');
      if (!mounted) return;
      final needed = overwrite ? Privilege.vmBackup : Privilege.vmAllocate;
      final access = perms.access(needed);
      if (access == Access.denied) {
        context.showSnack(l.missingPrivilege(needed), error: true);
        return;
      }
      if (overwrite) {
        final ok = await showConfirmSheet(
          context,
          icon: LucideIcons.archiveRestore,
          title: l.restoreOverwriteTitle(g.name),
          body: l.restoreOverwriteBody(context.when(widget.backup.created)),
          confirmLabel: l.restoreOverwriteAction,
          destructive: true,
          typeToConfirm: '${g.vmid}',
          target: actionTarget(context, ref, g.node),
          access: access,
        );
        if (!ok || !mounted) return;
      }
      final ok = await runTask(
        context,
        ref,
        title: l.restoreTitle(targetId),
        node: g.node,
        vmid: overwrite ? g.vmid : null,
        pendingLabel: 'restore',
        serverId: serverId,
        actionKey: 'restore|${spec.node}|${spec.vmid}',
        start: (repo) => repo.restoreBackup(spec),
        successMessage: l.restoreDone(targetId),
        onFinished: (c) {
          invalidateGuest(c, g);
          c.invalidate(overviewProvider);
        },
      );
      if (ok && mounted) Navigator.of(context).pop();
    } on ProxmoxException catch (e) {
      if (mounted) await showErrorDetails(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final g = widget.guest;
    final b = widget.backup;
    final stopped = g.state == GuestState.stopped;
    return Scaffold(
      appBar: AppBar(title: Text(l.restoreBackup)),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SummaryRow(l.created, context.when(b.created)),
                    SummaryRow(l.storage, b.storage),
                    SummaryRow(l.size, f.bytes(b.size)),
                    if (b.notes != null && b.notes!.isNotEmpty) SummaryRow(l.notes, b.notes!),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FormSection(
              title: l.restoreTarget,
              children: [
                ChoiceSegments<bool>(
                  choices: [
                    Choice(false, l.restoreAsNew, icon: LucideIcons.copyPlus),
                    Choice(true, l.restoreReplace, icon: LucideIcons.replace, enabled: !g.template),
                  ],
                  selected: _overwrite,
                  onChanged: (v) => setState(() => _overwrite = v),
                ),
                const SizedBox(height: 12),
                if (_overwrite) ...[
                  FormNotice(text: l.restoreReplaceHint(context.guestCode(g)), warning: true),
                  if (!stopped) FormNotice(text: l.restoreNeedsStop, warning: true, icon: LucideIcons.octagonX),
                ] else ...[
                  TextFormField(
                    controller: _vmid,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: validatorFor(context, (v) => validateVmid(v)),
                    decoration: InputDecoration(labelText: l.newVmid, errorText: _vmidError),
                  ),
                  SwitchRow(
                    title: l.uniqueMac,
                    subtitle: l.uniqueMacHint,
                    value: _unique,
                    onChanged: (v) => setState(() => _unique = v),
                  ),
                ],
              ],
            ),
            FormSection(
              title: l.storage,
              children: [
                SwitchRow(
                  title: l.storageFromBackup,
                  value: _sameStorage,
                  onChanged: (v) => setState(() => _sameStorage = v),
                ),
                if (!_sameStorage)
                  StoragePickerField(
                    node: g.node,
                    content: g.type == GuestType.qemu ? 'images' : 'rootdir',
                    label: l.targetStorage,
                    selected: _storage,
                    onChanged: (s) => setState(() => _storage = s),
                  ),
              ],
            ),
            SwitchRow(title: l.startAfterRestore, value: _start, onChanged: (v) => setState(() => _start = v)),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: _overwrite ? FilledButton.styleFrom(backgroundColor: context.colors.danger) : null,
              onPressed: _busy || (_overwrite && !stopped) ? null : _restore,
              icon: _busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.archiveRestore, size: 19),
              label: Text(l.restoreBackup),
            ),
          ],
        ),
      ),
    );
  }
}
