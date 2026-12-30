import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'invoice_page.dart';
import 'paper_head.dart';
import 'paper_search.dart';
import 'parked.dart';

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

/// An invoice or a return as it is printed, by whomever it was made. [brief] says
/// what goods and how many, and what they come to, without the price of each or
/// the account.
Future<List<int>> officePaperPdf(Strings s, PaperDetail v,
    {required Letterhead head, required bool arabic, bool brief = false, void Function(Uint8List png)? onPage}) {
  final title = paperTitle(s, v), buying = v.kind.buying, returning = v.kind.returning;
  final after = v.before +
      switch (v.kind) {
        PaperKind.sale || PaperKind.purchaseReturn => v.total - v.paid,
        _ => v.paid - v.total,
      };
  return invoicesPdf(title: '$title ${v.number}', rightToLeft: arabic, onPage: onPage, [
    InvoiceSheet(
      head: head,
      title: switch (v.status) {
        'posted' => title,
        'reversed' => '$title — ${s.reversed}',
        'pending_review' => '$title — ${s.pendingApprovals}',
        _ => '$title — ${s.rejected}',
      },
      number: code(v.number),
      customer: [
        (buying ? s.supplier : s.customerWord, v.party),
        if (v.address != null) (s.address, v.address!),
        if (v.phone != null) (s.phone, code(v.phone!)),
      ],
      details: [
        (
          s.date,
          code(DateTime.fromMillisecondsSinceEpoch(v.at, isUtc: true).toLocal().toString().substring(0, 16))
        ),
        if ((v.againstNumber ?? '').isNotEmpty) (s.invoiceWord, code(v.againstNumber!)),
        if (v.representative != null) (s.representative, v.representative!),
        if (v.trip != null) (s.tripWord, code(v.trip!)),
        if (v.paid != 0 && !brief) (returning ? s.refunded : s.paidWord, money(v.paid)),
      ],
      columns: [
        '#', s.product, s.unit, s.quantity, //
        if (!brief) ...[s.price, s.discountWord, s.tax, s.total],
      ],
      rows: [
        for (final (i, l) in v.lines.indexed)
          [
            '${i + 1}',
            l.product,
            l.unit,
            '${l.quantity}',
            if (!brief) ...[
              money(l.price),
              l.discount == 0 ? '–' : money(l.discount),
              l.tax == 0 ? '–' : money(l.tax),
              money(l.total),
            ],
          ]
      ],
      // These three and nothing else; what was paid on the spot is said above.
      totals: [
        (returning ? s.returnValue : s.invoiceValue, money(v.total)),
        if (!brief) ...[
          (s.previousBalance, balanceText(s, v.before)),
          (s.totalDue, balanceText(s, after)),
        ],
      ],
      customerTitle: buying ? s.supplierDetails : s.customerDetails,
      detailsTitle: s.invoiceDetails,
      signatures: [
        v.representative == null ? s.signature : s.representativeSignature,
        buying ? s.supplierSignature : s.customerSignature,
      ],
      note: v.note,
    )
  ]);
}

/// What it is called on the paper itself: a sale is an invoice.
String paperTitle(Strings s, PaperDetail v) => v.kind == PaperKind.sale ? s.invoiceWord : paperWord(s, v.kind);

/// Shows the paper first, with its buttons: WhatsApp, save, print.
Future<void> printPaper(BuildContext context, WidgetRef ref, PaperDetail paper, {bool brief = false}) => attempt(context, () async {
      final s = Strings.of(context);
      final arabic = isArabic(context);
      final head = await letterheadOf(ref, warehouse: paper.warehouse);
      final pages = <Uint8List>[];
      final bytes = await officePaperPdf(s, paper, head: head, arabic: arabic, brief: brief, onPage: pages.add);
      if (!context.mounted) return;
      await showPaperPreview(context,
          name: '${paper.number}.pdf',
          bytes: bytes,
          pages: pages,
          phone: paper.phone,
          text: '${paperTitle(s, paper)} ${paper.number}');
    });

/// Opens the page of invoices of this [kind]: for a new one, or on the one with
/// this [id], or on what was [parked]. Answers whether anything was changed there.
Future<bool> openPaper(BuildContext context, WidgetRef ref, PaperKind kind,
    {String? id, String? warehouseId, ParkedPaper? parked}) async {
  if (!ref.may(kind.views) && !ref.may(kind.manages)) return false;
  if ((await ref.services.inventory.warehouses()).isEmpty) {
    if (context.mounted) say(context, Strings.of(context).noWarehouses);
    return false;
  }
  if (!context.mounted) return false;
  var changed = false;
  await attempt(context, () async {
    // Said here, and not on a page with nothing on it.
    final paper = id == null ? null : await ref.services.officeInvoices.open(kind, id);
    if (!context.mounted) return;
    noMessage(context);
    if (parked != null) ref.read(parkedProvider.notifier).remove(parked);
    changed = await InvoicePage(kind: kind, paper: paper, warehouseId: warehouseId, parked: parked).open(context) != null;
  });
  return changed;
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
    await attempt(context, () => ref.services.entering.cancelPrepared(ref.actor, detail.invoice.id));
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
