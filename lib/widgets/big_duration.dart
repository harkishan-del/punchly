import 'package:flutter/material.dart';
import '../theme/daylight.dart';
import '../utils/time_format.dart';
import 'living_sky.dart';

class BigDuration extends StatelessWidget {
  const BigDuration(this.ms, {super.key});
  final int ms;
  @override
  Widget build(BuildContext context) {
    final hms = splitHms(ms);
    final color = SkyScope.ink(context, ink);
    final digits = type(63, color: color, height: 1.19, weight: 655, spacing: -2.016, numbers: true);
    Widget colon() => Transform.translate(
      offset: const Offset(0, -4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3.2),
        child: Text(':', style: type(54.81, color: color, height: 1.19, weight: 530, spacing: -2.016, numbers: true)),
      ),
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(pad2(hms.hours), style: digits),
          colon(),
          Text(pad2(hms.minutes), style: digits),
          colon(),
          Text(pad2(hms.seconds), style: digits.copyWith(
              color: SkyScope.ink(context, const Color(0xff6f8699), night: const Color(0xffb4bbe0)),
            )),
        ],
      ),
    );
  }
}
