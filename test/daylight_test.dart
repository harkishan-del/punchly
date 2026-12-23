import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:punchly/data/punch_store.dart';
import 'package:punchly/models/punch_event.dart';
import 'package:punchly/screens/punch_card_screen.dart';
import 'package:punchly/theme/daylight.dart';
import 'package:punchly/utils/report.dart';
import 'package:punchly/widgets/add_stamp_sheet.dart';
import 'package:punchly/widgets/controls.dart';
import 'package:punchly/widgets/view_tabs.dart';

/// These tests never initialize platform storage. Persistence is covered by punch_store_test.
class _DemoStore extends ChangeNotifier implements PunchStore {
  @override
  final List<PunchEvent> events = [];
  @override
  double targetHours = 8;
  @override
  Future<PunchEvent> punch(PunchType type, {int? at}) async {
    final e = PunchEvent(id: 'demo-${events.length}', type: type, t: at ?? DateTime.now().millisecondsSinceEpoch);
    events.add(e);
    notifyListeners();
    return e;
  }

  @override
  Future<void> setTargetHours(double hours) async {
    targetHours = hours;
    notifyListeners();
  }

  @override
  Future<PunchEvent?> deleteEvent(String id) async {
    final e = events.firstWhere((e) => e.id == id);
    events.remove(e);
    notifyListeners();
    return e;
  }

  @override
  Future<void> restoreEvent(PunchEvent e) async {
    events.add(e);
    notifyListeners();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> wait(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> hit(WidgetTester t, String name) async {
  await t.tap(find.text(name).first);
  await wait(t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final entry in {'DM Sans': 'DMSans', 'Bricolage': 'Bricolage'}.entries) {
      final loader = FontLoader(entry.key)..addFont(rootBundle.load('assets/fonts/${entry.value}.ttf'));
      await loader.load();
    }
  });
  test('Weekly totals exclude breaks, preserve seconds, respect Monday and goals', () {
    final start = DateTime(2026, 6, 15, 8);
    final entries = <PunchEvent>[];
    for (final (i, mins) in [0, 60, 90, 510].indexed) {
      entries.add(
        PunchEvent(
          id: '$i',
          type: PunchType.values[i],
          t: start.add(Duration(minutes: mins)).millisecondsSinceEpoch,
        ),
      );
    }
    final r = Report(entries, DateTime(2026, 6, 19), 8, week: true);
    expect(r.start, DateTime(2026, 6, 15));
    expect(r.work, 8 * hour);
    expect(r.breaks, hour ~/ 2);
    expect(r.count, 1);
    expect(r.met, 1);
    expect(Report(entries, start, 8, week: false).days.length, 30);
  });
  for (final width in [320.0, 400.0]) {
    testWidgets('Day, history, settings, and light appearance at $width', (t) async {
      t.view.physicalSize = Size(width, 898);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(() {
        t.view.resetPhysicalSize();
        t.view.resetDevicePixelRatio();
        t.platformDispatcher.clearPlatformBrightnessTestValue();
      });
      final data = _DemoStore();
      await t.pumpWidget(
        MaterialApp(
          theme: daylight,
          themeMode: ThemeMode.light,
          home: PunchCardScreen(store: data),
        ),
      );
      await wait(t);
      expect(Theme.of(t.element(find.byType(ViewTabs))).brightness, Brightness.light);
      expect(find.text('No stamps yet'), findsOneWidget);
      final y = t.getCenter(find.text('Punch in')).dy;
      await hit(t, 'Punch in');
      expect(find.text('On the clock'), findsOneWidget);
      expect(t.getCenter(find.text('Start break')).dy, closeTo(y, 1));
      await hit(t, 'Start break');
      expect(find.text('On break'), findsOneWidget);
      await hit(t, 'End break');
      await hit(t, 'Punch out');
      expect(find.text('Punched out'), findsNWidgets(2));
      expect(data.events.length, 4);
      await hit(t, 'Undo');
      expect(data.events.length, 3);
      await hit(t, 'Week');
      expect(find.text('Monday'), findsOneWidget);
      await hit(t, 'Month');
      expect(find.text('Daily average'), findsOneWidget);
      await hit(t, 'Day');
      await hit(t, 'Daily goal');
      await hit(t, '7.5h');
      await hit(t, 'Save goal');
      expect(data.targetHours, 7.5);
      await hit(t, 'Add');
      expect(find.text('Seconds'), findsOneWidget);
      await hit(t, 'Cancel');
      await t.tap(find.bySemanticsLabel('Settings').first);
      await wait(t);
      expect(find.text('Automatic backup'), findsOneWidget);
      await hit(t, 'How data is handled');
      expect(find.text('On this device'), findsOneWidget);
      await hit(t, 'Got it');
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await wait(t);
    });
  }
  testWidgets('Backfilled stamps keep the chosen date and seconds', (t) async {
    AddStampResult? result;
    await t.pumpWidget(
      MaterialApp(
        theme: daylight,
        home: Scaffold(
          body: Builder(
            builder: (context) => action('Start', () async {
              result = await showAddStampSheet(context, DateTime(2021, 4, 16), events: []);
            }),
          ),
        ),
      ),
    );
    await hit(t, 'Start');
    await t.enterText(find.byType(TextField), '47');
    await hit(t, 'Add stamp');
    expect(result?.dateTime, DateTime(2021, 4, 16, 9, 0, 47));
  });
}
