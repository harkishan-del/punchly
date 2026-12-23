import 'package:flutter/material.dart';

/// Semantic status colors (work/break/stop) that M3's ColorScheme has no
/// slot for - it only formally defines "error". Registered as a
/// ThemeExtension so every widget reads these via Theme.of(context)
/// instead of a hardcoded constant, keeping them theme- and
/// brightness-aware like everything else in an M3 app.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  final Color work;
  final Color onWork;
  final Color workContainer;
  final Color onWorkContainer;

  final Color brk;
  final Color onBrk;
  final Color brkContainer;
  final Color onBrkContainer;

  final Color stop;
  final Color stopContainer;
  final Color onStopContainer;

  const StatusColors({
    required this.work,
    required this.onWork,
    required this.workContainer,
    required this.onWorkContainer,
    required this.brk,
    required this.onBrk,
    required this.brkContainer,
    required this.onBrkContainer,
    required this.stop,
    required this.stopContainer,
    required this.onStopContainer,
  });

  static const light = StatusColors(
    work: Color(0xFF1C7A57),
    onWork: Color(0xFFFFFFFF),
    workContainer: Color(0xFFCFF2E1),
    onWorkContainer: Color(0xFF00301D),
    brk: Color(0xFF9C6300),
    onBrk: Color(0xFFFFFFFF),
    brkContainer: Color(0xFFFFDEA8),
    onBrkContainer: Color(0xFF321E00),
    stop: Color(0xFFB33A2F),
    stopContainer: Color(0xFFFFDAD3),
    onStopContainer: Color(0xFF410100),
  );

  static const dark = StatusColors(
    work: Color(0xFF8FDBB5),
    onWork: Color(0xFF00391F),
    workContainer: Color(0xFF00522F),
    onWorkContainer: Color(0xFFAFF4CD),
    brk: Color(0xFFFFB945),
    onBrk: Color(0xFF3F2900),
    brkContainer: Color(0xFF5B3D00),
    onBrkContainer: Color(0xFFFFDEA8),
    stop: Color(0xFFFFB4A8),
    stopContainer: Color(0xFF93342A),
    onStopContainer: Color(0xFFFFDAD3),
  );

  @override
  StatusColors copyWith({
    Color? work,
    Color? onWork,
    Color? workContainer,
    Color? onWorkContainer,
    Color? brk,
    Color? onBrk,
    Color? brkContainer,
    Color? onBrkContainer,
    Color? stop,
    Color? stopContainer,
    Color? onStopContainer,
  }) {
    return StatusColors(
      work: work ?? this.work,
      onWork: onWork ?? this.onWork,
      workContainer: workContainer ?? this.workContainer,
      onWorkContainer: onWorkContainer ?? this.onWorkContainer,
      brk: brk ?? this.brk,
      onBrk: onBrk ?? this.onBrk,
      brkContainer: brkContainer ?? this.brkContainer,
      onBrkContainer: onBrkContainer ?? this.onBrkContainer,
      stop: stop ?? this.stop,
      stopContainer: stopContainer ?? this.stopContainer,
      onStopContainer: onStopContainer ?? this.onStopContainer,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      work: Color.lerp(work, other.work, t)!,
      onWork: Color.lerp(onWork, other.onWork, t)!,
      workContainer: Color.lerp(workContainer, other.workContainer, t)!,
      onWorkContainer: Color.lerp(onWorkContainer, other.onWorkContainer, t)!,
      brk: Color.lerp(brk, other.brk, t)!,
      onBrk: Color.lerp(onBrk, other.onBrk, t)!,
      brkContainer: Color.lerp(brkContainer, other.brkContainer, t)!,
      onBrkContainer: Color.lerp(onBrkContainer, other.onBrkContainer, t)!,
      stop: Color.lerp(stop, other.stop, t)!,
      stopContainer: Color.lerp(stopContainer, other.stopContainer, t)!,
      onStopContainer: Color.lerp(onStopContainer, other.onStopContainer, t)!,
    );
  }
}

extension StatusColorsX on BuildContext {
  StatusColors get status => Theme.of(this).extension<StatusColors>()!;
}
