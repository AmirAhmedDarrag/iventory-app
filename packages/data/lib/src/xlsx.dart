/// A report as a real Excel workbook: one sheet, numbers as numbers.
library;

import 'reports.dart';
import 'workbook.dart';

List<int> reportXlsx(ReportData report, {required bool arabic}) {
  CellOut cell(ReportColumn column, Object? v, {bool bold = false}) => switch ((column.type, v)) {
        (_, null) => (value: null, look: Look.plain),
        (ReportType.money, final int n) => (value: n / 100, look: bold ? Look.boldMoney : Look.money),
        (ReportType.number, final int n) => (value: n, look: bold ? Look.bold : Look.plain),
        (ReportType.date, final int at) => (value: DateTime.fromMillisecondsSinceEpoch(at), look: Look.date),
        (ReportType.time, final int at) => (value: DateTime.fromMillisecondsSinceEpoch(at), look: Look.time),
        (ReportType.code, _) => (value: reportWord('$v', arabic), look: Look.plain),
        _ => (value: '$v', look: Look.plain),
      };
  return writeWorkbook(rightToLeft: arabic, [
    SheetOut(
      arabic ? report.kind.ar : report.kind.en,
      columns: [for (final _ in report.columns) const ColumnOut()],
      rows: [
        [for (final c in report.columns) (value: arabic ? c.ar : c.en, look: Look.bold)],
        for (final values in report.rows) [for (final (i, c) in report.columns.indexed) cell(c, values[i])],
        if (report.totals case final totals?)
          [
            for (final (i, c) in report.columns.indexed)
              i == 0 && totals[0] == null
                  ? (value: arabic ? 'الإجمالي' : 'Total', look: Look.bold)
                  : cell(c, totals[i], bold: true)
          ],
      ],
    )
  ]);
}
