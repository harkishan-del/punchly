import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:punchly/theme/daylight.dart';
import 'package:punchly/widgets/controls.dart';

void main() {
  testWidgets('snackbar with Undo hides automatically', (tester) async {
    // Flutter keeps snackbars with an action on screen unless persist is false.
    await tester.pumpWidget(
      MaterialApp(
        theme: daylight,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => tell(context, 'Stamp deleted', undo: () {}),
              child: const Text('Delete'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Stamp deleted'), findsNothing);
  });
}
