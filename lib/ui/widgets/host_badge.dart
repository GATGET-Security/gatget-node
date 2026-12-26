import 'package:material_ui/material_ui.dart';

import '../../data/files/file_host.dart';
import '../file_labels.dart';

/// A letter on a color of its own for each connection, the same everywhere:
/// on tabs, the clipboard and transfers it tells systems apart at a glance.
/// Never the only sign, the name always stands next to it.
class HostBadge extends StatelessWidget {
  const HostBadge(this.host, {super.key, this.size = 22, this.icon});
  final FileHost host;
  final double size;

  /// Instead of the letter, where the kind of system says more.
  final IconData? icon;

  static const _colors = [
    Color(0xFF2F6FDE),
    Color(0xFF12806A),
    Color(0xFFB4541A),
    Color(0xFF8A4FC7),
    Color(0xFFB83268),
    Color(0xFF5B6B1F),
    Color(0xFF0F7C97),
    Color(0xFF7A5543),
  ];

  static Color colorOf(FileHost host) => _colors[host.id.codeUnits.fold(7, (a, b) => (a * 31 + b) & 0xffff) % 8];

  @override
  Widget build(BuildContext context) {
    final name = host.displayName.trim();
    final icon = this.icon ?? (host.kind.isShare ? hostIcon(host.kind) : null);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: colorOf(host), borderRadius: BorderRadius.circular(size * 0.3)),
        child: icon != null
            ? Icon(icon, size: size * 0.62, color: Colors.white)
            : Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: TextStyle(color: Colors.white, fontSize: size * 0.56, fontWeight: FontWeight.w700, height: 1),
              ),
      ),
    );
  }
}
