import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';
import 'office_invoice.dart' show openPaper;
import 'pages.dart';
import 'paper_search.dart' show paperWord;

/// One line of a parked paper, as it was typed.
typedef ParkedLine = ({
  String productId,
  String unitId,
  String quantity,
  String price,
  String discount,
  String percent,
  bool byPercent,
  bool own,
  Bucket condition,
  String batch,
  String? expiry,
  ({int cost, String as})? exact,
});

/// An invoice or a return put aside before it was saved, to be finished later.
/// It is on no book yet: it is kept only while the program is open.
class ParkedPaper {
  const ParkedPaper({
    required this.userId,
    required this.kind,
    required this.party,
    required this.partyName,
    required this.net,
    required this.warehouse,
    required this.lines,
    required this.note,
    required this.paid,
    required this.reference,
    required this.off,
    required this.full,
    required this.method,
    required this.day,
    required this.against,
    required this.editing,
  });

  /// Who was entering it; nobody else sees it.
  final String userId;
  final PaperKind kind;
  final String? party, partyName, warehouse;
  final int net;
  final List<ParkedLine> lines;
  final String note, paid, reference, off, method;
  final bool full;
  final DateTime? day;
  final ({String id, String number})? against;

  /// The saved paper it corrects, if it is not a new one.
  final PaperDetail? editing;
}

class Parked extends Notifier<List<ParkedPaper>> {
  @override
  List<ParkedPaper> build() {
    // Other data has other customers and products.
    ref.watch(servicesProvider);
    return const [];
  }

  void add(ParkedPaper paper) => state = [...state, paper];
  void remove(ParkedPaper paper) => state = [for (final p in state) if (!identical(p, paper)) p];
}

final parkedProvider = NotifierProvider<Parked, List<ParkedPaper>>(Parked.new);

/// At the foot of every page while something is parked: one press goes back to it.
class ParkedBar extends ConsumerWidget {
  const ParkedBar({super.key});

  Future<void> _resume(BuildContext context, WidgetRef ref, ParkedPaper paper) async {
    if (await openPaper(context, ref, paper.kind, parked: paper) && context.mounted) {
      // The page behind shows what was added.
      ref.read(placeProvider.notifier).open(ref.read(placeProvider));
    }
  }

  Future<void> _drop(BuildContext context, WidgetRef ref, ParkedPaper paper) async {
    final s = Strings.of(context);
    if (await confirm(context, title: s.dropParked, body: s.leaveInvoiceBody, action: s.deleteWord)) {
      ref.read(parkedProvider.notifier).remove(paper);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(sessionProvider)?.userId;
    final papers = [for (final p in ref.watch(parkedProvider)) if (p.userId == user) p];
    if (papers.isEmpty) return const SizedBox.shrink();
    final s = Strings.of(context), k = context.k;
    return Material(
      color: k.surface,
      shape: Border(top: BorderSide(color: k.rule)),
      child: SizedBox(
        height: 56,
        child: Row(children: [
          const SizedBox(width: Space.m),
          Text(s.parkedPapers, style: context.type.labelLarge!.copyWith(color: k.muted)),
          const SizedBox(width: Space.sm),
          Expanded(
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final p in papers)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: Space.s),
                  child: Center(
                    child: InputChip(
                      avatar: const Icon(Icons.pause_circle_outline, size: IconSize.normal),
                      label: Text([
                        '${paperWord(s, p.kind)}${p.editing == null ? '' : ' ${code(p.editing!.number)}'}',
                        p.partyName ?? s.noPartyYet,
                        money(p.net),
                      ].join(' · ')),
                      onPressed: () => _resume(context, ref, p),
                      deleteButtonTooltipMessage: s.deleteWord,
                      onDeleted: () => _drop(context, ref, p),
                    ),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
