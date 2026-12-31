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
import 'twins_dialog.dart';

/// [twins] is how many seem to be there twice.
typedef _Listed = ({List<CustomerSummary> customers, int twins});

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
    if (await customerForm(context, ref, summary: summary) != null) _reload();
  }

  /// Everyone together, whatever is searched for, with what they owe or are owed.
  Future<void> _print() async {
    final s = Strings.of(context);
    final people = [
      for (final c in await ref.services.customers.list(includeArchived: _archived))
        (name: c.customer.name, phone: c.customer.phone, balance: c.balance)
    ];
    if (mounted) await printBalances(context, ref, people, title: s.customersList);
  }

  Future<void> _openingBalance(Customer customer) async {
    final old = await ref.services.customers.accountOpening(customer.id);
    if (mounted && await showForm(context, _OpeningDialog(customer, old))) _reload();
  }

  Future<void> _statement(CustomerSummary c) async {
    await Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => StatementPage(id: c.customer.id, name: c.customer.name, phone: c.customer.phone)));
    _reload();
  }

  Future<void> _twins() async {
    await showDialog<void>(context: context, builder: (_) => const TwinsDialog());
    _reload();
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

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.customersManage);
    // Joining moves purchases and removes a customer.
    final joins = may && ref.may(Permission.purchasesManage);
    final finance = ref.may(Permission.financeManage);
    return DeskPage(
      title: s.navCustomers,
      actions: [
        const ExcelButton({ExcelSheet.customers}),
        if (joins)
          OutlinedButton.icon(
              onPressed: _twins, icon: const Icon(Icons.people_alt_outlined), label: Text(s.twins)),
        OutlinedButton.icon(
            onPressed: _print, icon: const Icon(Icons.print_outlined), label: Text(s.printList)),
        if (may)
          FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.add), label: Text(s.addCustomer))
      ],
      toolbar: ToolRow(children: [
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
        padding: pagePadding(context),
        child: Loaded<_Listed>(
          key: ValueKey((_search, _archived, _version)),
          load: () async => (
            customers: await ref.services.customers.list(search: _search, includeArchived: _archived),
            twins: joins && _search.isEmpty ? (await ref.services.customers.duplicates()).length : 0,
          ),
          builder: (context, listed, _) => LedgerTable<CustomerSummary>(
            head: listed.twins == 0
                ? null
                : NoticeBar(s.twinsFound(listed.twins), action: s.twinsReview, onAction: _twins),
            rows: listed.customers,
            onTap: (c) => may
                ? _edit(c)
                : _statement(c),
            empty: _search.isNotEmpty
                ? EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
                : EmptyState(icon: Icons.storefront_outlined, message: s.noCustomers, hint: s.noCustomersHint),
            columns: [
              Col(s.name,
                  (context, c) => _NameCell(c.customer.name, [
                        if (_badge(s, c.customer.status) case final badge?) badge,
                      ]),
                  width: 220,
                  flex: 3,
                  sortBy: (c) => c.customer.name),
              Col.text(s.customerCode, (c) => code(c.customer.code), width: 110, muted: true),
              Col.text(s.phone, (c) => c.customer.phone == null ? '' : code(c.customer.phone!), width: 130, muted: true),
              Col.text(s.address, (c) => c.address ?? '', width: 130, flex: 2, muted: true),
              Col(s.balance,
                  (context, c) => Text(balanceText(s, c.balance),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  width: 150,
                  numeric: true,
                  sortBy: (c) => c.balance),
              Col(
                  '',
                  (context, c) => TextButton(
                      onPressed: () => _statement(c),
                      child: Text(s.statement)),
                  width: 130,
                  flex: 0),
              if (may || finance)
              Col(
                  '',
                  (context, c) => PopupMenuButton<String>(
                        tooltip: s.more,
                        onSelected: (action) => switch (action) {
                          'opening' => _openingBalance(c.customer),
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

/// What stood between us before the system: how much, and whose it is.
class _OpeningDialog extends ConsumerStatefulWidget {
  const _OpeningDialog(this.customer, this.old);
  final Customer customer;
  final int? old;

  @override
  ConsumerState<_OpeningDialog> createState() => _OpeningState();
}

class _OpeningState extends ConsumerState<_OpeningDialog> {
  late final _value = TextEditingController(text: widget.old == null ? '' : formatHundredths(widget.old!.abs()));
  late var _owed = (widget.old ?? 0) < 0;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    return FormDialog(
      title: '${s.openingBalance} · ${widget.customer.name}',
      onSave: () {
        final sum = amount(_value) ?? 0;
        return ref.services.entering.accountOpening(ref.actor, widget.customer.id, _owed ? -sum : sum);
      },
      children: [
        Segments<bool>(
            value: _owed,
            options: {false: s.openingOwes, true: s.openingOwed},
            onChanged: (v) => setState(() => _owed = v)),
        field(_value, s.openingBalance, number: true),
      ],
    );
  }
}

/// Adds a customer or changes [summary]. Answers the id, or null when given up.
Future<String?> customerForm(BuildContext context, WidgetRef ref, {CustomerSummary? summary, String? typed}) async {
  final representatives = await ref.services.accounts.representatives();
  if (!context.mounted) return null;
  String? id;
  await showForm(
      context,
      _CustomerDialog(
          summary: summary,
          typed: typed,
          saved: (v) => id = v,
          representatives: {for (final r in representatives) r.representative.id: r.user.displayName}));
  return id;
}

class _CustomerDialog extends ConsumerStatefulWidget {
  const _CustomerDialog(
      {this.summary, this.typed, required this.saved, required this.representatives});
  final String? typed;
  final ValueChanged<String> saved;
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
      ],
    );
  }
}
