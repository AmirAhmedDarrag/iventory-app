import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';

import 'accounts.dart';
import 'desktop_database.dart';
import 'parties.dart';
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

/// [balance] is the whole account: what they owe, less than zero when it is
/// owed to them.
typedef CustomerSummary = ({Customer customer, String? address, int balance});

/// Two records that seem to be the same person; [gone] can become [kept].
typedef Twins = ({Customer kept, Customer gone});

class CustomerBook extends Repository {
  CustomerBook(super.db, super.audit, {super.clock});

  Future<String> save(Actor actor, CustomerInput input, {String? id}) =>
      change(actor, Permission.customersManage, () async {
        final name = Repository.need(input.name, 'name');
        Repository.atLeast(input.creditLimit, 0, 'creditLimit');
        final existing =
            id == null ? null : await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingle();
        final customerId = id ?? newId('customer');
        final code = Repository.optional(input.code);
        if (existing == null && code != null) {
          // Those belong to the sequence, which would run into them later.
          if (RegExp(r'^CUS-([a-z]\d+[a-z]?-)?\d+$', caseSensitive: false).hasMatch(code)) {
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
          // The same person, where goods are received from them.
          await (db.update(db.suppliers)..where((x) => x.id.equals(customerId)))
              .write(SuppliersCompanion(name: row.name, phone: row.phone, updatedAt: Value(now)));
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
        await (db.update(db.suppliers)..where((x) => x.id.equals(customerId)))
            .write(SuppliersCompanion(archivedAt: Value(status == 'archived' ? now : null), updatedAt: Value(now)));
        await log(actor, 'customer.$status', 'customer', customerId);
      });

  /// What a phone of an earlier version asked for; everyone is a customer now.
  Future<void> addSupplierAsCustomer(Actor actor, String supplierId) =>
      change(actor, Permission.customersManage, () => asCustomer(actor, supplierId));

  /// Deletes a customer nothing was ever done with; otherwise archives them.
  Future<Removal> remove(Actor actor, String id) => change(actor, Permission.customersManage, () async {
        final bought = await (db.select(db.suppliers)..where((x) => x.id.equals(id))).getSingleOrNull();
        final gone = !await phonesOut() &&
            (bought?.openingBalance ?? 0) == 0 &&
            await deleteUnused(() async {
              await (db.delete(db.customerAddresses)..where((a) => a.customerId.equals(id))).go();
              await (db.delete(db.customerPrices)..where((p) => p.customerId.equals(id))).go();
              await (db.delete(db.routeCustomers)..where((r) => r.customerId.equals(id))).go();
              await (db.delete(db.stockAccounts)..where((a) => a.customerId.equals(id) | a.supplierId.equals(id))).go();
              await (db.delete(db.suppliers)..where((x) => x.id.equals(id))).go();
              await (db.delete(db.customers)..where((c) => c.id.equals(id))).go();
            });
        if (!gone) {
          await setStatus(actor, id, 'archived');
          return Removal.archived;
        }
        await log(actor, 'customer.deleted', 'customer', id);
        return Removal.deleted;
      });

  Future<List<CustomerSummary>> list({String search = '', bool includeArchived = false}) async {
    final like = '%${search.trim()}%';
    final rows = await db.customSelect(
      '''
SELECT c.id, a.address, b.balance
FROM customers c
LEFT JOIN customer_addresses a ON a.customer_id = c.id AND a.is_primary = 1
JOIN ($accountBalancesSql) b ON b.customer_id = c.id
WHERE (?2 OR c.status <> 'archived') AND (c.name LIKE ?1 OR c.code LIKE ?1 OR ifnull(c.phone, '') LIKE ?1)
ORDER BY c.name''',
      variables: [Variable.withString(like), Variable.withBool(includeArchived)],
    ).get();
    final byId = {for (final c in await db.select(db.customers).get()) c.id: c};
    return [
      for (final r in rows)
        (
          customer: byId[r.read<String>('id')]!,
          address: r.read<String?>('address'),
          balance: r.read<int>('balance'),
        )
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

  /// The opening balance with its later corrections; null when none was entered.
  Future<int?> openingBalance(String customerId) async {
    final row = await db.customSelect(
        'SELECT sum(amount) AS n FROM customer_account_transactions '
        "WHERE customer_id = ? AND source_type IN ('opening', 'opening_change')",
        variables: [Variable.withString(customerId)]).getSingle();
    return row.read<int?>('n');
  }

  /// Enters the opening balance or corrects it to [amount]. The account keeps
  /// what was entered first, and the difference as an entry of its own.
  Future<void> changeOpeningBalance(Actor actor, String customerId, int amount) =>
      change(actor, Permission.financeManage, () async {
        final old = await openingBalance(customerId);
        if (old == null) return setOpeningBalance(actor, customerId, amount);
        if (old == amount) return;
        await db.into(db.customerAccountTransactions).insert(CustomerAccountTransactionsCompanion.insert(
            id: newId(),
            customerId: customerId,
            amount: amount - old,
            type: 'adjustment',
            sourceType: 'opening_change',
            sourceId: newId(),
            postedAt: now,
            postedBy: actor.userId));
        await log(actor, 'customer.opening_changed', 'customer', customerId, {'from': old, 'to': amount});
      });

  /// What stood in the whole account before the system: the opening balance,
  /// less what was owed to them then for goods. Null when neither was entered.
  Future<int?> accountOpening(String customerId) async {
    final sold = await openingBalance(customerId);
    final bought = await (db.select(db.suppliers)..where((x) => x.id.equals(customerId))).getSingleOrNull();
    final owed = bought?.openingBalance ?? 0;
    return sold == null && owed == 0 ? null : (sold ?? 0) - owed;
  }

  /// Makes [accountOpening] what [amount] says.
  Future<void> changeAccountOpening(Actor actor, String customerId, int amount) =>
      change(actor, Permission.financeManage, () async {
        final old = await accountOpening(customerId) ?? 0;
        if (old == amount) return;
        await changeOpeningBalance(actor, customerId, (await openingBalance(customerId) ?? 0) + amount - old);
      });

  // ---------------------------------------------------------------- One person entered twice

  /// Nothing of a customer hangs on them, only goods received, so that all of it
  /// can go over to another.
  static const _movable = '''
NOT EXISTS (SELECT 1 FROM customer_account_transactions WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM sales_invoices WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM returns WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM collections WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM vouchers WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM prepared_invoices WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM customer_visits WHERE customer_id = c.id)
AND NOT EXISTS (SELECT 1 FROM trip_customers WHERE customer_id = c.id)''';

  /// Goods were received from them. Those of two people cannot be joined.
  static const _bought = '''
EXISTS (SELECT 1 FROM stock_accounts a JOIN inventory_movements m ON a.id IN (m.from_account_id, m.to_account_id)
  WHERE a.supplier_id = c.id)''';

  Future<({bool movable, bool bought})> _state(String id) async {
    final r = await db.customSelect('SELECT $_movable AS movable, $_bought AS bought FROM customers c WHERE c.id = ?',
        variables: [Variable.withString(id)]).getSingleOrNull();
    if (r == null) throw const RecordException(RecordError.notFound, 'missing');
    return (movable: r.read<int>('movable') == 1, bought: r.read<int>('bought') == 1);
  }

  /// Which of two can become the other, if either can.
  Future<Twins?> twins(String a, String b) async {
    if (a == b) return null;
    final x = await _state(a), y = await _state(b);
    final all = {
      for (final c in await (db.select(db.customers)..where((c) => c.id.isIn([a, b]))).get()) c.id: c
    };
    if (x.bought && y.bought) return null;
    if (y.movable) return (kept: all[a]!, gone: all[b]!);
    if (x.movable) return (kept: all[b]!, gone: all[a]!);
    return null;
  }

  /// Those with the same name or telephone, however it was written, where the
  /// two can become one.
  Future<List<Twins>> duplicates() async {
    final all = await (db.select(db.customers)
          ..where((c) => c.status.isIn(const ['active', 'blocked']))
          ..orderBy([(c) => OrderingTerm.asc(c.createdAt), (c) => OrderingTerm.asc(c.code)]))
        .get();
    final first = <String, Customer>{}, found = <Twins>[], seen = <String>{};
    for (final c in all) {
      for (final key in {looseName(c.name), _digits(c.phone), _digits(c.phone2)}) {
        if (key.isEmpty) continue;
        final other = first.putIfAbsent(key, () => c);
        if (other.id == c.id || seen.contains(c.id) || seen.contains(other.id)) continue;
        if (await twins(other.id, c.id) case final both?) {
          found.add(both);
          seen.addAll([c.id, other.id]);
        }
      }
    }
    return found;
  }

  static String _digits(String? phone) {
    final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
    return digits.length < 7 ? '' : digits;
  }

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

/// A name without the ways of writing it that differ from one hand to another.
String looseName(String name) => name
    .toLowerCase()
    .replaceAll(RegExp('[\u064b-\u0652\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll('ة', 'ه')
    .split(RegExp(r'[^a-z0-9ء-ي٠-٩]+'))
    .map((w) => w.length > 4 && w.startsWith('ال') ? w.substring(2) : w)
    .join();
