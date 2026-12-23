import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import '../models/punch_event.dart';

/// Reactive store backed by a Hive box. The box is opened once at app
/// startup (before runApp), so every read here is synchronous and the
/// UI never waits on I/O.
class PunchStore extends ChangeNotifier {
  static const boxName = 'punchclock';
  static const eventsKey = 'events';
  static const targetHoursKey = 'targetHours';
  static const defaultTargetHours = 8.0;

  final Box _box;
  List<PunchEvent> _events = [];

  List<PunchEvent> get events => List.unmodifiable(_events);

  double get targetHours => (_box.get(targetHoursKey, defaultValue: defaultTargetHours) as num).toDouble();

  static Future<PunchStore> open() async {
    final box = await Hive.openBox(boxName);
    final store = PunchStore._(box);
    store._loadFromBox();
    return store;
  }

  PunchStore._(this._box);

  void _loadFromBox() {
    final raw = _box.get(eventsKey, defaultValue: <dynamic>[]) as List;
    _events = raw
        .map((e) => PunchEvent.fromMap(Map<dynamic, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => a.t.compareTo(b.t));
  }

  Future<void> _persist() async {
    await _box.put(eventsKey, _events.map((e) => e.toMap()).toList());
  }

  Future<PunchEvent> punch(PunchType type, {int? at}) async {
    final id = '${DateTime.now().microsecondsSinceEpoch}-${_events.length}';
    final event = PunchEvent(id: id, type: type, t: at ?? DateTime.now().millisecondsSinceEpoch);
    _events.add(event);
    _events.sort((a, b) => a.t.compareTo(b.t));
    await _persist();
    notifyListeners();
    return event;
  }

  /// Returns the removed event, or null if no event had that id.
  Future<PunchEvent?> deleteEvent(String id) async {
    final index = _events.indexWhere((e) => e.id == id);
    if (index == -1) return null;
    final removed = _events.removeAt(index);
    await _persist();
    notifyListeners();
    return removed;
  }

  /// Undo a deletion without reissuing the stamp or changing other records.
  Future<void> restoreEvent(PunchEvent event) async {
    if (_events.any((e) => e.id == event.id)) return;
    _events.add(event);
    _events.sort((a, b) => a.t.compareTo(b.t));
    await _persist();
    notifyListeners();
  }

  /// Updates an existing event's type/time in place. Returns the previous
  /// version of the event (for undo), or null if no event had that id.
  Future<PunchEvent?> updateEvent(String id, {required PunchType type, required int t}) async {
    final index = _events.indexWhere((e) => e.id == id);
    if (index == -1) return null;
    final previous = _events[index];
    _events[index] = PunchEvent(id: id, type: type, t: t);
    _events.sort((a, b) => a.t.compareTo(b.t));
    await _persist();
    notifyListeners();
    return previous;
  }

  /// Replaces all events (and optionally the target-hours setting) with an
  /// imported backup. Wholesale replacement, not a merge.
  Future<void> importEvents(List<PunchEvent> events, {double? targetHours}) async {
    _events = [...events]..sort((a, b) => a.t.compareTo(b.t));
    await _persist();
    if (targetHours != null) {
      await _box.put(targetHoursKey, targetHours);
    }
    notifyListeners();
  }

  Future<void> setTargetHours(double hours) async {
    await _box.put(targetHoursKey, hours);
    notifyListeners();
  }

  Future<void> clearAll() async {
    _events = [];
    await _box.delete(eventsKey);
    notifyListeners();
  }

  Future<void> close() => _box.close();
}
