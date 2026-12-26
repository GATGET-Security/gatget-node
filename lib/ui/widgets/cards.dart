import 'package:material_ui/material_ui.dart';

import '../context_ext.dart';
import '../theme.dart';

/// Rounded card with an optional header row (icon, title, trailing widget).
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.icon,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 14),
    this.onTap,
  });

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final header = title == null
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 10)],
                Expanded(child: Text(title!, style: context.text.titleMedium?.copyWith(fontSize: 17))),
                ?trailing,
              ],
            ),
          );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [?header, child],
          ),
        ),
      ),
    );
  }
}

/// Card containing rows separated by dividers, with an optional header.
class ListCard extends StatelessWidget {
  const ListCard({super.key, this.title, this.icon, this.trailing, required this.children});

  final String? title;
  final IconData? icon;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(const Divider(indent: 14, endIndent: 14));
      rows.add(children[i]);
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 4),
              child: Row(
                children: [
                  if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 10)],
                  Expanded(child: Text(title!, style: context.text.titleMedium?.copyWith(fontSize: 17))),
                  ?trailing,
                ],
              ),
            ),
          ...rows,
        ],
      ),
    );
  }
}

/// Heading above a group of cards ("Favoriten", "Allgemein" …).
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.text, {super.key, this.trailing, this.dense = false});

  final String text;

  /// Closer to what is around it, for headings with a button in their row.
  final bool dense;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: dense ? const EdgeInsets.fromLTRB(4, 6, 0, 0) : const EdgeInsets.fromLTRB(4, 16, 4, 6),
    child: Row(
      children: [
        Expanded(child: Text(text, style: context.text.titleMedium?.copyWith(fontSize: 16))),
        // A long button breaks its line instead of running out of the screen.
        if (trailing != null)
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.6),
            child: trailing,
          ),
      ],
    ),
  );
}

/// Standard list row: leading icon, title/subtitle, trailing, chevron.
class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.value,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.danger = false,
    this.end = 14,
  });

  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool danger;

  /// Room at the end of the row; less where a button with its own ends it.
  final double end;

  /// Icons of all kinds take the same room, so that the titles line up.
  static const leadingWidth = 24.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = danger ? c.danger : null;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(14, 8, end, 8),
          child: Row(
            children: [
              if (leading != null || icon != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 12),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: leadingWidth),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: leading ?? Icon(icon, size: 21, color: color),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w500, color: color),
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: context.text.bodySmall?.copyWith(color: c.textMuted, fontSize: 13),
                        ),
                      ),
                  ],
                ),
              ),
              if (value != null)
                // The value never pushes the title off-screen: it gets at most
                // ~40 % of the row and wraps/ellipsizes on small phones or with
                // a large system font.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      value!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: context.text.bodyMedium?.copyWith(color: c.textMuted),
                    ),
                  ),
                ),
              if (trailing != null)
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.45),
                  child: Padding(padding: const EdgeInsets.only(left: 8), child: trailing),
                ),
              if (showChevron && onTap != null)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Icon(Icons.chevron_right_rounded, color: c.textMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Square-ish tile used for big actions (Konsole, Neustart …) and counters.
class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.color,
    this.busy = false,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final bool busy;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final fg = color ?? context.theme.colorScheme.onSurface;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 28,
                        child: busy
                            ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                            : Icon(icon, size: 26, color: enabled ? fg : fg.withValues(alpha: 0.4)),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: enabled ? null : context.colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (badge != null) Positioned(top: -6, right: -2, child: badge!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Spacing helper for page bodies.
class PageList extends StatelessWidget {
  const PageList({super.key, required this.children, this.onRefresh, this.padding, this.storageKey});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final EdgeInsetsGeometry? padding;

  /// Keeps the scroll position when the page is rebuilt (tab switches).
  final String? storageKey;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      key: storageKey == null ? null : PageStorageKey<String>(storageKey!),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding ?? AppTheme.pagePadding,
      children: children,
    );
    if (onRefresh == null) return list;
    return RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}
