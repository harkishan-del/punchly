import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import '../utils/time_format.dart';
import 'controls.dart';

double nextGoal(double value, int step) => (value + step * .5).clamp(1, 16).toDouble();

class GoalSheet extends StatefulWidget {
  final double goal;
  const GoalSheet(this.goal, {super.key});
  @override
  State<GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<GoalSheet> {
  late double goal = widget.goal;
  @override
  Widget build(BuildContext context) {
    final major = type(38, spacing: -1.71, weight: 700), minor = type(22, weight: 610);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetHeader(context, 'Daily goal'),
        copy('Choose how much working time to aim for each day. Breaks don’t count toward your goal.'),
        const SizedBox(height: 22),
        Container(
          height: 110,
          padding: const EdgeInsets.symmetric(horizontal: 17),
          decoration: BoxDecoration(color: const Color(0xffedf8ff), borderRadius: BorderRadius.circular(23)),
          child: Row(
            children: [
              round(
                'minus',
                'Decrease by 30 minutes',
                goal <= 1 ? null : () => setState(() => goal = nextGoal(goal, -1)),
              ),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        style: major,
                        children: [
                          TextSpan(text: goal.floor().toString()),
                          TextSpan(text: 'h ', style: minor),
                          TextSpan(text: pad2(((goal % 1) * 60).round())),
                          TextSpan(text: 'm', style: minor),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              round(
                'plus',
                'Increase by 30 minutes',
                goal >= 16 ? null : () => setState(() => goal = nextGoal(goal, 1)),
              ),
            ],
          ),
        ),
        gap,
        Row(
          children: [
            for (final n in [4, 6, 7.5, 8])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Press(
                    selected: goal == n,
                    onTap: () => setState(() => goal = n.toDouble()),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: goal == n ? const Color(0xffffead8) : mist,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${n}h',
                        style: type(16, weight: 680, color: goal == n ? const Color(0xff945126) : ink),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 30),
        action('Save goal', () => Navigator.pop(context, goal)),
      ],
    );
  }
}
