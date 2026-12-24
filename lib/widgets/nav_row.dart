import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'controls.dart';
import 'living_sky.dart';
import '../theme/daylight.dart';

class NavRow extends StatelessWidget {
  const NavRow({
    super.key,
    required this.title,
    required this.move,
    required this.next,
    required this.date,
    required this.jump,
  });
  final String title;
  final ValueChanged<int> move;
  final ValueChanged<DateTime> jump;
  final DateTime date;
  final bool next;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        round(
          'chevron-left',
          'Previous',
          () => move(-1),
          size: 39,
          iconSize: 19,
          fill: Colors.transparent,
          color: SkyScope.ink(context, muted),
        ),
        Flexible(
          child: Press(
            onTap: () async {
              final picked = await panel<DateTime>(context, GoToDate(date: date));
              if (picked != null && context.mounted) jump(picked);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              child: Text(
                title,
                style: type(16, weight: 660, spacing: -.32, color: SkyScope.ink(context, const Color(0xff435e75))),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
        round(
          'chevron-right',
          'Next',
          next ? () => move(1) : null,
          size: 39,
          iconSize: 19,
          fill: Colors.transparent,
          color: SkyScope.ink(context, muted),
        ),
      ],
    ),
  );
}

Future<DateTime?> chooseDate(BuildContext context, DateTime initial) => showDatePicker(
  context: context,
  initialDate: initial,
  firstDate: DateTime(initial.year < 1900 ? initial.year : 1900),
  lastDate: initial.isAfter(DateTime.now()) ? initial : DateTime.now(),
);

Widget fieldBox(String label, Widget child) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(label, style: type(14, weight: 590, color: muted)),
    const SizedBox(height: 7),
    Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      height: 54,
      decoration: BoxDecoration(
        color: const Color(0xfff9fcfe),
        border: Border.all(color: const Color(0xffdbe5ee), width: 1.4),
        borderRadius: BorderRadius.circular(15),
      ),
      child: child,
    ),
  ],
);
Widget dateField(BuildContext context, DateTime value, ValueChanged<DateTime> change) => Press(
  onTap: () async {
    final date = await chooseDate(context, value);
    if (date != null && context.mounted) change(date);
  },
  child: fieldBox(
    'Date',
    Row(
      children: [
        Text(DateFormat.yMd().format(value), style: type(16, weight: 590)),
        const SizedBox(width: 14),
        glyph('calendar', 17),
      ],
    ),
  ),
);

class GoToDate extends StatefulWidget {
  final DateTime date;
  const GoToDate({super.key, required this.date});
  @override
  State<GoToDate> createState() => _GoToDateState();
}

class _GoToDateState extends State<GoToDate> {
  late DateTime chosen = widget.date;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      sheetHeader(context, 'Go to date'),
      dateField(context, chosen, (d) => setState(() => chosen = d)),
      roomy,
      action('Show date', () => Navigator.pop(context, chosen)),
      gap,
      linkButton('Go to today', () => Navigator.pop(context, DateTime.now())),
    ],
  );
}
