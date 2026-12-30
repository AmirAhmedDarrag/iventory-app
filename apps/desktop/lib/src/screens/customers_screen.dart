import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'excel_screen.dart';
import 'lists.dart';
import 'office_invoice.dart' show balanceText;
import 'statement_page.dart';
import 'stock_screen.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersState();
}

class _CustomersState extends ConsumerState<CustomersScreen> {
  var _search = '';
  var _archived = false;
  late var _suppliers = !ref.may(Permission.customersView);
  var _version = 0;

  void _reload() => setState(() => _version++);

  Future<void> _edit([CustomerSummary? summary]) async {
    if (await customerForm(context, ref, summary: summary) != null) _reload();
  }

  /// Everyone together, whatever is searched for, with what they owe or are owed.
  Future<void> _print() async {
    final s = Strings.of(context);
    final suppliers = _suppliers;
    final people = suppliers
        ? [
            for (final x in await ref.services.inventory.supplierList(includeArchived: _archived))
              (name: x.supplier.name, phone: x.supplier.phone, balance: -x.balance)
          ]
        : [
            for (final c in await ref.services.customers.list(includeArchived: _archived))
              (name: c.customer.name, phone: c.customer.phone, balance: c.balance)
          ];
    if (mounted) await printBalances(context, ref, people, title: suppliers ? s.suppliersList : s.customersList);
  }

  Future<void> _openingBalance(String customerId) async {
    final s = Strings.of(context);
    final old = await ref.services.customers.openingBalance(customerId);
    if (!mounted) return;
    final value = TextEditingController(text: old == null ? '' : formatHundredths(old));
    final saved = await showForm(
        context,
        FormDialog(
          title: s.openingBalance,
          onSave: () => ref.services.entering.customerOpening(ref.actor, customerId, amount(value) ?? 0),
          children: [field(value, s.openingBalance, number: true)],
        ));
    if (saved) _reload();
  }

  Future<void> _statement(String id, String name, String? phone, {required bool supplier}) async {
    await Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => StatementPage(id: id, name: name, phone: phone, supplier: supplier)));
    _reload();
  }

  Future<void> _supplierOpening(SupplierSummary x) async {
    final s = Strings.of(context);
    final old = x.supplier.openingBalance;
    final value = TextEditingController(text: old == 0 ? '' : formatHundredths(old));
    final saved = await showForm(
        context,
        FormDialog(
          title: '${s.openingBalance} · ${x.supplier.name}',
          onSave: () {
            final text = value.text.trim(), owes = text.startsWith('-');
            final typed = TextEditingController(text: owes ? text.substring(1) : text);
            final sum = amount(typed) ?? 0;
            typed.dispose();
            return ref.services.entering.supplierOpening(ref.actor, x.supplier.id, owes ? -sum : sum);
          },
          children: [field(value, s.openingBalance, number: true, helper: s.supplierOpeningHint)],
        ));
    if (saved) _reload();
  }

  Future<void> _setStatus(Customer customer, String status) async {
    final s = Strings.of(context);
    if (status == 'archived' &&
        !await confirm(context,
            title: '${s.archive} · ${customer.name}', body: s.archiveConfirm, action: s.archive)) {
      return;
    }
    if (!mounted) return;
    if (await attempt(context, () => ref.services.entering.setCustomerStatus(ref.actor, customer.id, status))) _reload();
  }

  Future<void> _remove(Customer customer) async {
    if (await removeItem(
        context, customer.name, () => ref.services.entering.removeCustomer(ref.actor, customer.id))) {
      _reload();
    }
  }

  Future<void> _editSupplier([SupplierSummary? x]) async {
    if (await supplierForm(context, ref, x?.supplier, x?.customer ?? false) != null) _reload();
  }

  Future<void> _supplierAction(SupplierSummary x, String action) async {
    final inventory = ref.services.entering;
    final done = action == 'delete'
        ? removeItem(context, x.supplier.name, () => inventory.removeSupplier(ref.actor, x.supplier.id))
        : attempt(context, () => inventory.restoreSupplier(ref.actor, x.supplier.id));
    if (await done) _reload();
  }

  Widget _supplierList(Strings s, {required bool may, required bool finance}) => Loaded<List<SupplierSummary>>(
        key: ValueKey(('suppliers', _search, _archived, _version)),
        load: () => ref.services.inventory.supplierList(search: _search, includeArchived: _archived),
        builder: (context, suppliers, _) => LedgerTable<SupplierSummary>(
          rows: suppliers,
          onTap: (x) => may
              ? _editSupplier(x)
              : _statement(x.supplier.id, x.supplier.name, x.supplier.phone, supplier: true),
          empty: _search.isNotEmpty
              ? EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
              : EmptyState(icon: Icons.local_shipping_outlined, message: s.noSuppliers),
          columns: [
            Col(
                s.name,
                (context, x) => _NameCell(x.supplier.name, [
                      if (x.supplier.archivedAt != null)
                        StatusBadge(label: s.archived, tone: StatusTone.neutral),
                      if (x.customer) StatusBadge(label: s.alsoCustomer, tone: StatusTone.info),
                    ]),
                width: 220,
                flex: 3,
                sortBy: (x) => x.supplier.name),
            Col.text(s.phone, (x) => x.supplier.phone == null ? '' : code(x.supplier.phone!),
                width: 150, flex: 2, muted: true),
            // Theirs is what is owed to them, as on their statement.
            Col.text(s.owedToSupplier, (x) => balanceText(s, -x.balance),
                width: 150, numeric: true, sortBy: (x) => x.balance),
            Col(
                '',
                (context, x) => TextButton(
                    onPressed: () =>
                        _statement(x.supplier.id, x.supplier.name, x.supplier.phone, supplier: true),
                    child: Text(s.statement)),
                width: 130,
                flex: 0),
            if (may || finance)
              Col(
                  '',
                  (context, x) => PopupMenuButton<String>(
                        tooltip: s.more,
                        onSelected: (action) => switch (action) {
                              'edit' => _editSupplier(x),
                              'opening' => _supplierOpening(x),
                              _ => _supplierAction(x, action),
                            },
                        itemBuilder: (context) => [
                          if (finance) PopupMenuItem(value: 'opening', child: Text(s.openingBalance)),
                          if (may)
                          if (x.supplier.archivedAt == null) ...[
                            PopupMenuItem(value: 'edit', child: Text(s.editWord)),
                            PopupMenuItem(value: 'delete', child: Text(s.deleteWord)),
                          ] else
                            PopupMenuItem(value: 'restore', child: Text(s.restoreItem)),
                        ],
                      ),
                  width: 64,
                  flex: 0,
                  numeric: true),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.customersManage);
    final maySuppliers = ref.may(Permission.purchasesManage);
    final finance = ref.may(Permission.financeManage);
    return DeskPage(
      title: s.navParties,
      actions: [
        const ExcelButton({ExcelSheet.customers}),
        OutlinedButton.icon(
            onPressed: _print, icon: const Icon(Icons.print_outlined), label: Text(s.printList)),
        if (_suppliers) ...[
          if (maySuppliers)
            FilledButton.icon(
                onPressed: _editSupplier, icon: const Icon(Icons.add), label: Text(s.newSupplier))
        ] else if (may)
          FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.add), label: Text(s.addCustomer))
      ],
      toolbar: ToolRow(children: [
        if (ref.may(Permission.customersView) && ref.may(Permission.purchasesView)) ...[
          Segments<bool>(
              value: _suppliers,
              options: {false: s.navCustomers, true: s.suppliers},
              onChanged: (v) => setState(() => _suppliers = v)),
          const SizedBox(width: Space.sm),
        ],
        Expanded(
            child: SearchField(
                label: _suppliers ? s.searchSuppliers : s.searchCustomers,
                clearTooltip: s.clearSearch,
                onChanged: (value) => setState(() => _search = value))),
        const SizedBox(width: Space.sm),
        FilterChip(
            label: Text(s.showArchived),
            selected: _archived,
            onSelected: (value) => setState(() => _archived = value)),
      ]),
      child: Padding(
        padding: pagePadding(context),
        child: _suppliers ? _supplierList(s, may: maySuppliers, finance: finance) : Loaded<List<CustomerSummary>>(
          key: ValueKey((_search, _archived, _version)),
          load: () => ref.services.customers.list(search: _search, includeArchived: _archived),
          builder: (context, customers, _) => LedgerTable<CustomerSummary>(
            rows: customers,
            onTap: (c) => may
                ? _edit(c)
                : _statement(c.customer.id, c.customer.name, c.customer.phone, supplier: false),
            empty: _search.isNotEmpty
                ? EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
                : EmptyState(icon: Icons.storefront_outlined, message: s.noCustomers, hint: s.noCustomersHint),
            columns: [
              Col(s.name,
                  (context, c) => _NameCell(c.customer.name, [
                        if (_badge(s, c.customer.status) case final badge?) badge,
                        if (c.supplier) StatusBadge(label: s.alsoSupplier, tone: StatusTone.info),
                      ]),
                  width: 220,
                  flex: 3,
                  sortBy: (c) => c.customer.name),
              Col.text(s.customerCode, (c) => code(c.customer.code), width: 110, muted: true),
              Col.text(s.phone, (c) => c.customer.phone == null ? '' : code(c.customer.phone!), width: 130, muted: true),
              Col.text(s.address, (c) => c.address ?? '', width: 130, flex: 2, muted: true),
              Col(s.balance,
                  (context, c) => Text(money(c.balance),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  width: 120,
                  numeric: true,
                  sortBy: (c) => c.balance),
              Col(
                  '',
                  (context, c) => TextButton(
                      onPressed: () =>
                          _statement(c.customer.id, c.customer.name, c.customer.phone, supplier: false),
                      child: Text(s.statement)),
                  width: 130,
                  flex: 0),
              if (may || finance)
              Col(
                  '',
                  (context, c) => PopupMenuButton<String>(
                        tooltip: s.more,
                        onSelected: (action) => switch (action) {
                          'opening' => _openingBalance(c.customer.id),
                          'edit' => _edit(c),
                          'delete' => _remove(c.customer),
                          _ => _setStatus(c.customer, action),
                        },
                        itemBuilder: (context) => [
                          if (finance) PopupMenuItem(value: 'opening', child: Text(s.openingBalance)),
                          if (may) PopupMenuItem(value: 'edit', child: Text(s.editWord)),
                          if (may)
                            if (c.customer.status == 'archived')
                              PopupMenuItem(value: 'active', child: Text(s.restoreItem))
                            else ...[
                              c.customer.status == 'blocked'
                                  ? PopupMenuItem(value: 'active', child: Text(s.unblock))
                                  : PopupMenuItem(value: 'blocked', child: Text(s.block)),
                              PopupMenuItem(value: 'archived', child: Text(s.archive)),
                              PopupMenuItem(value: 'delete', child: Text(s.deleteWord)),
                            ],
                        ],
                      ),
                  width: 64,
                  flex: 0,
                  numeric: true),
            ],
          ),
        ),
      ),
    );
  }

  static Widget? _badge(Strings s, String status) => switch (status) {
        'blocked' => StatusBadge(label: s.blocked, tone: StatusTone.danger),
        'archived' => StatusBadge(label: s.archived, tone: StatusTone.neutral),
        'active' => null,
        _ => StatusBadge(label: s.awaitingApproval, tone: StatusTone.warning),
      };
}

/// A name with what sets it apart from the others.
class _NameCell extends StatelessWidget {
  const _NameCell(this.name, this.badges);
  final String name;
  final List<Widget> badges;

  @override
  Widget build(BuildContext context) => Row(children: [
        Flexible(
            child: Text(name,
                maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w500))),
        for (final badge in badges) ...[const SizedBox(width: Space.s), badge],
      ]);
}

/// Adds a customer or changes [summary]. Answers the id, or null when given up.
Future<String?> customerForm(BuildContext context, WidgetRef ref, {CustomerSummary? summary, String? typed}) async {
  final representatives = await ref.services.accounts.representatives();
  final suppliers = await ref.services.inventory.supplierList();
  if (!context.mounted) return null;
  String? id;
  await showForm(
      context,
      _CustomerDialog(
          summary: summary,
          typed: typed,
          saved: (v) => id = v,
          suppliers: {for (final x in suppliers) if (!x.customer) x.supplier.id: x.supplier.name},
          representatives: {for (final r in representatives) r.representative.id: r.user.displayName}));
  return id;
}

class _CustomerDialog extends ConsumerStatefulWidget {
  const _CustomerDialog(
      {this.summary, this.typed, required this.saved, required this.representatives, required this.suppliers});
  final String? typed;
  final ValueChanged<String> saved;

  /// Those who are not customers yet, any of whom this may turn out to be.
  final Map<String, String> suppliers;
  final CustomerSummary? summary;
  final Map<String, String> representatives;

  @override
  ConsumerState<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends ConsumerState<_CustomerDialog> {
  late final Customer? _old = widget.summary?.customer;
  late final _name = TextEditingController(text: _old?.name ?? widget.typed);
  late final _category = TextEditingController(text: _old?.category);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _phone2 = TextEditingController(text: _old?.phone2);
  late final _address = TextEditingController(text: widget.summary?.address);
  late var _representative = _old?.representativeId;

  /// Null for a customer only, empty for a new supplier, or a known supplier's id.
  String? _supplier;
  String? _saved;

  @override
  void dispose() {
    for (final c in [_name, _category, _phone, _phone2, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: _old == null ? s.addCustomer : s.editCustomer,
      onSave: () async {
        // Kept, so trying again after a refusal does not add them twice.
        _saved = await ref.services.entering.saveCustomer(
          ref.actor,
          CustomerInput(
              name: _name.text,
              category: _category.text,
              phone: _phone.text,
              phone2: _phone2.text,
              address: _address.text,
              representativeId: _representative,
              creditLimit: _old?.creditLimit ?? 0),
          id: _saved ?? _old?.id);
        final inventory = ref.services.entering;
        switch (_supplier) {
          case null:
            break;
          case '':
            await inventory.addCustomerAsSupplier(ref.actor, _saved!);
          case final known:
            await inventory.joinSupplier(ref.actor, customerId: _saved!, supplierId: known);
        }
        widget.saved(_saved!);
      },
      children: [
        field(_name, s.name),
        field(_category, s.category),
        Row(children: [
          Expanded(child: field(_phone, s.phone)),
          const SizedBox(width: Space.s),
          Expanded(child: field(_phone2, s.phone2)),
        ]),
        field(_address, s.address),
        Choice<String>(
            label: s.representative,
            value: _representative,
            options: widget.representatives,
            noneLabel: s.none,
            onChanged: (v) => _representative = v),
        if (widget.summary?.supplier ?? false)
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: StatusBadge(label: s.alsoSupplier, tone: StatusTone.info))
        else if (ref.may(Permission.purchasesManage))
          Choice<String>(
              label: s.asSupplierQuestion,
              value: _supplier,
              noneLabel: s.asSupplierNo,
              options: {
                '': s.asSupplierYes,
                for (final MapEntry(key: id, value: name) in widget.suppliers.entries) id: s.asSupplierSame(name),
              },
              onChanged: (v) => _supplier = v),
      ],
    );
  }
}
