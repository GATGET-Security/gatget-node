import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../ui/context_ext.dart';
import '../ui/haptics.dart';
import 'file_transfers.dart';
import 'maintenance_summary.dart';
import 'providers.dart';
import 'remote_access.dart';
import 'ui_state.dart';

/// Places in the navigation bar.
const maintenanceBranch = 2;
const dataBranch = 4;

/// How long a second press of the back button exits the app.
const exitConfirmWindow = Duration(seconds: 2);

/// Bottom navigation with five destinations. Each tab keeps its own
/// navigation stack (StatefulShellRoute), so switching tabs never loses the
/// user's place – e.g. an open instance detail or terminal session.
///
/// Tapping the active tab again leads to its root, and from there to the other
/// half of a view that has two.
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

  @override
  void initState() {
    super.initState();
    // Once, and not where the notice of the overview says it anyway.
    ref.listenManual(remoteAccessProvider.select((s) => s.problem), (_, problem) {
      if (problem != PathProblem.displaced || widget.shell.currentIndex == 0) return;
      final l = context.l10n;
      context.showSnack('${l.vpnPrDisplaced}. ${l.vpnPrOtherHint}', error: true);
    });
  }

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

  /// Closes what lies on top of a tab's location: pages without an address
  /// of their own.
  void _closeOnTop(int branch) =>
      widget.shell.route.branches[branch].navigatorKey.currentState?.popUntil((r) => r.isFirst || r.settings is Page);

  /// The main views with parts next to each other.
  static const _withParts = {maintenanceBranch, dataBranch};

  void _select(int i) {
    final again = i == widget.shell.currentIndex;
    // At its root already: the next part, within reach of the thumb. The
    // place in each stays, nothing is opened or closed.
    final open = widget.shell.route.branches[i].navigatorKey.currentState;
    if (again && _withParts.contains(i) && open != null && !open.canPop()) {
      Haptics.tap(ref);
      ref.read(areaSwitchProvider.notifier).ask(i);
      return;
    }
    Haptics.selection(ref);
    if (again) _closeOnTop(i);
    // Tapping the active tab again pops it to its root.
    widget.shell.goBranch(i, initialLocation: again);
  }

  /// The style of the theme, smaller where the longest label would break
  /// into two lines: narrow phones, large text, long words.
  static WidgetStateProperty<TextStyle?>? _labelStyle(BuildContext context, List<String> labels) {
    final themed = context.theme.navigationBarTheme.labelTextStyle;
    final style = themed?.resolve({WidgetState.selected});
    final size = style?.fontSize;
    if (themed == null || style == null || size == null) return themed;
    // The bar itself limits text to 1.3 times its size.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    var widest = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    final room = MediaQuery.sizeOf(context).width / labels.length - 6;
    if (widest <= room) return themed;
    final fitted = (size * room / widest * 10).floorToDouble() / 10;
    return WidgetStateProperty.resolveWith((states) => themed.resolve(states)?.copyWith(fontSize: fitted));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Such pages hold systems of the server they were opened for.
    ref.listen(activeServerProvider.select((s) => s?.id), (_, _) {
      for (var i = 0; i < widget.shell.route.branches.length; i++) {
        _closeOnTop(i);
      }
    });
    final due = ref.watch(maintenanceBadgeProvider) ?? 0;
    final fullscreen = ref.watch(terminalFullscreenProvider);
    final shell = widget.shell;
    Widget wrench(IconData icon) => Semantics(
      label: due > 0 ? l.mntAttention(due) : null,
      child: ExcludeSemantics(
        child: Badge(isLabelVisible: due > 0, label: Text(due > 99 ? '99+' : '$due'), child: Icon(icon)),
      ),
    );
    // Going on, waiting, or stopped by a broken connection.
    final open = ref.watch(fileTransfersProvider.select((all) => all.where((t) => !t.status.isOver).length));
    Widget folder(IconData icon) => Semantics(
      label: open > 0 ? l.fmTransfersOpen(open) : null,
      child: ExcludeSemantics(
        child: Badge(isLabelVisible: open > 0, label: Text(open > 99 ? '99+' : '$open'), child: Icon(icon)),
      ),
    );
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
                  labelTextStyle: _labelStyle(context, [
                    l.navOverview,
                    l.navSystems,
                    l.navMaintenance,
                    l.navTerminal,
                    l.navData,
                  ]),
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(LucideIcons.house),
                      selectedIcon: const Icon(Icons.home_rounded),
                      label: l.navOverview,
                    ),
                    NavigationDestination(
                      icon: const Icon(LucideIcons.layers),
                      selectedIcon: const Icon(Icons.layers_rounded),
                      label: l.navSystems,
                    ),
                    NavigationDestination(
                      icon: wrench(LucideIcons.wrench),
                      selectedIcon: wrench(Icons.build_rounded),
                      label: l.navMaintenance,
                    ),
                    NavigationDestination(icon: const Icon(LucideIcons.squareTerminal), label: l.navTerminal),
                    NavigationDestination(
                      icon: folder(LucideIcons.folder),
                      selectedIcon: folder(Icons.folder_rounded),
                      label: l.navData,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
