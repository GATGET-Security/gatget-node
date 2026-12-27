import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/share_discovery.dart';
import '../../app/share_providers.dart';
import '../../data/files/file_host.dart';
import '../../data/files/share_finder.dart';
import '../../ui/context_ext.dart';

/// Servers found on the running systems of Proxmox, above the fields for the
/// address. Nothing is shown without Proxmox, and nothing here has to be used:
/// one line, and results do not push the fields away while somebody types.
class FoundShares extends ConsumerStatefulWidget {
  const FoundShares({super.key, required this.kind, required this.chosen, required this.onChosen});
  final FileHostKind kind;

  /// The address that is in the field now.
  final String chosen;
  final ValueChanged<FoundShare> onChosen;

  @override
  ConsumerState<FoundShares> createState() => _FoundSharesState();
}

class _FoundSharesState extends ConsumerState<FoundShares> {
  /// `null` until the user or the first result decides.
  bool? _open;

  bool get _typing =>
      widget.chosen.isNotEmpty ||
      FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<EditableTextState>() != null;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final provider = shareDiscoveryProvider(widget.kind);
    ref.listen(provider, (_, next) {
      if (next.found.isNotEmpty && _open == null) setState(() => _open = !_typing);
    });
    final search = ref.watch(provider);
    final found = search.found;
    final muted = context.text.bodySmall?.copyWith(color: context.colors.textMuted);
    final again = search.state == ShareSearchState.done
        ? IconButton(
            tooltip: l.shFindAgain,
            icon: const Icon(LucideIcons.refreshCw, size: 18),
            onPressed: () {
              setState(() => _open = null);
              ref.read(provider.notifier).again();
            },
          )
        : null;
    final Widget head;
    if (search.state == ShareSearchState.off) return const SizedBox.shrink();
    if (found.isEmpty) {
      head = ListTile(
        minTileHeight: 56,
        leading: search.isRunning
            ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(LucideIcons.searchX, size: 20),
        title: Text(switch (search.state) {
          ShareSearchState.running => l.shFindRunning,
          ShareSearchState.away => l.shFindAway,
          _ => widget.kind == FileHostKind.webdav ? l.shFindNoneCloud : l.shFindNone,
        }, style: muted?.copyWith(fontSize: 13)),
        trailing: again,
        contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
      );
    } else {
      final open = _open ?? false;
      head = Semantics(
        expanded: open,
        child: ListTile(
          minTileHeight: 56,
          leading: const Icon(LucideIcons.server, size: 20),
          title: Text(l.shFindCount(found.length), style: context.text.titleSmall),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (search.isRunning)
                const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              ?again,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(open ? LucideIcons.chevronUp : LucideIcons.chevronDown, size: 20),
              ),
            ],
          ),
          contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 4),
          onTap: () => setState(() => _open = !open),
        ),
      );
    }
    final known = {for (final h in ref.watch(shareHostsProvider)) (h.kind, h.host.toLowerCase(), h.port)};
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            head,
            if (_open ?? false)
              for (final f in found)
                ListTile(
                  dense: true,
                  minTileHeight: 56,
                  selected: f.address == widget.chosen,
                  leading: Icon(f.kind == FileHostKind.smb ? LucideIcons.hardDrive : LucideIcons.cloud, size: 20),
                  title: Text(f.system, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    [
                      f.address.replaceFirst('https://', ''),
                      if (f.product.isNotEmpty) f.product,
                      if (known.contains((f.kind, f.host.toLowerCase(), f.port))) l.shFindKnown,
                      if (!f.confirmed) l.shFindUnsure,
                    ].join(' · '),
                  ),
                  trailing: Icon(
                    f.confirmed ? LucideIcons.circleCheck : LucideIcons.shieldQuestionMark,
                    size: 20,
                    color: f.confirmed ? context.colors.success : context.colors.warning,
                  ),
                  onTap: () {
                    // The fields are what matters now.
                    setState(() => _open = false);
                    widget.onChosen(f);
                  },
                ),
          ],
        ),
      ),
    );
  }
}
