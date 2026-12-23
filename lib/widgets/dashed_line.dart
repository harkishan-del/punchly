import 'package:flutter/material.dart';

class DashedLine extends StatelessWidget {
  final Color color;
  final double dashWidth;
  final double dashGap;
  final double height;

  const DashedLine({
    super.key,
    required this.color,
    this.dashWidth = 4,
    this.dashGap = 4,
    this.height = 1,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height * 3,
      child: CustomPaint(
        size: Size.infinite,
        painter: _DashedLinePainter(color: color, dashWidth: dashWidth, dashGap: dashGap, strokeWidth: height),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dashWidth;
  final double dashGap;
  final double strokeWidth;

  _DashedLinePainter({required this.color, required this.dashWidth, required this.dashGap, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(x + dashWidth, y), paint);
      x += dashWidth + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) => false;
}
