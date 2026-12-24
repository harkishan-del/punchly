import 'package:flutter_test/flutter_test.dart';
import 'package:punchly/utils/day_stats.dart';
import 'package:punchly/utils/report.dart';

/// A day whose totals were counted up to [now].
DayStats _day(DateTime now, {required int worked, DayState state = DayState.work}) {
  final end = now.millisecondsSinceEpoch;
  return DayStats(
    ev: [],
    worked: worked * 60000,
    brk: 0,
    state: state,
    segs: [Segment(state == DayState.brk ? DayState.brk : DayState.work, end - 60000, end)],
    first: null,
    last: null,
  );
}

void main() {
  final two = DateTime(2026, 6, 15, 14);
  DateTime? at(DayStats d, [double target = 8]) => goalReachedAt(d, target);

  test('goal time is now plus the work still left', () {
    expect(at(_day(two, worked: 270)), DateTime(2026, 6, 15, 17, 30));
    expect(at(_day(two, worked: 270), 7.5), DateTime(2026, 6, 15, 17));
  });

  test('a running break pushes goal time later', () {
    final later = two.add(const Duration(minutes: 20));
    expect(at(_day(two, worked: 270, state: DayState.brk)), DateTime(2026, 6, 15, 17, 30));
    expect(at(_day(later, worked: 270, state: DayState.brk)), DateTime(2026, 6, 15, 17, 50));
  });

  test('seconds round up so the goal is never promised early', () {
    expect(at(_day(two.add(const Duration(seconds: 1)), worked: 270)), DateTime(2026, 6, 15, 17, 31));
  });

  test('no goal time when punched out, already reached, or past midnight', () {
    expect(at(_day(two, worked: 270, state: DayState.out)), isNull);
    expect(at(_day(two, worked: 480)), isNull);
    expect(at(_day(DateTime(2026, 6, 15, 20), worked: 60)), isNull);
  });
}
