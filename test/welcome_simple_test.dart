import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/l10n/app_strings.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/screens/welcome_screen.dart';
import 'package:mybudget_flutter/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 25/12/2026: simpler Welcome screen (big logo, short words).

Future<void> pumpWelcome(WidgetTester tester, Size size, {AppLanguage? lang}) async {
  SharedPreferences.setMockInitialValues({});
  final language = await LanguageProvider.load();
  if (lang != null) await language.setLanguage(lang);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ChangeNotifierProvider.value(
    value: language,
    child: MaterialApp(theme: buildAppTheme(), home: const WelcomeScreen()),
  ));
}

void main() {
  tearDown(() {
    S.current = S.en;
    AppDates.malay = false;
  });

  testWidgets('shows the short words and both buttons', (tester) async {
    await pumpWelcome(tester, const Size(390, 844));
    expect(find.text('Your semester money, sorted.'), findsOneWidget);
    expect(find.text('Daily limit'), findsOneWidget);
    expect(find.text('Create student account'), findsOneWidget);
    expect(find.text('I already have an account'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no overflow on a small phone in Malay', (tester) async {
    await pumpWelcome(tester, const Size(320, 568), lang: AppLanguage.ms);
    expect(find.text('Duit semester, lebih teratur.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
