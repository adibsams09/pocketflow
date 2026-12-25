import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/widgets/pocketflow_logo.dart';

// 21/12/2026: app renamed to PocketFlow, logo option 2 drawn in code.

void main() {
  testWidgets('logo draws at the requested size with an accessible label', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: PocketFlowLogo(size: 64))),
    ));
    expect(find.bySemanticsLabel('PocketFlow logo'), findsOneWidget);
    expect(tester.getSize(find.byType(PocketFlowLogo)), const Size(64, 64));
  });

  testWidgets('logo without tile still draws the mark', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: Center(child: PocketFlowLogo(size: 40, withTile: false))),
    ));
    expect(find.descendant(of: find.byType(PocketFlowLogo), matching: find.byType(CustomPaint)), findsWidgets);
    expect(tester.getSize(find.byType(PocketFlowLogo)), const Size(40, 40));
  });
}
