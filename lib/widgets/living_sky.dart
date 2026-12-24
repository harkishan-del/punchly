import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';

/// How far past the goal the sunset lasts before night falls.
const sunsetHold = Duration(minutes: 15);

/// The sky as a picture of the shift: dawn at punch-in, sunset at the goal, night in overtime.
@immutable
class ShiftSky {
  const ShiftSky({this.progress = 0, this.rest = 0, this.night = 0, this.history = 0});

  /// Position of the sun. 0 is sunrise, 1 is sunset, below 0 it has not risen yet.
  final double progress;

  /// How much of the softer break light, the night, and the plain history backdrop to show.
  final double rest, night, history;

  static const waiting = ShiftSky(progress: -.1);
  static const sunset = ShiftSky(progress: 1);
  static const plain = ShiftSky(progress: .5, history: 1);

  /// Progress moves in small steps so the sky only repaints when the change can be seen.
  static const _steps = 240;

  factory ShiftSky.of(DayStats stats, {required bool today, required double target}) {
    if (!today) return sunset;
    if (stats.ev.isEmpty) return waiting;
    final goal = math.max(1, (target * hour).round());
    if (stats.worked >= goal + sunsetHold.inMilliseconds) return const ShiftSky(progress: 1, night: 1);
    if (stats.state == DayState.out) return sunset;
    return ShiftSky(
      progress: (stats.worked / goal * _steps).floor().clamp(0, _steps) / _steps,
      rest: stats.state == DayState.brk ? 1 : 0,
    );
  }

  static ShiftSky lerp(ShiftSky a, ShiftSky b, double t) => ShiftSky(
    progress: lerpDouble(a.progress, b.progress, t)!,
    rest: lerpDouble(a.rest, b.rest, t)!,
    night: lerpDouble(a.night, b.night, t)!,
    history: lerpDouble(a.history, b.history, t)!,
  );

  double get _dawn => (1 - progress / .15).clamp(0, 1);

  /// Golden light, building over the last third of the shift.
  double get dusk => ((progress - .65) / .35).clamp(0, 1);

  /// Warm tint on the hills: a touch at dawn, full at sunset.
  double get warmth => math.max(_dawn * .35, dusk);

  @override
  bool operator ==(Object other) =>
      other is ShiftSky &&
      other.progress == progress &&
      other.rest == rest &&
      other.night == night &&
      other.history == history;
  @override
  int get hashCode => Object.hash(progress, rest, night, history);
}

class _SkyTween extends Tween<ShiftSky> {
  _SkyTween(ShiftSky end) : super(end: end);
  @override
  ShiftSky lerp(double t) => ShiftSky.lerp(begin!, end!, t);
}

class SkyScope extends InheritedWidget {
  const SkyScope({super.key, required this.sky, required super.child});
  final ShiftSky sky;

  static ShiftSky? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SkyScope>()?.sky;

  /// Color for text and icons drawn directly on the sky. Turns light at night.
  static Color ink(BuildContext context, Color day, {Color night = const Color(0xfff4f5ff)}) =>
      Color.lerp(day, night, maybeOf(context)?.night ?? 0)!;

  @override
  bool updateShouldNotify(SkyScope old) => old.sky != sky;
}

/// Paints [sky] behind [child], easing whenever it changes.
class LivingSky extends StatelessWidget {
  const LivingSky({super.key, required this.sky, required this.child});
  final ShiftSky sky;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    return TweenAnimationBuilder<ShiftSky>(
      tween: _SkyTween(sky),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
      curve: Curves.easeInOut,
      child: child,
      builder: (context, value, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: bars.copyWith(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: value.night > .5 ? Brightness.light : Brightness.dark,
          statusBarBrightness: value.night > .5 ? Brightness.dark : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        ),
        child: SkyScope(
          sky: value,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: CustomPaint(painter: _SkyPainter(value, inset))),
              child!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Four colors and the distance, in logical pixels below the status bar, at which each one sits.
class _Backdrop {
  const _Backdrop(this.colors, this.stops);
  final List<Color> colors;
  final List<double> stops;

  _Backdrop mix(_Backdrop other, double t) => t == 0
      ? this
      : _Backdrop(
          [for (var i = 0; i < 4; i++) Color.lerp(colors[i], other.colors[i], t)!],
          [for (var i = 0; i < 4; i++) lerpDouble(stops[i], other.stops[i], t)!],
        );
}

const _dawnSky = _Backdrop([Color(0xffdde6ff), Color(0xfffff0ea), Color(0xffffdcc2), white], [0, 235, 338, 414]);
const _daySky = _Backdrop([Color(0xffd9efff), Color(0xfff1faff), Color(0xfffff6e4), white], [0, 228, 329, 414]);
const _duskSky = _Backdrop([Color(0xffffd9c2), Color(0xffffeed2), Color(0xffffd299), white], [0, 250, 338, 414]);
const _breakSky = _Backdrop([Color(0xffe8e6ff), Color(0xfff3f1ff), Color(0xfffff2dc), white], [0, 245, 338, 414]);
const _plainSky = _Backdrop([Color(0xffdef2ff), Color(0xfff2faff), Color(0xfff6fafc), white], [0, 270, 456, 473]);
// Stays dark until well behind the paper, so light text never meets a white backdrop.
const _nightSky = _Backdrop([Color(0xff1d2850), Color(0xff3a4577), Color(0xff6b6a9d), white], [0, 235, 400, 480]);

class _SkyPainter extends CustomPainter {
  const _SkyPainter(this.sky, this.inset);
  final ShiftSky sky;
  final double inset;

  static final _stars = () {
    final random = math.Random(11);
    return [
      for (var i = 0; i < 54; i++)
        (random.nextDouble(), random.nextDouble() * 300, .5 + random.nextDouble() * .9, .3 + random.nextDouble() * .6),
    ];
  }();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final backdrop = _daySky
        .mix(_dawnSky, sky._dawn)
        .mix(_duskSky, sky.dusk)
        .mix(_breakSky, sky.rest * .85)
        .mix(_nightSky, sky.night)
        .mix(_plainSky, sky.history);
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: backdrop.colors,
          stops: [
            for (final (i, y) in backdrop.stops.indexed) i == 0 ? 0.0 : ((y + inset) / size.height).clamp(0.0, 1.0),
          ],
        ).createShader(area),
    );
    final glow = sky.night * (1 - sky.history);
    if (glow == 0) return;
    for (final (x, y, radius, alpha) in _stars) {
      canvas.drawCircle(
        Offset(x * size.width, y + inset * (y / 300)),
        radius,
        Paint()..color = white.withValues(alpha: alpha * glow),
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.sky != sky || old.inset != inset;
}

/// Sun and moon, in the valley artwork's own 420 x 185 space. Drawn behind the hills.
class CelestialPainter extends CustomPainter {
  const CelestialPainter(this.sky);
  final ShiftSky sky;

  static const artwork = Size(420, 185);

  /// Center of the sun: a low arc from the left ridge to the right one.
  static Offset sunAt(double progress) => progress < 0
      ? Offset(94, 94 - progress * 400)
      : Offset(94 + 224 * progress, 94 - 30 * math.sin(math.pi * progress));

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / artwork.width, sy = size.height / artwork.height, unit = math.min(sx, sy);
    Offset place(Offset p) => Offset(p.dx * sx, p.dy * sy);

    if (sky.night < 1) {
      final center = place(sunAt(sky.progress) + Offset(0, 80 * sky.night));
      final scale = unit * lerpDouble(.71, .86, sky.dusk)!;
      final halo = 1 - .45 * sky.rest;
      void disc(double radius, Color color, double alpha) =>
          canvas.drawCircle(center, radius * scale, Paint()..color = color.withValues(alpha: alpha));
      disc(91, const Color(0xfffff3b0), .23 * halo);
      disc(66, const Color(0xffffeb98), .28 * halo);
      disc(45, Color.lerp(const Color(0xffffce65), const Color(0xffffab5e), sky.dusk)!, 1);
    }
    if (sky.night > 0) {
      final center = place(Offset(94, 140 - 84 * sky.night)), radius = 19 * unit;
      canvas.drawCircle(center, radius * 1.9, Paint()..color = const Color(0xffdfe3ff).withValues(alpha: .1 * sky.night));
      canvas.drawPath(
        Path.combine(
          PathOperation.difference,
          Path()..addOval(Rect.fromCircle(center: center, radius: radius)),
          Path()..addOval(Rect.fromCircle(center: center + Offset(radius * .5, -radius * .28), radius: radius * .86)),
        ),
        Paint()..color = const Color(0xfffff3cf),
      );
    }
  }

  @override
  bool shouldRepaint(CelestialPainter old) => old.sky != sky;
}

/// Lamplight in the two cottage windows. Drawn over the darkened hills.
class WindowLightPainter extends CustomPainter {
  const WindowLightPainter(this.glow);
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (glow == 0) return;
    canvas.scale(size.width / CelestialPainter.artwork.width, size.height / CelestialPainter.artwork.height);
    for (final x in const [290.5, 298.0]) {
      final pane = Rect.fromLTWH(x, 120.6, 4, 4.8);
      canvas.drawCircle(pane.center, 8, Paint()..color = const Color(0xffffd98a).withValues(alpha: .22 * glow));
      canvas.drawRect(pane, Paint()..color = const Color(0xffffdf8e).withValues(alpha: glow));
    }
  }

  @override
  bool shouldRepaint(WindowLightPainter old) => old.glow != glow;
}
