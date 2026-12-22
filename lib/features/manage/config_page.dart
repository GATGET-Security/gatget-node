import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/haptics.dart';
import '../../ui/widgets/app_sheet.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../instances/instance_sections.dart';
import '../provisioning/common_fields.dart';
import '../provisioning/form_widgets.dart';
import '../provisioning/network_step.dart';
import '../tasks/task_runner.dart';
import 'manage_providers.dart';
import 'confirm_sheet.dart';

/// Edits CPU, memory, disks and network interfaces of an existing guest.
class ConfigPage extends StatelessWidget {
  const ConfigPage({super.key, required this.vmid});
  final int vmid;

  @override
  Widget build(BuildContext context) => GuestSubPage(
    vmid: vmid,
    title: context.l10n.configuration,
    builder: (context, ref, guest) {
      final config = ref.watch(editableConfigProvider(guest.ref));
      return AsyncView(
        value: config,
        onRetry: () => ref.invalidate(editableConfigProvider(guest.ref)),
        builder: (context, c, banner) => _ConfigBody(guest: guest, config: c, banner: banner),
      );
    },
  );
}

class _ConfigBody extends ConsumerWidget {
  const _ConfigBody({required this.guest, required this.config, this.banner});
  final Guest guest;
  final EditableConfig config;
  final Widget? banner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final f = context.fmt;
    final path = '/vms/${guest.vmid}';
    final canDisk = hasPrivileges(ref, path, [Privilege.vmConfigDisk]);
    final canNet = hasPrivileges(ref, path, [Privilege.vmConfigNetwork]);
    final container = guest.type == GuestType.lxc;
    final nets = config.networks;
    return PageList(
      onRefresh: () => refreshProvider(ref, editableConfigProvider(guest.ref).future),
      children: [
        ?banner,
        if (config.pending.isNotEmpty)
          FormNotice(text: l.pendingRestart(config.pending.join(', ')), warning: true, icon: LucideIcons.rotateCw),
        _ResourcesForm(key: ValueKey(config.digest), guest: guest, config: config),
        SectionHeading(l.disks),
        ListCard(
          children: [
            if (config.disks.isEmpty)
              ListTile(title: Text(l.noDisks))
            else
              for (final d in config.disks)
                NavRow(
                  icon: LucideIcons.hardDrive,
                  title: '${d.key} · ${f.bytes(d.sizeBytes)}',
                  subtitle: d.volume,
                  trailing: Icon(LucideIcons.expand, size: 18, color: context.colors.textMuted),
                  showChevron: false,
                  onTap: canDisk ? () => unawaited(_resize(context, ref, d)) : null,
                ),
          ],
        ),
        if (!canDisk) const NoPermissionHint(privilege: Privilege.vmConfigDisk),
        SectionHeading(l.network),
        ListCard(
          children: [
            for (final e in nets.entries)
              NavRow(
                icon: LucideIcons.network,
                title: e.key,
                subtitle: _describeNet(e.value),
                onTap: canNet
                    ? () => unawaited(_openNetEditor(context, guest: guest, config: config, key: e.key, raw: e.value))
                    : null,
              ),
            NavRow(
              icon: LucideIcons.plus,
              title: l.addInterface,
              onTap: canNet
                  ? () => unawaited(_openNetEditor(context, guest: guest, config: config, key: config.nextNetKey))
                  : null,
            ),
          ],
        ),
        if (!canNet) const NoPermissionHint(privilege: Privilege.vmConfigNetwork),
        if (container)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FormNotice(text: l.lxcNetLiveHint),
          ),
      ],
    );
  }

  String _describeNet(String raw) {
    final p = parsePropertyString(raw);
    return [
      p['bridge'] ?? '–',
      if (p['tag'] != null) 'VLAN ${p['tag']}',
      if (p['ip'] != null) p['ip']!,
      if (p['ip6'] != null) 'IPv6 ${p['ip6']}',
      if (p['firewall'] == '1') 'FW',
    ].join(' · ');
  }

  Future<void> _resize(BuildContext context, WidgetRef ref, ResizableDisk disk) async {
    final serverId = activeServerId(ref);
    final gib = await showAppSheet<int>(
      context: context,
      builder: (_) => _ResizeSheet(guest: guest, disk: disk),
    );
    if (gib == null || !context.mounted) return;
    final l = context.l10n;
    await runTask(
      context,
      ref,
      title: l.resizeDiskTitle(disk.key, guest.name),
      node: guest.node,
      serverId: serverId,
      vmid: guest.vmid,
      start: (repo) => repo.resizeDisk(guest.ref, disk.key, '+${gib}G', digest: config.digest),
      successMessage: l.diskResized(disk.key),
      onFinished: (c) => invalidateGuest(c, guest),
    );
  }
}

Future<void> _openNetEditor(
  BuildContext context, {
  required Guest guest,
  required EditableConfig config,
  required String key,
  String? raw,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute(
    builder: (_) => NetworkEditPage(guest: guest, netKey: key, raw: raw, digest: config.digest),
  ),
);

/// Cores, sockets, memory and swap.
class _ResourcesForm extends ConsumerStatefulWidget {
  const _ResourcesForm({super.key, required this.guest, required this.config});
  final Guest guest;
  final EditableConfig config;

  @override
  ConsumerState<_ResourcesForm> createState() => _ResourcesFormState();
}

class _ResourcesFormState extends ConsumerState<_ResourcesForm> {
  /// The server this page was opened for.
  late final String? _serverId;
  final _form = GlobalKey<FormState>();
  late final ResourceConfig _initial = widget.config.resources;
  late final _cores = TextEditingController(text: '${_initial.cores}');
  late final _sockets = TextEditingController(text: '${_initial.sockets ?? 1}');
  late final _memory = TextEditingController(text: '${_initial.memoryMiB}');
  late final _swap = TextEditingController(text: '${_initial.swapMiB ?? 0}');
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
  }

  bool get _isQemu => widget.guest.type == GuestType.qemu;

  @override
  void dispose() {
    for (final c in [_cores, _sockets, _memory, _swap]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _changes {
    final changes = <String, String>{};
    void diff(String key, TextEditingController c, int? before) {
      final v = int.tryParse(c.text.trim());
      if (v != null && v != before) changes[key] = '$v';
    }

    diff('cores', _cores, _initial.cores);
    diff('memory', _memory, _initial.memoryMiB);
    if (_isQemu) {
      diff('sockets', _sockets, _initial.sockets ?? 1);
    } else {
      diff('swap', _swap, _initial.swapMiB ?? 0);
    }
    return changes;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      Haptics.heavy(ref);
      return;
    }
    final changes = _changes;
    if (changes.isEmpty) return;
    final memory = int.tryParse(_memory.text.trim());
    final balloon = _initial.balloonMiB;
    if (_isQemu && memory != null && balloon != null && balloon > memory) {
      context.showSnack(context.l10n.balloonAboveMemory(balloon), error: true);
      return;
    }
    final l = context.l10n;
    final g = widget.guest;
    setState(() => _saving = true);
    await runTask(
      context,
      ref,
      title: l.saveConfigTitle(g.name),
      node: g.node,
      serverId: _serverId,
      start: (repo) async {
        await repo.updateConfig(g.ref, changes, digest: widget.config.digest);
        return null;
      },
      successMessage: g.isRunning ? l.configSavedRunning : l.configSaved,
      onFinished: (c) => invalidateGuest(c, g),
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final path = '/vms/${widget.guest.vmid}';
    final allowed = hasPrivileges(ref, path, [Privilege.vmConfigCpu, Privilege.vmConfigMemory]);
    return Form(
      key: _form,
      onChanged: () => setState(() {}),
      child: SectionCard(
        title: l.cpuAndMemory,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            NumberField(controller: _cores, label: l.cores, min: 1, max: 512, onChanged: (_) => setState(() {})),
            if (_isQemu) ...[
              const SizedBox(height: 12),
              NumberField(
                controller: _sockets,
                label: l.sockets,
                helper: l.socketsHint,
                min: 1,
                max: 16,
                onChanged: (_) => setState(() {}),
              ),
            ],
            const SizedBox(height: 12),
            NumberField(
              controller: _memory,
              label: l.memory,
              suffix: 'MiB',
              min: 16,
              max: 4194304,
              step: 256,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 6),
            PresetChips(
              values: memoryPresetsMiB,
              selected: int.tryParse(_memory.text),
              label: (v) => mibLabel(context, v),
              onSelected: (v) => setState(() => _memory.text = '$v'),
            ),
            if (!_isQemu) ...[
              const SizedBox(height: 12),
              NumberField(
                controller: _swap,
                label: l.swap,
                suffix: 'MiB',
                min: 0,
                max: 4194304,
                step: 256,
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (_isQemu && widget.guest.isRunning) ...[const SizedBox(height: 12), FormNotice(text: l.vmHotplugHint)],
            if (!allowed) const NoPermissionHint(privilege: '${Privilege.vmConfigCpu}, ${Privilege.vmConfigMemory}'),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: !allowed || _saving || _changes.isEmpty ? null : _save,
              icon: _saving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.save, size: 19),
              label: Text(l.saveChanges),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResizeSheet extends StatefulWidget {
  const _ResizeSheet({required this.guest, required this.disk});
  final Guest guest;
  final ResizableDisk disk;

  @override
  State<_ResizeSheet> createState() => _ResizeSheetState();
}

class _ResizeSheetState extends State<_ResizeSheet> {
  final _form = GlobalKey<FormState>();
  final _gib = TextEditingController(text: '8');

  @override
  void dispose() {
    _gib.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final add = int.tryParse(_gib.text) ?? 0;
    final newSize = widget.disk.sizeBytes + add * 1024 * 1024 * 1024;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.growDisk(widget.disk.key), style: context.text.titleLarge),
                const SizedBox(height: 4),
                Text(widget.disk.volume, style: context.text.bodySmall?.copyWith(color: context.colors.textMuted)),
                const SizedBox(height: 16),
                NumberField(
                  controller: _gib,
                  label: l.addGib,
                  suffix: 'GiB',
                  min: 1,
                  max: 65536,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 8),
                Text(l.newSize(f.bytes(newSize)), style: context.text.bodyMedium),
                const SizedBox(height: 12),
                FormNotice(
                  text: widget.guest.type == GuestType.qemu ? l.resizeVmHint : l.resizeLxcHint,
                  warning: widget.guest.type == GuestType.qemu,
                ),
                FilledButton.icon(
                  onPressed: () {
                    if (!_form.currentState!.validate()) return;
                    Navigator.of(context).pop(int.parse(_gib.text));
                  },
                  icon: const Icon(LucideIcons.expand, size: 19),
                  label: Text(l.growDiskAction),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Edits or adds one network interface.
class NetworkEditPage extends ConsumerStatefulWidget {
  const NetworkEditPage({super.key, required this.guest, required this.netKey, this.raw, this.digest});

  final Guest guest;
  final String netKey;

  /// Existing property string; `null` adds a new interface.
  final String? raw;
  final String? digest;

  @override
  ConsumerState<NetworkEditPage> createState() => _NetworkEditPageState();
}

class _NetworkEditPageState extends ConsumerState<NetworkEditPage> {
  /// The server this page was opened for.
  late final String? _serverId;
  final _form = GlobalKey<FormState>();
  late final NetDraft _draft = widget.raw == null ? NetDraft() : NetDraft.fromProperty(widget.raw!);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
  }

  bool get _container => widget.guest.type == GuestType.lxc;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  String _value() {
    if (widget.raw != null) return _draft.applyTo(widget.raw!, container: _container);
    final spec = _draft.toSpec();
    final index = widget.netKey.substring(3);
    return _container ? spec.lxcProperty(name: 'eth$index') : spec.vmProperty();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _draft.bridge == null) {
      Haptics.heavy(ref);
      return;
    }
    final l = context.l10n;
    final g = widget.guest;
    final value = _value();
    setState(() => _busy = true);
    final ok = await runTask(
      context,
      ref,
      title: l.saveInterfaceTitle(widget.netKey, g.name),
      node: g.node,
      serverId: _serverId,
      start: (repo) async {
        await repo.updateConfig(g.ref, {widget.netKey: value}, digest: widget.digest);
        return null;
      },
      successMessage: l.interfaceSaved(widget.netKey),
      onFinished: (c) => invalidateGuest(c, g),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    final l = context.l10n;
    final g = widget.guest;
    final confirmed = await showConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: l.removeInterfaceTitle(widget.netKey),
      body: l.removeInterfaceBody,
      confirmLabel: l.remove,
      destructive: true,
      target: actionTarget(context, ref, g.node, guest: g),
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final ok = await runTask(
      context,
      ref,
      title: l.removeInterfaceTitle(widget.netKey),
      node: g.node,
      serverId: _serverId,
      start: (repo) async {
        await repo.updateConfig(g.ref, const {}, delete: [widget.netKey], digest: widget.digest);
        return null;
      },
      successMessage: l.interfaceRemoved(widget.netKey),
      onFinished: (c) => invalidateGuest(c, g),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.raw == null ? l.addInterface : widget.netKey),
        actions: [
          if (widget.raw != null)
            IconButton(
              tooltip: l.remove,
              icon: Icon(LucideIcons.trash2, color: context.colors.danger),
              onPressed: _busy ? null : _remove,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            NetworkStep(node: widget.guest.node, draft: _draft, container: _container),
            if (widget.guest.isRunning) FormNotice(text: l.netChangeRunningHint, warning: true),
            FilledButton.icon(
              onPressed: _busy ? null : _save,
              icon: _busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.save, size: 19),
              label: Text(l.saveChanges),
            ),
          ],
        ),
      ),
    );
  }
}
