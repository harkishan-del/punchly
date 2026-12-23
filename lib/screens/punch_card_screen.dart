import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../data/punch_store.dart';
import '../models/punch_event.dart';
import '../theme/daylight.dart';
import '../utils/day_stats.dart';
import '../utils/report.dart';
import '../utils/time_format.dart';
import '../widgets/add_stamp_sheet.dart';
import '../widgets/controls.dart';
import '../widgets/day_view.dart';
import '../widgets/goal_sheet.dart';
import '../widgets/nav_row.dart';
import '../widgets/summary_sheet.dart';
import '../widgets/view_tabs.dart';
import '../widgets/week_view.dart';
import 'settings_screen.dart';

class PunchCardScreen extends StatefulWidget {
  final PunchStore store;
  const PunchCardScreen({super.key, required this.store});
  @override
  State<PunchCardScreen> createState() => _PunchCardScreenState();
}

class _PunchCardScreenState extends State<PunchCardScreen> {
  PunchView view = PunchView.day;
  DateTime cursor = DateTime.now(), last = DateTime.now();
  late final Timer ticker;
  bool writing = false;
  PunchStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      final now = DateTime.now(), midnight = !isSameDay(now, last);
      if (midnight && isSameDay(cursor, last)) cursor = now;
      final repaint = midnight || (view == PunchView.day ? isSameDay(cursor, now) : last.minute != now.minute);
      last = now;
      if (repaint) setState(() {});
    });
  }

  @override
  void dispose() {
    ticker.cancel();
    super.dispose();
  }

  void showDay(DateTime day) => setState(() {
    cursor = day;
    view = PunchView.day;
  });
  void move(int direction) => setState(() {
    final next = switch (view) {
      PunchView.day => addDays(cursor, direction),
      PunchView.week => addDays(cursor, direction * 7),
      PunchView.month => firstOf(cursor, direction),
    };
    cursor = next.isAfter(DateTime.now()) ? DateTime.now() : next;
  });

  Future<void> write(Future<void> Function() operation) async {
    if (writing) return;
    writing = true;
    try {
      await operation();
    } catch (_) {
      if (mounted) tell(context, 'Couldn’t save this change.', error: true);
    } finally {
      writing = false;
    }
  }

  void saved(String message, Future<void> Function() reverse) {
    tell(
      context,
      message,
      undo: () => write(() async {
        await reverse();
        if (mounted) tell(context, 'Change undone');
      }),
    );
  }

  void punch(PunchType kind, {DateTime? at}) => write(() async {
    final e = await store.punch(kind, at: at?.millisecondsSinceEpoch);
    if (!mounted) return;
    showDay(e.time);
    saved(
      at == null ? ['Punched in', 'Break started', 'Break ended', 'Punched out'][kind.index] : 'Stamp added',
      () async {
        await store.deleteEvent(e.id);
      },
    );
  });
  Future<void> editor([PunchEvent? existing]) async {
    HapticFeedback.selectionClick();
    final result = await showAddStampSheet(context, cursor, existing: existing, events: store.events);
    if (!mounted || result == null) return;
    if (existing == null) {
      punch(result.type, at: result.dateTime);
      return;
    }
    await write(() async {
      if (result.delete) {
        final prev = await store.deleteEvent(existing.id);
        if (mounted && prev != null) saved('Stamp deleted', () => store.restoreEvent(prev));
      } else {
        final prev = await store.updateEvent(
          existing.id,
          type: result.type,
          t: result.dateTime.millisecondsSinceEpoch,
        );
        if (mounted && prev != null) {
          showDay(result.dateTime);
          saved('Stamp updated', () async {
            await store.updateEvent(prev.id, type: prev.type, t: prev.t);
            if (mounted) showDay(prev.time);
          });
        }
      }
    });
  }

  Future<void> goal() async {
    final next = await panel<double>(context, GoalSheet(store.targetHours));
    if (next == null || !mounted) return;
    await write(() async {
      await store.setTargetHours(next);
      if (mounted) tell(context, 'Daily goal updated');
    });
  }

  void settings() {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => SettingsScreen(store: store)));
  }

  LinearGradient sky(String scene) {
    final (colors, stops) = switch (scene) {
      'break' => ([0xffe8e6ff, 0xfff3f1ff, 0xfffff2dc, 0xffffffff], [0.0, .29, .40, .49]),
      'out' => ([0xffffe5ce, 0xfffff2db, 0xffffdfad, 0xffffffff], [0.0, .31, .40, .49]),
      'history' => ([0xffdef2ff, 0xfff2faff, 0xfff6fafc, 0xffffffff], [0.0, .32, .54, .56]),
      _ => ([0xffd9efff, 0xfff1faff, 0xfffff6e4, 0xffffffff], [0.0, .27, .39, .49]),
    };
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors.map(Color.new).toList(),
      stops: stops,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, child) {
      final now = DateTime.now(), events = store.events;
      final today = isSameDay(cursor, now), day = view == PunchView.day, week = view == PunchView.week;
      final stats = computeDayStats(events, cursor);
      final report = day ? null : Report(events, cursor, store.targetHours, week: week);
      final scene = !day
          ? 'history'
          : !today
          ? 'out'
          : stats.ev.isEmpty
          ? 'work'
          : switch (stats.state) {
              DayState.work => 'work',
              DayState.brk => 'break',
              DayState.out => 'out',
            };
      final next = day ? !today : report!.start.isBefore(week ? startOfWeek(now) : firstOf(now));
      final nav = NavRow(
        title: report?.title ?? DateFormat('EEEE, MMM d', 'en_US').format(cursor),
        move: move,
        next: next,
        date: cursor,
        jump: (d) => setState(() => cursor = d),
      );
      return Scaffold(
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: sky(scene)),
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(23, 10, 21, 10),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(fit: BoxFit.scaleDown, child: Brand()),
                            ),
                          ),
                          if (report != null) ...[
                            round(
                              'share-2',
                              'Share summary',
                              () => panel<void>(context, SummarySheet(report)),
                              color: ink,
                            ),
                            const SizedBox(width: 8),
                          ],
                          round('settings', 'Settings', settings, color: ink),
                        ],
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        layoutBuilder: (current, outgoing) =>
                            Stack(fit: StackFit.expand, children: [...outgoing, ?current]),
                        duration: const Duration(milliseconds: 240),
                        switchInCurve: ease,
                        switchOutCurve: Curves.easeOut,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween(begin: const Offset(0, .009), end: Offset.zero).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: ValueKey((view, dayKey(cursor))),
                          child: report == null
                              ? DayView(
                                  nav: nav,
                                  stats: stats,
                                  today: today,
                                  scene: scene,
                                  target: store.targetHours,
                                  punch: punch,
                                  onToday: () => showDay(now),
                                  onGoal: goal,
                                  add: editor,
                                  edit: editor,
                                  date: cursor,
                                )
                              : HistoryView(report: report, nav: nav, jump: showDay),
                        ),
                      ),
                    ),
                    ViewTabs(
                      value: view,
                      onChanged: (v) => setState(() {
                        view = v;
                        cursor = DateTime.now();
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
