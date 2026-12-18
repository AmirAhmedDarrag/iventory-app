import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_rep/src/demo.dart';
import 'package:khazanti_rep/src/rep_controller.dart';

/// The demo works with no desktop and no network, through the same rules.
void main() {
  for (final arabic in [true, false]) {
    test('a day in the demo, ${arabic ? 'Arabic' : 'English'}', () async {
      final demo = await Demo.start(arabic: arabic);
      final phone = demo.controller;
      expect((phone.stage, phone.connected, phone.isDemo), (Stage.signedIn, true, true));
      expect(await phone.field.businessName(), arabic ? 'شركة نموذجية (تجربة)' : 'Sample Company (demo)');
      final customers = await phone.field.customers();
      expect(customers, hasLength(5));
      expect((await phone.field.today()).trip, isNotNull);
      expect(await phone.field.prepared(), hasLength(1));

      // Something recorded is taken by the office in memory and counted once.
      await phone.field.requestCustomer(name: 'New shop');
      expect(await phone.field.pendingCount(), 1);
      expect(await phone.sync(), SyncOutcome.done);
      expect(await phone.field.pendingCount(), 0);
      expect(await phone.field.customers(), hasLength(6));
      await demo.end();
    });
  }

  test('a photo reaches the office in memory, and leaving erases it', () async {
    final demo = await Demo.start(arabic: true);
    final field = demo.controller.field;
    final photo = File('${demo.photos.path}/receipt.jpg')..writeAsBytesSync(List.filled(2000, 7));
    await field.addExpense(
        categoryId: (await field.expenseCategories()).first.id, amount: 5000, photos: [photo.path]);
    expect(await demo.controller.sync(), SyncOutcome.done);
    expect(await field.attachmentsToSend(), isEmpty);
    expect(Directory('${demo.photos.path}/office').listSync(recursive: true).whereType<File>(), hasLength(1));
    await demo.end();
    expect(demo.photos.existsSync(), isFalse);
  });

  test('signing out leaves the demo, and it starts fresh', () async {
    final scope = ProviderContainer();
    addTearDown(scope.dispose);
    final demos = scope.read(demoProvider.notifier);
    await demos.start(arabic: true);
    final first = scope.read(demoProvider)!;
    await first.controller.field.requestCustomer(name: 'محل');
    first.controller.signOut();
    expect(scope.read(demoProvider), isNull);
    await demos.start(arabic: true);
    expect(await scope.read(demoProvider)!.controller.field.customers(), hasLength(5));
    demos.leave();
    await Future<void>.delayed(const Duration(milliseconds: 1200));
  });
}
