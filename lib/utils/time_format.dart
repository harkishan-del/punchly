String pad2(int n) => n.toString().padLeft(2, '0');

String dayKey(DateTime d) => '${d.year}-${pad2(d.month)}-${pad2(d.day)}';

bool isSameDay(DateTime a, DateTime b) => dayKey(a) == dayKey(b);

DateTime startOfWeek(DateTime d) {
  final weekday = d.weekday; // Mon=1..Sun=7
  final x = DateTime(d.year, d.month, d.day).subtract(Duration(days: weekday - 1));
  return x;
}

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute, d.second);

/// "09:12:45 AM"
String fmtTime(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  var h = d.hour;
  final ap = h < 12 ? 'AM' : 'PM';
  h = h % 12 == 0 ? 12 : h % 12;
  return '${pad2(h)}:${pad2(d.minute)}:${pad2(d.second)} $ap';
}

/// "1h 05m 30s"
String durHMS(int ms) {
  if (ms <= 0) return '0h 00m 00s';
  final totalSeconds = ms ~/ 1000;
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  return '${h}h ${pad2(m)}m ${pad2(s)}s';
}

/// Hours as a decimal string, e.g. "7.52h" - used for compact summaries.
String durShort(int ms) {
  final hours = ms / 3600000;
  return '${hours.toStringAsFixed(2)}h';
}

class HmsParts {
  final int hours;
  final int minutes;
  final int seconds;
  HmsParts(this.hours, this.minutes, this.seconds);
}

HmsParts splitHms(int ms) {
  final totalSeconds = ms <= 0 ? 0 : ms ~/ 1000;
  final h = totalSeconds ~/ 3600;
  final m = (totalSeconds % 3600) ~/ 60;
  final s = totalSeconds % 60;
  return HmsParts(h, m, s);
}
