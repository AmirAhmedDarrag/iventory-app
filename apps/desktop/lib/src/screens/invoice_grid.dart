part of 'invoice_page.dart';

int? _try(TextEditingController field) {
  try {
    return amount(field);
  } on FormatException {
    return null;
  }
}

int? _count(_Row row) {
  try {
    final n = whole(row.quantity);
    return n == null || n < 1 ? null : n;
  } on FormatException {
    return null;
  }
}

/// One product on the invoice, as it stands in its fields.
class _Row {
  _Row(this.product, this.unitId, {int quantity = 1, int? price0, int discount = 0, this.own = false})
      : quantity = TextEditingController(text: '$quantity'),
        price = TextEditingController(text: price0 == null ? '' : formatHundredths(price0)),
        discount = TextEditingController(text: discount == 0 ? '' : formatHundredths(discount)) {
    // The whole number is replaced by typing, without deleting it first.
    for (final (node, text) in [
      (quantityFocus, this.quantity),
      (priceFocus, price),
      (percentFocus, percent),
      (discountFocus, this.discount)
    ]) {
      node.addListener(() {
        if (node.hasFocus) text.selection = TextSelection(baseOffset: 0, extentOffset: text.text.length);
      });
    }
    _sayPercent();
  }

  /// A line as it was written on a paper. [copied] onto another one, it is new
  /// there, and keeps nothing of its own.
  factory _Row.of(InvoiceProduct product, PaperLine line, {bool copied = false}) {
    final today = lineToday(product, line);
    final row = _Row(product, today.productUnitId,
        quantity: today.quantity, price0: today.price, discount: today.discount, own: true)
      ..condition = line.condition
      ..batch.text = copied ? '' : line.batchNo ?? ''
      ..expiry = copied ? null : line.expiryDate;
    // A received line that is not touched keeps its exact cost.
    if (!copied && line.unitCost != null) row._exact = (cost: line.unitCost!, as: row._typed);
    return row;
  }

  InvoiceProduct product;
  String unitId;
  final TextEditingController quantity, price, discount;
  final percent = TextEditingController(), batch = TextEditingController();
  final quantityFocus = FocusNode(), priceFocus = FocusNode(), percentFocus = FocusNode(), discountFocus = FocusNode();
  String? expiry;
  Bucket condition = Bucket.sellable;

  /// The price was typed, and no longer follows the price rules.
  bool own;

  /// The discount was typed as a share, and follows the value of the line.
  bool byPercent = false;
  ({int cost, String as})? _exact;

  /// What one base unit cost, in 1/10000 piaster.
  int? cost;

  ProductUnitDetail get unit => product.units.where((u) => u.unit.id == unitId).firstOrNull ?? product.units.first;
  String get id => product.product.id;
  bool get expires => product.product.tracksExpiry == 1;

  int? get value {
    final n = _count(this), each = _try(price);
    return n == null || each == null || each < 0 ? null : n * each;
  }

  String get _typed => [unitId, quantity.text, price.text, discount.text].join('|');

  /// After the value changed: whichever of the two was typed stays, and the
  /// other says the same.
  void follow() {
    final share = _try(percent), value = this.value;
    if (byPercent && share != null && value != null && share >= 0) {
      final off = applyRate(value, share);
      discount.text = off == 0 ? '' : formatHundredths(off);
    } else {
      _sayPercent();
    }
  }

  void _sayPercent() {
    final off = _try(discount), value = this.value;
    percent.text = off == null || off <= 0 || value == null || value == 0
        ? ''
        : formatHundredths(divideRounded(off * 10000, value)).replaceFirst(RegExp(r'\.00$'), '');
  }

  /// [share] is this line's part of the discount on the whole invoice.
  PaperLineInput input(int share, {required bool expiring}) {
    final number = whole(quantity), each = amount(price);
    if (number == null || each == null) throw const RecordException(RecordError.required);
    if (number < 1) throw const RecordException(RecordError.invalid, 'quantity');
    final needs = expiring && expires;
    if (needs && (batch.text.trim().isEmpty || expiry == null)) {
      throw const RecordException(RecordError.required, 'expiry');
    }
    return PaperLineInput(
        productUnitId: unit.unit.id,
        quantity: number,
        price: each,
        discount: (amount(discount) ?? 0) + share,
        condition: condition,
        batchNo: needs ? batch.text : null,
        expiryDate: needs ? expiry : null,
        unitCost: share == 0 && _exact?.as == _typed ? _exact!.cost : null);
  }

  void dispose() {
    for (final c in [quantity, price, percent, discount, batch]) {
      c.dispose();
    }
    for (final f in [quantityFocus, priceFocus, percentFocus, discountFocus]) {
      f.dispose();
    }
  }
}

/// The columns, in the order they are read in.
enum _Cell {
  no(34),
  sku(92),
  product(0),
  unit(116),
  quantity(74),
  price(90),
  value(94),
  percent(66),
  discount(82),
  net(102),
  condition(98),
  stock(96),
  remove(42);

  const _Cell(this.width);
  final double width;

  /// Worked out, and never typed in.
  bool get figured => this == value || this == net || this == stock;

  String title(Strings s, {required bool cost}) => switch (this) {
        no => '#',
        sku => s.itemNumber,
        product => s.product,
        unit => s.unit,
        quantity => s.quantity,
        price => cost ? s.unitCost : s.price,
        value => s.lineValue,
        percent => s.discountPercent,
        discount => s.discountWord,
        net => s.netWord,
        condition => s.stateWord,
        stock => s.stockNow,
        remove => '',
      };
}

String _conditionWord(Strings s, Bucket b) => reportWord(b.name, s.locale.languageCode == 'ar');

/// The lines: a ruled sheet as wide as the window, with a row at its end ready
/// to type the next product in.
extension _Grid on _InvoicePageState {
  static const _tall = 46.0;

  /// What fits, the least needed left out first.
  List<_Cell> _cells(double width) {
    final cells = [
      for (final c in _Cell.values)
        if ((c != _Cell.condition || _returning) && (c != _Cell.remove && c != _Cell.stock || !_locked)) c
    ];
    double taken() => cells.fold<double>(0, (sum, c) => sum + c.width) + 200;
    for (final c in [_Cell.value, _Cell.sku, _Cell.stock, _Cell.percent]) {
      if (taken() > width) cells.remove(c);
    }
    return cells;
  }

  Widget _grid(Strings s) => Card(
        clipBehavior: Clip.antiAlias,
        child: LayoutBuilder(builder: (context, box) {
          final k = context.k;
          final cells = _cells(box.maxWidth);
          final shown = _locked ? _shown!.lines : null;
          final count = shown?.length ?? _rows.length;
          final used = (count + (_locked ? 0 : 1)) * _tall;
          final empty = max(0, ((box.maxHeight - 38 - used) / _tall).floor());
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              height: 38,
              color: k.sunken,
              child: Row(children: [
                for (final c in cells)
                  _boxed(
                      c,
                      Text(c.title(s, cost: _buying),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: c == _Cell.product ? TextAlign.start : TextAlign.center,
                          style: context.type.labelMedium)),
              ]),
            ),
            const Divider(),
            Expanded(
              child: Scrollbar(
                controller: _scroll,
                child: ListView.builder(
                  controller: _scroll,
                  itemCount: count + (_locked ? 0 : 1) + empty,
                  itemBuilder: (context, i) {
                    if (i < count) return shown == null ? _line(s, i, cells) : _shownLine(s, i, shown[i], cells);
                    if (i == count && !_locked) return _entry(s, cells);
                    return _ruled(cells);
                  },
                ),
              ),
            ),
          ]);
        }),
      );

  Widget _boxed(_Cell c, Widget child, {bool tint = false}) {
    final k = context.k;
    final inside = Container(
      alignment: c == _Cell.product ? AlignmentDirectional.centerStart : Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: c == _Cell.product ? Space.s : 3),
      decoration: BoxDecoration(
          color: tint && c.figured ? k.sunken : null, border: BorderDirectional(end: BorderSide(color: k.rule))),
      child: child,
    );
    return c == _Cell.product ? Expanded(child: inside) : SizedBox(width: c.width, child: inside);
  }

  Widget _sheetRow(List<Widget> cells, {Key? key, Widget? under, bool current = false}) => Container(
        key: key,
        decoration: BoxDecoration(
            color: current ? context.k.actionGround.withOpacity(.45) : null,
            border: Border(bottom: BorderSide(color: context.k.rule))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(height: _tall - 1, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: cells)),
          if (under != null) under,
        ]),
      );

  /// An empty line of the sheet; pressing it starts typing.
  Widget _ruled(List<_Cell> cells) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _locked ? null : _productFocus.requestFocus,
        child:
            ExcludeSemantics(child: _sheetRow([for (final c in cells) _boxed(c, const SizedBox.shrink(), tint: true)])),
      );

  /// The row the next product is typed in, by its number or its name.
  Widget _entry(Strings s, List<_Cell> cells) => Container(
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.k.rule))),
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(
              width: _Cell.no.width,
              child: Text('${_rows.length + 1}', textAlign: TextAlign.center, style: context.type.labelMedium)),
          if (cells.contains(_Cell.sku))
            SizedBox(
              width: _Cell.sku.width,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: TextField(
                  key: const ValueKey('sku'),
                  controller: _sku,
                  textAlign: TextAlign.center,
                  onEditingComplete: () {},
                  onSubmitted: _addByNumber,
                  decoration: InputDecoration(
                      hintText: s.itemNumber,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13)),
                ),
              ),
            ),
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: _productField(s))),
        ]),
      );

  /// A field of a line. On a phone it carries its name, having no head over it.
  Widget _field(String name, int i, TextEditingController text, FocusNode focus, VoidCallback changed,
      {bool warn = false}) {
    final narrow = context.narrow, row = _rows[i];
    return Focus(
      skipTraversal: true,
      canRequestFocus: false,
      onFocusChange: (has) {
        if (has) _focused(row);
      },
      child: Semantics(
        label: name,
        child: TextField(
          key: ValueKey('$name-$i'),
          controller: text,
          focusNode: focus,
          textAlign: TextAlign.center,
          style: narrow ? null : context.type.bodyMedium,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) {
            changed();
            _change();
          },
          // Enter goes straight on to the next product.
          onEditingComplete: () {},
          onSubmitted: (_) => _productFocus.requestFocus(),
          decoration: InputDecoration(
              isDense: true,
              labelText: narrow ? name : null,
              contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: narrow ? 13 : 8),
              enabledBorder: !warn
                  ? null
                  : OutlineInputBorder(
                      borderRadius: BorderRadius.circular(Radii.input),
                      borderSide: BorderSide(color: context.k.warn.ink, width: 1.5))),
        ),
      ),
    );
  }

  Widget _quantityField(Strings s, int i) => _field(s.quantity, i, _rows[i].quantity, _rows[i].quantityFocus, () {
        _rows[i].follow();
        if (_kind == PaperKind.sale) _quote(_rows[i]);
      });
  Widget _priceField(Strings s, int i, bool under) =>
      _field(_buying ? s.unitCost : s.price, i, _rows[i].price, _rows[i].priceFocus, warn: under, () {
        // Emptied, it follows the price rules again.
        _rows[i]
          ..own = _rows[i].price.text.trim().isNotEmpty
          ..follow();
      });
  Widget _percentField(Strings s, int i) => _field(s.discountPercent, i, _rows[i].percent, _rows[i].percentFocus, () {
        final row = _rows[i]..byPercent = _rows[i].percent.text.trim().isNotEmpty;
        row.byPercent ? row.follow() : row.discount.clear();
      });
  Widget _discountField(Strings s, int i) => _field(s.discountWord, i, _rows[i].discount, _rows[i].discountFocus, () {
        _rows[i]
          ..byPercent = false
          ..follow();
      });

  Widget _picker(Key key, String tooltip, String text, List<PopupMenuEntry<String>> items, ValueChanged<String> pick) =>
      PopupMenuButton<String>(
        key: key,
        tooltip: tooltip,
        onSelected: pick,
        itemBuilder: (_) => items,
        child: InputDecorator(
          decoration: InputDecoration(
              isDense: true,
              labelText: context.narrow ? tooltip : null,
              contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: context.narrow ? 11 : 7),
              suffixIcon: const Icon(Icons.expand_more, size: IconSize.small),
              suffixIconConstraints: const BoxConstraints(minWidth: 22)),
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );

  Widget _unitField(Strings s, int i) {
    final row = _rows[i], units = row.product.units;
    return _picker(
        ValueKey('unit-$i'),
        s.unit,
        row.unit.kind.nameAr,
        [
          for (final u in units)
            PopupMenuItem(
                value: u.unit.id,
                child: Row(children: [
                  Expanded(
                      child: Text(u.unit.factor == 1
                          ? u.kind.nameAr
                          : '${u.kind.nameAr} (${u.unit.factor} ${units.first.kind.nameAr})')),
                  if (u.unit.id == row.unit.unit.id) Icon(Icons.check, color: context.k.action),
                ])),
          if (ref.may(Permission.catalogManage)) ...[
            const PopupMenuDivider(),
            PopupMenuItem(
                value: '',
                child: Row(children: [
                  const Icon(Icons.edit_outlined),
                  const SizedBox(width: Space.s),
                  Expanded(child: Text(s.changeUnits)),
                ])),
          ],
        ],
        (id) => id.isEmpty ? _editUnits(row) : _setUnit(row, id));
  }

  Widget _conditionField(Strings s, int i) => _picker(
          ValueKey('condition-$i'),
          s.stateWord,
          _conditionWord(s, _rows[i].condition),
          [for (final b in returnConditions) PopupMenuItem(value: b.name, child: Text(_conditionWord(s, b)))], (name) {
        _rows[i].condition = Bucket.values.byName(name);
        _change();
      });

  Widget _expiry(Strings s, _Row row) => Padding(
        padding: const EdgeInsets.all(Space.s),
        child: Row(children: [
          SizedBox(width: context.narrow ? 150 : 220, child: field(row.batch, s.batchNumber)),
          const SizedBox(width: Space.s),
          OutlinedButton.icon(
              icon: const Icon(Icons.event),
              label: Text(row.expiry == null ? s.expiryDate : code(row.expiry!)),
              onPressed: () async {
                final today = DateTime.now();
                final date = await showDatePicker(
                    context: context,
                    firstDate: DateTime(today.year - 1),
                    lastDate: DateTime(today.year + 20),
                    initialDate: today);
                if (date != null && mounted) {
                  row.expiry = date.toIso8601String().substring(0, 10);
                  _change();
                }
              }),
        ]),
      );

  Text _name(String name) => Text(name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.type.bodyMedium!.copyWith(fontWeight: FontWeight.w600));

  Widget _short(Strings s, _Row row) => Text(s.moreThanAvailable(_stockOf(row) ~/ row.unit.unit.factor),
      style: context.type.labelSmall!.copyWith(color: context.k.bad.ink));

  Widget _line(Strings s, int i, List<_Cell> cells) {
    final row = _rows[i], amounts = _amounts(row), short = _tooMany(row);
    Text figure(int? value) => Text(value == null ? '—' : money(value), maxLines: 1, style: context.type.bodyMedium);
    return _sheetRow(
      key: ObjectKey(row),
      current: _current == row,
      under: _kind == PaperKind.purchase && row.expires ? _expiry(s, row) : null,
      [
        for (final c in cells)
          _boxed(
              c,
              tint: true,
              switch (c) {
                _Cell.no => Text('${i + 1}', style: context.type.labelMedium),
                _Cell.sku => Text(code(row.product.product.sku),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.type.bodySmall),
                _Cell.product => short
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Flexible(child: _name(row.product.product.nameAr)), _short(s, row)])
                    : _name(row.product.product.nameAr),
                _Cell.unit => _unitField(s, i),
                _Cell.quantity => _quantityField(s, i),
                _Cell.price => _priceField(s, i, _underCost(row, 0)),
                _Cell.value => figure(row.value),
                _Cell.percent => _percentField(s, i),
                _Cell.discount => _discountField(s, i),
                _Cell.net =>
                  Text(amounts == null ? '—' : money(amounts.total), maxLines: 1, style: context.type.titleSmall),
                _Cell.condition => _conditionField(s, i),
                _Cell.stock => Text('${_stockOf(row)}',
                    style: context.type.bodyMedium!.copyWith(color: short ? context.k.bad.ink : null)),
                _Cell.remove => IconButton(
                    tooltip: s.remove,
                    padding: EdgeInsets.zero,
                    onPressed: () => _remove(row),
                    icon: const Icon(Icons.close, size: IconSize.normal)),
              }),
      ],
    );
  }

  static String _percentOf(PaperLine l) => l.discount == 0
      ? '—'
      : formatHundredths(divideRounded(l.discount * 10000, max(1, l.price * l.quantity)))
          .replaceFirst(RegExp(r'\.00$'), '');

  Widget _shownLine(Strings s, int i, PaperLine l, List<_Cell> cells) => _sheetRow([
        for (final c in cells)
          _boxed(
              c,
              tint: true,
              switch (c) {
                _Cell.product => _name([l.product, if (l.batchNo != null) code(l.batchNo!)].join('  ·  ')),
                _Cell.net => Text(money(l.total), maxLines: 1, style: context.type.titleSmall),
                _ => Text(
                    switch (c) {
                      _Cell.no => '${i + 1}',
                      _Cell.sku => code(l.sku),
                      _Cell.unit => l.unit,
                      _Cell.quantity => '${l.quantity}',
                      _Cell.price => money(l.price),
                      _Cell.value => money(l.price * l.quantity),
                      _Cell.percent => _percentOf(l),
                      _Cell.discount => l.discount == 0 ? '—' : money(l.discount),
                      _Cell.condition => _conditionWord(s, l.condition),
                      _ => '',
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.bodyMedium),
              }),
      ]);

  // ---------------------------------------------------------------- On a phone

  Widget _card(Strings s, int i) {
    final row = _rows[i], amounts = _amounts(row);
    const gap = SizedBox(width: Space.s), down = SizedBox(height: Space.sm);
    return Card(
      key: ObjectKey(row),
      margin: const EdgeInsets.only(bottom: Space.s),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(Space.sm, Space.xs, Space.sm, Space.sm),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _name(row.product.product.nameAr),
                Text('${code(row.product.product.sku)}  ·  ${s.stockNow} ${_stockOf(row)}',
                    style: context.type.labelSmall),
                if (_tooMany(row)) _short(s, row),
              ]),
            ),
            Text(amounts == null ? '—' : money(amounts.total), style: context.type.titleSmall),
            IconButton(tooltip: s.remove, onPressed: () => _remove(row), icon: const Icon(Icons.close)),
          ]),
          const SizedBox(height: Space.s),
          Row(children: [
            Expanded(child: _quantityField(s, i)),
            gap,
            Expanded(child: _unitField(s, i)),
            gap,
            Expanded(child: _priceField(s, i, _underCost(row, 0))),
          ]),
          down,
          Row(children: [
            Expanded(child: _percentField(s, i)),
            gap,
            Expanded(child: _discountField(s, i)),
            if (_returning) ...[gap, Expanded(child: _conditionField(s, i))],
          ]),
          if (_kind == PaperKind.purchase && row.expires) _expiry(s, row),
        ]),
      ),
    );
  }

  Widget _shownCard(Strings s, PaperLine l) => Card(
        margin: const EdgeInsets.only(bottom: Space.s),
        child: Padding(
          padding: const EdgeInsets.all(Space.sm),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _name(l.product),
                const SizedBox(height: 2),
                Text(
                    [
                      '${l.quantity} ${l.unit} × ${money(l.price)}',
                      if (l.discount != 0) '${s.discountWord} ${money(l.discount)} (${_percentOf(l)}%)',
                      if (_returning) _conditionWord(s, l.condition),
                    ].join('  ·  '),
                    style: context.type.bodySmall),
              ]),
            ),
            const SizedBox(width: Space.s),
            Text(money(l.total), style: context.type.titleSmall),
          ]),
        ),
      );
}
