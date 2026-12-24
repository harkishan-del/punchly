import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punchly/theme/daylight.dart';
import 'package:punchly/utils/day_stats.dart';
import 'package:punchly/utils/report.dart';
import 'package:punchly/models/punch_event.dart';
import 'package:punchly/widgets/living_sky.dart';

DayStats _day(double hours, DayState state) => DayStats(
  ev: [PunchEvent(id: 'a', type: PunchType.punchIn, t: 0)],
  worked: (hours * hour).round(),
  brk: 0,
  state: state,
  segs: [],
  first: 0,
  last: 0,
);

ShiftSky _sky(double hours, [DayState state = DayState.work, double target = 8]) =>
    ShiftSky.of(_day(hours, state), today: true, target: target);

void main() {
  test('sun follows worked time from sunrise to sunset', () {
    expect(_sky(0).progress, 0);
    expect(_sky(4).progress, .5);
    expect(_sky(7.99).progress, lessThan(1));
    expect(_sky(8), ShiftSky.sunset);
    expect(_sky(3, DayState.work, 6).progress, .5);
  });

  test('sun waits below the hills until the first punch', () {
    final empty = DayStats(ev: [], worked: 0, brk: 0, state: DayState.out, segs: [], first: null, last: null);
    expect(ShiftSky.of(empty, today: true, target: 8), ShiftSky.waiting);
  });

  test('a break softens the light without moving the sun', () {
    final work = _sky(4), rest = _sky(4, DayState.brk);
    expect(rest.progress, work.progress);
    expect(rest.rest, 1);
    expect(work.rest, 0);
  });

  test('sunset holds for fifteen minutes past the goal, then night falls', () {
    expect(_sky(8 + 14 / 60).night, 0);
    expect(_sky(8.25).night, 1);
    expect(_sky(9, DayState.brk).night, 1);
    expect(_sky(9, DayState.out).night, 1);
  });

  test('punching out early and past days show the sunset', () {
    expect(_sky(3, DayState.out), ShiftSky.sunset);
    expect(ShiftSky.of(_day(12, DayState.out), today: false, target: 8), ShiftSky.sunset);
  });

  test('a passing second does not change the sky', () {
    expect(_sky(4 + 1 / 3600), _sky(4));
  });

  testWidgets('settles after a change and jumps when animations are off', (tester) async {
    late ShiftSky seen;
    Widget app(ShiftSky sky, {bool still = false}) => MaterialApp(
      theme: daylight,
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: LivingSky(
          sky: sky,
          child: Builder(
            builder: (context) {
              seen = SkyScope.maybeOf(context)!;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpWidget(app(_sky(4)));
    await tester.pumpWidget(app(_sky(9)));
    await tester.pump(const Duration(milliseconds: 450));
    expect(seen.night, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(seen, _sky(9));

    await tester.pumpWidget(app(_sky(4), still: true));
    await tester.pump();
    await tester.pump();
    expect(seen, _sky(4));
  });
}
