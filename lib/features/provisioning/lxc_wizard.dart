import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/data_providers.dart';
import '../../app/providers.dart';
import '../../core/proxmox/proxmox.dart';
import '../../ui/context_ext.dart';
import '../../ui/validation.dart';
import '../tasks/task_runner.dart';
import 'common_fields.dart';
import 'download_page.dart';
import 'form_widgets.dart';
import 'network_step.dart';
import 'provisioning_providers.dart';
import 'wizard.dart';

Future<void> openLxcWizard(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const LxcWizardPage()));

/// Everything the container wizard collects.
class LxcDraft extends ChangeNotifier {
  String? node;
  bool unprivileged = true;
  bool nesting = true;
  String? template;
  String? storage;
  bool start = true;
  bool onBoot = false;
  bool obscure = true;
  final vmid = TextEditingController();
  final hostname = TextEditingController();
  final password = TextEditingController();
  final password2 = TextEditingController();
  final sshKeys = TextEditingController();
  final cores = TextEditingController(text: '1');
  final memory = TextEditingController(text: '512');
  final swap = TextEditingController(text: '512');
  final disk = TextEditingController(text: '8');
  final net = NetDraft();

  void update(void Function(LxcDraft d) change) {
    change(this);
    notifyListeners();
  }

  LxcCreateSpec toSpec() => LxcCreateSpec(
    node: node!,
    vmid: int.parse(vmid.text.trim()),
    hostname: hostname.text.trim(),
    template: template!,
    storage: storage!,
    diskGiB: int.parse(disk.text),
    cores: int.parse(cores.text),
    memoryMiB: int.parse(memory.text),
    swapMiB: int.parse(swap.text),
    net: net.toSpec(),
    unprivileged: unprivileged,
    nesting: nesting,
    password: password.text,
    sshPublicKeys: sshKeys.text,
    start: start,
    onBoot: onBoot,
  );

  @override
  void dispose() {
    for (final c in [vmid, hostname, password, password2, sshKeys, cores, memory, swap, disk]) {
      c.dispose();
    }
    net.dispose();
    super.dispose();
  }
}

class LxcWizardPage extends ConsumerStatefulWidget {
  const LxcWizardPage({super.key});

  @override
  ConsumerState<LxcWizardPage> createState() => _LxcWizardPageState();
}

class _LxcWizardPageState extends ConsumerState<LxcWizardPage> {
  /// The server this page was opened for.
  late final String? _serverId;
  final _d = LxcDraft();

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
    if (!_d.unprivileged) {
      final root = await repo.permissions('/');
      if (!root.has(Privilege.sysModify)) return l.privilegedNeedsSysModify;
    }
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
    final ok = await runTask(
      context,
      ref,
      title: l.createContainerTitle(spec.vmid, spec.hostname),
      node: spec.node,
      vmid: spec.vmid,
      pendingLabel: 'create',
      serverId: _serverId,
      start: (repo) => repo.createContainer(spec),
      successMessage: l.containerCreated(spec.hostname),
      onFinished: (c) => c.invalidate(overviewProvider),
    );
    return ok;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return WizardScaffold(
      title: l.newContainer,
      finishLabel: l.create,
      finishIcon: LucideIcons.packagePlus,
      onFinish: _create,
      steps: [
        WizardStep(title: l.stepGeneral, check: _checkGeneral, builder: (_) => _GeneralStep(_d)),
        WizardStep(
          title: l.stepTemplate,
          check: () async => _d.template == null ? l.chooseTemplate : null,
          builder: (_) => _TemplateStep(_d),
        ),
        WizardStep(
          title: l.stepAccess,
          check: () async =>
              _d.password.text.isEmpty && _d.sshKeys.text.trim().isEmpty ? l.passwordOrKeyRequired : null,
          builder: (_) => _AccessStep(_d),
        ),
        WizardStep(title: l.stepResources, check: _checkResources, builder: (_) => _ResourcesStep(_d)),
        WizardStep(
          title: l.stepNetwork,
          check: () async => _d.net.bridge == null ? l.noBridges : null,
          builder: (_) => NetworkStep(node: _d.node!, draft: _d.net, container: true),
        ),
        WizardStep(title: l.stepConfirm, builder: (_) => _SummaryStep(_d)),
      ],
    );
  }
}

class _GeneralStep extends StatelessWidget {
  const _GeneralStep(this.d);
  final LxcDraft d;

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
                ..template = null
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
            controller: d.hostname,
            autofocus: true,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, validateHostname),
            decoration: InputDecoration(labelText: l.hostname, hintText: 'wiki', helperText: l.hostnameHint),
          ),
          const SizedBox(height: 8),
          SwitchRow(
            title: l.unprivilegedContainer,
            subtitle: l.unprivilegedHint,
            value: d.unprivileged,
            onChanged: (v) => d.update((d) => d.unprivileged = v),
          ),
          if (!d.unprivileged) FormNotice(text: l.privilegedWarning, warning: true),
          SwitchRow(
            title: l.nesting,
            subtitle: l.nestingHint,
            value: d.nesting,
            onChanged: (v) => d.update((d) => d.nesting = v),
          ),
        ],
      ),
    );
  }
}

class _TemplateStep extends ConsumerWidget {
  const _TemplateStep(this.d);
  final LxcDraft d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final node = d.node!;
    final templates = ref.watch(nodeContentProvider((node: node, content: 'vztmpl')));
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) {
        final list = templates.value ?? const <StorageContent>[];
        if (d.template == null && list.isNotEmpty) {
          d.template = (list.where((t) => t.fileName.startsWith('debian')).firstOrNull ?? list.first).volid;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (templates.isLoading && list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (templates.hasError && list.isEmpty)
              FormNotice(text: l.loadFailed, warning: true)
            else if (list.isEmpty)
              FormNotice(text: l.noTemplates)
            else
              Card(
                child: RadioGroup<String>(
                  groupValue: d.template,
                  onChanged: (v) => d.update((d) => d.template = v),
                  child: Column(
                    children: [
                      for (final t in list)
                        RadioListTile<String>(
                          value: t.volid,
                          title: Text(t.fileName, style: context.text.bodyMedium),
                          subtitle: Text('${t.storage} · ${context.fmt.bytes(t.size)}'),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                await openDownloadPage(context, node: node, content: DownloadContent.vztmpl);
                ref.invalidate(nodeContentProvider);
              },
              icon: const Icon(LucideIcons.download, size: 18),
              label: Text(l.downloadTemplates),
            ),
          ],
        );
      },
    );
  }
}

class _AccessStep extends StatelessWidget {
  const _AccessStep(this.d);
  final LxcDraft d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return ListenableBuilder(
      listenable: d,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormNotice(text: l.accessHint, icon: LucideIcons.keyRound),
          TextFormField(
            controller: d.password,
            obscureText: d.obscure,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            autofillHints: const [AutofillHints.newPassword],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, (v) => validatePassword(v, optional: true)),
            decoration: InputDecoration(
              labelText: l.rootPassword,
              suffixIcon: IconButton(
                tooltip: d.obscure ? l.showPassword : l.hidePassword,
                icon: Icon(d.obscure ? LucideIcons.eye : LucideIcons.eyeOff),
                onPressed: () => d.update((d) => d.obscure = !d.obscure),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: d.password2,
            obscureText: d.obscure,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) => (v ?? '') == d.password.text ? null : problemText(context, InputProblem.passwordMismatch),
            decoration: InputDecoration(labelText: l.repeatPassword),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: d.sshKeys,
            minLines: 3,
            maxLines: 6,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            keyboardType: TextInputType.multiline,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validatorFor(context, validateSshPublicKeys),
            decoration: InputDecoration(
              labelText: l.sshPublicKeys,
              helperText: l.sshPublicKeysHint,
              helperMaxLines: 3,
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResourcesStep extends StatelessWidget {
  const _ResourcesStep(this.d);
  final LxcDraft d;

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
            children: [NumberField(controller: d.cores, label: l.cores, min: 1, max: 512)],
          ),
          FormSection(
            title: l.memory,
            children: [
              NumberField(
                controller: d.memory,
                label: l.ram,
                suffix: 'MiB',
                min: 16,
                max: 4194304,
                step: 256,
                onChanged: (_) => d.update((_) {}),
              ),
              PresetChips(
                values: memoryPresetsMiB,
                selected: int.tryParse(d.memory.text),
                label: (v) => mibLabel(context, v),
                onSelected: (v) => d.update((d) => d.memory.text = '$v'),
              ),
              const SizedBox(height: 12),
              NumberField(controller: d.swap, label: l.swap, suffix: 'MiB', min: 0, max: 4194304, step: 256),
            ],
          ),
          FormSection(
            title: l.rootDisk,
            children: [
              StoragePickerField(
                node: d.node!,
                content: 'rootdir',
                label: l.storage,
                selected: d.storage,
                onChanged: (s) => d.update((d) => d.storage = s),
              ),
              const SizedBox(height: 12),
              NumberField(controller: d.disk, label: l.diskSize, suffix: 'GiB', min: 1, max: 131072),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryStep extends StatelessWidget {
  const _SummaryStep(this.d);
  final LxcDraft d;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final template = d.template?.split('/').last ?? '–';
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
                  SummaryRow(l.hostname, d.hostname.text.trim()),
                  SummaryRow(l.vmid, d.vmid.text.trim()),
                  if (d.node != null) SummaryRow(l.node, d.node!),
                  SummaryRow(l.template, template),
                  SummaryRow(
                    l.stepResources,
                    '${l.coresCount(int.tryParse(d.cores.text) ?? 1)} · ${mibLabel(context, int.tryParse(d.memory.text) ?? 0)} RAM · ${d.swap.text} MiB Swap',
                  ),
                  SummaryRow(l.rootDisk, '${d.storage ?? '–'} · ${d.disk.text} GiB'),
                  SummaryRow(l.stepNetwork, d.net.describe(context, container: true)),
                  SummaryRow(l.mode, d.unprivileged ? l.unprivileged : l.privileged),
                  SummaryRow(
                    l.stepAccess,
                    [
                      if (d.password.text.isNotEmpty) l.rootPassword,
                      if (d.sshKeys.text.trim().isNotEmpty) l.sshPublicKeys,
                    ].join(' + '),
                  ),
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
          const SizedBox(height: 4),
          FormNotice(text: l.createTaskHint),
        ],
      ),
    );
  }
}
