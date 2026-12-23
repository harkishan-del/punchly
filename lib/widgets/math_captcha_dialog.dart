import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import 'controls.dart';

Future<bool> showMathCaptchaDialog(
  BuildContext context, {
  required String title,
  required String description,
  String confirmLabel = 'Delete',
}) async =>
    await panel<bool>(context, _Guard(title, description, confirmLabel), dialog: true, dismissible: false) ??
    false;

class _Guard extends StatefulWidget {
  final String title, description, confirmLabel;
  const _Guard(this.title, this.description, this.confirmLabel);
  @override
  State<_Guard> createState() => _GuardState();
}

class _GuardState extends State<_Guard> {
  final controller = TextEditingController();
  final random = Random();
  late int a = random.nextInt(7) + 2, b = random.nextInt(8) + 1;
  bool error = false;
  void confirm() {
    if (int.tryParse(controller.text.trim()) == a + b) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      error = true;
      a = random.nextInt(7) + 2;
      b = random.nextInt(8) + 1;
      controller.clear();
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      chipIcon(widget.confirmLabel == 'Delete' ? 'folder-x' : 'trash-2', Tone.rose, size: 53),
      gap,
      Text(widget.title, style: heading(25)),
      const SizedBox(height: 11),
      copy(widget.description),
      roomy,
      Text('Solve $a + $b to confirm', style: type(14, weight: 590, color: muted)),
      const SizedBox(height: 7),
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(hintText: 'Answer'),
        onSubmitted: (_) => confirm,
      ),
      if (error) ...[gap, warning('That sum doesn’t match. Try this one.')],
      roomy,
      pair(
        action('Cancel', () => Navigator.pop(context, false), tone: Tone.plain, compact: true),
        action(widget.confirmLabel, confirm, tone: Tone.rose, compact: true),
      ),
    ],
  );
}
