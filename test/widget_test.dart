import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:punchly/data/backup_service.dart';
import 'package:punchly/models/punch_event.dart';
import 'package:punchly/theme/app_colors.dart';
import 'package:punchly/utils/day_stats.dart';

void main() {
  test('AppColors.mono has tabular figures', () {
    final style = AppColors.mono(color: Colors.black);
    expect(style.fontFeatures, isNotEmpty);
  });

  test('worked time only accrues inside an active punch-in/out shift', () {
    // Regression for a real bug: an orphan break_start/break_end pair (no
    // punch-in yet) must not make the gap before the next punch-in count as
    // "worked" time just because break_end used to flip state to "work".
    final day = DateTime(2026, 8, 22);
    DateTime at(int h, int m, int s) => DateTime(day.year, day.month, day.day, h, m, s);
    int ms(DateTime d) => d.millisecondsSinceEpoch;

    final events = [
      PunchEvent(id: '1', type: PunchType.breakStart, t: ms(at(8, 23, 53))),
      PunchEvent(id: '2', type: PunchType.breakEnd, t: ms(at(9, 24, 7))),
      PunchEvent(id: '3', type: PunchType.breakStart, t: ms(at(10, 17, 55))),
      PunchEvent(id: '4', type: PunchType.punchIn, t: ms(at(12, 21, 0))),
      PunchEvent(id: '5', type: PunchType.breakEnd, t: ms(at(12, 21, 47))),
      PunchEvent(id: '6', type: PunchType.punchOut, t: ms(at(12, 24, 29))),
    ];

    final stats = computeDayStats(events, day);

    // Worked = only the punch-in -> punch-out span (minus the pointless
    // break_end in between, which is a no-op since nothing was open).
    expect(stats.worked, ms(at(12, 24, 29)) - ms(at(12, 21, 0)));
    // Break = both break_start->break_end/punch_in spans, unaffected.
    final expectedBreak = (ms(at(9, 24, 7)) - ms(at(8, 23, 53))) + (ms(at(12, 21, 0)) - ms(at(10, 17, 55)));
    expect(stats.brk, expectedBreak);
    expect(stats.state, DayState.out);
  });

  group('backup_service', () {
    test('round-trips events and target hours through export/import', () {
      final events = [
        PunchEvent(id: 'a', type: PunchType.punchIn, t: 1000),
        PunchEvent(id: 'b', type: PunchType.breakStart, t: 2000),
      ];
      final json = buildBackupJson(events, 7.5);
      final data = parseBackupJson(json);

      expect(data.targetHours, 7.5);
      expect(data.events.length, 2);
      expect(data.events[0].id, 'a');
      expect(data.events[0].type, PunchType.punchIn);
      expect(data.events[1].t, 2000);
    });

    test('rejects a file that is not JSON', () {
      expect(() => parseBackupJson('not json at all'), throwsA(isA<InvalidBackupException>()));
    });

    test('rejects JSON missing the events list', () {
      expect(() => parseBackupJson('{"app":"punchly"}'), throwsA(isA<InvalidBackupException>()));
    });

    test('rejects an event with an unknown type', () {
      final bad = '{"events":[{"id":"a","type":"lunch","t":1000}]}';
      expect(() => parseBackupJson(bad), throwsA(isA<InvalidBackupException>()));
    });

    test('rejects duplicate ids', () {
      final bad = '{"events":[{"id":"a","type":"in","t":1000},{"id":"a","type":"out","t":2000}]}';
      expect(() => parseBackupJson(bad), throwsA(isA<InvalidBackupException>()));
    });

    test('ignores an out-of-range targetHours instead of failing', () {
      final json = '{"events":[{"id":"a","type":"in","t":1000}],"targetHours":999}';
      final data = parseBackupJson(json);
      expect(data.targetHours, isNull);
      expect(data.events.length, 1);
    });
  });
}
