import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:khazanti_rep/src/field/common.dart';
import 'package:khazanti_rep/src/place.dart';

void main() {
  const s = Strings(Locale('ar'));

  testWidgets('with the location off there is no saving, only turning it on', (tester) async {
    final place = FixedPlace()..trouble = FieldError.locationOff;
    final typed = TextEditingController();
    addTearDown(typed.dispose);
    var saved = 0;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: supportedLocales,
      localizationsDelegates: Strings.delegates,
      theme: khazantiTheme(Brightness.light),
      home: Builder(
          builder: (context) => TextButton(
              onPressed: () => push<Object>(
                  context,
                  FormScreen(
                      title: s.collect,
                      place: place,
                      onSave: () async {
                        await place.find();
                        saved++;
                        return null;
                      },
                      children: (_, _) => [input(typed, s.amount, number: true)])),
              child: const Text('open'))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text(s.errLocationOff), findsOneWidget);
    expect(find.text(s.save), findsNothing);
    await tester.enterText(find.byType(TextField), '50');
    await tester.tap(find.text(s.turnLocationOn));
    await tester.pumpAndSettle();
    expect(find.text(s.save), findsOneWidget);

    // Switched off again while the form was open: what was typed stays.
    place.trouble = FieldError.locationOff;
    await tester.tap(find.text(s.save));
    await tester.pumpAndSettle();
    expect((saved, typed.text), (0, '50'));
    expect(find.text(s.save), findsNothing);
    await tester.tap(find.text(s.turnLocationOn));
    await tester.pumpAndSettle();

    // On, but out of sight of any satellite: said, and tried again.
    place.trouble = FieldError.locationUnknown;
    await tester.tap(find.text(s.save));
    await tester.pumpAndSettle();
    expect(find.text(s.errLocationUnknown), findsOneWidget);
    place.trouble = null;
    await tester.tap(find.text(s.save));
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(find.text('open'), findsOneWidget);
  });
}
