import 'dart:io';
import 'dart:math';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../state.dart';
import 'common.dart';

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
  var _kind = ReportKind.inventory;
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
    final messenger = ScaffoldMessenger.of(context);
    final report = _report;
    if (report == null) return;
    final place =
        await getSaveLocation(suggestedName: '${report.kind.name}-${_day(_to.millisecondsSinceEpoch)}.$extension');
    if (place == null) return;
    setState(() => _busy = true);
    try {
      await File(place.path).writeAsBytes(await build(report, arabic), flush: true);
      messenger.showSnackBar(SnackBar(content: Text(s.saved)));
    } catch (error, stack) {
      FlutterError.reportError(FlutterErrorDetails(exception: error, stack: stack));
      messenger.showSnackBar(SnackBar(content: Text(s.unexpectedError)));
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

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final role = ref.watch(sessionProvider)!.role;
    final report = _report;
    final totals = report?.totals;
    return ListView(key: const ValueKey('reports-page'), padding: const EdgeInsets.all(Space.l), children: [
      Wrap(spacing: Space.s, runSpacing: Space.s, children: [
        for (final kind in ReportKind.values)
          if (role.permissions.contains(kind.permission))
            ChoiceChip(
                label: Text(arabic ? kind.ar : kind.en),
                selected: kind == _kind,
                onSelected: (_) => _choose(kind)),
      ]),
      const SizedBox(height: Space.m),
      Wrap(spacing: Space.s, runSpacing: Space.s, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (_kind.period)
          OutlinedButton.icon(
              onPressed: _period, icon: const Icon(Icons.date_range), label: Text('\u2066$_periodText\u2069')),
        FilledButton.icon(
            onPressed: _busy || report == null
                ? null
                : () => _export('xlsx', (r, ar) async => reportXlsx(r, arabic: ar)),
            icon: const Icon(Icons.table_view),
            label: Text(s.exportExcel)),
        OutlinedButton.icon(
            onPressed: _busy || report == null ? null : () => _export('pdf', _pdf),
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(s.exportPdf)),
      ]),
      const Divider(height: Space.xl),
      if (report == null)
        const Center(child: CircularProgressIndicator())
      else if (report.rows.isEmpty)
        EmptyState(icon: Icons.query_stats, message: s.noData)
      else ...[
        if (_days.any((d) => d.total != 0)) _Chart(_days),
        DataGrid(
          columns: [for (final c in report.columns) arabic ? c.ar : c.en],
          rows: [
            for (final row in report.rows.take(_shown))
              [for (final (i, c) in report.columns.indexed) Text(reportCell(c, row[i], arabic: arabic))],
            if (totals != null)
              [
                for (final (i, c) in report.columns.indexed)
                  Text(i == 0 && totals[0] == null ? s.total : reportCell(c, totals[i], arabic: arabic),
                      style: const TextStyle(fontWeight: FontWeight.w700))
              ],
          ],
        ),
        if (report.rows.length > _shown) Text('${s.moreInExport} (${report.rows.length})'),
      ],
    ]);
  }
}

/// Sales per day, to see the shape of the period at a glance.
class _Chart extends StatelessWidget {
  const _Chart(this.days);
  final List<({DateTime day, int total})> days;

  @override
  Widget build(BuildContext context) {
    final highest = days.fold<int>(1, (m, d) => max(m, d.total));
    final color = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.l),
      child: SizedBox(
        height: 120,
        // Time runs left to right in both languages.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final d in days)
              Expanded(
                child: Tooltip(
                  message: '${_day(d.day.millisecondsSinceEpoch)} · ${formatHundredths(d.total)}',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Container(height: max(2, 100 * d.total / highest), color: color),
                      Text('${d.day.day}', maxLines: 1, softWrap: false, style: const TextStyle(fontSize: 9)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
