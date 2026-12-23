import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/status_colors.dart';

/// Compact circular progress indicator showing worked-time vs. daily target.
class TargetRing extends StatelessWidget {
  final int workedMs;
  final double targetHours;
  final double size;

  const TargetRing({super.key, required this.workedMs, required this.targetHours, this.size = 46});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = context.status;
    final targetMs = (targetHours * 3600000).round();
    final progress = targetMs <= 0 ? 0.0 : (workedMs / targetMs).clamp(0.0, 1.0);
    final hit = workedMs >= targetMs && targetMs > 0;
    final color = hit ? status.work : scheme.primary;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress: progress, color: color, track: scheme.surfaceContainerHighest),
        child: Center(
          child: Text(
            '${(progress * 100).round()}%',
            style: TextStyle(fontSize: size * 0.24, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color track;
  _RingPainter({required this.progress, required this.color, required this.track});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.11;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);

    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, trackPaint);

    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.progress != progress || oldDelegate.color != color || oldDelegate.track != track;
}
