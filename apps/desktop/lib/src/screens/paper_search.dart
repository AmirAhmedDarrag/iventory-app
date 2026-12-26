import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'other_screens.dart' show formatTime;

/// What each paper is called.
String paperWord(Strings s, PaperKind kind) => switch (kind) {
      PaperKind.sale => s.saleInvoiceWord,
      PaperKind.saleReturn => s.saleReturnWord,
      PaperKind.purchase => s.purchaseInvoiceWord,
      PaperKind.purchaseReturn => s.purchaseReturnWord,
    };

Widget paperStatus(Strings s, String status) => switch (status) {
      'posted' => StatusBadge(label: s.posted, tone: StatusTone.success),
      'reversed' => StatusBadge(label: s.reversed, tone: StatusTone.neutral),
      'pending_review' => StatusBadge(label: s.pendingApprovals, tone: StatusTone.warning),
      _ => StatusBadge(label: s.rejected, tone: StatusTone.danger),
    };

/// Finds an earlier paper by its number or by whom it is with. [posted] leaves
/// out those that were undone. Answers its id.
Future<String?> findPaper(BuildContext context, PaperKind kind, {String search = '', bool posted = false}) =>
    showDialog<String>(context: context, builder: (_) => _FindPaper(kind, search: search, posted: posted));

class _FindPaper extends ConsumerStatefulWidget {
  const _FindPaper(this.kind, {required this.search, required this.posted});
  final PaperKind kind;
  final String search;
  final bool posted;

  @override
  ConsumerState<_FindPaper> createState() => _FindPaperState();
}

class _FindPaperState extends ConsumerState<_FindPaper> {
  late final _text = TextEditingController(text: widget.search);
  late Future<List<PaperSummary>> _rows = _load();
  var _first = <PaperSummary>[];

  Future<List<PaperSummary>> _load() async {
    final rows = [
      for (final p in await ref.services.officeInvoices.papers(widget.kind, search: _text.text))
        if (!widget.posted || p.status == 'posted') p
    ];
    return _first = rows;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return AppDialog(
      title: Text('${s.findWord}: ${paperWord(s, widget.kind)}'),
      content: SizedBox(
        width: 720,
        height: 460,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: Space.s),
          TextField(
            key: const ValueKey('find-paper'),
            controller: _text,
            autofocus: true,
            onChanged: (_) => setState(() {
              _rows = _load();
            }),
            onSubmitted: (_) async {
              await _rows;
              if (context.mounted && _first.isNotEmpty) Navigator.pop(context, _first.first.id);
            },
            decoration: InputDecoration(labelText: s.searchPapers, prefixIcon: const Icon(Icons.search)),
          ),
          const SizedBox(height: Space.s),
          Expanded(
            child: FutureBuilder<List<PaperSummary>>(
              future: _rows,
              builder: (context, snapshot) {
                final rows = snapshot.data;
                if (rows == null) return const Waiting();
                return LedgerTable<PaperSummary>(
                  rows: rows,
                  onTap: (p) => Navigator.pop(context, p.id),
                  empty: _text.text.isEmpty
                      ? EmptyState(icon: Icons.receipt_long_outlined, message: s.noPapers)
                      : EmptyState(icon: Icons.search_off, message: s.noMatches),
                  columns: [
                    Col.text(s.number, (p) => code(p.number), width: 130),
                    Col.text(widget.kind.buying ? s.supplier : s.customerWord, (p) => p.party, width: 150, flex: 2),
                    Col.text(s.date, (p) => formatTime(context, p.at), width: 150, muted: true),
                    Col.text(s.netWord, (p) => money(p.total), width: 100, numeric: true),
                    Col(s.condition, (_, p) => paperStatus(s, p.status), width: 96, flex: 0),
                  ],
                );
              },
            ),
          ),
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.cancel))],
    );
  }
}
