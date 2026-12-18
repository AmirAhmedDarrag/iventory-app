import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';

/// How many pages a PDF has, by counting its page objects.
int pages(List<int> pdf) => RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)).length;

void main() {
  InvoiceSheet sheet(int lines, [Uint8List? logo]) => InvoiceSheet(
        head: Letterhead(business: 'شركة', line: 'القاهرة', logo: logo),
        title: 'فاتورة',
        number: 'INV-1',
        customer: const [('العميل', 'بقالة')],
        details: const [('التاريخ', '2026-06-20')],
        columns: const ['#', 'المنتج', 'الإجمالي'],
        rows: [for (var i = 0; i < lines; i++) ['$i', 'صنف $i', '1.00']],
        totals: const [('الإجمالي', '1.00')],
        blanks: const ['المدفوع'],
        signatures: const ['المندوب', 'المستلم'],
      );

  testWidgets('each invoice begins on its own page and a long one runs on', (tester) async {
    Future<int> count(List<int> invoices) async => (await tester.runAsync(() async => pages(
        await invoicesPdf([for (final n in invoices) sheet(n)], rightToLeft: true, title: 'x'))))!;
    expect(await count([3]), 1);
    expect(await count([3, 4]), 2);
    expect(await count([60]), 3);
    // The lines fit, the totals and signatures do not: they move on together.
    expect(await count([25]), 2);
  });

  testWidgets('a logo is made small, put on the paper, and anything else is refused', (tester) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 2000, 500), ui.Paint());
      final big = (await (await recorder.endRecording().toImage(2000, 500)).toByteData(format: ui.ImageByteFormat.png))!;
      final logo = await fitLogo(big.buffer.asUint8List());
      final small = (await (await ui.instantiateImageCodec(logo)).getNextFrame()).image;
      expect((small.width, small.height), (480, 120));
      expect(pages(await invoicesPdf([sheet(3, logo)], rightToLeft: true, title: 'x')), 1);
      await expectLater(fitLogo(Uint8List.fromList([1, 2, 3])), throwsFormatException);
    });
  });
}
