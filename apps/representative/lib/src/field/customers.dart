import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import 'common.dart';
import 'forms.dart';
import 'home.dart';
import 'receipt.dart';
import 'sale.dart';

class CustomersTab extends StatefulWidget {
  const CustomersTab(this.controller, {super.key});
  final RepController controller;

  @override
  State<CustomersTab> createState() => _CustomersState();
}

class _CustomersState extends State<CustomersTab> {
  final _list = GlobalKey<State>();
  var _search = '';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = widget.controller;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), labelText: s.searchCustomers),
              onChanged: (v) => setState(() => _search = v),
            ),
          ),
          const SizedBox(width: Space.s),
          IconButton.filled(
              tooltip: s.newCustomer,
              onPressed: () async {
                if (await push<Object>(context, CustomerForm(c)) != null) c.changed();
              },
              icon: const Icon(Icons.person_add_alt)),
        ]),
      ),
      Expanded(
        key: _list,
        child: Live<List<FieldCustomer>>(c, key: ValueKey(_search),
            load: () => c.field.customers(search: _search),
            builder: (context, customers) => customers.isEmpty
                ? EmptyState(icon: Icons.storefront_outlined, message: s.noCustomers)
                : ListView(children: [
                    for (final row in customers)
                      ListTile(
                        leading: CircleAvatar(
                            child: row.visited
                                ? const Icon(Icons.check)
                                : Text(row.visitOrder == null ? '–' : '${row.visitOrder}')),
                        title: Text(row.customer.name),
                        subtitle: row.customer.status == 'pending_approval'
                            ? Text(s.awaitingApproval)
                            : (row.customer.address == null ? null : Text(row.customer.address!)),
                        trailing: row.balance == 0 ? null : Text('${s.owes} ${money(row.balance)}'),
                        onTap: () => push<void>(context, CustomerPage(c, row.customer.id)),
                      ),
                  ])),
      ),
    ]);
  }
}

typedef _Data = ({FieldCustomer row, LocalVisit? visit, List<Activity> activity, List<LocalCustomerHistoryData> history});

class CustomerPage extends StatelessWidget {
  const CustomerPage(this.controller, this.customerId, {super.key});
  final RepController controller;
  final String customerId;

  Future<_Data> _load() async {
    final field = controller.field;
    return (
      row: (await field.customers()).singleWhere((c) => c.customer.id == customerId),
      visit: await field.openVisit(),
      activity: await field.activity(customerId: customerId),
      history: await (field.db.select(field.db.localCustomerHistory)
            ..where((h) => h.customerId.equals(customerId)))
          .get(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    Future<void> open(Widget screen) async {
      if (await push<Object>(context, screen) != null) controller.changed();
    }

    String kind(String type) => switch (type) {
          'opening' => s.openingBalance,
          'invoice' => s.invoiceWord,
          'collection' => s.collection,
          'return_credit' => s.returnWord,
          _ => type,
        };

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Live<_Data>(controller, load: _load, builder: (context, data) {
          final customer = data.row.customer;
          final visiting = data.visit?.customerId == customerId;
          return ListView(padding: const EdgeInsets.all(Space.m), children: [
            Text(customer.name, style: Theme.of(context).textTheme.headlineSmall),
            if (customer.phone != null) Text(ltr(customer.phone!)),
            if (customer.address != null) Text(customer.address!),
            const SizedBox(height: Space.s),
            Text('${s.balance}: ${money(data.row.balance)}', style: Theme.of(context).textTheme.titleLarge),
            Text('${s.creditLimit}: ${money(customer.creditLimit)}'),
            if (customer.status == 'pending_approval')
              StatusBadge(label: s.awaitingApproval, tone: StatusTone.warning),
            if (data.row.visited) StatusBadge(label: s.visited, tone: StatusTone.success),
            const SizedBox(height: Space.m),
            if (visiting)
              OutlinedButton.icon(
                  onPressed: () => open(CheckOutForm(controller, data.visit!.id)),
                  icon: const Icon(Icons.logout),
                  label: Text(s.checkOut))
            else
              OutlinedButton.icon(
                  onPressed: data.visit != null
                      ? null
                      : () async {
                          await controller.field.checkIn(customerId);
                          controller.changed();
                        },
                  icon: const Icon(Icons.login),
                  label: Text(s.checkIn)),
            const SizedBox(height: Space.s),
            FilledButton.icon(
                onPressed: () async {
                  final id = await push<Object>(context, SaleScreen(controller, customer));
                  if (id is! String) return;
                  controller.changed();
                  if (context.mounted) await push<void>(context, ReceiptScreen(controller, id));
                },
                icon: const Icon(Icons.point_of_sale),
                label: Text(s.sell)),
            const SizedBox(height: Space.s),
            Row(children: [
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => open(CollectForm(controller, customerId)),
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(s.collect))),
              const SizedBox(width: Space.s),
              Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => open(ReturnForm(controller, customerId)),
                      icon: const Icon(Icons.assignment_return_outlined),
                      label: Text(s.returnGoods))),
            ]),
            const SizedBox(height: Space.l),
            Text(s.history, style: Theme.of(context).textTheme.titleMedium),
            if (data.activity.isEmpty && data.history.isEmpty) Text(s.noRecords),
            for (final record in data.activity) ActivityTile(controller, record),
            for (final row in data.history)
              ListTile(
                title: Text(kind(row.kind)),
                subtitle: Text(dateTime(row.occurredAt)),
                trailing: Text(money(row.amount)),
              ),
          ]);
        }),
      ),
    );
  }
}
