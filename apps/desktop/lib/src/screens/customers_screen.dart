import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'excel_screen.dart';
import 'other_screens.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersState();
}

class _CustomersState extends ConsumerState<CustomersScreen> {
  var _search = '';
  var _archived = false;
  var _version = 0;

  void _reload() => setState(() => _version++);

  Future<void> _edit([CustomerSummary? summary]) async {
    final representatives = await ref.services.accounts.representatives();
    if (!mounted) return;
    final dialog = _CustomerDialog(
        summary: summary,
        representatives: {for (final r in representatives) r.representative.id: r.user.displayName});
    if (await showForm(context, dialog)) _reload();
  }

  Future<void> _openingBalance(String customerId) async {
    final s = Strings.of(context);
    final value = TextEditingController();
    final saved = await showForm(
        context,
        FormDialog(
          title: s.openingBalance,
          onSave: () => ref.services.customers.setOpeningBalance(ref.actor, customerId, amount(value) ?? 0),
          children: [field(value, s.openingBalance, number: true)],
        ));
    if (saved) _reload();
  }

  Future<void> _statement(CustomerSummary summary) async {
    final s = Strings.of(context);
    final rows = await ref.services.customers.statement(summary.customer.id);
    if (!mounted) return;
    var running = 0;
    final lines = [for (final t in rows) (entry: t, balance: running += t.amount)];
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${s.statement} · ${summary.customer.name}'),
        content: SizedBox(
          width: 620,
          height: rows.isEmpty ? null : 420,
          child: rows.isEmpty
              ? Text(s.noTransactions)
              : LedgerTable<({CustomerAccountTransaction entry, int balance})>(
                  rows: lines,
                  totals: [s.balance, '', '', money(running)],
                  columns: [
                    Col.text(s.auditWhen, (l) => formatTime(context, l.entry.postedAt), width: 170, flex: 0),
                    Col.text(s.auditWhat, (l) => _entryText(s, l.entry.type)),
                    Col.text(s.amount, (l) => money(l.entry.amount), width: 110, flex: 0, numeric: true),
                    Col.text(s.balance, (l) => money(l.balance), width: 120, flex: 0, numeric: true),
                  ],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      ),
    );
  }

  static String _entryText(Strings s, String type) => switch (type) {
        'opening' => s.openingBalance,
        'invoice' => s.invoiceWord,
        'collection' => s.collection,
        'return_credit' => s.returnWord,
        'reversal' => s.reversed,
        _ => code(type),
      };

  Future<void> _setStatus(Customer customer, String status) async {
    final s = Strings.of(context);
    if (status == 'archived' &&
        !await confirm(context,
            title: '${s.archive} · ${customer.name}', body: s.archiveConfirm, action: s.archive)) {
      return;
    }
    if (!mounted) return;
    if (await attempt(context, () => ref.services.customers.setStatus(ref.actor, customer.id, status))) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.customersManage);
    final finance = ref.may(Permission.financeManage);
    return DeskPage(
      title: s.navCustomers,
      actions: [
        const ExcelButton({ExcelSheet.customers}),
        if (may) FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.add), label: Text(s.addCustomer))
      ],
      toolbar: Row(children: [
        Expanded(
            child: SearchField(
                label: s.searchCustomers,
                clearTooltip: s.clearSearch,
                onChanged: (value) => setState(() => _search = value))),
        const SizedBox(width: Space.sm),
        FilterChip(
            label: Text(s.showArchived),
            selected: _archived,
            onSelected: (value) => setState(() => _archived = value)),
      ]),
      child: Padding(
        padding: pagePadding,
        child: Loaded<List<CustomerSummary>>(
          key: ValueKey((_search, _archived, _version)),
          load: () => ref.services.customers.list(search: _search, includeArchived: _archived),
          builder: (context, customers, _) => LedgerTable<CustomerSummary>(
            rows: customers,
            onTap: may ? _edit : _statement,
            empty: _search.isNotEmpty
                ? EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
                : EmptyState(icon: Icons.storefront_outlined, message: s.noCustomers, hint: s.noCustomersHint),
            columns: [
              Col(s.name,
                  (context, c) => Row(children: [
                        Flexible(
                            child: Text(c.customer.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w500))),
                        if (_badge(s, c.customer.status) case final badge?) ...[
                          const SizedBox(width: Space.s),
                          badge,
                        ],
                      ]),
                  width: 220,
                  flex: 3,
                  sortBy: (c) => c.customer.name),
              Col.text(s.customerCode, (c) => code(c.customer.code), width: 110, muted: true),
              Col.text(s.phone, (c) => c.customer.phone == null ? '' : code(c.customer.phone!), width: 130, muted: true),
              Col.text(s.address, (c) => c.address ?? '', width: 130, flex: 2, muted: true),
              Col(s.balance,
                  (context, c) => Text(money(c.balance),
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          // Over the limit agreed with them.
                          color: c.customer.creditLimit > 0 && c.balance > c.customer.creditLimit
                              ? context.k.bad.ink
                              : null)),
                  width: 120,
                  numeric: true,
                  sortBy: (c) => c.balance),
              Col(
                  '',
                  (context, c) => PopupMenuButton<String>(
                        tooltip: s.more,
                        onSelected: (action) => switch (action) {
                          'statement' => _statement(c),
                          'opening' => _openingBalance(c.customer.id),
                          _ => _setStatus(c.customer, action),
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(value: 'statement', child: Text(s.statement)),
                          if (finance) PopupMenuItem(value: 'opening', child: Text(s.openingBalance)),
                          if (may)
                            if (c.customer.status == 'archived')
                              PopupMenuItem(value: 'active', child: Text(s.restoreItem))
                            else ...[
                              c.customer.status == 'blocked'
                                  ? PopupMenuItem(value: 'active', child: Text(s.unblock))
                                  : PopupMenuItem(value: 'blocked', child: Text(s.block)),
                              PopupMenuItem(value: 'archived', child: Text(s.archive)),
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

class _CustomerDialog extends ConsumerStatefulWidget {
  const _CustomerDialog({this.summary, required this.representatives});
  final CustomerSummary? summary;
  final Map<String, String> representatives;

  @override
  ConsumerState<_CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends ConsumerState<_CustomerDialog> {
  late final Customer? _old = widget.summary?.customer;
  late final _name = TextEditingController(text: _old?.name);
  late final _category = TextEditingController(text: _old?.category);
  late final _phone = TextEditingController(text: _old?.phone);
  late final _phone2 = TextEditingController(text: _old?.phone2);
  late final _address = TextEditingController(text: widget.summary?.address);
  late final _limit = TextEditingController(text: formatHundredths(_old?.creditLimit ?? 0));
  late var _representative = _old?.representativeId;

  @override
  void dispose() {
    for (final c in [_name, _category, _phone, _phone2, _address, _limit]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: _old == null ? s.addCustomer : s.editCustomer,
      onSave: () => ref.services.customers.save(
          ref.actor,
          CustomerInput(
              name: _name.text,
              category: _category.text,
              phone: _phone.text,
              phone2: _phone2.text,
              address: _address.text,
              representativeId: _representative,
              creditLimit: amount(_limit) ?? 0),
          id: _old?.id),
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
        field(_limit, s.creditLimit, number: true),
      ],
    );
  }
}
