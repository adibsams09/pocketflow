import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mybudget_flutter/utils/validators.dart';
import 'package:mybudget_flutter/widgets/form_fields.dart';

void main() {
  testWidgets('AppTextField shows the validation message', (tester) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Form(
          key: formKey,
          child: AppTextField(
            label: 'Email',
            controller: controller,
            validator: Validators.email,
          ),
        ),
      ),
    ));

    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Please enter your email address.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'ali@siswa.upsi.edu.my');
    formKey.currentState!.validate();
    await tester.pump();
    expect(find.text('Please enter your email address.'), findsNothing);
  });

  testWidgets('PrimaryButton shows a spinner and is disabled while loading', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PrimaryButton(label: 'Log in', isLoading: true, onPressed: () => taps++),
      ),
    ));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Log in'), findsNothing);
    await tester.tap(find.byType(ElevatedButton));
    expect(taps, 0);
  });
}
