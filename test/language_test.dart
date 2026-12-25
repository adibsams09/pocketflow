import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/l10n/app_language.dart';
import 'package:mybudget_flutter/l10n/app_strings.dart';
import 'package:mybudget_flutter/l10n/category_names.dart';
import 'package:mybudget_flutter/constants/spending_groups.dart';
import 'package:mybudget_flutter/constants/student_options.dart';
import 'package:mybudget_flutter/utils/date_utils.dart';
import 'package:mybudget_flutter/utils/validators.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 21/12/2026: bilingual app (English + Bahasa Melayu), stage 1.

void main() {
  tearDown(() {
    // Other tests expect English.
    S.current = S.en;
    AppDates.malay = false;
  });

  test('dictionary gives English and Malay text', () {
    expect(S.en.navHome, 'Home');
    expect(S.ms.navHome, 'Utama');
    expect(S.en.cancel, 'Cancel');
    expect(S.ms.cancel, 'Batal');
    expect(S.ms.dayOfTotal(3, 120), 'Hari 3 daripada 120');
    expect(S.en.dayCount(1), '1 day');
    expect(S.ms.dayCount(5), '5 hari');
  });

  test('first launch follows the phone language', () {
    expect(AppLanguage.fromDevice(const Locale('ms', 'MY')), AppLanguage.ms);
    expect(AppLanguage.fromDevice(const Locale('en', 'MY')), AppLanguage.en);
    expect(AppLanguage.fromDevice(const Locale('zh', 'CN')), AppLanguage.en);
  });

  test('month names switch with the language', () {
    final d = DateTime(2026, 12, 21);
    expect(AppDates.format(d), '21 Dec 2026');
    expect(AppDates.formatMonthLong(d), 'December 2026');
    AppDates.malay = true;
    expect(AppDates.format(d), '21 Dis 2026');
    expect(AppDates.formatMonthLong(d), 'Disember 2026');
    expect(AppDates.format(DateTime(2026, 8, 1)), '1 Ogo 2026');
  });

  test('chosen language is saved on the phone and read back', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await LanguageProvider.load();
    expect(first.language, AppLanguage.en); // test device is English

    await first.setLanguage(AppLanguage.ms);
    expect(S.current.navHome, 'Utama');
    expect(AppDates.malay, isTrue);

    final again = await LanguageProvider.load();
    expect(again.language, AppLanguage.ms);
  });

  test('built-in category names and titles follow the language', () {
    expect(CategoryNames.label('books_stationery', 'Books and Stationery'), 'Books and Stationery');
    expect(CategoryNames.label(null, 'My own category'), 'My own category');
    S.current = S.ms;
    expect(CategoryNames.label('books_stationery', 'Books and Stationery'), 'Buku dan Alat Tulis');
    expect(CategoryNames.label(null, 'My own category'), 'My own category');
    // Quick Add saves the category name as the title when nothing is typed.
    expect(CategoryNames.title('books_stationery', 'Books and Stationery'), 'Buku dan Alat Tulis');
    expect(CategoryNames.title('books_stationery', 'Pen biru'), 'Pen biru');
    S.current = S.en;
    expect(CategoryNames.title('books_stationery', 'Buku dan Alat Tulis'), 'Books and Stationery');
  });

  test('form checks, sources and spending groups also switch to Malay', () {
    expect(Validators.email(''), 'Please enter your email address.');
    expect(Validators.requiredField('', 'a goal name'), 'Please enter a goal name.');
    S.current = S.ms;
    expect(Validators.email(''), 'Sila masukkan alamat e-mel anda.');
    expect(Validators.requiredField('', 'a goal name'), 'Sila masukkan nama matlamat.');
    expect(financialSources.firstWhere((f) => f.key == 'scholarship').label, 'Biasiswa');
    expect(groupFood.label, 'Makanan');
    expect(S.current.monthlySavings, 'Simpanan bulanan');
  });

  testWidgets('widgets show Malay when the app locale is ms', (tester) async {
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ms'),
      supportedLocales: const [Locale('en'), Locale('ms')],
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Builder(builder: (context) => Text(context.s.navBudget)),
    ));
    expect(find.text('Bajet'), findsOneWidget);
  });
}
