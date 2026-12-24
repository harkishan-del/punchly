import 'package:intl/intl.dart';
import '../models/punch_event.dart';
import 'day_stats.dart';
import 'time_format.dart';

const hour = 3600000;
String hm(int ms) {
  final n = splitHms(ms);
  return '${n.hours}h ${pad2(n.minutes)}m';
}

String brief(int ms) => ms < hour ? '${ms ~/ 60000}m' : hm(ms);
String goalTime(double n) => n % 1 == 0 ? '${n.toInt()}h' : hm((n * hour).round());
String clockLabel(int ms, {bool seconds = false}) =>
    DateFormat(seconds ? 'h:mm:ss a' : 'h:mm a', 'en_US').format(DateTime.fromMillisecondsSinceEpoch(ms));

/// When today's goal will be reached if work continues from now without a break.
/// Null when off the clock, already there, or when it would fall after midnight, where the day's total restarts.
DateTime? goalReachedAt(DayStats stats, double target) {
  final left = (target * hour).round() - stats.worked;
  if (stats.state == DayState.out || left <= 0) return null;
  // Count from the moment the totals were taken, so the minute shown doesn't flicker between ticks.
  final now = stats.segs.isEmpty ? DateTime.now().millisecondsSinceEpoch : stats.segs.last.end;
  final at = DateTime.fromMillisecondsSinceEpoch(((now + left) / 60000).ceil() * 60000);
  return isSameDay(at, DateTime.fromMillisecondsSinceEpoch(now)) ? at : null;
}

DateTime firstOf(DateTime d, [int offset = 0]) => DateTime(d.year, d.month + offset);

class Report {
  final DateTime start;
  final bool week;
  final double target;
  final List<DayStats> days;
  Report(List<PunchEvent> events, DateTime date, this.target, {required this.week})
    : start = week ? startOfWeek(date) : firstOf(date),
      days = [] {
    final count = week ? 7 : DateTime(date.year, date.month + 1, 0).day;
    final grouped = <String, List<PunchEvent>>{};
    final end = addDays(start, count);
    for (final e in events) {
      if (e.t >= start.millisecondsSinceEpoch && e.t < end.millisecondsSinceEpoch) {
        (grouped[dayKey(e.time)] ??= []).add(e);
      }
    }
    for (var i = 0; i < count; i++) {
      final date = addDays(start, i);
      days.add(computeDayStats(grouped[dayKey(date)] ?? [], date));
    }
  }
  int get work => days.fold(0, (n, d) => n + d.worked);
  int get breaks => days.fold(0, (n, d) => n + d.brk);
  int get count => days.where((d) => d.worked > 0).length;
  int get met => days.where((d) => d.worked >= target * hour).length;
  String get title => week
      ? '${DateFormat('MMM d').format(start)} – ${DateFormat('MMM d').format(addDays(start, 6))}'
      : DateFormat('MMMM y').format(start);
}
