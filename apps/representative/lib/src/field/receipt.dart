import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../rep_controller.dart';
import 'common.dart';

typedef _Sale = ({LocalInvoice invoice, List<LocalInvoiceItem> items, LocalCustomer customer, String unitNames});

/// The receipt is drawn by the app and put in the PDF as a picture, so Arabic
/// looks on paper exactly as it does on screen.
Future<File> receiptPdf(RenderRepaintBoundary boundary, String name) async {
  final image = await boundary.toImage(pixelRatio: 3);
  final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  // 80 mm paper, as long as the receipt needs.
  const width = 80 * PdfPageFormat.mm;
  final height = width * image.height / image.width;
  image.dispose();
  final document = pw.Document()
    ..addPage(pw.Page(
        pageFormat: PdfPageFormat(width, height),
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill)));
  final folder = await getTemporaryDirectory();
  return File(p.join(folder.path, '$name.pdf')).writeAsBytes(await document.save());
}

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen(this.controller, this.invoiceId, {super.key});
  final RepController controller;
  final String invoiceId;

  @override
  State<ReceiptScreen> createState() => _ReceiptState();
}

class _ReceiptState extends State<ReceiptScreen> {
  final _boundary = GlobalKey();

  Future<void> _share(String number) async {
    final box = context.findRenderObject()! as RenderBox;
    final file = await receiptPdf(
        _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary, number);
    await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size));
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.receipt)),
      body: Live<_Sale>(widget.controller, load: () => widget.controller.field.invoice(widget.invoiceId),
          builder: (context, sale) {
        final invoice = sale.invoice;
        final units = (jsonDecode(sale.unitNames) as Map<String, Object?>).cast<String, String>();
        Widget row(String label, int amount, {bool strong = false}) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: strong ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 18) : null),
                Text(money(amount),
                    style: strong ? const TextStyle(fontWeight: FontWeight.bold, fontSize: 18) : null),
              ],
            );
        return Column(children: [
          Expanded(
            child: SingleChildScrollView(
              child: RepaintBoundary(
                key: _boundary,
                // Paper is white whatever the screen theme is.
                child: Theme(
                  data: khazantiTheme(Brightness.light),
                  child: Builder(
                    builder: (context) => Material(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(Space.m),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Center(child: Text(s.appName, style: Theme.of(context).textTheme.titleLarge)),
                          Text('${s.invoiceWord} ${ltr(invoice.number)}'),
                          Text(dateTime(invoice.issuedAt)),
                          Text('${s.representative}: ${widget.controller.displayName}'),
                          Text(sale.customer.name),
                          const Divider(),
                          for (final item in sale.items) ...[
                            Text(item.productNameSnapshot),
                            row('${item.unitQty} ${units[item.unitId] ?? ''} × ${money(item.unitPrice)}',
                                item.lineTotal),
                          ],
                          const Divider(),
                          if (invoice.discountTotal > 0) row(s.discount, invoice.discountTotal),
                          if (invoice.taxTotal > 0) row(s.tax, invoice.taxTotal),
                          row(s.total, invoice.total, strong: true),
                          row(s.paidNow, invoice.paid),
                          if (invoice.total > invoice.paid) row(s.remaining, invoice.total - invoice.paid),
                          const SizedBox(height: Space.s),
                          Text(s.awaitingReview, textAlign: TextAlign.center),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(Space.m),
              child: FilledButton.icon(
                  onPressed: () => _share(invoice.number),
                  icon: const Icon(Icons.share),
                  label: Text(s.sharePdf)),
            ),
          ),
        ]);
      }),
    );
  }
}
