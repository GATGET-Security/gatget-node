import 'package:material_ui/material_ui.dart';

/// GATGET Node mark: a rounded tile with a stylized cluster of three nodes.
/// Drawn in code so it scales crisply and needs no asset pipeline.
class GatgetLogo extends StatelessWidget {
  const GatgetLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final rect = Offset.zero & size;
    final tile = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.26));
    canvas.drawRRect(
      tile,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F8CFF), Color(0xFF1453C8)],
        ).createShader(rect),
    );

    final top = Offset(s * 0.5, s * 0.30);
    final left = Offset(s * 0.30, s * 0.66);
    final right = Offset(s * 0.70, s * 0.66);
    final line = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = s * 0.055
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(top, left, line)
      ..drawLine(top, right, line)
      ..drawLine(left, right, line);

    final dot = Paint()..color = const Color(0xFFFFFFFF);
    final accent = Paint()..color = const Color(0xFF3DD668);
    canvas
      ..drawCircle(top, s * 0.105, dot)
      ..drawCircle(left, s * 0.105, dot)
      ..drawCircle(right, s * 0.105, accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
