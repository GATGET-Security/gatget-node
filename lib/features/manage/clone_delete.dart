import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/file_links.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/proxmox/proxmox.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/labels.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/choice_segments.dart';
import '../provisioning/common_fields.dart';
import '../provisioning/form_widgets.dart';
import '../provisioning/provisioning_providers.dart';
import '../tasks/task_runner.dart';
import 'confirm_sheet.dart';
import 'manage_providers.dart';

Future<void> openClonePage(BuildContext context, Guest guest) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => ClonePage(guest: guest)));

/// Copies a guest (full clone) or – for templates – creates a linked clone.
class ClonePage extends ConsumerStatefulWidget {
  const ClonePage({super.key, required this.guest});
  final Guest guest;

  @override
  ConsumerState<ClonePage> createState() => _ClonePageState();
}

class _ClonePageState extends ConsumerState<ClonePage> {
  /// The server this page was opened for.
  late final String? _serverId;
  final _form = GlobalKey<FormState>();
  final _vmid = TextEditingController();
  late final _name = TextEditingController(text: _suggestName(widget.guest.name));
  late bool _full = !widget.guest.template;
  bool _sameStorage = true;
  String? _storage;
  bool _busy = false;
  String? _vmidError;

  static String _suggestName(String name) {
    final base = name.length > 56 ? name.substring(0, 56) : name;
    return '$base-clone';
  }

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
    _name.dispose();
    super.dispose();
  }

  Future<void> _clone() async {
    if (_busy) return;
    setState(() => _vmidError = null);
    if (!_form.currentState!.validate()) {
      Haptics.heavy(ref);
      return;
    }
    final l = context.l10n;
    final g = widget.guest;
    final repo = ref.read(repositoryProvider);
    final newId = int.parse(_vmid.text.trim());
    setState(() => _busy = true);
    try {
      if (!await repo.isVmidFree(newId)) {
        setState(() => _vmidError = l.vVmidTaken);
        return;
      }
      final source = await repo.permissions('/vms/${g.vmid}');
      final target = await repo.permissions('/vms/$newId');
      if (!mounted) return;
      if (!source.has(Privilege.vmClone)) {
        context.showSnack(l.missingPrivilege(Privilege.vmClone), error: true);
        return;
      }
      if (!target.has(Privilege.vmAllocate)) {
        context.showSnack(l.missingPrivilege(Privilege.vmAllocate), error: true);
        return;
      }
      final spec = CloneSpec(
        newId: newId,
        name: _name.text.trim(),
        full: _full,
        storage: _full && !_sameStorage ? _storage : null,
      );
      final ok = await runTask(
        context,
        ref,
        title: l.cloneTitle(g.name, newId),
        node: g.node,
        vmid: g.vmid,
        pendingLabel: 'clone',
        serverId: _serverId,
        start: (repo) => repo.cloneGuest(g.ref, spec),
        successMessage: l.cloneDone(spec.name, newId),
        onFinished: (c) => c.invalidate(overviewProvider),
      );
      if (ok && mounted) context.closePage();
    } on ProxmoxException catch (e) {
      if (mounted) await showErrorDetails(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final g = widget.guest;
    final content = g.type == GuestType.qemu ? 'images' : 'rootdir';
    return Scaffold(
      appBar: AppBar(title: Text(l.cloneOf(g.name))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            TextFormField(
              controller: _vmid,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: validatorFor(context, (v) => validateVmid(v)),
              decoration: InputDecoration(labelText: l.newVmid, helperText: l.vmidHint, errorText: _vmidError),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _name,
              autocorrect: false,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: validatorFor(context, validateHostname),
              decoration: InputDecoration(labelText: g.type == GuestType.lxc ? l.hostname : l.name),
            ),
            const SizedBox(height: 16),
            FormSection(
              title: l.cloneMode,
              children: [
                ChoiceSegments<bool>(
                  choices: [
                    Choice(true, l.fullClone, icon: LucideIcons.copy),
                    Choice(false, l.linkedClone, icon: LucideIcons.link, enabled: g.template),
                  ],
                  selected: _full,
                  onChanged: (v) => setState(() => _full = v),
                ),
                const SizedBox(height: 8),
                Text(
                  _full ? l.fullCloneHint : l.linkedCloneHint,
                  style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                ),
                if (!g.template)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l.linkedCloneOnlyTemplates,
                      style: context.text.bodySmall?.copyWith(color: context.colors.textMuted),
                    ),
                  ),
              ],
            ),
            if (_full)
              FormSection(
                title: l.storage,
                children: [
                  SwitchRow(
                    title: l.sameStorage,
                    value: _sameStorage,
                    onChanged: (v) => setState(() => _sameStorage = v),
                  ),
                  if (!_sameStorage)
                    StoragePickerField(
                      node: g.node,
                      content: content,
                      label: l.targetStorage,
                      selected: _storage,
                      onChanged: (s) => setState(() => _storage = s),
                    ),
                ],
              ),
            if (g.isRunning) FormNotice(text: l.cloneRunningHint, warning: true),
            FilledButton.icon(
              onPressed: _busy ? null : _clone,
              icon: _busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.copy, size: 19),
              label: Text(l.clone),
            ),
          ],
        ),
      ),
    );
  }
}

/// Deletes a stopped guest after the user typed its VMID.
Future<void> confirmDeleteGuest(BuildContext context, WidgetRef ref, Guest guest) async {
  final l = context.l10n;
  if (guest.state != GuestState.stopped) {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteGuestTitle(guest.name)),
        content: Text(l.deleteNeedsStop),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.close))],
      ),
    );
    return;
  }
  final serverId = activeServerId(ref);
  final repo = ref.read(repositoryProvider);
  // Re-read the state: the list the user tapped in may be stale.
  final GuestDetails fresh;
  try {
    fresh = await repo.guestDetails(guest);
  } on ProxmoxException catch (e) {
    if (context.mounted) await showErrorDetails(context, e);
    return;
  }
  if (!context.mounted || !sameServer(context, ref, serverId)) return;
  if (fresh.guest.state != GuestState.stopped) {
    context.showSnack(l.deleteNeedsStop, error: true);
    return;
  }
  final perms = await repo.permissions('/vms/${guest.vmid}');
  if (!context.mounted) return;
  final access = perms.access(Privilege.vmAllocate);
  if (access == Access.denied) {
    context.showSnack(l.missingPrivilege(Privilege.vmAllocate), error: true);
    return;
  }
  final ok = await showConfirmSheet(
    context,
    icon: LucideIcons.trash2,
    title: l.deleteGuestTitle('${guest.name} (${context.guestCode(guest)})'),
    body: l.deleteGuestBody,
    bullets: [l.deleteGuestDisks, l.deleteGuestJobs, l.deleteGuestBackupsKept],
    confirmLabel: l.deletePermanently,
    destructive: true,
    typeToConfirm: '${guest.vmid}',
    target: actionTarget(context, ref, guest.node),
    access: access,
  );
  if (!ok || !context.mounted) return;
  final router = GoRouter.maybeOf(context);
  final success = await runTask(
    context,
    ref,
    title: l.deleteGuestTitle(guest.name),
    node: guest.node,
    vmid: guest.vmid,
    pendingLabel: 'delete',
    serverId: serverId,
    start: (repo) => repo.deleteGuest(guest.ref),
    successMessage: l.guestDeleted(guest.name),
    onFinished: (c) {
      invalidateGuest(c, guest);
      invalidateContent(c);
    },
  );
  if (success) {
    // The number may belong to another guest one day.
    if (serverId != null) unawaited(ref.read(fileLinksProvider).remove(serverId, MaintenanceTarget.guest(guest)));
    unawaited(ref.read(favoritesProvider.notifier).remove(guest.vmid));
    router?.go(Routes.instances);
  }
}
