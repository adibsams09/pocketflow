import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/widgets/form_fields.dart';

// 04/12/2026: the "Expense saved · Undo" message stayed on screen because,
// since Flutter 3.38, a snack bar with an action no longer closes by itself.

Future<void> showMessage(WidgetTester tester, {String? actionLabel}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showAppSnackBar(
            context,
            'Expense RM 15.00 saved.',
            actionLabel: actionLabel,
            onAction: actionLabel == null ? null : () {},
          ),
          child: const Text('show'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('show'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750)); // slide in
}

void main() {
  testWidgets('a message with Undo closes by itself after 6 seconds', (tester) async {
    await showMessage(tester, actionLabel: 'Undo');
    expect(find.text('Undo'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Undo'), findsOneWidget); // still time to tap Undo

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Expense RM 15.00 saved.'), findsNothing);
  });

  testWidgets('a plain message closes by itself after 4 seconds', (tester) async {
    await showMessage(tester);
    expect(find.text('Expense RM 15.00 saved.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Expense RM 15.00 saved.'), findsNothing);
  });
}
