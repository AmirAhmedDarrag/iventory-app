import 'package:flutter/material.dart';
import 'package:khazanti_data/khazanti_data.dart';
import 'package:khazanti_design_system/khazanti_design_system.dart';
import 'package:khazanti_l10n/khazanti_l10n.dart';

import '../rep_controller.dart';
import 'common.dart';
import 'forms.dart';
import 'receipt.dart';
import 'records.dart';
import 'sale.dart';

class CustomersTab extends StatefulWidget {
  const CustomersTab(this.controller, {super.key});
  final RepController controller;

  @override
  State<CustomersTab> createState() => _CustomersState();
}

class _CustomersState extends State<CustomersTab> {
  var _search = '';

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = widget.controller;
    Future<void> add() async {
      if (await push<Object>(context, CustomerForm(c)) != null) c.changed();
    }

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(Space.m),
        child: Row(children: [
          Expanded(
            child: SearchField(
                label: s.searchCustomers,
                clearTooltip: s.clearSearch,
                onChanged: (v) => setState(() => _search = v)),
          ),
          const SizedBox(width: Space.s),
          IconButton.filledTonal(
              tooltip: s.newCustomer, onPressed: add, icon: const Icon(Icons.person_add_alt)),
        ]),
      ),
      Expanded(
        child: Live<List<FieldCustomer>>(c, key: ValueKey(_search),
            load: () => c.field.customers(search: _search),
            builder: (context, customers) => customers.isEmpty
                ? _search.isEmpty
                    ? EmptyState(
                        icon: Icons.storefront_outlined,
                        message: s.noCustomers,
                        action: FilledButton(onPressed: add, child: Text(s.newCustomer)))
                    : EmptyState(icon: Icons.search_off, message: s.noMatches, hint: s.noMatchesHint)
                : Material(
                    color: context.k.surface,
                    child: ListView.separated(
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: customers.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, i) {
                          final row = customers[i];
                          return FigureRow(
                            leading: _Stop(row),
                            title: row.customer.name,
                            subtitle: row.customer.status == 'pending_approval'
                                ? Text(s.awaitingApproval, style: TextStyle(color: context.k.warn.ink))
                                : row.hasInvoice
                                ? Text(s.officeInvoiceReady,
                                    style: TextStyle(color: context.k.action, fontWeight: FontWeight.w600))
                                : (row.customer.address == null ? null : Text(row.customer.address!)),
                            // A payment ahead is money the business owes back, not a debt below zero.
                            label: row.balance < 0 ? s.inCredit : s.owes,
                            figure: row.balance == 0 ? null : money(row.balance.abs()),
                            onTap: () => push<void>(context, CustomerPage(c, row.customer.id)),
                          );
                        }),
                  )),
      ),
    ]);
  }
}

/// The customer's place on today's round, or a tick once visited.
class _Stop extends StatelessWidget {
  const _Stop(this.row);
  final FieldCustomer row;

  @override
  Widget build(BuildContext context) {
    final k = context.k;
    final (:ink, :ground) = row.visited ? k.good : (ink: k.text, ground: k.sunken);
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: ground, borderRadius: bowlRadius(14)),
      child: row.visited
          ? Icon(Icons.check, color: ink, semanticLabel: Strings.of(context).visited)
          : row.visitOrder == null
              ? Icon(Icons.storefront_outlined, size: IconSize.normal, color: k.muted)
              : Text('${row.visitOrder}', style: context.type.titleSmall),
    );
  }
}

typedef _Data = ({FieldCustomer row, List<OfficeInvoice> office, LocalVisit? visit, List<Activity> activity, List<LocalCustomerHistoryData> history});

class CustomerPage extends StatelessWidget {
  const CustomerPage(this.controller, this.customerId, {super.key});
  final RepController controller;
  final String customerId;

  Future<_Data> _load() async {
    final field = controller.field;
    return (
      row: (await field.customers()).singleWhere((c) => c.customer.id == customerId),
      office: await field.prepared(customerId: customerId),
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
      final result = await push<Object>(context, screen);
      if (result == null) return;
      controller.changed();
      // A collection hands the customer its paper at once.
      if (screen is CollectForm && result is String && context.mounted) {
        final made = (await controller.field.activity(customerId: customerId)).where((a) => a.id == result).firstOrNull;
        if (made != null && context.mounted) await push<void>(context, DocumentScreen(controller, made));
      }
    }

    Future<void> sell(LocalCustomer customer, [OfficeInvoice? office]) async {
      final id = await push<Object>(context, SaleScreen(controller, customer, office: office));
      if (id is! String) return;
      controller.changed();
      if (context.mounted) await push<void>(context, ReceiptScreen(controller, id));
    }

    String kind(String type) => switch (type) {
          'opening' => s.openingBalance,
          'invoice' => s.invoiceWord,
          'collection' => s.collection,
          'return_credit' => s.returnWord,
          _ => type,
        };

    return Live<_Data>(controller, load: _load, builder: (context, data) {
      final customer = data.row.customer;
      final visiting = data.visit?.customerId == customerId;
      final k = context.k;
      return Scaffold(
        appBar: AppBar(title: Text(customer.name)),
        body: ListView(padding: const EdgeInsets.all(Space.m), children: [
          InkPanel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Figure(
                  label: data.row.balance < 0 ? s.customerCredit : s.balance,
                  value: money(data.row.balance.abs()),
                  large: true),
              const SizedBox(height: Space.s),
              Text('${s.creditLimit}: ${money(customer.creditLimit)}',
                  style: context.type.bodyMedium!.copyWith(color: k.onPanelMuted)),
            ]),
          ),
          const SizedBox(height: Space.sm),
          for (final office in data.office) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(Space.m),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(s.officeInvoiceReady, style: context.type.labelMedium),
                  const SizedBox(height: Space.xs),
                  Row(children: [
                    Expanded(child: Text(ltr(office.number), style: context.type.titleMedium)),
                    Text(money(office.total), style: context.type.titleLarge),
                  ]),
                  const SizedBox(height: Space.sm),
                  OutlinedButton.icon(
                      onPressed: () => push<void>(context, PreparedPaperScreen(controller, office)),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: Text(s.viewInvoicePdf)),
                  const SizedBox(height: Space.xs),
                  FilledButton.icon(
                      onPressed: () => sell(customer, office),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: Text(s.deliverInvoice)),
                ]),
              ),
            ),
            const SizedBox(height: Space.sm),
          ],
          if (customer.status == 'pending_approval') ...[
            NoticeBar('${s.awaitingApproval}. ${s.newCustomerHint}', tone: StatusTone.warning),
            const SizedBox(height: Space.sm),
          ],
          if (customer.phone != null) FactRow(s.phone, ltr(customer.phone!)),
          if (customer.address != null) FactRow(s.address, customer.address!),
          const SizedBox(height: Space.sm),
          if (visiting)
            OutlinedButton.icon(
                onPressed: () => open(CheckOutForm(controller, data.visit!.id)),
                icon: const Icon(Icons.logout),
                label: Text(s.checkOut))
          else ...[
            OutlinedButton.icon(
                onPressed: data.visit != null
                    ? null
                    : () async {
                        await controller.field.checkIn(customerId);
                        controller.changed();
                      },
                icon: const Icon(Icons.login),
                label: Text(s.checkIn)),
            if (data.visit != null)
              Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(s.visitElsewhere, style: context.type.bodySmall)),
          ],
          if (data.row.visited) ...[
            const SizedBox(height: Space.s),
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: StatusBadge(label: s.visited, tone: StatusTone.success)),
          ],
          const SizedBox(height: Space.l),
          Text(s.history, style: context.type.titleMedium),
          const SizedBox(height: Space.s),
          if (data.activity.isEmpty && data.history.isEmpty)
            Text(s.noRecords, style: TextStyle(color: k.muted))
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(children: [
                for (final (i, entry) in <Widget>[
                  for (final record in data.activity) ActivityTile(controller, record),
                  for (final row in data.history)
                    ListTile(
                      title: Text(kind(row.kind)),
                      subtitle: Text(dateTime(row.occurredAt)),
                      trailing: Text(money(row.amount), style: context.type.titleSmall),
                    ),
                ].indexed) ...[if (i > 0) const Divider(), entry],
              ]),
            ),
        ]),
        bottomNavigationBar: ActionBar(children: [
          FilledButton.icon(
              onPressed: () => sell(customer),
              icon: const Icon(Icons.point_of_sale),
              label: Text(s.sell)),
          const SizedBox(height: Space.s),
          Row(children: [
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => open(CollectForm(controller, data.row)),
                    icon: const Icon(Icons.payments_outlined),
                    label: Text(s.collect))),
            const SizedBox(width: Space.s),
            Expanded(
                child: OutlinedButton.icon(
                    onPressed: () => open(ReturnForm(controller, customerId)),
                    icon: const Icon(Icons.assignment_return_outlined),
                    label: Text(s.returnGoods))),
          ]),
        ]),
      );
    });
  }
}
