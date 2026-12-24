import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/daylight.dart';
import '../models/punch_event.dart';
import 'living_sky.dart';

extension StampUI on PunchType {
  String get nameOnCard => switch (this) {
    PunchType.breakStart => 'Start break',
    PunchType.breakEnd => 'End break',
    _ => label,
  };
  String get icon => ['log-in', 'coffee', 'play', 'log-out'][index];
  Tone get tone => [Tone.mint, Tone.peach, Tone.blue, Tone.lilac][index];
}

Widget glyph(String name, [double size = 21, Color color = ink]) => SvgPicture.asset(
  'assets/art/icons/$name.svg',
  width: size,
  height: size,
  excludeFromSemantics: true,
  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
);

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SvgPicture.asset('assets/art/sun.svg', width: 33, height: 33),
      const SizedBox(width: 6),
      Text(
        'Punchly',
        style: type(26, weight: 800, display: true, height: 1, color: SkyScope.ink(context, ink)),
      ),
    ],
  );
}

class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, this.label, this.selected});
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final bool? selected;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    selected: widget.selected,
    label: widget.label,
    child: Opacity(
      opacity: widget.onTap == null ? 0.4 : 1,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: widget.onTap,
          onHighlightChanged: (v) {
            if (mounted) setState(() => down = v);
          },
          child: AnimatedScale(
            scale: down ? 0.969 : 1,
            duration: const Duration(milliseconds: 170),
            curve: ease,
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

Widget round(
  String icon,
  String label,
  VoidCallback? tap, {
  double size = 42,
  Color? fill,
  Color color = muted,
  double? iconSize,
}) => Press(
  label: label,
  onTap: tap,
  child: Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: fill ?? (size <= 36 ? mist : const Color(0xbaffffff)),
      shape: BoxShape.circle,
    ),
    child: glyph(icon, iconSize ?? (size <= 36 ? 17 : 21), color),
  ),
);

Widget chipIcon(String icon, Tone tone, {bool circle = false, double size = 38}) => Container(
  width: size,
  height: size,
  alignment: Alignment.center,
  decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(circle ? size / 2 : 14)),
  child: glyph(
    icon,
    circle
        ? 18
        : size > 43
        ? 24
        : 20,
    tone.foreground,
  ),
);

Widget action(String label, VoidCallback? tap, {String? icon, Tone tone = Tone.apricot, bool compact = false}) =>
    Press(
      onTap: tap,
      child: Container(
        width: double.infinity,
        height: compact ? 49 : 55,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: tone.background,
          gradient: tone == Tone.apricot
              ? const LinearGradient(
                  begin: Alignment(-1, -.36),
                  end: Alignment(1, .36),
                  colors: [Color(0xffffdfa8), Color(0xffffc59e)],
                )
              : null,
          border: tone == Tone.plain ? Border.all(color: const Color(0xffdce6ed), width: 1.5) : null,
          borderRadius: BorderRadius.circular(19),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[glyph(icon, 20, tone.foreground), const SizedBox(width: 9)],
              Text(label, style: type(compact ? 15 : 16.5, weight: 730, color: tone.foreground, spacing: -.3)),
            ],
          ),
        ),
      ),
    );

Widget pair(Widget a, Widget b) => Row(
  children: [
    Expanded(child: a),
    const SizedBox(width: 11),
    Expanded(child: b),
  ],
);
Widget linkButton(String title, VoidCallback? tap, {String? icon, bool danger = false}) {
  final c = danger ? Tone.rose.foreground : muted;
  return Press(
    onTap: tap,
    child: SizedBox(
      height: 42,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[glyph(icon, 17, c), const SizedBox(width: 7)],
          Text(title, style: type(16, color: c, weight: 640)),
        ],
      ),
    ),
  );
}

void tell(BuildContext context, String message, {VoidCallback? undo, bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.removeCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      margin: const EdgeInsets.fromLTRB(18, 0, 18, 84),
      content: Row(
        children: [
          glyph(error ? 'circle-alert' : 'circle-check', 19, error ? Tone.rose.foreground : Tone.mint.foreground),
          const SizedBox(width: 9),
          Expanded(child: Text(message)),
        ],
      ),
      duration: Duration(seconds: undo != null ? 3 : 2),
      persist: false,
      action: undo == null ? null : SnackBarAction(label: 'Undo', onPressed: undo),
    ),
  );
}

Widget paper(Widget child, {double radius = 27, EdgeInsets padding = const EdgeInsets.fromLTRB(22, 21, 22, 17)}) =>
    Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      ),
      child: child,
    );

/// A light modal scrim, blur and short lift shared by every editor and dialog.
Future<T?> panel<T>(BuildContext context, Widget child, {bool dialog = false, bool dismissible = true}) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: const Color(0x426f8eae),
      transitionDuration: const Duration(milliseconds: 260),
      transitionBuilder: (context, animation, secondary, content) {
        final v = ease.transform(animation.value);
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 3 * v, sigmaY: 3 * v),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Transform.translate(
              offset: Offset(0, 32 * (1 - v)),
              child: Opacity(opacity: v, child: content),
            ),
          ],
        );
      },
      pageBuilder: (context, animation, secondary) => SafeArea(
        bottom: dialog,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: Align(
            alignment: dialog ? Alignment.center : Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: dialog ? 20 : 0),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: dialog ? 400 : 520),
                child: Material(
                  color: white,
                  borderRadius: dialog
                      ? BorderRadius.circular(29)
                      : const BorderRadius.vertical(top: Radius.circular(30)),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    padding: dialog
                        ? const EdgeInsets.all(24)
                        : EdgeInsets.fromLTRB(23, 12, 23, 16 + MediaQuery.paddingOf(context).bottom.clamp(20, 60)),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!dialog) ...[
                            Center(
                              child: Container(
                                width: 42,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: const Color(0xffdae3eb),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                            const SizedBox(height: 19),
                          ],
                          child,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

Widget sheetHeader(BuildContext context, String title) => Padding(
  padding: const EdgeInsets.only(bottom: 24),
  child: Row(
    children: [
      Expanded(child: Text(title, style: heading(25))),
      round('x', 'Close', () => Navigator.pop(context), size: 34),
    ],
  ),
);

Widget copy(String text) => Text(text, style: type(15, color: muted, height: 1.55));
Widget warning(String text) => Container(
  padding: const EdgeInsets.all(12),
  decoration: BoxDecoration(color: const Color(0xfffff2ee), borderRadius: BorderRadius.circular(14)),
  child: Text(text, style: type(14, color: Tone.rose.foreground)),
);
const gap = SizedBox(height: 17);
const roomy = SizedBox(height: 24);
