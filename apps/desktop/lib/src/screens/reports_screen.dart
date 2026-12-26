
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';
import 'pages.dart';
import 'sales_chart.dart';

/// Rows drawn on screen; exports always hold everything.
const _shown = 300;

String _day(int epoch) => DateTime.fromMillisecondsSinceEpoch(epoch).toIso8601String().substring(0, 10);

/// One cell as text. [plain] leaves out the direction marks used on screen.
String reportCell(ReportColumn column, Object? value, {required bool arabic, bool plain = false}) {
  if (value == null) return '';
  return switch (column.type) {
    ReportType.money => plain ? formatHundredths(value as int) : money(value as int),
    ReportType.number => '$value',
    // Isolated, so right-to-left text does not put the time before the date.
    ReportType.date => '\u2066${_day(value as int)}\u2069',
    ReportType.time =>
      '\u2066${_day(value as int)} ${DateTime.fromMillisecondsSinceEpoch(value).toIso8601String().substring(11, 16)}\u2069',
    ReportType.code => reportWord('$value', arabic),
    ReportType.text => '$value',
  };
}

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsState();
}

class _ReportsState extends ConsumerState<ReportsScreen> {
  late final _kinds = reportsFor(ref.actor);
  late var _kind = _kinds.first;
  late DateTime _to = DateTime.now();
  late DateTime _from = DateTime(_to.year, _to.month);
  ReportData? _report;
  List<({DateTime day, int total})> _days = const [];
  var _busy = false;
  var _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final actor = ref.read(sessionProvider)!;
    final report = await ref.services.reports.run(actor, _kind, from: _from, to: _to);
    final days = _kind == ReportKind.sales && _to.difference(_from).inDays <= 62
        ? await ref.services.reports.salesByDay(actor, from: _from, to: _to)
        : const <({DateTime day, int total})>[];
    // A slower, older answer must not replace a newer one.
    if (!mounted || request != _request) return;
    setState(() {
      _report = report;
      _days = days;
    });
  }

  void _choose(ReportKind kind) {
    setState(() {
      _kind = kind;
      _report = null;
    });
    _load();
  }

  Future<void> _period() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(now.year + 1),
        initialDateRange: DateTimeRange(start: _from, end: _to));
    if (range == null || !mounted) return;
    setState(() {
      _from = range.start;
      _to = range.end;
    });
    await _load();
  }

  Future<void> _export(String extension, Future<List<int>> Function(ReportData, bool arabic) build) async {
    final s = Strings.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final report = _report;
    if (report == null) return;
    setState(() => _busy = true);
    try {
      final bytes = await build(report, arabic);
      if (!mounted) return;
      await saveFile(context, '${report.kind.name}-${_day(_to.millisecondsSinceEpoch)}.$extension', bytes);
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      if (mounted) say(context, s.unexpectedError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _periodText => '${_day(_from.millisecondsSinceEpoch)} → ${_day(_to.millisecondsSinceEpoch)}';

  Future<List<int>> _pdf(ReportData report, bool arabic) {
    List<String> line(List<Object?> row) => [
          for (final (i, column) in report.columns.indexed) reportCell(column, row[i], arabic: arabic, plain: true)
        ];
    final totals = report.totals;
    return tablePdf(
      title: arabic ? report.kind.ar : report.kind.en,
      subtitle: report.kind.period ? '\u2066$_periodText\u2069' : _day(DateTime.now().millisecondsSinceEpoch),
      columns: [for (final c in report.columns) arabic ? c.ar : c.en],
      rows: [for (final row in report.rows) line(row)],
      totals: totals == null ? null : line(totals),
      numeric: [for (final c in report.columns) c.type == ReportType.money || c.type == ReportType.number],
      rightToLeft: arabic,
    );
  }

  /// The usual periods, so a month does not take four presses.
  void _quick(DateTime from) {
    setState(() {
      _to = DateTime.now();
      _from = from;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final arabic = isArabic(context);
    final report = _report;
    final totals = report?.totals;
    final now = DateTime.now();
    final periods = [
      (s.todayWord, DateTime(now.year, now.month, now.day)),
      (s.last7Days, DateTime(now.year, now.month, now.day - 6)),
      (s.thisMonth, DateTime(now.year, now.month)),
      (s.thisYear, DateTime(now.year)),
    ];
    final body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_kind.period) ...[
                Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  OutlinedButton.icon(
                      onPressed: _period, icon: const Icon(Icons.date_range), label: Text(code(_periodText))),
                  for (final (name, from) in periods)
                    TextButton(onPressed: () => _quick(from), child: Text(name)),
                ]),
                const SizedBox(height: Space.m),
              ],
              if (_days.any((d) => d.total != 0)) ...[
                Panel(child: SalesChart(_days, height: 120)),
                const SizedBox(height: Space.m),
              ],
              Expanded(
                child: report == null
                    ? const Waiting()
                    : LedgerTable<List<Object?>>(
                        key: ValueKey(report),
                        rows: report.rows.take(_shown).toList(),
                        empty: EmptyState(icon: Icons.query_stats, message: s.noData),
                        totals: totals == null
                            ? null
                            : [
                                for (final (i, c) in report.columns.indexed)
                                  i == 0 && totals[0] == null ? s.total : reportCell(c, totals[i], arabic: arabic)
                              ],
                        columns: [
                          for (final (i, c) in report.columns.indexed)
                            Col.text(arabic ? c.ar : c.en, (r) => reportCell(c, r[i], arabic: arabic),
                                width: switch (c.type) {
                                  ReportType.time => 150,
                                  ReportType.text => i == 0 ? 170 : 140,
                                  _ => 110,
                                },
                                flex: c.type == ReportType.text ? 2 : 1,
                                numeric: c.type == ReportType.money || c.type == ReportType.number,
                                sortBy: c.type == ReportType.money || c.type == ReportType.number
                                    ? (List<Object?> r) => ((r[i] as int?) ?? 0) as Comparable<Object?>
                                    : (List<Object?> r) => '${r[i] ?? ''}' as Comparable<Object?>),
                        ],
                      ),
              ),
              if (report != null && report.rows.length > _shown)
                Padding(
                    padding: const EdgeInsets.only(top: Space.s),
                    child: Text('${s.moreInExport} (${report.rows.length})', style: context.type.bodySmall)),
            ]);
    return DeskPage(
      key: const ValueKey('reports-page'),
      title: s.navReports,
      actions: [
        OutlinedButton.icon(
            onPressed: _busy || report == null ? null : () => _export('pdf', _pdf),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(s.exportPdf)),
        FilledButton.icon(
            onPressed: _busy || report == null
                ? null
                : () => _export('xlsx', (r, ar) async => reportXlsx(r, arabic: ar)),
            icon: const Icon(Icons.table_view_outlined),
            label: Text(s.exportExcel)),
      ],
      child: Padding(
        padding: pagePadding(context),
        child: context.narrow
            ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: Space.s),
                Choice<ReportKind>(
                    label: s.navReports,
                    value: _kind,
                    options: {for (final kind in _kinds) kind: arabic ? kind.ar : kind.en},
                    onChanged: (kind) => _choose(kind!)),
                const SizedBox(height: Space.sm),
                Expanded(child: body),
              ])
            : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  width: 190,
                  child: ListView(children: [
                    for (final kind in _kinds)
                      _ReportName(
                          name: arabic ? kind.ar : kind.en, selected: kind == _kind, onTap: () => _choose(kind)),
                  ]),
                ),
                const SizedBox(width: Space.m),
                Expanded(child: body),
              ]),
      ),
    );
  }
}

class _ReportName extends StatelessWidget {
  const _ReportName({required this.name, required this.selected, required this.onTap});
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? context.k.actionGround : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.input),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 9),
              child: Text(name,
                  style: context.type.labelLarge!.copyWith(
                      color: selected ? context.k.text : context.k.muted,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500)),
            ),
          ),
        ),
      );
}
