import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import 'controls.dart';

enum PunchView { day, week, month }

class ViewTabs extends StatelessWidget {
  final PunchView value;
  final ValueChanged<PunchView> onChanged;
  const ViewTabs({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: white,
      border: Border(top: BorderSide(color: line)),
      boxShadow: [BoxShadow(color: Color(0x05395e77), offset: Offset(0, -8), blurRadius: 30)],
    ),
    padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
    child: SafeArea(
      top: false,
      child: Row(
        children: PunchView.values.map((v) {
          final selected = v == value;
          final color = selected ? const Color(0xff9b4921) : const Color(0xff62778a);
          return Expanded(
            child: Press(
              selected: selected,
              onTap: () => onChanged(v),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 58),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 62,
                      height: 33,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(29),
                        color: selected ? const Color(0xffffead4) : Colors.transparent,
                      ),
                      alignment: Alignment.center,
                      child: glyph(['clock-3', 'chart-no-axes-column', 'calendar-days'][v.index], 21, color),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      ['Day', 'Week', 'Month'][v.index],
                      style: type(12.5, weight: selected ? 750 : 610, color: color),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    ),
  );
}
