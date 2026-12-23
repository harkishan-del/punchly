import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/time_format.dart';
import '../utils/report.dart';
import 'controls.dart';

class DayBand extends StatelessWidget {
  final DayStats stats;
  final DateTime date;
  const DayBand({super.key, required this.stats, required this.date});
  Color color(Segment s) => s.kind == DayState.brk ? const Color(0xffffd190) : const Color(0xff8cdcb7);
  @override
  Widget build(BuildContext context) {
    final segments = stats.segs;
    final first = stats.first ?? 0, last = segments.isEmpty ? stats.last ?? first : segments.last.end;
    final span = (stats.last ?? last) > last ? stats.last! : last;
    var previous = first;
    final parts = <Widget>[];
    for (final s in segments) {
      if (s.start > previous) {
        parts.add(
          Expanded(
            flex: s.start - previous,
            child: const ColoredBox(color: line),
          ),
        );
      }
      parts.add(
        Expanded(
          flex: s.end - s.start,
          child: ColoredBox(color: color(s)),
        ),
      );
      previous = s.end;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        sheetHeader(context, 'Shift breakdown'),
        copy(DateFormat('EEEE, MMM d').format(date)),
        gap,
        ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: SizedBox(
            height: 29,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: parts),
          ),
        ),
        gap,
        for (final entry in {'Worked': stats.worked, 'Breaks': stats.brk, 'Total span': span - first}.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Text(entry.key, style: type(16)),
                const Spacer(),
                Text(durHMS(entry.value), style: type(16, weight: 700)),
              ],
            ),
          ),
        const Divider(height: 25, color: line),
        for (final p in segments)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 11,
                  height: 11,
                  decoration: BoxDecoration(color: color(p), borderRadius: BorderRadius.circular(4)),
                ),
                const SizedBox(width: 8),
                Text(p.kind == DayState.work ? 'Work' : 'Break', style: type(14, color: muted)),
                const Spacer(),
                Text('${clockLabel(p.start)} – ${clockLabel(p.end)}', style: type(14, color: muted)),
              ],
            ),
          ),
        gap,
        action('Done', () => Navigator.pop(context), tone: Tone.blue),
      ],
    );
  }
}
