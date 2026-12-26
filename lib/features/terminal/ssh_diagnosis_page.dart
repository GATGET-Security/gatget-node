import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/container_files.dart';
import '../../app/file_home.dart';
import '../../app/file_links.dart';
import '../../app/maintenance_providers.dart';
import '../../app/providers.dart';
import '../../app/remote_access.dart';
import '../../app/router.dart';
import '../../app/ssh_providers.dart';
import '../../app/ssh_suggestions.dart';
import '../../core/maintenance/maintenance.dart';
import '../../data/maintenance/target.dart';
import '../../data/ssh/ssh_diagnosis.dart';
import '../../data/ssh/ssh_host.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/context_ext.dart';
import '../../ui/vpn_labels.dart';
import '../../ui/widgets/async_view.dart';
import '../../ui/widgets/cards.dart';
import '../files/container_access.dart';
import '../files/file_sheets.dart' show HostLine;
import '../tasks/task_runner.dart';
import '../vpn/vpn_actions.dart';
import 'ssh_host_page.dart';
import 'ssh_prompts.dart';

/// Looks step by step how far the connection to [host] gets. Only on the
/// user's request, never by itself.
Future<void> openSshDiagnosis(BuildContext context, SshHost host) => Navigator.of(
  context,
  rootNavigator: true,
).push(MaterialPageRoute<void>(builder: (_) => SshDiagnosisPage(host: host)));

/// What a look into the system says about [d]: only what was seen there.
List<String> insideFindings(AppLocalizations l, SshServerFacts f, SshHost host, SshDiagnosis d) => [
  if (f.program == SshProgram.none)
    l.dgNotInstalled
  else ...[
    if (f.running == false) f.enabled == false ? l.dgDisabled : l.dgNotRunning,
    if (d.failed == DiagnosisStep.port && f.ports.isNotEmpty && !f.ports.contains(host.port))
      l.dgOtherPort(f.ports.join(', '), host.port),
    if (host.auth == SshAuthMethod.password && f.password == false) l.dgNoPasswords,
    if (host.auth == SshAuthMethod.key && f.keys == false) l.dgNoKeys,
    if (host.username == 'root' && f.root == RootLogin.never) l.dgRootNever,
    if (host.username == 'root' && host.auth == SshAuthMethod.password && f.root == RootLogin.keysOnly)
      l.dgRootKeysOnly,
    if (f.sftp == false) l.dgNoSftp,
  ],
];

class SshDiagnosisPage extends ConsumerStatefulWidget {
  const SshDiagnosisPage({super.key, required this.host});
  final SshHost host;

  @override
  ConsumerState<SshDiagnosisPage> createState() => _SshDiagnosisPageState();
}

class _SshDiagnosisPageState extends ConsumerState<SshDiagnosisPage> {
  SshDiagnosis _state = const SshDiagnosis();
  StreamSubscription<SshDiagnosis>? _run;
  bool _running = false;
  int _generation = 0;

  bool _looking = false;
  SshServerFacts? _inside;
  Object? _insideError;

  /// As it is saved now: it may have been edited since.
  SshHost get _host => ref.read(sshHostsProvider).byId(widget.host.id) ?? widget.host;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_run?.cancel());
    super.dispose();
  }

  void _start() {
    if (!mounted) return;
    final generation = ++_generation;
    unawaited(_run?.cancel());
    setState(() {
      _running = true;
      _state = const SshDiagnosis();
      _inside = null;
      _insideError = null;
    });
    void end() {
      if (mounted && generation == _generation) setState(() => _running = false);
    }

    _run = ref
        .read(sshConnectorProvider)
        .diagnose(_host, prompter: DialogSshPrompter(() => mounted ? context : null))
        .listen(
          (d) {
            if (mounted && generation == _generation) setState(() => _state = d);
          },
          onError: (Object e) {
            if (mounted && generation == _generation) {
              setState(() => _state = _state.stoppedAt(DiagnosisStep.signIn, e));
            }
            end();
          },
          onDone: end,
        );
  }

  /// The system of the active server this host was chosen for.
  MaintenanceTarget? _system() {
    final server = ref.watch(activeServerProvider)?.id;
    if (server == null) return null;
    final keys = {
      ...?ref.watch(fileSystemsProvider)[widget.host.id]?.keys,
      for (final e in ref.watch(maintenanceViewProvider).links.entries)
        if (e.value == widget.host.id) e.key,
    };
    // The way inside must not be the one that is broken.
    bool other(MaintenanceTarget t) => switch (t.kind) {
      SystemKind.lxc => (ref.watch(nodeHostProvider(t.node!))?.id ?? widget.host.id) != widget.host.id,
      SystemKind.qemu => true,
      _ => false,
    };
    return [
      for (final s in ref.watch(knownSystemsProvider(server)))
        if (keys.contains(s.key) && other(s.target)) s.target,
    ].firstOrNull;
  }

  Future<void> _look(MaintenanceTarget target) async {
    final server = activeServerId(ref);
    setState(() {
      _looking = true;
      _inside = null;
      _insideError = null;
    });
    SshServerFacts? facts;
    Object? error;
    try {
      facts = await ref
          .read(maintenanceBackendProvider)
          .sshServer(target, prompter: DialogSshPrompter(() => mounted ? context : null));
    } on Object catch (e) {
      error = e;
    }
    if (!mounted) return;
    setState(() {
      _looking = false;
      if (server == activeServerId(ref)) {
        _inside = facts;
        _insideError = error;
      }
    });
  }

  /// Opens the saved host with another address. A new one means a new
  /// confirmation of the host key, and no stored password goes there.
  Future<void> _use(SshHost host, String address) async {
    if (await openSshHostPage(context, host: host, address: address) != null) _start();
  }

  Future<void> _viaNode(MaintenanceTarget target) async {
    final router = GoRouter.of(context);
    final place = await openContainer(context, ref, target);
    if (place == null || !mounted) return;
    Navigator.of(context).pop();
    router.go(Routes.filesOf(place.id));
  }

  ({String title, String hint}) _explain(AppLocalizations l, SshHost host) {
    final d = _state;
    final error = d.error!;
    if (d.failed == DiagnosisStep.signIn && error is SshException && error.kind == SshFailure.authFailed) {
      final password = host.auth == SshAuthMethod.password;
      if (error.detail == SshConnector.passwordRequired) return (title: l.dgCancelled, hint: l.dgCancelledHint);
      if (password && d.noPasswords) return (title: l.dgNoPasswords, hint: l.dgNoPasswordsHint);
      if (!password && d.noKeys) return (title: l.dgNoKeys, hint: l.dgNoKeysHint);
      return (
        title: l.dgRefused,
        hint: [
          // Only if it said what it takes.
          if (d.methods != null) password ? l.dgRefusedPassword : l.dgRefusedKey,
          // The server does not say which: it is a possibility, not a cause.
          if (password && host.username == 'root') l.dgRefusedRoot,
        ].join(' '),
      );
    }
    return describeError(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = context.colors;
    final host = ref.watch(sshHostsProvider).byId(widget.host.id) ?? widget.host;
    final d = _state;
    final way = ref.watch(connectionStatusProvider);
    final system = _system();
    final next = DiagnosisStep.values.where((s) => !d.done.contains(s)).firstOrNull;
    String label(DiagnosisStep s) => switch (s) {
      DiagnosisStep.name => l.dgStepName,
      DiagnosisStep.port => l.dgStepPort(host.port),
      DiagnosisStep.greeting => l.dgStepGreeting,
      DiagnosisStep.signIn => l.dgStepSignIn(host.username),
      DiagnosisStep.files => l.dgStepFiles,
    };
    // Nobody answers there: perhaps the system moved to another address.
    final moved = system != null && !host.demo && (d.failed == DiagnosisStep.name || d.failed == DiagnosisStep.port)
        ? ref.watch(sshSuggestionsProvider(system)).value?.addresses ?? const <String>[]
        : const <String>[];
    final findings = _inside == null ? const <String>[] : insideFindings(l, _inside!, host, d);

    return Scaffold(
      appBar: AppBar(title: Text(l.dgTitle)),
      body: PageList(
        children: [
          HostLine(host),
          const SizedBox(height: 12),
          if (way.problem != null) ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(describePathProblem(l, way.problem).title, style: context.text.titleMedium),
                  const SizedBox(height: 4),
                  Text(describePathProblem(l, way.problem).hint, style: context.text.bodyMedium),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: pathActions(context, ref, way.problem)),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          SectionCard(
            child: Column(
              children: [
                for (final s in DiagnosisStep.values)
                  Semantics(
                    container: true,
                    label: d.done.contains(s)
                        ? l.dgOk
                        : d.failed == s
                        ? l.dgFailed
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          SizedBox.square(
                            dimension: 22,
                            child: d.done.contains(s)
                                ? Icon(LucideIcons.circleCheck, size: 20, color: c.success)
                                : d.failed == s
                                ? Icon(LucideIcons.circleX, size: 20, color: c.danger)
                                : _running && s == next
                                ? const Padding(
                                    padding: EdgeInsets.all(3),
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Icon(LucideIcons.circleDashed, size: 20, color: c.textMuted),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              label(s),
                              style: d.done.contains(s) || d.failed == s || _running && s == next
                                  ? null
                                  : TextStyle(color: c.textMuted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (d.failed != null) ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_explain(l, host).title, style: context.text.titleMedium),
                  if (_explain(l, host).hint case final hint when hint.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(hint, style: context.text.bodyMedium),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ] else if (d.isOver) ...[
            SectionCard(child: Text(l.dgAllGood, style: context.text.bodyMedium)),
            const SizedBox(height: 12),
          ],
          if (moved.isNotEmpty && !moved.contains(host.host.toLowerCase())) ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.dgOtherAddress(system!.name), style: context.text.titleMedium),
                  const SizedBox(height: 4),
                  Text(l.dgOtherAddressHint(host.host, moved.take(3).join(', ')), style: context.text.bodyMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final a in moved.take(3))
                        FilledButton.tonal(onPressed: () => unawaited(_use(host, a)), child: Text(l.dgUseAddress(a))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (d.failed != null && system != null) ...[
            if (_inside != null)
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.dgInsideTitle(system.name), style: context.text.titleMedium),
                    const SizedBox(height: 4),
                    for (final f in findings)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('• $f', style: context.text.bodyMedium),
                      ),
                    if (findings.isEmpty)
                      Text(
                        _inside!.running == true ? l.dgInsideNothing : l.dgInsideUnknown,
                        style: context.text.bodyMedium,
                      ),
                    const SizedBox(height: 8),
                    Text(l.dgInsideNoChange, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
                  ],
                ),
              )
            else if (_insideError case final e?)
              SectionCard(
                child: Text('${l.dgInsideFailed} ${describeError(context, e).title}', style: context.text.bodyMedium),
              )
            else
              OutlinedButton.icon(
                onPressed: _looking ? null : () => unawaited(_look(system)),
                icon: _looking
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(LucideIcons.scanSearch, size: 18),
                label: Text(l.dgInside),
              ),
            const SizedBox(height: 12),
            if (isContainer(system)) ...[
              FilledButton.tonalIcon(
                onPressed: () => unawaited(_viaNode(system)),
                icon: const Icon(LucideIcons.box, size: 18),
                label: Text(l.ctOpenVia),
              ),
              const SizedBox(height: 4),
              Text(l.dgViaHint, style: context.text.bodySmall?.copyWith(color: c.textMuted)),
              const SizedBox(height: 12),
            ],
          ],
          if (!_running)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(onPressed: _start, child: Text(l.dgAgain)),
                ),
                if (!host.demo) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => unawaited(openSshHostPage(context, host: host)),
                      child: Text(l.sshEditHost),
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
