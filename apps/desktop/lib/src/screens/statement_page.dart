import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'finance_screen.dart' show MoneyKind, moneyForm;
import 'office_invoice.dart' show balanceText;
import 'paper_head.dart';
import 'period_picker.dart';

/// A line of the account, or one product under it.
typedef _Row = ({StatementLine? line, StatementItem? item});

String _entryText(Strings s, StatementEntry entry) => switch (entry) {
      StatementEntry.opening => s.openingBalance,
      StatementEntry.invoice => s.invoiceWord,
      StatementEntry.collection => s.customerIn,
      StatementEntry.returned => s.returnWord,
      StatementEntry.paidOut => s.customerOut,
      StatementEntry.receipt => s.receiptOfGoods,
      StatementEntry.sentBack => s.purchaseReturnWord,
      StatementEntry.supplierPaid => s.customerOut,
      StatementEntry.supplierRefund => s.customerIn,
      StatementEntry.noteFrom => s.noteFrom,
      StatementEntry.noteTo => s.noteTo,
      StatementEntry.other => s.accountAdjusted,
      StatementEntry.soldSide => s.soldSide,
      StatementEntry.boughtSide => s.boughtSide,
    };

String _day(int at) =>
    at == 0 ? '' : code(DateTime.fromMillisecondsSinceEpoch(at).toIso8601String().substring(0, 10));

List<_Row> _rows(Statement account, {required bool detailed}) => [
      for (final line in account.lines) ...[
        (line: line, item: null),
        if (detailed) for (final item in line.items) (line: null, item: item),
      ]
    ];

String _amount(int value) => value == 0 ? '' : money(value);

/// The columns of both kinds: title, share of the paper, width on the screen,
/// whether it is a figure, and its text.
List<({String title, int flex, double width, bool figure, String Function(_Row) text})> _columns(Strings s,
        {required bool detailed}) =>
    [
      (title: s.date, flex: 9, width: 104, figure: false, text: (r) => r.line == null ? '' : _day(r.line!.at)),
      (
        title: s.statementDetail,
        flex: 20,
        width: 170,
        figure: false,
        text: (r) => r.line == null ? '•  ${r.item!.product}' : _entryText(s, r.line!.entry)
      ),
      (title: s.number, flex: 14, width: 140, figure: false, text: (r) => r.line == null ? '' : code(r.line!.number)),
      if (detailed) ...[
        (
          title: s.quantity,
          flex: 9,
          width: 96,
          figure: true,
          text: (r) => r.item == null ? '' : '${r.item!.quantity} ${r.item!.unit}'
        ),
        (title: s.price, flex: 8, width: 84, figure: true, text: (r) => r.item == null ? '' : money(r.item!.price)),
        (title: s.discountWord, flex: 7, width: 76, figure: true, text: (r) => _amount(r.item?.discount ?? 0)),
        (title: s.itemTotal, flex: 9, width: 96, figure: true, text: (r) => r.item == null ? '' : money(r.item!.total)),
      ],
      (title: s.debitWord, flex: 9, width: 96, figure: true, text: (r) => _amount(r.line?.debit ?? 0)),
      (title: s.creditWord, flex: 9, width: 96, figure: true, text: (r) => _amount(r.line?.credit ?? 0)),
      (
        title: s.runningBalance,
        flex: 13,
        width: 130,
        figure: true,
        text: (r) => r.line == null ? '' : balanceText(s, r.line!.balance)
      ),
    ];

List<String> _totals(Strings s, Statement account, {required bool detailed}) => [
      s.periodTotal,
      '',
      '',
      if (detailed) ...['', '', '', ''],
      money(account.debit),
      money(account.credit),
      balanceText(s, account.balance),
    ];

/// The statement as it is printed, with or without the products of each paper.
Future<List<int>> statementPdf(Strings s, Statement account,
    {required String title,
    required String period,
    required bool detailed,
    required bool arabic,
    required Letterhead head,
    void Function(Uint8List png)? onPage}) {
  final columns = _columns(s, detailed: detailed);
  final rows = _rows(account, detailed: detailed);
  return tablePdf(
    title: title,
    subtitle: [
      period,
      if (account.before != 0) '${s.previousBalance}: ${balanceText(s, account.before)}',
      '${s.closingBalance}: ${balanceText(s, account.balance)}',
    ].join('   ·   '),
    columns: [for (final c in columns) c.title],
    rows: [
      for (final r in rows) [for (final c in columns) c.text(r)]
    ],
    totals: _totals(s, account, detailed: detailed),
    numeric: [for (final c in columns) c.figure],
    flex: [for (final c in columns) c.flex],
    strong: {
      if (detailed)
        for (final (i, r) in rows.indexed)
          if (r.line != null) i
    },
    rightToLeft: arabic,
    head: head,
    onPage: onPage,
  );
}

/// The account of a customer, whatever they bought from us or sold to us: every
/// product, or values only.
class StatementPage extends ConsumerStatefulWidget {
  const StatementPage({super.key, required this.id, required this.name, this.phone});
  final String id, name;
  final String? phone;

  @override
  ConsumerState<StatementPage> createState() => _StatementState();
}

class _StatementState extends ConsumerState<StatementPage> {
  var _detailed = true;
  Period _period = wholePeriod;
  var _round = 0;

  Future<Statement> _load() => ref.services.finance.customerStatement(widget.id,
      from: _period.from,
      to: _period.to,
      // Who keeps the cash works with the whole account.
      sales: ref.may(Permission.customersView) || ref.may(Permission.financeManage),
      purchases: ref.may(Permission.purchasesView) || ref.may(Permission.financeManage));

  String _title(Strings s) => '${s.customerStatement}: ${widget.name}';

  Future<void> _paper() => attempt(context, () async {
        final s = Strings.of(context);
        final arabic = isArabic(context);
        final account = await _load();
        final head = await letterheadOf(ref);
        final pages = <Uint8List>[];
        final bytes = await statementPdf(s, account,
            title: _title(s),
            period: periodText(s, _period),
            detailed: _detailed,
            arabic: arabic,
            head: head,
            onPage: pages.add);
        if (!mounted) return;
        // The name goes into a file's: only what every system allows there.
        final name = widget.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
        await showPaperPreview(context,
            name: '${s.statement} $name.pdf', bytes: bytes, pages: pages, phone: widget.phone, text: _title(s));
      });

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return DeskPage(
      title: _title(s),
      actions: [
        if (ref.may(Permission.financeManage))
          for (final kind in const [MoneyKind.customerIn, MoneyKind.customerOut, MoneyKind.noteFrom, MoneyKind.noteTo])
            OutlinedButton.icon(
                onPressed: () async {
                  if (await moneyForm(context, ref, kind, forId: widget.id) && mounted) setState(() => _round++);
                },
                icon: Icon(kind.icon),
                label: Text(kind.label(s))),
        FilledButton.icon(
            onPressed: _paper, icon: const Icon(Icons.visibility_outlined), label: Text(s.showStatement)),
      ],
      toolbar: Wrap(spacing: Space.l, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Segments<bool>(
            value: _detailed,
            options: {true: s.statementDetailed, false: s.statementValues},
            onChanged: (v) => setState(() => _detailed = v)),
        PeriodPicker(onChanged: (p) => setState(() => _period = p)),
      ]),
      child: Loaded<Statement>(
        key: ValueKey((_period, _round)),
        load: _load,
        builder: (context, account, _) {
          final rows = _rows(account, detailed: _detailed);
          return Padding(
            padding: pagePadding(context),
            child: LedgerTable<_Row>(
                  head: FigureStrip(minWidth: 150, figures: [
                Figure(label: s.previousBalance, value: balanceText(s, account.before)),
                Figure(label: s.debitWord, value: money(account.debit)),
                Figure(label: s.creditWord, value: money(account.credit)),
                Figure(label: s.closingBalance, value: balanceText(s, account.balance)),
              ]),
                  key: ValueKey(_detailed),
                  rows: rows,
                  empty: EmptyState(icon: Icons.receipt_long_outlined, message: s.statementEmpty),
                  part: (r) => r.line == null,
                  // On a phone the figures above already say them.
                  totals: context.narrow ? null : _totals(s, account, detailed: _detailed),
                  columns: [
                    for (final c in _columns(s, detailed: _detailed))
                      Col(
                          c.title,
                          (context, r) => Text(c.text(r),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _detailed && r.line != null
                                  ? const TextStyle(fontWeight: FontWeight.w600)
                                  : r.line == null
                                      ? TextStyle(color: context.k.muted)
                                      : null),
                          text: c.text,
                          width: c.width,
                          flex: c.flex,
                          numeric: c.figure),
                  ],
                ),
          );
        },
      ),
    );
  }
}
