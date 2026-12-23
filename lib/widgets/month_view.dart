import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/daylight.dart';
import '../utils/report.dart';
import '../utils/time_format.dart';
import 'controls.dart';

class MonthView extends StatelessWidget {
  final Report report;
  final ValueChanged<DateTime> jump;
  const MonthView({super.key, required this.report, required this.jump});
  static const colors = [Color(0xfff4f7f9), Color(0xffe0f7ef), Color(0xffbbefd9), Color(0xff89dcbb)];
  @override
  Widget build(BuildContext context) {
    final r = report, offset = r.start.weekday - 1, now = DateTime.now();
    Widget cell(int i) {
      if (i < 0 || i >= r.days.length) return const SizedBox.shrink();
      final date = addDays(r.start, i), d = r.days[i], ratio = d.worked / (hour * r.target);
      final level = ratio >= 1
          ? 3
          : ratio >= .6
          ? 2
          : ratio > 0
          ? 1
          : 0;
      final fg = level == 3 ? const Color(0xff235849) : ink;
      return Press(
        onTap: date.isAfter(now) ? null : () => jump(date),
        label: '${DateFormat('MMMM d').format(date)}, ${hm(d.worked)}',
        child: Container(
          height: 51,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            color: colors[level],
            border: isSameDay(date, now) ? Border.all(width: 2, color: const Color(0xffff9056)) : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${i + 1}', style: type(16, weight: 660, color: fg)),
                if (d.ev.isNotEmpty)
                  Text(
                    d.worked > 0 ? '${(d.worked / hour).toStringAsFixed(1)}h' : '•',
                    style: type(10.5, weight: 550, color: fg, height: 1.3),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    Widget fact(String name, String value) => Expanded(
      child: Column(
        children: [
          Text(name, style: type(14, color: hint)),
          const SizedBox(height: 3),
          Text(value, style: type(19, weight: 700)),
        ],
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            for (final label in 'MTWTFSS'.split(''))
              Expanded(
                child: Center(
                  child: Text(label, style: type(13.5, color: muted, weight: 620)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (int i = -offset; i < r.days.length; i += 7)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                for (int j = 0; j < 7; j++) ...[if (j > 0) const SizedBox(width: 6), Expanded(child: cell(i + j))],
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Less', style: type(13, color: muted)),
              for (final color in colors.skip(1))
                Container(
                  width: 17,
                  height: 17,
                  margin: const EdgeInsets.only(left: 6),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                ),
              const SizedBox(width: 6),
              Text('Goal met', style: type(13, color: muted)),
            ],
          ),
        ),
        const Divider(height: 1, color: line),
        const SizedBox(height: 16),
        Row(
          children: [
            fact('Daily average', hm(r.work ~/ (r.count == 0 ? 1 : r.count))),
            Container(width: 1, height: 50, color: line),
            fact('Goal met', "${r.met} ${r.met == 1 ? 'day' : 'days'}"),
          ],
        ),
      ],
    );
  }
}
