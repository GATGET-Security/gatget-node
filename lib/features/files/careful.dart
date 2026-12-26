import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/files/files.dart';
import '../../data/files/file_host.dart';
import '../../ui/context_ext.dart';
import '../manage/confirm_sheet.dart';

/// Where something happens, for questions: the system and how it is reached.
String hostLabel(FileHost host) => '${host.displayName} · ${host.address}';

/// A storage that is not the disk of the system: others may use it too.
String storageHint(BuildContext context, Mount m) =>
    m.isNetwork ? context.l10n.fmStorageShared(shown(m.path)) : context.l10n.fmStorageMounted(shown(m.path));

/// Asks before [concerns] are changed, if the system depends on one of them.
/// Everything else goes on without a question.
Future<bool> confirmCritical(
  BuildContext context,
  FileHost host,
  List<PathConcern> concerns, {
  required String title,
  required String confirmLabel,
}) async {
  final critical = [
    for (final c in concerns)
      if (c.critical) c,
  ];
  if (critical.isEmpty) return true;
  final l = context.l10n;
  final storages = {for (final c in critical) ?c.storage?.path: c.storage!};
  return showConfirmSheet(
    context,
    icon: LucideIcons.shieldAlert,
    title: title,
    body: l.fmCriticalBody,
    target: hostLabel(host),
    bullets: [
      for (final c in critical.take(6)) shown(c.real),
      if (critical.length > 6) l.andMore(critical.length - 6),
      for (final m in storages.values.take(3)) storageHint(context, m),
    ],
    confirmLabel: confirmLabel,
    destructive: true,
  );
}

/// What has to be typed before [files] go for good: the name, or their
/// number where a name is no help or cannot be typed.
String typedFor(List<RemoteFile> files, int count) {
  if (files.length != 1) return '$count';
  final name = files.single.name;
  return name.length <= 40 && RegExp(r'^[\x21-\x7e]+( [\x21-\x7e]+)*$').hasMatch(name) ? name : '$count';
}

/// A small sign that everything here happens with the rights of root. No
/// warning: administrators work like this on purpose.
class RootSign extends ConsumerWidget {
  const RootSign(this.host, {super.key});
  final FileHost host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (host.username != 'root') return const SizedBox.shrink();
    final l = context.l10n;
    return Tooltip(
      message: l.fmRootHint,
      triggerMode: TooltipTriggerMode.tap,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: 6),
        child: Icon(LucideIcons.shieldUser, size: 14, color: context.colors.textMuted, semanticLabel: l.fmRootHint),
      ),
    );
  }
}
