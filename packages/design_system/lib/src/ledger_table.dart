import 'dart:math';

import 'package:flutter/material.dart';

import 'tokens.dart';

/// One column of a [LedgerTable].
class Col<T> {
  const Col(this.title, this.cell, {this.width = 140, this.flex = 1, this.numeric = false, this.sortBy});

  /// Plain text, in the table's own style.
  Col.text(this.title, String Function(T row) text,
      {this.width = 140, this.flex = 1, this.numeric = false, this.sortBy, bool muted = false})
      : cell = ((context, row) => Text(text(row),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: muted ? TextStyle(color: context.k.muted) : null));

  final String title;
  final Widget Function(BuildContext context, T row) cell;

  /// The narrowest it may get; wider windows share out by [flex].
  final double width;
  final int flex;

  /// Figures sit at the end of their column, under one another.
  final bool numeric;

  /// Pressing the title sorts by this.
  final Comparable<Object?> Function(T row)? sortBy;
}

/// A page of the book: ruled rows, a margin line after the first column, figures
/// in columns. Builds only the rows in view, and scrolls sideways rather than
/// squeeze. With [shrink] it takes its full height, for use inside a scroll view.
class LedgerTable<T> extends StatefulWidget {
  const LedgerTable(
      {super.key,
      required this.columns,
      required this.rows,
      this.onTap,
      this.totals,
      this.empty,
      this.shrink = false,
      this.framed = true});
  final List<Col<T>> columns;
  final List<T> rows;
  final ValueChanged<T>? onTap;

  /// The last line, one text for each column.
  final List<String>? totals;

  /// Shown in place of the rows when there are none.
  final Widget? empty;
  final bool shrink;

  /// False when it already sits in a panel.
  final bool framed;

  @override
  State<LedgerTable<T>> createState() => _LedgerTableState<T>();
}

class _LedgerTableState<T> extends State<LedgerTable<T>> {
  final _sideways = ScrollController();
  final _down = ScrollController();
  int? _sort;
  var _descending = false;

  @override
  void dispose() {
    _sideways.dispose();
    _down.dispose();
    super.dispose();
  }

  List<T> get _rows {
    final by = _sort == null ? null : widget.columns[_sort!].sortBy;
    if (by == null) return widget.rows;
    final sorted = [...widget.rows]..sort((a, b) => by(a).compareTo(by(b)));
    return _descending ? sorted.reversed.toList() : sorted;
  }

  void _sortBy(int column) => setState(() {
        // Up, down, then back to the order the page chose.
        if (_sort != column) {
          _sort = column;
          _descending = false;
        } else if (!_descending) {
          _descending = true;
        } else {
          _sort = null;
        }
      });

  @override
  Widget build(BuildContext context) {
    if (widget.rows.isEmpty && widget.empty != null) return widget.empty!;
    final k = context.k;
    final rows = _rows;
    final rule = BorderSide(color: k.rule);

    Widget line(List<Widget> cells, List<double> widths) => Row(children: [
          for (var i = 0; i < cells.length; i++)
            Container(
              width: widths[i],
              padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.s),
              alignment:
                  widget.columns[i].numeric ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
              child: cells[i],
            ),
        ]);

    final table = LayoutBuilder(builder: (context, box) {
      final columns = widget.columns;
      final least = columns.fold<double>(0, (sum, c) => sum + c.width);
      final spare = max(0.0, box.maxWidth - least);
      final flex = max(1, columns.fold<int>(0, (sum, c) => sum + c.flex));
      final widths = [for (final c in columns) c.width + spare * c.flex / flex];
      final width = max(least, box.maxWidth);

      final heading = Container(
        decoration: BoxDecoration(color: k.sunken, border: Border(bottom: BorderSide(color: k.ruleStrong))),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: line([
            for (var i = 0; i < columns.length; i++)
              _Heading(
                  title: columns[i].title,
                  sorted: _sort == i ? _descending : null,
                  onTap: columns[i].sortBy == null ? null : () => _sortBy(i)),
          ], widths),
        ),
      );

      Widget row(BuildContext context, int i) {
        final item = rows[i];
        final content = ConstrainedBox(
          constraints: const BoxConstraints(minHeight: Sizes.tableRow),
          child: Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: line([for (final c in columns) c.cell(context, item)], widths)),
        );
        return DecoratedBox(
          decoration: BoxDecoration(border: Border(bottom: rule)),
          child: widget.onTap == null
              ? content
              : InkWell(onTap: () => widget.onTap!(item), child: content),
        );
      }

      final totals = widget.totals == null
          ? null
          : Container(
              decoration: BoxDecoration(color: k.sunken, border: Border(top: BorderSide(color: k.ruleStrong))),
              child: line([
                for (final text in widget.totals!) Text(text, style: context.type.titleSmall),
              ], widths));

      final Widget body;
      if (widget.shrink) {
        body = Column(mainAxisSize: MainAxisSize.min, children: [
          heading,
          for (var i = 0; i < rows.length; i++) row(context, i),
          if (totals != null) totals,
        ]);
      } else {
        body = Column(children: [
          heading,
          Expanded(
              child: Scrollbar(
                  controller: _down,
                  child: ListView.builder(controller: _down, itemCount: rows.length, itemBuilder: row))),
          if (totals != null) totals,
        ]);
      }

      return Scrollbar(
        controller: _sideways,
        thumbVisibility: least > box.maxWidth,
        child: SingleChildScrollView(
          controller: _sideways,
          scrollDirection: Axis.horizontal,
          // Room for the thumb, so it does not lie on the last line.
          padding: EdgeInsets.only(bottom: least > box.maxWidth ? Space.sm : 0),
          child: SizedBox(
            width: width,
            child: CustomPaint(
              foregroundPainter:
                  columns.length > 2 ? _Margin(widths.first, k.action.withOpacity(.35), Directionality.of(context)) : null,
              child: DefaultTextStyle.merge(style: context.type.bodyMedium, child: body),
            ),
          ),
        ),
      );
    });

    if (!widget.framed) return Material(type: MaterialType.transparency, child: table);
    return Card(child: table);
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.title, required this.sorted, required this.onTap});
  final String title;

  /// Null when not sorted, otherwise whether downwards.
  final bool? sorted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Text(title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: context.type.labelMedium!
            .copyWith(fontWeight: FontWeight.w600, color: sorted == null ? null : context.k.text));
    if (onTap == null) return text;
    return InkWell(
      onTap: onTap,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: text),
        const SizedBox(width: 2),
        Icon(
            switch (sorted) {
              null => Icons.unfold_more,
              true => Icons.arrow_downward,
              false => Icons.arrow_upward,
            },
            size: 14,
            color: sorted == null ? context.k.ruleStrong : context.k.action),
      ]),
    );
  }
}

/// The line a bookkeeper rules down the page.
class _Margin extends CustomPainter {
  const _Margin(this.at, this.color, this.direction);
  final double at;
  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final x = direction == TextDirection.rtl ? size.width - at : at;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Margin old) => old.at != at || old.color != color || old.direction != direction;
}
