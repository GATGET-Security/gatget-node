import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/context_ext.dart';

/// Bottom navigation with five destinations. Each tab keeps its own
/// navigation stack (StatefulShellRoute), so switching tabs never loses the
/// user's place – e.g. an open instance detail or terminal session.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(
          i,
          // Tapping the active tab again pops it to its root.
          initialLocation: i == shell.currentIndex,
        ),
        destinations: [
          NavigationDestination(
            icon: const Icon(LucideIcons.house),
            selectedIcon: const Icon(Icons.home_rounded),
            label: l.navOverview,
          ),
          NavigationDestination(
            icon: const Icon(LucideIcons.layers),
            selectedIcon: const Icon(Icons.layers_rounded),
            label: l.navInstances,
          ),
          NavigationDestination(icon: const Icon(LucideIcons.squareTerminal), label: l.navTerminal),
          NavigationDestination(icon: const Icon(LucideIcons.database), label: l.navStorage),
          NavigationDestination(
            icon: const Icon(LucideIcons.settings),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: l.navSettings,
          ),
        ],
      ),
    );
  }
}
