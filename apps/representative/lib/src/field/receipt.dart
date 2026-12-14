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

Future<Letterhead> _letterhead(RepController controller, Strings s) async {
  final head = await controller.field.paperHead();
  return Letterhead(
      business: head.business ?? s.appName,
      line: head.line,
      place: head.warehouse.isEmpty ? '' : '${s.warehouse}: ${head.warehouse}',
      logo: head.logo.isEmpty ? null : base64Decode(head.logo));
}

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
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: Space.m),
                child: Paper(boundary: paper, children: children))),
        ActionBar(children: [
          Builder(
              builder: (context) => FilledButton.icon(
                  onPressed: () => sharePaper(context, paper, number),
                  icon: const Icon(Icons.share),
                  label: Text(Strings.of(context).sharePdf))),
        ]),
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
      body: Live<(List<ReturnedLine>, Letterhead)>(widget.controller,
          load: () async => (
                a.kind == 'return' ? await widget.controller.field.returnedLines(a.id) : <ReturnedLine>[],
                await _letterhead(widget.controller, s),
              ),
          builder: (context, data) => _PaperPage(title: title, paper: _paper, number: a.number, children: [
                PaperHeading(head: data.$2, title: '$title ${ltr(a.number)}'),
                FactRow(s.date, dateTime(a.at)),
                FactRow(s.representative, widget.controller.displayName),
                FactRow(s.customerWord, a.customer),
                for (final line in data.$1)
                  FactRow('${line.name} × ${line.quantity} (${line.reason})', money(line.credit)),
                FactRow(s.total, money(a.amount), strong: true, last: true),
                ..._paperState(s, a.state),
              ])),
    );
  }
}

/// Says on the paper itself when it does not count, or not yet.
List<Widget> _paperState(Strings s, String state) => switch (state) {
      'approved' => const [],
      'rejected' => [PaperStamp(s.rejected)],
      _ => [
          const SizedBox(height: Space.s),
          Text(s.awaitingReview, textAlign: TextAlign.center),
        ],
    };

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
      body: Live<(_Sale, Letterhead, String)>(widget.controller,
          load: () async {
            final field = widget.controller.field;
            final sale = await field.invoice(widget.invoiceId);
            final record = (await field.activity(customerId: sale.customer.id))
                .where((a) => a.id == widget.invoiceId)
                .firstOrNull;
            return (sale, await _letterhead(widget.controller, s), record?.state ?? '');
          },
          builder: (context, data) {
            final (sale, head, state) = data;
            final invoice = sale.invoice;
            final units = (jsonDecode(sale.unitNames) as Map<String, Object?>).cast<String, String>();
            return _PaperPage(title: s.receipt, paper: _boundary, number: invoice.number, children: [
              PaperHeading(
                  head: head, title: '${s.invoiceWord} ${ltr(invoice.number)}'),
              FactRow(s.date, dateTime(invoice.issuedAt)),
              FactRow(s.representative, widget.controller.displayName),
              FactRow(s.customerWord, sale.customer.name),
              const SizedBox(height: Space.s),
              for (final item in sale.items)
                FactRow(
                    '${item.productNameSnapshot}\n${item.unitQty} ${units[item.unitId] ?? ''} × ${money(item.unitPrice)}',
                    money(item.lineTotal)),
              if (invoice.discountTotal > 0) FactRow(s.discount, money(invoice.discountTotal)),
              if (invoice.taxTotal > 0) FactRow(s.tax, money(invoice.taxTotal)),
              FactRow(s.total, money(invoice.total), strong: true),
              FactRow(s.paidNow, money(invoice.paid), last: invoice.total == invoice.paid),
              if (invoice.total > invoice.paid)
                FactRow(s.remaining, money(invoice.total - invoice.paid), last: true),
              ..._paperState(s, state),
            ]);
          }),
    );
  }
}
