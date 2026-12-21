import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/context_ext.dart';
import '../ui/haptics.dart';
import 'ui_state.dart';
import 'updates.dart';

/// How long a second press of the back button exits the app.
const exitConfirmWindow = Duration(seconds: 2);

/// Bottom navigation with five destinations. Each tab keeps its own
/// navigation stack (StatefulShellRoute), so switching tabs never loses the
/// user's place – e.g. an open instance detail or terminal session.
///
/// Android back button: go_router first pops the current tab's stack. Once a
/// tab is at its root, back leads to the overview; on the overview a second
/// press within [exitConfirmWindow] leaves the app.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  DateTime? _lastBack;

  void _handleBack() {
    if (ref.read(terminalFullscreenProvider)) {
      ref.read(terminalFullscreenProvider.notifier).set(false);
      return;
    }
    final shell = widget.shell;
    if (shell.currentIndex != 0) {
      Haptics.selection(ref);
      shell.goBranch(0);
      return;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) <= exitConfirmWindow) {
      _lastBack = null;
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.pressBackAgainToExit), duration: exitConfirmWindow));
  }

  void _select(int i) {
    Haptics.selection(ref);
    widget.shell.goBranch(
      i,
      // Tapping the active tab again pops it to its root.
      initialLocation: i == widget.shell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final updateAvailable = ref.watch(updateControllerProvider.select((s) => s.available != null));
    final fullscreen = ref.watch(terminalFullscreenProvider);
    final shell = widget.shell;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: fullscreen
              ? const SizedBox(width: double.infinity)
              : NavigationBar(
                  selectedIndex: shell.currentIndex,
                  onDestinationSelected: _select,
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
                      icon: Badge(isLabelVisible: updateAvailable, child: const Icon(LucideIcons.settings)),
                      selectedIcon: Badge(isLabelVisible: updateAvailable, child: const Icon(Icons.settings_rounded)),
                      label: l.navSettings,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
