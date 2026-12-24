import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_home.dart';
import '../../data/maintenance/target.dart';
import '../../ui/context_ext.dart';
import '../../ui/labels.dart';
import '../../ui/widgets/guest_icon.dart';

IconData systemIcon(KnownSystem s) => switch (s) {
  KnownSystem(:final guest?) => iconForGuest(guest),
  _ => switch (s.target.kind) {
    SystemKind.node => LucideIcons.server,
    SystemKind.qemu => LucideIcons.monitor,
    _ => LucideIcons.box,
  },
};

/// "LXC 100", "Proxmox host".
String systemCode(BuildContext context, KnownSystem s) => switch (s.target.guestRef) {
  final g? => '${context.guestTypeLabel(g.type)} ${g.vmid}',
  null => context.l10n.sshKindNode,
};
