import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../app/updates.dart';
import '../../ui/context_ext.dart';

/// Opens the settings of the app. Last action in the app bar of each main
/// view, and only there: detail pages keep the space for their own actions.
class SettingsButton extends ConsumerWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(updateControllerProvider.select((s) => s.available != null));
    return IconButton(
      tooltip: context.l10n.navSettings,
      icon: Badge(isLabelVisible: update, child: const Icon(LucideIcons.settings)),
      onPressed: () => unawaited(context.push(Routes.settings)),
    );
  }
}
