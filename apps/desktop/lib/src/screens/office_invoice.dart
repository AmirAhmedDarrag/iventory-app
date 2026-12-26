import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'invoice_page.dart';
import 'paper_head.dart';

/// A balance in words: what the customer owes, or what is theirs.
String balanceText(Strings s, int balance) => balance == 0
    ? money(0)
    : balance > 0
        ? '${money(balance)} ${s.onCustomer}'
        : '${money(-balance)} ${s.forCustomer}';

/// The invoices as they are printed, each on its own A4 page. [balances] is
/// what each customer owes before these invoices.
Future<List<int>> officeInvoicesPdf(Strings s, List<PreparedDetail> invoices,
        {required TripSummary trip,
        required Letterhead head,
        required bool arabic,
        Map<String, int> balances = const {},
        void Function(Uint8List png)? onPage}) =>
    invoicesPdf(
      title: s.officeInvoices,
      rightToLeft: arabic,
      onPage: onPage,
      [
        for (final v in invoices)
          InvoiceSheet(
            head: head,
            title: s.invoiceWord,
            number: code(v.invoice.number),
            customer: [
              (s.customerWord, v.customer.name),
              if (v.address != null) (s.address, v.address!),
              if (v.customer.phone != null) (s.phone, code(v.customer.phone!)),
            ],
            details: [
              (s.date, code(trip.trip.scheduledDate)),
              (s.representative, trip.representative),
              (s.tripWord, code(trip.trip.number)),
            ],
            columns: ['#', s.product, s.unit, s.quantity, s.price, s.discountWord, s.tax, s.total],
            rows: [
              for (final i in v.items)
                [
                  '${i.lineNo}',
                  i.productNameSnapshot,
                  i.unitNameSnapshot,
                  '${i.unitQty}',
                  money(i.unitPrice),
                  i.discount == 0 ? '–' : money(i.discount),
                  i.tax == 0 ? '–' : money(i.tax),
                  money(i.lineTotal),
                ]
            ],
            totals: [
              (s.invoiceValue, money(v.invoice.total)),
              (s.previousBalance, balanceText(s, balances[v.customer.id] ?? 0)),
              (s.totalDue, balanceText(s, (balances[v.customer.id] ?? 0) + v.invoice.total)),
            ],
            customerTitle: s.customerDetails,
            detailsTitle: s.invoiceDetails,
            signatures: [s.representativeSignature, s.customerSignature],
            note: v.invoice.note,
          )
      ],
    );

/// A sold invoice as it is printed, by whomever it was sold.
Future<List<int>> soldInvoicePdf(Strings s, InvoicePaper v,
    {required Letterhead head, required bool arabic, void Function(Uint8List png)? onPage}) {
  final invoice = v.invoice;
  return invoicesPdf(title: '${s.invoiceWord} ${invoice.number}', rightToLeft: arabic, onPage: onPage, [
    InvoiceSheet(
      head: head,
      title: switch (invoice.status) {
        'posted' => s.invoiceWord,
        'reversed' => '${s.invoiceWord} — ${s.reversed}',
        _ => '${s.invoiceWord} — ${s.rejected}',
      },
      number: code(invoice.number),
      customer: [
        (s.customerWord, v.customer.name),
        if (v.address != null) (s.address, v.address!),
        if (v.customer.phone != null) (s.phone, code(v.customer.phone!)),
      ],
      details: [
        (
          s.date,
          code(DateTime.fromMillisecondsSinceEpoch(invoice.issuedAt, isUtc: true).toLocal().toString().substring(0, 16))
        ),
        if (v.representative != null) (s.representative, v.representative!),
        if (v.trip != null) (s.tripWord, code(v.trip!)),
        if (v.paid != 0) (s.paidWord, money(v.paid)),
      ],
      columns: ['#', s.product, s.unit, s.quantity, s.price, s.discountWord, s.tax, s.total],
      rows: [
        for (final (:item, :unit) in v.items)
          [
            '${item.lineNo}',
            item.productNameSnapshot,
            unit,
            '${item.unitQty}',
            money(item.unitPrice),
            item.discount == 0 ? '–' : money(item.discount),
            item.tax == 0 ? '–' : money(item.tax),
            money(item.lineTotal),
          ]
      ],
      // These three and nothing else; what was paid on the spot is said above.
      totals: [
        (s.invoiceValue, money(invoice.total)),
        (s.previousBalance, balanceText(s, v.before)),
        (s.totalDue, balanceText(s, v.before + invoice.total - v.paid)),
      ],
      customerTitle: s.customerDetails,
      detailsTitle: s.invoiceDetails,
      signatures: [v.representative == null ? s.signature : s.representativeSignature, s.customerSignature],
    )
  ]);
}

/// Shows the invoice first, with its buttons: WhatsApp, save, print.
Future<void> printInvoice(BuildContext context, WidgetRef ref, String invoiceId) => attempt(context, () async {
      final s = Strings.of(context);
      final arabic = isArabic(context);
      final paper = await ref.services.officeInvoices.paper(invoiceId);
      final head = await letterheadOf(ref, warehouse: paper.warehouse);
      final pages = <Uint8List>[];
      final bytes = await soldInvoicePdf(s, paper, head: head, arabic: arabic, onPage: pages.add);
      if (!context.mounted) return;
      await showPaperPreview(context,
          name: '${paper.invoice.number}.pdf',
          bytes: bytes,
          pages: pages,
          phone: paper.customer.phone,
          text: '${s.invoiceWord} ${paper.invoice.number}');
    });

/// Sells to any customer from here, then offers the paper.
Future<bool> sellFromOffice(BuildContext context, WidgetRef ref) async {
  final sold = await const InvoicePage.sale().open(context);
  if (sold != null && context.mounted) await printInvoice(context, ref, sold);
  return sold != null;
}

/// Corrects a sale made here, then offers the new paper.
Future<bool> editOfficeSale(BuildContext context, WidgetRef ref, String invoiceId) async {
  final office = ref.services.officeInvoices;
  final page = InvoicePage.sale(
      replaced: await office.paper(invoiceId),
      replacedLines: await office.soldLines(invoiceId),
      paidIntoBank: await office.paidIntoBank(invoiceId));
  if (!context.mounted) return false;
  final sold = await page.open(context);
  if (sold != null && context.mounted) await printInvoice(context, ref, sold);
  return sold != null;
}

/// On a trip's page: what has been made out for its customers.
class OfficeInvoicesPanel extends ConsumerWidget {
  const OfficeInvoicesPanel(
      {super.key,
      required this.summary,
      required this.customers,
      required this.invoices,
      required this.open,
      required this.changed});
  final TripSummary summary;
  final List<Customer> customers;
  final List<PreparedDetail> invoices;

  /// Whether the trip still takes new ones.
  final bool open;
  final Future<void> Function() changed;

  Future<void> _print(BuildContext context, WidgetRef ref, List<PreparedDetail> which) => attempt(context, () async {
        final s = Strings.of(context);
        final arabic = isArabic(context);
        final head = await letterheadOf(ref, warehouse: summary.warehouse);
        final balances = {
          for (final v in which) v.customer.id: await ref.services.finance.customerBalance(v.customer.id)
        };
        final pages = <Uint8List>[];
        final bytes = await officeInvoicesPdf(s, which,
            trip: summary, head: head, arabic: arabic, balances: balances, onPage: pages.add);
        if (!context.mounted) return;
        final one = which.length == 1 ? which.single : null;
        await showPaperPreview(context,
            name: one == null ? '${summary.trip.number}-invoices.pdf' : '${one.invoice.number}.pdf',
            bytes: bytes,
            pages: pages,
            phone: one?.customer.phone,
            text: one == null ? null : '${s.invoiceWord} ${one.invoice.number}');
      });

  Future<void> _edit(BuildContext context, [PreparedDetail? detail]) async {
    if (await InvoicePage.prepared(tripId: summary.trip.id, onRound: customers, detail: detail).open(context) !=
        null) {
      await changed();
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, PreparedDetail detail) async {
    final s = Strings.of(context);
    if (!await confirm(context,
        title: '${s.cancelInvoice} ${code(detail.invoice.number)}',
        body: s.cancelInvoiceConfirm,
        action: s.cancelInvoice)) {
      return;
    }
    if (!context.mounted) return;
    await attempt(context, () => ref.services.officeInvoices.cancel(ref.actor, detail.invoice.id));
    await changed();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    return Panel(
      title: s.officeInvoices,
      trailing: Wrap(spacing: Space.s, children: [
        if (invoices.length > 1)
          TextButton.icon(
              onPressed: () => _print(context, ref, invoices),
              icon: const Icon(Icons.print_outlined),
              label: Text(s.printAllInvoices)),
        if (open)
          OutlinedButton.icon(
              onPressed: () => _edit(context), icon: const Icon(Icons.post_add), label: Text(s.prepareInvoice)),
      ]),
      padding: EdgeInsets.zero,
      child: invoices.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(Space.m),
              child: Text(s.noOfficeInvoices, style: TextStyle(color: context.k.muted)))
          : LedgerTable<PreparedDetail>(
              shrink: true,
              framed: false,
              rows: invoices,
              columns: [
                Col(
                    s.customerWord,
                    (context, v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(v.customer.name),
                          Text(code(v.invoice.number), style: context.type.bodySmall),
                        ]),
                    width: 180,
                    flex: 4),
                Col.text(s.total, (v) => money(v.invoice.total), width: 110, numeric: true),
                Col(
                    s.condition,
                    (context, v) => v.invoice.status == OfficeInvoices.delivered
                        ? StatusBadge(label: s.invoiceDelivered, tone: StatusTone.success)
                        : open
                            ? StatusBadge(label: s.invoiceReady, tone: StatusTone.info)
                            : StatusBadge(label: s.invoiceNotDelivered, tone: StatusTone.neutral),
                    width: 110),
                Col(
                    '',
                    (context, v) => Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                              tooltip: s.viewInvoice,
                              icon: const Icon(Icons.visibility_outlined),
                              onPressed: () => _print(context, ref, [v])),
                          if (open && v.invoice.status == OfficeInvoices.prepared) ...[
                            IconButton(
                                tooltip: s.editInvoice,
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _edit(context, v)),
                            IconButton(
                                tooltip: s.cancelInvoice,
                                icon: const Icon(Icons.close),
                                onPressed: () => _cancel(context, ref, v)),
                          ],
                        ]),
                    width: 156,
                    flex: 0,
                    numeric: true),
              ],
            ),
    );
  }
}
