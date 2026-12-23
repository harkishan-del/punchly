import '../models/punch_event.dart';
import 'time_format.dart';

enum DayState { out, work, brk }

class Segment {
  final DayState kind; // work or brk only
  final int start;
  final int end;
  Segment(this.kind, this.start, this.end);
}

class DayStats {
  final List<PunchEvent> ev;
  final int worked;
  final int brk;
  final DayState state;
  final List<Segment> segs;
  final int? first;
  final int? last;

  DayStats({
    required this.ev,
    required this.worked,
    required this.brk,
    required this.state,
    required this.segs,
    required this.first,
    required this.last,
  });
}

List<PunchEvent> eventsForDay(List<PunchEvent> all, DateTime d) {
  final list = all.where((e) => isSameDay(e.time, d)).toList()
    ..sort((a, b) => a.t.compareTo(b.t));
  return list;
}

DayStats computeDayStats(List<PunchEvent> all, DateTime d) {
  final ev = eventsForDay(all, d);
  var worked = 0, brk = 0;
  // Work only ever accrues inside an active shift (between a punch-in and
  // the next punch-out). Break time can accrue even without one (e.g. a
  // manually backfilled break_start/break_end pair) but never leaks into
  // "worked" just because a break_end implies "back to work".
  var shiftActive = false;
  var onBreak = false;
  var last = 0;
  final segs = <Segment>[];

  // Credits time since `last` to whichever bucket is actually open, then
  // callers update the flags/`last` for the new state. Safe to call on
  // every event regardless of order - it's a no-op when nothing is open.
  void closeOpen(int at) {
    if (at <= last) return;
    if (onBreak) {
      brk += at - last;
      segs.add(Segment(DayState.brk, last, at));
    } else if (shiftActive) {
      worked += at - last;
      segs.add(Segment(DayState.work, last, at));
    }
  }

  for (final e in ev) {
    switch (e.type) {
      case PunchType.punchIn:
        closeOpen(e.t);
        shiftActive = true;
        onBreak = false;
        last = e.t;
        break;
      case PunchType.breakStart:
        closeOpen(e.t);
        onBreak = true;
        last = e.t;
        break;
      case PunchType.breakEnd:
        closeOpen(e.t);
        onBreak = false;
        last = e.t;
        break;
      case PunchType.punchOut:
        closeOpen(e.t);
        shiftActive = false;
        onBreak = false;
        last = e.t;
        break;
    }
  }

  final isOpen = shiftActive || onBreak;
  if (isOpen && isSameDay(d, DateTime.now())) {
    closeOpen(DateTime.now().millisecondsSinceEpoch);
  }

  final state = !shiftActive ? DayState.out : (onBreak ? DayState.brk : DayState.work);
  final first = ev.isNotEmpty ? ev.first.t : null;
  final lastT = ev.isNotEmpty ? ev.last.t : null;

  return DayStats(ev: ev, worked: worked, brk: brk, state: state, segs: segs, first: first, last: lastT);
}
