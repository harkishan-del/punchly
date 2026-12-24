import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/punch_event.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import 'big_duration.dart';
import 'living_sky.dart';

class DayHero extends StatelessWidget {
  final DayStats stats;
  final bool today;
  final Widget nav;
  const DayHero({super.key, required this.stats, required this.today, required this.nav});
  @override
  Widget build(BuildContext context) {
    final d = stats,
        empty = d.ev.isEmpty,
        onBreak = today && d.state == DayState.brk,
        working = today && d.state == DayState.work;
    final title = !today
        ? (empty
              ? 'No stamps'
              : d.state == DayState.out
              ? 'Shift complete'
              : 'Open shift')
        : empty
        ? 'Ready to start'
        : onBreak
        ? 'On break'
        : working
        ? 'On the clock'
        : 'Punched out';
    final subtitle = empty
        ? 'Ready when you are'
        : onBreak
        ? '${hm(d.worked)} worked today'
        : working
        ? 'Punched in at ${clockLabel(d.ev.lastWhere((e) => e.type == PunchType.punchIn).t)}'
        : 'Total time worked';
    final duration = onBreak ? DateTime.now().millisecondsSinceEpoch - d.last! : d.worked;
    return Column(
      children: [
        nav,
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            color: working
                ? const Color(0xffe0f9ea)
                : onBreak
                ? const Color(0xfffdf1d8)
                : SkyScope.ink(context, const Color(0xa6ffffff), night: const Color(0xf0ffffff)),
            border: Border.all(color: const Color(0xadffffff)),
            borderRadius: BorderRadius.circular(40),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(working: working, onBreak: onBreak),
                const SizedBox(width: 7),
                Text(
                  title,
                  style: type(
                    14,
                    height: 1.3,
                    weight: 710,
                    color: working
                        ? const Color(0xff267454)
                        : onBreak
                        ? const Color(0xff935b20)
                        : const Color(0xff546a7c),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        BigDuration(duration),
        Text(subtitle, style: type(
            14,
            color: SkyScope.ink(context, const Color(0xff576d7e), night: const Color(0xffdfe2f7)),
            height: 1.2,
          )),
        const SizedBox(height: 114),
      ],
    );
  }
}

class _Dot extends StatefulWidget {
  final bool working, onBreak;
  const _Dot({required this.working, required this.onBreak});
  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final beat = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  void update() {
    if (widget.working && !MediaQuery.disableAnimationsOf(context)) {
      if (!beat.isAnimating) beat.repeat();
    } else {
      beat.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    update();
  }

  @override
  void didUpdateWidget(_Dot old) {
    super.didUpdateWidget(old);
    if (old.working != widget.working) update();
  }

  @override
  void dispose() {
    beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: beat,
    builder: (context, child) {
      final v = Curves.easeOut.transform((beat.value / .62).clamp(0, 1));
      return Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.working
              ? const Color(0xff39b579)
              : widget.onBreak
              ? const Color(0xffeba338)
              : const Color(0xff86a0b7),
          boxShadow: beat.isAnimating
              ? [
                  BoxShadow(
                    color: const Color(0xff5fca9a).withValues(alpha: .45 * (1 - v)),
                    spreadRadius: 1 + 5 * v,
                  ),
                ]
              : null,
        ),
      );
    },
  );
}

/// The hills under the living sky. The foreground balloon has its own layer: only its transform changes each frame.
class Valley extends StatefulWidget {
  const Valley({super.key});
  @override
  State<Valley> createState() => _ValleyState();
}

class _ValleyState extends State<Valley> with SingleTickerProviderStateMixin {
  late final drift = AnimationController(vsync: this, duration: const Duration(seconds: 7));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      drift.stop();
    } else if (!drift.isAnimating) {
      drift.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget layer(String name) => RepaintBoundary(
      child: SvgPicture.asset('assets/art/$name.svg', fit: BoxFit.fill, excludeFromSemantics: true),
    );
    final sky = SkyScope.maybeOf(context) ?? ShiftSky.sunset;
    // Same drawing in three palettes, so stacking them blends the light on the hills.
    Widget hills = Stack(
      fit: StackFit.expand,
      children: [
        layer('work'),
        if (sky.warmth > 0) Opacity(opacity: sky.warmth, child: layer('out')),
        if (sky.rest > 0) Opacity(opacity: sky.rest * .85, child: layer('break')),
      ],
    );
    if (sky.night > 0) {
      hills = ColorFiltered(
        colorFilter: ColorFilter.mode(const Color(0xff232c5c).withValues(alpha: .62 * sky.night), BlendMode.srcATop),
        child: hills,
      );
    }
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: CelestialPainter(sky)),
          hills,
          CustomPaint(painter: WindowLightPainter(sky.night)),
          LayoutBuilder(
            builder: (context, box) {
              // The balloon drifts off toward the right ridge as the shift goes by.
              final away = sky.progress.clamp(0.0, 1.0), scale = 1 - .36 * away;
              final sx = box.maxWidth / CelestialPainter.artwork.width;
              final sy = box.maxHeight / CelestialPainter.artwork.height;
              return Transform(
                transform: Matrix4.translationValues(
                  (324 + 32 * away - 324 * scale) * sx,
                  (19 + 25 * away - 19 * scale) * sy,
                  0,
                )..multiply(Matrix4.diagonal3Values(scale, scale, 1)),
                child: AnimatedBuilder(
                  animation: drift,
                  child: layer('work-balloon'),
                  builder: (context, child) {
                    final t = Curves.easeInOut.transform(drift.value);
                    return Transform.translate(offset: Offset(.88 * t, -3.13 * t), child: child);
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
