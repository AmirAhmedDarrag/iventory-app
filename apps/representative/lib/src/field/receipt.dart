import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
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

/// A balance in words: what the customer owes, or what is theirs.
String balanceWords(Strings s, int balance) => balance == 0
    ? money(0)
    : balance > 0
        ? '${money(balance)} ${s.onCustomer}'
        : '${money(-balance)} ${s.forCustomer}';

/// The invoice paper as pictures to look at, and as the PDF to hand over.
typedef _Rendered = ({List<Uint8List> pages, List<int> pdf});

Future<_Rendered> _render(Strings s, InvoiceSheet sheet) async {
  final pages = <Uint8List>[];
  final pdf = await invoicesPdf([sheet],
      rightToLeft: s.locale.languageCode == 'ar', title: sheet.number, onPage: pages.add);
  return (pages: pages, pdf: pdf);
}

/// The PDF's file, written where the phone's share sheet can reach it.
Future<File> receiptPdf(List<int> pdf, String name) async {
  final folder = await getTemporaryDirectory();
  return File(p.join(folder.path, '$name.pdf')).writeAsBytes(pdf);
}

/// Hands the paper to whatever the phone can print or send it with.
Future<void> sharePaper(BuildContext context, List<int> pdf, String name) async {
  final box = context.findRenderObject()! as RenderBox;
  final file = await receiptPdf(pdf, name);
  await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/pdf')],
      sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size));
}

/// A paper as it will print, with its share button. The same sheet the office prints.
class _SheetPage extends StatefulWidget {
  const _SheetPage({required this.sheet});
  final InvoiceSheet sheet;

  @override
  State<_SheetPage> createState() => _SheetPageState();
}

class _SheetPageState extends State<_SheetPage> {
  Future<_Rendered>? _made;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _made ??= _render(Strings.of(context), widget.sheet);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<_Rendered>(
      future: _made,
      builder: (context, snapshot) {
        final done = snapshot.data;
        if (done == null) return const Center(child: CircularProgressIndicator());
        return Column(children: [
          Expanded(
              child: ListView(padding: const EdgeInsets.all(Space.m), children: [
            for (final page in done.pages)
              Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.black12),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)]),
                      child: Image.memory(page, fit: BoxFit.fitWidth))),
          ])),
          ActionBar(children: [
            Builder(
                builder: (context) => FilledButton.icon(
                    onPressed: () => sharePaper(context, done.pdf, widget.sheet.number),
                    icon: const Icon(Icons.share),
                    label: Text(Strings.of(context).sharePdf))),
          ]),
        ]);
      });
}

List<(String, String)> _customerFacts(Strings s, LocalCustomer customer) => [
      (s.customerWord, customer.name),
      if (customer.address != null) (s.address, customer.address!),
      if (customer.phone != null) (s.phone, ltr(customer.phone!)),
    ];

/// What the customer owes before and after a sale, in the same words on every paper.
List<(String, String)> _statement(Strings s, int before, int total, {required int paid}) => [
      (s.previousBalance, balanceWords(s, before)),
      (s.thisInvoice, money(total)),
      (s.paidWord, money(paid)),
      (s.balanceAfter, balanceWords(s, before + total - paid)),
    ];

List<String> _columns(Strings s) => ['#', s.product, s.unit, s.quantity, s.price, s.discountWord, s.tax, s.total];

/// The receipt of a collection or a return.
class DocumentScreen extends StatelessWidget {
  const DocumentScreen(this.controller, this.activity, {super.key});
  final RepController controller;
  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final a = activity;
    final title = a.kind == 'return' ? s.returnReceipt : s.collectionReceipt;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Live<(List<ReturnedLine>, Letterhead, int?, LocalCustomer?)>(controller,
          load: () async {
            final field = controller.field;
            final customers = await field.customers();
            return (
              a.kind == 'return' ? await field.returnedLines(a.id) : <ReturnedLine>[],
              await _letterhead(controller, s),
              a.kind == 'collection' ? await field.balanceBefore(a.id) : null,
              customers.where((c) => c.customer.name == a.customer).firstOrNull?.customer,
            );
          },
          builder: (context, data) {
            final (returned, head, before, customer) = data;
            final status = a.state;
            return _SheetPage(
                sheet: InvoiceSheet(
              head: head,
              title: switch (status) {
                'rejected' => '$title — ${s.rejected}',
                _ => title,
              },
              number: ltr(a.number),
              customer: customer == null ? [(s.customerWord, a.customer)] : _customerFacts(s, customer),
              details: [(s.date, dateTime(a.at)), (s.representative, controller.displayName)],
              columns: ['#', s.product, s.quantity, s.total],
              rows: [
                for (final (i, line) in returned.indexed)
                  ['${i + 1}', '${line.name} (${line.reason})', '${line.quantity}', money(line.credit)]
              ],
              totals: [(a.kind == 'return' ? s.total : s.thisCollection, money(a.amount))],
              customerTitle: s.customerDetails,
              detailsTitle: s.invoiceDetails,
              statementTitle: before == null ? null : s.accountStatement,
              statement: before == null || a.kind != 'collection'
                  ? const []
                  : [
                      (s.previousBalance, balanceWords(s, before)),
                      (s.thisCollection, money(a.amount)),
                      (s.balanceAfter, balanceWords(s, before - a.amount)),
                    ],
              signatures: [s.representativeSignature, s.customerSignature],
              note: status == 'approved' || status == 'rejected' ? null : s.awaitingReview,
            ));
          }),
    );
  }
}

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen(this.controller, this.invoiceId, {super.key});
  final RepController controller;
  final String invoiceId;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.receipt)),
      body: Live<(_Sale, Letterhead, String, int?)>(controller,
          load: () async {
            final field = controller.field;
            final sale = await field.invoice(invoiceId);
            final record =
                (await field.activity(customerId: sale.customer.id)).where((a) => a.id == invoiceId).firstOrNull;
            return (
              sale,
              await _letterhead(controller, s),
              record?.state ?? '',
              await field.balanceBefore(invoiceId)
            );
          },
          builder: (context, data) {
            final (sale, head, state, before) = data;
            final invoice = sale.invoice;
            final units = (jsonDecode(sale.unitNames) as Map<String, Object?>).cast<String, String>();
            return _SheetPage(
                sheet: InvoiceSheet(
              head: head,
              title: state == 'rejected' ? '${s.invoiceWord} — ${s.rejected}' : s.invoiceWord,
              number: ltr(invoice.number),
              customer: _customerFacts(s, sale.customer),
              details: [(s.date, dateTime(invoice.issuedAt)), (s.representative, controller.displayName)],
              columns: _columns(s),
              rows: [
                for (final (i, item) in sale.items.indexed)
                  [
                    '${i + 1}',
                    item.productNameSnapshot,
                    units[item.unitId] ?? '',
                    '${item.unitQty}',
                    money(item.unitPrice),
                    item.discount == 0 ? '–' : money(item.discount),
                    item.tax == 0 ? '–' : money(item.tax),
                    money(item.lineTotal),
                  ]
              ],
              totals: [
                if (invoice.discountTotal > 0 || invoice.taxTotal > 0) (s.subtotal, money(invoice.total - invoice.taxTotal + invoice.discountTotal)),
                if (invoice.discountTotal > 0) (s.discountWord, money(invoice.discountTotal)),
                if (invoice.taxTotal > 0) (s.tax, money(invoice.taxTotal)),
                (s.total, money(invoice.total)),
              ],
              settled: [
                (s.paidWord, money(invoice.paid)),
                (s.remainingWord, money(invoice.total - invoice.paid)),
              ],
              customerTitle: s.customerDetails,
              detailsTitle: s.invoiceDetails,
              statementTitle: before == null ? null : s.accountStatement,
              statement: before == null ? const [] : _statement(s, before, invoice.total, paid: invoice.paid),
              signatures: [s.representativeSignature, s.customerSignature],
              note: state == 'approved' || state == 'rejected' ? null : s.awaitingReview,
            ));
          }),
    );
  }
}

/// The office's invoice for a customer, on paper, to hand over as a PDF before
/// it is delivered. What the customer owed is read from the phone's own books.
class PreparedPaperScreen extends StatelessWidget {
  const PreparedPaperScreen(this.controller, this.invoice, {super.key});
  final RepController controller;
  final OfficeInvoice invoice;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.invoiceWord)),
      body: Live<(FieldCustomer, List<SaleProduct>, Letterhead)>(controller,
          load: () async {
            final field = controller.field;
            final customer = (await field.customers()).firstWhere((c) => c.customer.id == invoice.customerId);
            return (customer, await field.products(inStockOnly: false), await _letterhead(controller, s));
          },
          builder: (context, data) {
            final (row, products, head) = data;
            final byId = {for (final p in products) p.id: p};
            final rows = <List<String>>[];
            var gross = 0, discount = 0, tax = 0;
            for (final (i, l) in invoice.lines.indexed) {
              final product = byId[l.productId];
              final unit = product?.units.where((u) => u.id == l.unitId).firstOrNull;
              final amounts = LineAmounts.of(
                  unitPrice: l.unitPrice, quantity: l.quantity, discount: l.discount, taxRateBp: product?.taxRateBp ?? 0);
              gross += amounts.gross;
              discount += amounts.discount;
              tax += amounts.tax;
              rows.add([
                '${i + 1}',
                product?.name ?? '',
                unit?.name ?? '',
                '${l.quantity}',
                money(l.unitPrice),
                l.discount == 0 ? '–' : money(l.discount),
                amounts.tax == 0 ? '–' : money(amounts.tax),
                money(amounts.total),
              ]);
            }
            final before = row.balance;
            return _SheetPage(
                sheet: InvoiceSheet(
              head: head,
              title: s.invoiceWord,
              number: ltr(invoice.number),
              customer: _customerFacts(s, row.customer),
              details: [(s.date, dateTime(DateTime.now().millisecondsSinceEpoch)), (s.representative, controller.displayName)],
              columns: _columns(s),
              rows: rows,
              totals: [
                if (discount > 0 || tax > 0) (s.subtotal, money(gross)),
                if (discount > 0) (s.discountWord, money(discount)),
                if (tax > 0) (s.tax, money(tax)),
                (s.total, money(invoice.total)),
              ],
              customerTitle: s.customerDetails,
              detailsTitle: s.invoiceDetails,
              statementTitle: s.accountStatement,
              statement: [
                (s.previousBalance, balanceWords(s, before)),
                (s.thisInvoice, money(invoice.total)),
                (s.balanceAfter, balanceWords(s, before + invoice.total)),
              ],
              blanks: [s.paidWord, s.remainingWord],
              signatures: [s.representativeSignature, s.customerSignature],
              note: invoice.note,
            ));
          }),
    );
  }
}
