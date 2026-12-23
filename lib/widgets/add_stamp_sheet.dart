import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/punch_event.dart';
import '../utils/time_format.dart';
import '../theme/daylight.dart';
import 'controls.dart';
import 'nav_row.dart';

class AddStampResult {
  final PunchType type;
  final DateTime dateTime;
  final bool delete;
  AddStampResult(this.type, this.dateTime, {this.delete = false});
}

Future<AddStampResult?> showAddStampSheet(
  BuildContext context,
  DateTime initialDate, {
  PunchEvent? existing,
  required List<PunchEvent> events,
}) => panel<AddStampResult>(context, _StampEditor(initialDate, existing, events));

class _StampEditor extends StatefulWidget {
  final DateTime date;
  final PunchEvent? existing;
  final List<PunchEvent> events;
  const _StampEditor(this.date, this.existing, this.events);
  @override
  State<_StampEditor> createState() => _StampEditorState();
}

class _StampEditorState extends State<_StampEditor> {
  late PunchType kind = widget.existing?.type ?? PunchType.punchIn;
  late DateTime day = widget.existing?.time ?? widget.date;
  late TimeOfDay time = widget.existing != null
      ? TimeOfDay.fromDateTime(day)
      : isSameDay(day, DateTime.now())
      ? TimeOfDay.now()
      : const TimeOfDay(hour: 9, minute: 0);
  late final seconds = TextEditingController(
    text: pad2(widget.existing?.time.second ?? (isSameDay(day, DateTime.now()) ? DateTime.now().second : 0)),
  );
  String? error;
  @override
  void dispose() {
    seconds.dispose();
    super.dispose();
  }

  void step(int n) {
    seconds.text = pad2(((int.tryParse(seconds.text) ?? 0) + n) % 60);
  }

  void save() {
    final s = int.tryParse(seconds.text);
    if (s == null || s < 0 || s > 59) {
      setState(() => error = 'Seconds must be between 0 and 59.');
      return;
    }
    var date = DateTime(day.year, day.month, day.day, time.hour, time.minute, s);
    final old = widget.existing;
    if (old != null && old.t ~/ 1000 == date.millisecondsSinceEpoch ~/ 1000) {
      date = old.time;
    }
    if (date.isAfter(DateTime.now())) {
      setState(() => error = 'Choose a time that has already passed.');
      return;
    }
    if (widget.events.any((e) => e.id != old?.id && e.t ~/ 1000 == date.millisecondsSinceEpoch ~/ 1000)) {
      setState(() => error = 'There’s already a stamp at that second.');
      return;
    }
    Navigator.pop(context, AddStampResult(kind, date));
  }

  Widget choice(PunchType k) {
    final selected = k == kind;
    final c = selected ? k.tone.foreground : ink;
    return Press(
      selected: selected,
      onTap: () => setState(() => kind = k),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 51,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? k.tone.background : white,
          border: Border.all(color: selected ? c : const Color(0xffdce5ec)),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              glyph(k.icon, 19, c),
              const SizedBox(width: 8),
              Text(k.nameOnCard, style: type(15, weight: 620, color: c)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sheetHeader(context, editing ? 'Edit stamp' : 'Add a stamp'),
        pair(choice(PunchType.punchIn), choice(PunchType.breakStart)),
        const SizedBox(height: 10),
        pair(choice(PunchType.breakEnd), choice(PunchType.punchOut)),
        const SizedBox(height: 22),
        dateField(context, day, (d) => setState(() => day = d)),
        gap,
        pair(
          Press(
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: time);
              if (t != null && mounted) setState(() => time = t);
            },
            child: fieldBox(
              'Time',
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Text(
                      DateFormat('hh:mm a', 'en_US').format(DateTime(2020, 1, 1, time.hour, time.minute)),
                      style: type(16, weight: 590),
                    ),
                    const SizedBox(width: 10),
                    glyph('clock-3', 16),
                  ],
                ),
              ),
            ),
          ),
          fieldBox(
            'Seconds',
            Row(
              children: [
                round('minus', 'Subtract one second', () => step(-1), size: 32),
                Expanded(
                  child: TextField(
                    controller: seconds,
                    keyboardType: TextInputType.number,
                    style: type(16, weight: 590),
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration.collapsed(hintText: '00', filled: false),
                    onTap: () =>
                        seconds.selection = TextSelection(baseOffset: 0, extentOffset: seconds.text.length),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
                  ),
                ),
                round('plus', 'Add one second', () => step(1), size: 32),
              ],
            ),
          ),
        ),
        if (error != null) ...[gap, warning(error!)],
        roomy,
        action(editing ? 'Save changes' : 'Add stamp', save, icon: editing ? 'check' : 'plus'),
        gap,
        if (editing)
          linkButton(
            'Delete stamp',
            () => Navigator.pop(context, AddStampResult(kind, widget.existing!.time, delete: true)),
            danger: true,
            icon: 'trash-2',
          )
        else
          linkButton('Cancel', () => Navigator.pop(context)),
      ],
    );
  }
}
