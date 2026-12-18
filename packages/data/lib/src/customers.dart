import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'records.dart';

class CustomerInput {
  const CustomerInput(
      {required this.name,
      this.code,
      this.category,
      this.phone,
      this.phone2,
      this.address,
      this.latitude,
      this.longitude,
      this.representativeId,
      this.creditLimit = 0});
  final String name;

  /// A new customer's own code; without one the next CUS number is given.
  final String? code;
  final String? category;
  final String? phone;
  final String? phone2;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? representativeId;
  final int creditLimit;
}

typedef CustomerSummary = ({Customer customer, String? address, int balance});

class CustomerBook extends Repository {
  CustomerBook(super.db, super.audit, {super.clock});

  Future<String> save(Actor actor, CustomerInput input, {String? id}) =>
      change(actor, Permission.customersManage, () async {
        final name = Repository.need(input.name, 'name');
        Repository.atLeast(input.creditLimit, 0, 'creditLimit');
        final existing =
            id == null ? null : await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingle();
        final customerId = id ?? newId();
        final code = Repository.optional(input.code);
        if (existing == null && code != null) {
          // Those belong to the sequence, which would run into them later.
          if (RegExp(r'^CUS-\d+$', caseSensitive: false).hasMatch(code)) {
            throw const RecordException(RecordError.invalid, 'code');
          }
          final taken = await (db.select(db.customers)..where((c) => c.code.equals(code))).getSingleOrNull();
          if (taken != null) throw const RecordException(RecordError.duplicate, 'code');
        }
        final row = CustomersCompanion(
          id: Value(customerId),
          code: Value(existing?.code ?? code ?? await nextNumber('customer', 'CUS')),
          name: Value(name),
          category: Value(Repository.optional(input.category)),
          phone: Value(Repository.optional(input.phone)),
          phone2: Value(Repository.optional(input.phone2)),
          representativeId: Value(input.representativeId),
          creditLimit: Value(input.creditLimit),
          status: Value(existing?.status ?? 'active'),
          createdAt: Value(existing?.createdAt ?? now),
          updatedAt: Value(now),
        );
        if (existing == null) {
          await db.into(db.customers).insert(row);
        } else {
          await (db.update(db.customers)..where((c) => c.id.equals(customerId))).write(row);
        }
        await (db.delete(db.customerAddresses)
              ..where((a) => a.customerId.equals(customerId) & a.isPrimary.equals(1)))
            .go();
        final address = Repository.optional(input.address);
        if (address != null) {
          await db.into(db.customerAddresses).insert(CustomerAddressesCompanion.insert(
              id: newId(),
              customerId: customerId,
              address: address,
              latitude: Value(input.latitude),
              longitude: Value(input.longitude),
              isPrimary: const Value(1)));
        }
        await log(actor, existing == null ? 'customer.created' : 'customer.updated', 'customer', customerId);
        return customerId;
      });

  Future<void> setStatus(Actor actor, String customerId, String status) =>
      change(actor, Permission.customersManage, () async {
        if (!const ['active', 'blocked', 'archived'].contains(status)) {
          throw const RecordException(RecordError.invalid, 'status');
        }
        await (db.update(db.customers)..where((c) => c.id.equals(customerId)))
            .write(CustomersCompanion(status: Value(status), updatedAt: Value(now)));
        await log(actor, 'customer.$status', 'customer', customerId);
      });

  Future<List<CustomerSummary>> list({String search = '', bool includeArchived = false}) async {
    final like = '%${search.trim()}%';
    final rows = await db.customSelect(
      '''
SELECT c.id, a.address, ifnull(b.balance, 0) AS balance
FROM customers c
LEFT JOIN customer_addresses a ON a.customer_id = c.id AND a.is_primary = 1
LEFT JOIN customer_balances b ON b.customer_id = c.id
WHERE (?2 OR c.status <> 'archived') AND (c.name LIKE ?1 OR c.code LIKE ?1 OR ifnull(c.phone, '') LIKE ?1)
ORDER BY c.name''',
      variables: [Variable.withString(like), Variable.withBool(includeArchived)],
    ).get();
    final byId = {for (final c in await db.select(db.customers).get()) c.id: c};
    return [
      for (final r in rows)
        (customer: byId[r.read<String>('id')]!, address: r.read<String?>('address'), balance: r.read<int>('balance'))
    ];
  }

  /// What the customer already owed when the system was introduced.
  Future<void> setOpeningBalance(Actor actor, String customerId, int amount) =>
      change(actor, Permission.financeManage, () async {
        if (amount == 0) throw const RecordException(RecordError.invalid, 'amount');
        final existing = await (db.select(db.customerAccountTransactions)
              ..where((t) => t.customerId.equals(customerId) & t.type.equals('opening')))
            .get();
        if (existing.isNotEmpty) throw const RecordException(RecordError.duplicate, 'opening');
        await db.into(db.customerAccountTransactions).insert(CustomerAccountTransactionsCompanion.insert(
            id: newId(),
            customerId: customerId,
            amount: amount,
            type: 'opening',
            sourceType: 'opening',
            sourceId: customerId,
            postedAt: now,
            postedBy: actor.userId));
        await log(actor, 'customer.opening_balance', 'customer', customerId, {'amount': amount});
      });

  Future<List<CustomerAccountTransaction>> statement(String customerId) =>
      (db.select(db.customerAccountTransactions)
            ..where((t) => t.customerId.equals(customerId))
            ..orderBy([(t) => OrderingTerm.asc(t.postedAt), (t) => OrderingTerm.asc(t.id)]))
          .get();

  /// Commercial settings of a representative.
  Future<void> setRepresentativeTerms(Actor actor, String representativeId,
          {required String? warehouseId,
          required int maxDiscountBp,
          required bool mayOverridePrice,
          required bool maySellOnCredit,
          required int? salesTarget,
          required int? collectionTarget}) =>
      change(actor, Permission.usersManage, () async {
        Repository.atLeast(maxDiscountBp, 0, 'discount');
        if (maxDiscountBp > 10000) throw const RecordException(RecordError.invalid, 'discount');
        await (db.update(db.representatives)..where((r) => r.id.equals(representativeId))).write(
            RepresentativesCompanion(
                warehouseId: Value(warehouseId),
                maxDiscountBp: Value(maxDiscountBp),
                mayOverridePrice: Value(mayOverridePrice ? 1 : 0),
                maySellOnCredit: Value(maySellOnCredit ? 1 : 0),
                salesTarget: Value(salesTarget),
                collectionTarget: Value(collectionTarget),
                updatedAt: Value(now)));
        await log(actor, 'representative.terms', 'representative', representativeId);
      });
}
