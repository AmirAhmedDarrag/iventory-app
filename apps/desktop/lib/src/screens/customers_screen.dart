import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import 'common.dart';
import 'other_screens.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersState();
}

class _CustomersState extends ConsumerState<CustomersScreen> {
  var _search = '';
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

  Future<void> _statement(Customer customer) async {
    final s = Strings.of(context);
    final rows = await ref.services.customers.statement(customer.id);
    if (!mounted) return;
    var running = 0;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${s.statement} · ${customer.name}'),
        content: SizedBox(
          width: 420,
          child: rows.isEmpty
              ? Text(s.noTransactions)
              : ListView(shrinkWrap: true, children: [
                  for (final t in rows)
                    ListTile(
                      dense: true,
                      title: Text(t.type == 'opening' ? s.openingBalance : '\u2066${t.type}\u2069'),
                      subtitle: Text(formatTime(context, t.postedAt)),
                      trailing: Text('${money(t.amount)}  →  ${money(running += t.amount)}'),
                    ),
                ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(s.close))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final may = ref.may(Permission.customersManage);
    final finance = ref.may(Permission.financeManage);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: s.searchCustomers),
              onChanged: (value) => setState(() => _search = value),
            ),
          ),
          const SizedBox(width: Space.m),
          if (may) FilledButton.icon(onPressed: _edit, icon: const Icon(Icons.person_add), label: Text(s.addCustomer)),
        ]),
      ),
      Expanded(
        child: Loaded<List<CustomerSummary>>(
          key: ValueKey((_search, _version)),
          load: () => ref.services.customers.list(search: _search),
          builder: (context, customers, _) => customers.isEmpty
              ? EmptyState(icon: Icons.storefront_outlined, message: s.noCustomers)
              : ListView.builder(
                  itemCount: customers.length,
                  itemBuilder: (context, i) {
                    final c = customers[i];
                    final blocked = c.customer.status == 'blocked';
                    return ListTile(
                      title: Text(c.customer.name),
                      subtitle: Text([
                        '\u2066${c.customer.code}\u2069',
                        if (c.customer.phone != null) '\u2066${c.customer.phone}\u2069',
                        ?c.address,
                        if (blocked) s.blocked,
                      ].join(' · ')),
                      onTap: may ? () => _edit(c) : null,
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text('${s.balance}: ${money(c.balance)}'),
                        PopupMenuButton<String>(
                          onSelected: (action) async {
                            switch (action) {
                              case 'statement':
                                await _statement(c.customer);
                              case 'opening':
                                await _openingBalance(c.customer.id);
                              default:
                                await ref.services.customers.setStatus(ref.actor, c.customer.id, action);
                                _reload();
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: 'statement', child: Text(s.statement)),
                            if (finance) PopupMenuItem(value: 'opening', child: Text(s.openingBalance)),
                            if (may)
                              PopupMenuItem(
                                  value: blocked ? 'active' : 'blocked', child: Text(blocked ? s.unblock : s.block)),
                            if (may) PopupMenuItem(value: 'archived', child: Text(s.archive)),
                          ],
                        ),
                      ]),
                    );
                  },
                ),
        ),
      ),
    ]);
  }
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
