import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../rep_controller.dart';
import 'common.dart';

typedef _Sale = ({LocalInvoice invoice, List<LocalInvoiceItem> items, LocalCustomer customer, String unitNames});

Future<File> receiptPdf(RenderRepaintBoundary boundary, String name) async {
  final folder = await getTemporaryDirectory();
  return File(p.join(folder.path, '$name.pdf')).writeAsBytes(await paperPdf(boundary));
}

/// Hands the paper to whatever the phone can print or send it with.
Future<void> sharePaper(BuildContext context, GlobalKey paper, String name) async {
  final box = context.findRenderObject()! as RenderBox;
  final file = await receiptPdf(paper.currentContext!.findRenderObject()! as RenderRepaintBoundary, name);
  await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/pdf')],
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size));
}

/// A paper with its share button.
class _PaperPage extends StatelessWidget {
  const _PaperPage({required this.title, required this.paper, required this.number, required this.children});
  final String title, number;
  final GlobalKey paper;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(children: [
        Expanded(child: SingleChildScrollView(child: Paper(boundary: paper, children: children))),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(Space.m),
            child: FilledButton.icon(
                onPressed: () => sharePaper(context, paper, number),
                icon: const Icon(Icons.share),
                label: Text(Strings.of(context).sharePdf)),
          ),
        ),
      ]);
}

/// The receipt of a collection or a return.
class DocumentScreen extends StatefulWidget {
  const DocumentScreen(this.controller, this.activity, {super.key});
  final RepController controller;
  final Activity activity;

  @override
  State<DocumentScreen> createState() => _DocumentState();
}

class _DocumentState extends State<DocumentScreen> {
  final _paper = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final a = widget.activity;
    final title = a.kind == 'return' ? s.returnReceipt : s.collectionReceipt;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Live<List<ReturnedLine>>(widget.controller,
          load: () async => a.kind == 'return' ? widget.controller.field.returnedLines(a.id) : [],
          builder: (context, lines) => _PaperPage(title: title, paper: _paper, number: a.number, children: [
                Center(child: Text(s.appName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20))),
                Text('$title ${ltr(a.number)}'),
                Text(dateTime(a.at)),
                Text('${s.representative}: ${widget.controller.displayName}'),
                Text(a.customer),
                const Divider(),
                for (final line in lines)
                  Text('${line.name} × ${line.quantity} — ${money(line.credit)} (${line.reason})'),
                Text('${s.total}: ${money(a.amount)}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                const SizedBox(height: Space.s),
                Text(s.awaitingReview, textAlign: TextAlign.center),
              ])),
    );
  }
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
        return _PaperPage(title: s.receipt, paper: _boundary, number: invoice.number, children: [
          Center(child: Text(s.appName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20))),
          Text('${s.invoiceWord} ${ltr(invoice.number)}'),
          Text(dateTime(invoice.issuedAt)),
          Text('${s.representative}: ${widget.controller.displayName}'),
          Text(sale.customer.name),
          const Divider(),
          for (final item in sale.items) ...[
            Text(item.productNameSnapshot),
            row('${item.unitQty} ${units[item.unitId] ?? ''} × ${money(item.unitPrice)}', item.lineTotal),
          ],
          const Divider(),
          if (invoice.discountTotal > 0) row(s.discount, invoice.discountTotal),
          if (invoice.taxTotal > 0) row(s.tax, invoice.taxTotal),
          row(s.total, invoice.total, strong: true),
          row(s.paidNow, invoice.paid),
          if (invoice.total > invoice.paid) row(s.remaining, invoice.total - invoice.paid),
          const SizedBox(height: Space.s),
          Text(s.awaitingReview, textAlign: TextAlign.center),
        ]);
      }),
    );
  }
}
