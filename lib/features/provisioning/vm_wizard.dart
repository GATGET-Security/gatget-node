import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/validation.dart';
import '../../ui/widgets/choice_segments.dart';
import '../tasks/task_runner.dart';
import 'common_fields.dart';
import 'download_page.dart';
import 'form_widgets.dart';
import 'network_step.dart';
import 'provisioning_providers.dart';
import 'wizard.dart';

Future<void> openVmWizard(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const VmWizardPage()));

class VmDraft extends ChangeNotifier {
  String? node;
  VmOsType os = VmOsType.linux;
  VmBios bios = VmBios.seabios;
  bool biosTouched = false;

  /// `null` = no installation medium.
  String? iso;
  bool isoChosen = false;
  String? storage;
  bool agent = true;
  bool diskFirst = true;
  bool start = false;
  bool onBoot = false;
  final vmid = TextEditingController();
  final name = TextEditingController();
  final cores = TextEditingController(text: '2');
  final sockets = TextEditingController(text: '1');
  final memory = TextEditingController(text: '2048');
  final disk = TextEditingController(text: '32');
  final net = NetDraft();

  void update(void Function(VmDraft d) change) {
    change(this);
    notifyListeners();
  }

  void setOs(VmOsType value) {
    os = value;
    if (!biosTouched) bios = value.defaultUefi ? VmBios.ovmf : VmBios.seabios;
    if (value.isWindows && int.tryParse(memory.text) != null && int.parse(memory.text) < 4096) memory.text = '4096';
    if (value.isWindows && int.tryParse(disk.text) != null && int.parse(disk.text) < 64) disk.text = '64';
    notifyListeners();
  }

  VmCreateSpec toSpec() => VmCreateSpec(
    node: node!,
    vmid: int.parse(vmid.text.trim()),
    name: name.text.trim(),
    osType: os,
    cores: int.parse(cores.text),
    sockets: int.parse(sockets.text),
    memoryMiB: int.parse(memory.text),
    storage: storage!,
    diskGiB: int.parse(disk.text),
    net: net.toSpec(),
    iso: iso,
    bios: bios,
    agent: agent,
    start: start,
    onBoot: onBoot,
    bootFromDiskFirst: diskFirst,
  );

  @override
  void dispose() {
    for (final c in [vmid, name, cores, sockets, memory, disk]) {
      c.dispose();
    }
    net.dispose();
    super.dispose();
  }
}

class VmWizardPage extends ConsumerStatefulWidget {
  const VmWizardPage({super.key});

  @override
  ConsumerState<VmWizardPage> createState() => _VmWizardPageState();
}

class _VmWizardPageState extends ConsumerState<VmWizardPage> {
  /// The server this page was opened for.
  late final String? _serverId;
  final _d = VmDraft();

  @override
  void initState() {
    super.initState();
    _serverId = activeServerId(ref);
    final nodes = ref.read(onlineNodesProvider);
    _d.node = nodes.isEmpty ? null : nodes.first.name;
    unawaited(
      ref.read(nextVmidProvider.future).then((id) {
        if (mounted && _d.vmid.text.isEmpty) _d.vmid.text = '$id';
      }, onError: (Object _) {}),
    );
  }

  @override
  void dispose() {
    _d.dispose();
    super.dispose();
  }

  Future<String?> _checkGeneral() async {
    final l = context.l10n;
    if (_d.node == null) return l.noOnlineNode;
    final repo = ref.read(repositoryProvider);
    final vmid = int.parse(_d.vmid.text.trim());
    if (!await repo.isVmidFree(vmid)) return l.vVmidTaken;
    final perms = await repo.permissions('/vms/$vmid');
    if (!perms.has(Privilege.vmAllocate)) return l.missingPrivilege(Privilege.vmAllocate);
    return null;
  }

  Future<String?> _checkResources() async {
    final l = context.l10n;
    if (_d.storage == null) return l.vRequired;
    final perms = await ref.read(repositoryProvider).permissions('/storage/${_d.storage}');
    if (!perms.has(Privilege.datastoreAllocateSpace)) return l.missingPrivilege(Privilege.datastoreAllocateSpace);
    return null;
  }

  Future<bool> _create() async {
    final spec = _d.toSpec();
    final l = context.l10n;
    return runTask(
      context,
      ref,
      title: l.createVmTitle(spec.vmid, spec.name),
      node: spec.node,
      vmid: spec.vmid,
      pendingLabel: 'create',
      serverId: _serverId,
      start: (repo) => repo.createVm(spec),
      successMessage: l.vmCreated(spec.name),
      onFinished: (c) => c.invalidate(overviewProvider),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return WizardScaffold(
      title: l.newVm,
      finishLabel: l.create,
      finishIcon: LucideIcons.monitorUp,
      onFinish: _create,
      steps: [
        WizardStep(title: l.stepGeneral, check: _checkGeneral, builder: (_) => _GeneralStep(_d)),
        WizardStep(title: l.stepMedium, builder: (_) => _MediumStep(_d)),
        WizardStep(title: l.stepSystem, builder: (_) => _SystemStep(_d)),
        WizardStep(title: l.stepResources, check: _checkResources, builder: (_) => _ResourcesStep(_d)),
        WizardStep(
          title: l.stepNetwork,
          check: () async => _d.net.bridge == null ? l.noBridges : null,
          builder: (_) => NetworkStep(node: _d.node!, draft: _d.net, container: false),
        ),
        WizardStep(title: l.stepConfirm, builder: (_) => _SummaryStep(_d)),
      ],
    );
  }
}

String osName(BuildContext context, VmOsType os) => switch (os) {
  VmOsType.linux => 'Linux',
  VmOsType.windows11 => 'Windows 11 / Server 2022+',
  VmOsType.windows10 => 'Windows 10 / Server 2019',
  VmOsType.other => context.l10n.osOther,
};

class _GeneralStep extends StatelessWidget {
  const _GeneralStep(this.d);
  final VmDraft d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NodePickerField(
            selected: d.node,
            onChanged: (n) => d.update((d) {
              d
                ..node = n
                ..storage = null
                ..iso = null
                ..isoChosen = false
                ..net.bridge = null;
            }),
          ),
          TextFormField(
            controller: d.vmid,
            keyboardType: TextInputType.number,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, validateVmid),
            decoration: InputDecoration(labelText: l.vmid, helperText: l.vmidHint),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: d.name,
            autofocus: true,
            autocorrect: false,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, validateHostname),
            decoration: InputDecoration(labelText: l.name, hintText: 'debian-vm', helperText: l.vmNameHint),
          ),
          const SizedBox(height: 16),
          FormSection(
            title: l.operatingSystem,
            children: [
              Card(
                child: RadioGroup<VmOsType>(
                  groupValue: d.os,
                  onChanged: (v) => d.setOs(v ?? VmOsType.linux),
                  child: Column(
                    children: [
                      for (final os in VmOsType.values)
                        RadioListTile<VmOsType>(value: os, title: Text(osName(context, os))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (d.os.isWindows) FormNotice(text: l.windowsHint),
        ],
      ),
    );
  }
}

class _MediumStep extends ConsumerWidget {
  const _MediumStep(this.d);
  final VmDraft d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final node = d.node!;
    final isos = ref.watch(nodeContentProvider((node: node, content: 'iso')));
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final list = isos.value ?? const <StorageContent>[];
        if (!d.isoChosen && list.isNotEmpty) {
          d
            ..iso = list.first.volid
            ..isoChosen = true;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isos.isLoading && list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (isos.hasError && list.isEmpty)
              FormNotice(text: l.loadFailed, warning: true),
            Card(
              child: RadioGroup<String?>(
                groupValue: d.iso,
                onChanged: (v) => d.update((d) {
                  d
                    ..iso = v
                    ..isoChosen = true;
                }),
                child: Column(
                  children: [
                    for (final iso in list)
                      RadioListTile<String?>(
                        value: iso.volid,
                        title: Text(iso.fileName, style: context.text.bodyMedium),
                        subtitle: Text('${iso.storage} · ${context.fmt.bytes(iso.size)}'),
                      ),
                    RadioListTile<String?>(value: null, title: Text(l.noMedium), subtitle: Text(l.noMediumHint)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await openDownloadPage(context, node: node, content: DownloadContent.iso);
                ref.invalidate(nodeContentProvider);
              },
              icon: const Icon(LucideIcons.download, size: 18),
              label: Text(l.downloadIso),
            ),
          ],
        );
      },
    );
  }
}

class _SystemStep extends StatelessWidget {
  const _SystemStep(this.d);
  final VmDraft d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormSection(
            title: l.firmware,
            hint: d.bios == VmBios.ovmf ? l.uefiHint : l.seabiosHint,
            children: [
              ChoiceSegments<VmBios>(
                choices: const [Choice(VmBios.seabios, 'SeaBIOS'), Choice(VmBios.ovmf, 'UEFI (OVMF)')],
                selected: d.bios,
                onChanged: (v) => d.update((d) {
                  d
                    ..bios = v
                    ..biosTouched = true;
                }),
              ),
            ],
          ),
          if (d.os == VmOsType.windows11 && d.bios != VmBios.ovmf) FormNotice(text: l.win11NeedsUefi, warning: true),
          FormSection(
            title: l.bootOrder,
            children: [
              Card(
                child: RadioGroup<bool>(
                  groupValue: d.diskFirst,
                  onChanged: (v) => d.update((d) => d.diskFirst = v ?? true),
                  child: Column(
                    children: [
                      RadioListTile<bool>(
                        value: true,
                        title: Text(l.bootDiskFirst),
                        subtitle: Text(l.bootDiskFirstHint),
                      ),
                      RadioListTile<bool>(value: false, title: Text(l.bootCdFirst), subtitle: Text(l.bootCdFirstHint)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          SwitchRow(
            title: l.guestAgent,
            subtitle: l.guestAgentHint,
            value: d.agent,
            onChanged: (v) => d.update((d) => d.agent = v),
          ),
          const SizedBox(height: 8),
          FormNotice(text: l.vmDefaultsHint),
        ],
      ),
    );
  }
}

class _ResourcesStep extends StatelessWidget {
  const _ResourcesStep(this.d);
  final VmDraft d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormSection(
            title: l.cpu,
            children: [
              NumberField(controller: d.cores, label: l.cores, min: 1, max: 512),
              const SizedBox(height: 12),
              NumberField(controller: d.sockets, label: l.sockets, min: 1, max: 4, helper: l.socketsHint),
            ],
          ),
          FormSection(
            title: l.memory,
            children: [
              NumberField(
                controller: d.memory,
                label: l.ram,
                suffix: 'MiB',
                min: 64,
                max: 4194304,
                step: 512,
                onChanged: (_) => d.update((_) {}),
              ),
              PresetChips(
                values: memoryPresetsMiB.skip(1).toList(),
                selected: int.tryParse(d.memory.text),
                label: (v) => mibLabel(context, v),
                onSelected: (v) => d.update((d) => d.memory.text = '$v'),
              ),
            ],
          ),
          FormSection(
            title: l.disk,
            hint: l.vmDiskHint(d.os.diskBus.toUpperCase()),
            children: [
              StoragePickerField(
                node: d.node!,
                content: 'images',
                label: l.storage,
                selected: d.storage,
                onChanged: (s) => d.update((d) => d.storage = s),
              ),
              const SizedBox(height: 12),
              NumberField(controller: d.disk, label: l.diskSize, suffix: 'GiB', min: 1, max: 131072, step: 8),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep(this.d);
  final VmDraft d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  SummaryRow(l.name, d.name.text.trim()),
                  SummaryRow(l.vmid, d.vmid.text.trim()),
                  if (d.node != null) SummaryRow(l.node, d.node!),
                  SummaryRow(l.operatingSystem, osName(context, d.os)),
                  SummaryRow(l.stepMedium, d.iso?.split('/').last ?? l.noMedium),
                  SummaryRow(
                    l.stepSystem,
                    [
                      if (d.bios == VmBios.ovmf) 'UEFI' else 'SeaBIOS',
                      if (d.os == VmOsType.windows11) 'TPM 2.0',
                      if (d.agent) l.guestAgent,
                    ].join(' · '),
                  ),
                  SummaryRow(
                    l.stepResources,
                    '${l.coresCount((int.tryParse(d.cores.text) ?? 1) * (int.tryParse(d.sockets.text) ?? 1))} · ${mibLabel(context, int.tryParse(d.memory.text) ?? 0)} RAM',
                  ),
                  SummaryRow(l.disk, '${d.storage ?? '–'} · ${d.disk.text} GiB (${d.os.diskBus.toUpperCase()})'),
                  SummaryRow(l.stepNetwork, '${d.os.nicModel.apiName} · ${d.net.describe(context, container: false)}'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          SwitchRow(title: l.startAfterCreate, value: d.start, onChanged: (v) => d.update((d) => d.start = v)),
          SwitchRow(
            title: l.startOnBoot,
            subtitle: l.startOnBootHint,
            value: d.onBoot,
            onChanged: (v) => d.update((d) => d.onBoot = v),
          ),
          FormNotice(text: l.createTaskHint),
        ],
      ),
    );
  }
}
