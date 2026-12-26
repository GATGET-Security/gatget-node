import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/file_tabs.dart';
import '../../app/file_transfers.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/shell.dart' show dataBranch;
import '../../app/sync_providers.dart';
import '../../data/settings/app_settings.dart';
import '../../ui/context_ext.dart';
import '../../ui/widgets/add_button.dart';
import '../../ui/widgets/area_page.dart';
import '../settings/settings_button.dart';
import '../storage/storage_page.dart';
import '../sync/sync_home_page.dart';
import 'files_home_page.dart';

/// Main view "Data": the file manager, folders that are kept the same, and what
/// the nodes store on.
class DataArea extends ConsumerStatefulWidget {
  const DataArea({super.key, this.request, this.browsing = false});
  final AreaRequest? request;

  /// Whether the open directories lie on top of this page.
  final bool browsing;

  @override
  ConsumerState<DataArea> createState() => _DataAreaState();
}

class _DataAreaState extends ConsumerState<DataArea> {
  /// A link to another part took the place of the open directories. "Files"
  /// leads back to them.
  bool _left = false;

  @override
  void didUpdateWidget(DataArea old) {
    super.didUpdateWidget(old);
    if (widget.browsing) {
      _left = false;
    } else if (old.browsing) {
      _left = (widget.request?.tab ?? 0) != DataTab.files.index;
    }
  }

  void _changed(int index) {
    final tab = DataTab.values[index];
    unawaited(ref.read(settingsProvider.notifier).update((s) => s.copyWith(dataTab: tab)));
    if (tab != DataTab.files) {
      ref.read(filesHomeSearchProvider.notifier).set(false);
    } else if (_left) {
      _left = false;
      final open = ref.read(fileTabsProvider).current;
      if (open != null) context.go(Routes.filesOf(open.hostId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final searching = ref.watch(filesHomeSearchProvider);
    // Going on, waiting, or stopped by a broken connection.
    final open = ref.watch(fileTransfersProvider.select((all) => all.where((t) => !t.status.isOver).length));
    final waiting = ref.watch(syncWaitingProvider);
    return AreaPage(
      branch: dataBranch,
      title: l.navData,
      request: widget.request,
      initial: ref.read(settingsProvider).dataTab.index,
      onChanged: _changed,
      actions: const [SettingsButton()],
      tabs: [
        AreaTab(
          label: l.fmTitle,
          badge: open,
          badgeLabel: l.fmTransfersOpen(open),
          actions: [
            IconButton(
              tooltip: l.fmHomeSearch,
              icon: Icon(searching ? LucideIcons.x : LucideIcons.search),
              onPressed: () => ref.read(filesHomeSearchProvider.notifier).set(!searching),
            ),
          ],
          child: const FilesHomePage(),
        ),
        AreaTab(
          label: l.syTab,
          badge: waiting,
          badgeLabel: l.syConflicts(waiting),
          button: ref.watch(syncPairsProvider.select((p) => p.isEmpty))
              ? null
              : AddButton(tooltip: l.syAdd, onPressed: () => unawaited(addSyncPair(context, ref))),
          child: const SyncHomePage(),
        ),
        AreaTab(label: l.storage, child: const StoragePage()),
      ],
    );
  }
}
