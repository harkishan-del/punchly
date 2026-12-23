import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/daylight.dart';
import '../utils/report.dart';
import '../utils/time_format.dart';
import 'controls.dart';
import 'month_view.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.report, required this.nav, required this.jump});
  final Report report;
  final Widget nav;
  final ValueChanged<DateTime> jump;
  @override
  Widget build(BuildContext context) {
    final r = report;
    return SingleChildScrollView(
      child: Column(
        children: [
          nav,
          const SizedBox(height: 16),
          Text('Hours worked', style: type(15, color: muted)),
          Text(hm(r.work), style: type(51, weight: 680, numbers: true, height: 1.21, spacing: -1.84)),
          const SizedBox(height: 4),
          Text(
            "${r.count} workday${r.count == 1 ? '' : 's'}   •   ${hm(r.breaks)} on break",
            style: type(14, color: muted),
          ),
          const SizedBox(height: 21),
          paper(
            Column(
              children: [
                if (r.count == 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Text(
                      "No hours recorded for this ${r.week ? 'week' : 'month'}.",
                      style: type(14, color: hint),
                    ),
                  ),
                if (r.week) WeekView(report: r, jump: jump) else MonthView(report: r, jump: jump),
              ],
            ),
            radius: 28,
            padding: const EdgeInsets.symmetric(horizontal: 21, vertical: 23),
          ),
        ],
      ),
    );
  }
}

const workColor = Color(0xff98debf);
const pauseColor = Color(0xffffd39b);

class WeekView extends StatelessWidget {
  const WeekView({super.key, required this.report, required this.jump});
  final Report report;
  final ValueChanged<DateTime> jump;
  Widget dot(Color c) => Container(
    height: 11,
    width: 11,
    margin: const EdgeInsets.only(right: 6),
    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
  );
  @override
  Widget build(BuildContext context) {
    final r = report, goal = r.target * hour, now = DateTime.now();
    final maximum = r.days.fold<double>(goal, (n, d) => math.max(n, (d.worked + d.brk).toDouble())) * 1.12;
    Widget day(int i, bool bar) {
      final date = addDays(r.start, i), d = r.days[i];
      final current = isSameDay(date, now), future = date.isAfter(now);
      final name = DateFormat('EEEE').format(date);
      if (bar) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 5),
            child: Press(
              onTap: future ? null : () => jump(date),
              label: '$name ${hm(d.worked)}',
              child: Column(
                children: [
                  Container(
                    height: 175,
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: const Color(0xfff4f8fb),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 175 * d.brk / maximum,
                          decoration: const BoxDecoration(
                            color: pauseColor,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                          ),
                        ),
                        Container(
                          height: 175 * d.worked / maximum,
                          color: current ? const Color(0xff54c997) : workColor,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 7),
                  FittedBox(
                    child: Text(
                      DateFormat('EEE').format(date),
                      style: type(
                        13,
                        weight: current ? 740 : 500,
                        color: current ? const Color(0xff247359) : hint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      return Press(
        onTap: future ? null : () => jump(date),
        child: Container(
          height: 49,
          padding: const EdgeInsets.symmetric(horizontal: 9),
          decoration: BoxDecoration(
            color: current ? const Color(0xffeff9ff) : null,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: current ? const Color(0xffd2eaff) : mist,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text('${date.day}', style: type(14, weight: 680)),
              ),
              const SizedBox(width: 11),
              Expanded(child: Text(name, style: type(15, weight: 600))),
              if (d.worked >= goal) ...[
                glyph('circle-check', 17, const Color(0xff379471)),
                const SizedBox(width: 10),
              ],
              Text(d.ev.isNotEmpty ? hm(d.worked) : '—', style: type(15, color: muted)),
              const SizedBox(width: 11),
              glyph('chevron-right', 16, hint),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 25),
              child: Row(children: [for (int i = 0; i < 7; i++) day(i, true)]),
            ),
            Positioned(
              top: 175 * (1 - goal / maximum) - 9,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Row(
                  children: [
                    Text(goalTime(r.target), style: type(12, color: hint)),
                    const SizedBox(width: 3),
                    const Expanded(child: CustomPaint(painter: _Rule())),
                  ],
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 19, bottom: 14),
          child: FittedBox(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                dot(workColor),
                Text('Worked', style: type(13, color: muted)),
                const SizedBox(width: 19),
                dot(pauseColor),
                Text('Break', style: type(13, color: muted)),
                const SizedBox(width: 19),
                const CustomPaint(size: Size(18, 1), painter: _Rule()),
                const SizedBox(width: 6),
                Text('${goalTime(r.target)} goal', style: type(13, color: muted)),
              ],
            ),
          ),
        ),
        const Divider(height: 1, color: line),
        const SizedBox(height: 7),
        for (int i = 0; i < 7; i++) day(i, false),
      ],
    );
  }
}

class _Rule extends CustomPainter {
  const _Rule();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xff6898b6)
      ..strokeWidth = 1.2;
    for (double i = 0; i < size.width; i += 5) {
      canvas.drawLine(Offset(i, 0), Offset(i + 3, 0), p);
    }
  }

  @override
  bool shouldRepaint(_Rule oldDelegate) => false;
}
