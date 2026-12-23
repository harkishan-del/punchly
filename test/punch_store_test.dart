// Deliberately does NOT import any screen widget. PunchCardScreen ->
// SettingsScreen pulls in file_picker/share_plus/path_provider, and having
// those in the same compiled test unit as a real Hive.openBox() call hangs
// flutter_tester indefinitely (a test-host plugin-registration quirk, not
// an app bug - verified extensively working on a real device/simulator).
// Keeping this file's import graph Hive-only avoids that entirely.
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'package:punchly/data/punch_store.dart';
import 'package:punchly/models/punch_event.dart';

void main() {
  // hive_ce_flutter's Hive.init relies on a Flutter test binding even in a
  // plain test() (not just testWidgets()) - without this it hangs forever.
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    await Hive.close();
  });

  test('events survive a simulated app close/reopen cycle', () async {
    Hive.init('.dart_tool/hive_test_persist');
    await Hive.deleteBoxFromDisk(PunchStore.boxName);

    // Session 1: user opens the app and punches in.
    var store = await PunchStore.open();
    await store.punch(PunchType.punchIn, at: 1000);
    await store.close();

    // Session 2: app relaunched from scratch, user starts a break.
    store = await PunchStore.open();
    expect(store.events.length, 1);
    expect(store.events.single.type, PunchType.punchIn);
    await store.punch(PunchType.breakStart, at: 2000);
    await store.close();

    // Session 3: app relaunched again, user ends the break.
    store = await PunchStore.open();
    expect(store.events.length, 2);
    await store.punch(PunchType.breakEnd, at: 3000);
    await store.close();

    // Session 4: everything recorded across all three "app opens" is present.
    store = await PunchStore.open();
    expect(store.events.length, 3);
    expect(store.events.map((e) => e.type), [PunchType.punchIn, PunchType.breakStart, PunchType.breakEnd]);

    await Hive.deleteBoxFromDisk(PunchStore.boxName);
  });

  test('importEvents replaces all events and optionally the target hours', () async {
    Hive.init('.dart_tool/hive_test_import');
    await Hive.deleteBoxFromDisk(PunchStore.boxName);

    var store = await PunchStore.open();
    await store.punch(PunchType.punchIn, at: 1000);
    expect(store.events.length, 1);

    await store.importEvents(
      [PunchEvent(id: 'x', type: PunchType.punchIn, t: 5000), PunchEvent(id: 'y', type: PunchType.punchOut, t: 6000)],
      targetHours: 6.5,
    );
    expect(store.events.length, 2);
    expect(store.targetHours, 6.5);
    await store.close();

    // Survives a reopen too.
    store = await PunchStore.open();
    expect(store.events.length, 2);
    expect(store.targetHours, 6.5);

    await Hive.deleteBoxFromDisk(PunchStore.boxName);
  });
}
