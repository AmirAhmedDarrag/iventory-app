/// The desktop's side of synchronisation: stores what phones submit.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:khazanti_domain/khazanti_domain.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'accounts.dart';
import 'audit.dart';
import 'desktop_database.dart';
import 'field.dart' show Place;
import 'inventory.dart';

/// Who is submitting, taken from the authenticated session.
typedef Submitter = ({String deviceId, String representativeId, String userId});

/// One operation, already checked against the device's signature.
typedef SubmittedOperation = ({
  String opId,
  int deviceSeq,
  String? tripId,
  String type,
  int schemaVersion,
  int createdAt,
  String payload,
  String payloadSha256,
  Uint8List signature,
});

/// `received`, `duplicate`, `tampered_duplicate` or `rejected_transport` with a code.
typedef Acknowledgment = ({String result, String? code});

typedef IncomingOperation = ({
  SyncOperation operation,
  String representative,
  String deviceCode,
  Map<String, Object?> payload,
  String? problem,
  int attachments,
  int attachmentsComplete,
});

/// Where the representative was when they recorded it. Null when an older phone
/// sent it, or when it is not a place on earth.
Place? placeOf(Map<String, Object?> payload) => switch (payload['location']) {
      {'latitude': final num latitude, 'longitude': final num longitude}
          when latitude.abs() <= 90 && longitude.abs() <= 180 =>
        (
          latitude: latitude.toDouble(),
          longitude: longitude.toDouble(),
          accuracy: switch (payload['location']) {
            {'accuracy': final num metres} when metres >= 0 && metres.isFinite => metres.toDouble(),
            _ => 0,
          },
          at: switch (payload['location']) {
            {'at': final int at} => at,
            _ => 0,
          },
          mock: switch (payload['location']) {
            {'mock': true} => true,
            _ => false,
          },
        ),
      _ => null,
    };

typedef AttachmentState = ({int received, bool complete});

class Inbox {
  Inbox(this.db, this.audit, this.inventory, {required this.attachments, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DesktopDatabase db;
  final AuditTrail audit;
  final Inventory inventory;

  /// Where photos received from phones are kept.
  final Directory attachments;
  final DateTime Function() _clock;

  int get _now => _clock().toUtc().millisecondsSinceEpoch;

  static const types = {
    'sales_invoice',
    'collection',
    'customer_return',
    'expense',
    'visit',
    'customer_request',
    'load_confirmation',
    'settlement',
    'clarification_reply',
  };
  static const maxAttachmentBytes = 8 * 1024 * 1024;

  static const _received = (result: 'received', code: null);
  static Acknowledgment _rejected(String code) => (result: 'rejected_transport', code: code);
  static final _safeId = RegExp(r'^[0-9a-zA-Z-]{1,64}$');

  /// Durable when this returns: the answer is only given after the commit.
  Future<Acknowledgment> accept(Submitter from, SubmittedOperation op) => db.transaction(() async {
        final existing =
            await (db.select(db.syncOperations)..where((o) => o.opId.equals(op.opId))).getSingleOrNull();
        if (existing != null) {
          if (existing.payloadSha256 == op.payloadSha256 && existing.deviceId == from.deviceId) {
            return (result: 'duplicate', code: null);
          }
          await audit.record('security.tampered_duplicate', deviceId: from.deviceId, entity: 'operation', entityId: op.opId);
          return (result: 'tampered_duplicate', code: null);
        }
        if (!types.contains(op.type)) return _rejected('unknown_type');
        if (op.schemaVersion != 1) return _rejected('unsupported_version');
        final Object? payload;
        try {
          payload = jsonDecode(op.payload);
        } on FormatException {
          return _rejected('malformed');
        }
        if (!_safeId.hasMatch(op.opId) || payload is! Map<String, Object?>) return _rejected('malformed');
        final reused = await (db.select(db.syncOperations)
              ..where((o) => o.deviceId.equals(from.deviceId) & o.deviceSeq.equals(op.deviceSeq)))
            .getSingleOrNull();
        if (reused != null) return _rejected('sequence_reused');
        final declared = _declared(payload);
        if (declared == null) return _rejected('malformed');

        final trip = op.tripId == null
            ? null
            : await (db.select(db.trips)
                  ..where((t) => t.id.equals(op.tripId!) & t.representativeId.equals(from.representativeId)))
                .getSingleOrNull();
        await db.into(db.syncOperations).insert(SyncOperationsCompanion.insert(
            opId: op.opId,
            deviceId: from.deviceId,
            representativeId: from.representativeId,
            tripId: Value(trip?.id),
            deviceSeq: op.deviceSeq,
            type: op.type,
            schemaVersion: op.schemaVersion,
            deviceCreatedAt: op.createdAt,
            receivedAt: _now,
            payload: op.payload,
            payloadSha256: op.payloadSha256,
            signature: op.signature,
            state: 'received',
            stateChangedAt: _now));
        for (final file in declared) {
          await db.into(db.syncAttachments).insert(
              SyncAttachmentsCompanion.insert(
                  id: file.id,
                  opId: op.opId,
                  kind: file.kind,
                  sha256: file.sha256,
                  sizeBytes: file.size,
                  status: 'expected'),
              mode: InsertMode.insertOrIgnore);
        }

        // The goods and the paperwork exist already, so a problem is never a
        // refusal: the operation is kept and marked for a person to resolve.
        final problem = await _apply(from, op, payload, trip?.id);
        if (op.type == 'sales_invoice' && payload['preparedId'] is String) {
          // The first to say so delivered it, also when the goods are in dispute.
          await db.customStatement(
              "UPDATE prepared_invoices SET status = 'delivered', op_id = ?1, updated_at = ?2 "
              'WHERE id = ?3 AND op_id IS NULL AND customer_id = ?4 '
              'AND trip_id IN (SELECT id FROM trips WHERE representative_id = ?5)',
              [op.opId, _now, payload['preparedId'], payload['customerId'], from.representativeId]);
        }
        if (problem != null) {
          await (db.update(db.syncOperations)..where((o) => o.opId.equals(op.opId)))
              .write(SyncOperationsCompanion(state: const Value('conflict'), stateChangedAt: Value(_now)));
          await db.into(db.syncErrors).insert(SyncErrorsCompanion.insert(
              id: const Uuid().v7(), deviceId: Value(from.deviceId), opId: Value(op.opId), code: problem, occurredAt: _now));
        }
        await db.customStatement(
            'UPDATE registered_devices SET last_sync_at = ?, last_device_seq = max(last_device_seq, ?) WHERE id = ?',
            [_now, op.deviceSeq, from.deviceId]);
        await audit.record('sync.received',
            userId: from.userId, deviceId: from.deviceId, entity: 'operation', entityId: op.opId);
        return _received;
      });

  static List<({String id, String kind, String sha256, int size})>? _declared(Map<String, Object?> payload) {
    final list = payload['attachments'] ?? const <Object?>[];
    if (list is! List<Object?> || list.length > 10) return null;
    final result = <({String id, String kind, String sha256, int size})>[];
    for (final item in list) {
      if (item case {'id': final String id, 'kind': final String kind, 'sha256': final String hash, 'size': final int size}
          when _safeId.hasMatch(id) && size > 0 && size <= maxAttachmentBytes) {
        result.add((id: id, kind: kind, sha256: hash, size: size));
      } else {
        return null;
      }
    }
    return result;
  }

  /// What physically happened is recorded on receipt. Money is not posted
  /// until approval. Returns why it could not be recorded.
  Future<String?> _apply(
      Submitter from, SubmittedOperation op, Map<String, Object?> payload, String? tripId) async {
    final actor = Actor(userId: from.userId, role: Role.representative, displayName: '');
    switch (op.type) {
      case 'clarification_reply':
        await _reply(from, payload);
      case 'sales_invoice':
      case 'customer_return':
        final sale = op.type == 'sales_invoice';
        final customerId = payload['customerId'] ?? payload['customer_id'];
        final items = payload['items'];
        if (customerId is! String || items is! List<Object?> || items.isEmpty) return 'malformed_items';
        if (await (db.select(db.customers)..where((c) => c.id.equals(customerId))).getSingleOrNull() == null) {
          return 'unknown_customer';
        }
        final lines = <({String product, String batch, int quantity})>[];
        final needed = <String, int>{};
        for (final item in items) {
          if (item
              case {'product_id': final String product, 'batch_id': final String batch, 'base_qty': final int quantity}
              when quantity > 0) {
            final known = await (db.select(db.batches)
                  ..where((b) => b.id.equals(batch) & b.productId.equals(product)))
                .getSingleOrNull();
            if (known == null) return 'unknown_batch';
            lines.add((product: product, batch: batch, quantity: quantity));
            needed[batch] = (needed[batch] ?? 0) + quantity;
          } else {
            return 'malformed_items';
          }
        }
        if (sale) {
          for (final MapEntry(key: batch, value: quantity) in needed.entries) {
            if (await inventory.heldByRepresentative(from.representativeId, batch) < quantity) {
              return 'insufficient_stock';
            }
          }
        }
        for (final line in lines) {
          await inventory.fieldMovement(actor,
              sale: sale,
              representativeId: from.representativeId,
              customerId: customerId,
              productId: line.product,
              batchId: line.batch,
              quantity: line.quantity,
              sourceId: op.opId);
        }
      case 'customer_request':
        if (payload case {'id': final String id, 'name': final String name}
            when _safeId.hasMatch(id) && name.trim().isNotEmpty) {
          if (await (db.select(db.customers)..where((c) => c.id.equals(id))).getSingleOrNull() != null) {
            return 'duplicate_customer';
          }
          await db.into(db.customers).insert(CustomersCompanion.insert(
              id: id,
              code: await _customerCode(),
              name: name.trim(),
              phone: Value(payload['phone'] as String?),
              representativeId: Value(from.representativeId),
              status: 'pending_approval',
              createdAt: _now,
              updatedAt: _now));
          if (payload['address'] case final String address) {
            await db.into(db.customerAddresses).insert(CustomerAddressesCompanion.insert(
                id: const Uuid().v7(), customerId: id, address: address, isPrimary: const Value(1)));
          }
        } else {
          return 'malformed_customer';
        }
      case 'visit':
        if (payload
            case {
              'id': final String id,
              'customer_id': final String customerId,
              'checked_in_at': final int checkedIn,
              'outcome': final String outcome
            } when const {'sale', 'no_sale', 'closed', 'not_visited'}.contains(outcome)) {
          if (await (db.select(db.customers)..where((c) => c.id.equals(customerId))).getSingleOrNull() == null) {
            return 'unknown_customer';
          }
          await db.into(db.customerVisits).insert(
              CustomerVisitsCompanion.insert(
                  id: id,
                  opId: Value(op.opId),
                  customerId: customerId,
                  representativeId: from.representativeId,
                  tripId: Value(tripId),
                  checkedInAt: checkedIn,
                  checkedOutAt: Value(payload['checked_out_at'] as int?),
                  outcome: outcome,
                  latitude: Value(placeOf(payload)?.latitude),
                  longitude: Value(placeOf(payload)?.longitude),
                  reason: Value(payload['reason'] as String?),
                  note: Value(payload['note'] as String?)),
              mode: InsertMode.insertOrIgnore);
        } else {
          return 'malformed_visit';
        }
    }
    return null;
  }

  /// Tries again to record the goods of an operation that was in conflict,
  /// after what prevented it was put right. Returns the problem if it remains.
  Future<String?> reapply(String opId) => db.transaction(() async {
        final op = await (db.select(db.syncOperations)..where((o) => o.opId.equals(opId))).getSingle();
        if (op.state != 'conflict') return null;
        final rep = await (db.select(db.representatives)..where((r) => r.id.equals(op.representativeId)))
            .getSingle();
        final problem = await _apply(
            (deviceId: op.deviceId, representativeId: rep.id, userId: rep.userId),
            (
              opId: op.opId,
              deviceSeq: op.deviceSeq,
              tripId: op.tripId,
              type: op.type,
              schemaVersion: op.schemaVersion,
              createdAt: op.deviceCreatedAt,
              payload: op.payload,
              payloadSha256: op.payloadSha256,
              signature: op.signature,
            ),
            jsonDecode(op.payload) as Map<String, Object?>,
            op.tripId);
        if (problem == null) {
          await (db.update(db.syncOperations)..where((o) => o.opId.equals(opId)))
              .write(SyncOperationsCompanion(state: const Value('received'), stateChangedAt: Value(_now)));
        }
        return problem;
      });

  /// The representative's answer puts the operation back under review. An
  /// answer to something no longer waiting for one is only kept.
  Future<void> _reply(Submitter from, Map<String, Object?> payload) async {
    if (payload case {'opId': final String opId, 'text': final String text}) {
      final original = await (db.select(db.syncOperations)
            ..where((o) =>
                o.opId.equals(opId) &
                o.representativeId.equals(from.representativeId) &
                o.state.equals('clarification')))
          .getSingleOrNull();
      if (original == null) return;
      final request =
          await (db.select(db.approvalRequests)..where((r) => r.opId.equals(opId))).getSingle();
      await db.into(db.approvalActions).insert(ApprovalActionsCompanion.insert(
          id: const Uuid().v7(),
          requestId: request.id,
          action: 'clarify',
          reason: Value(text),
          userId: from.userId,
          actedAt: _now));
      await (db.update(db.approvalRequests)..where((r) => r.id.equals(request.id)))
          .write(const ApprovalRequestsCompanion(status: Value('open')));
      await (db.update(db.syncOperations)..where((o) => o.opId.equals(opId)))
          .write(SyncOperationsCompanion(state: const Value('under_review'), stateChangedAt: Value(_now)));
    }
  }

  Future<String> _customerCode() async {
    final row = await (db.select(db.documentSequences)..where((s) => s.name.equals('customer'))).getSingleOrNull();
    final value = row?.nextValue ?? 1;
    await db
        .into(db.documentSequences)
        .insertOnConflictUpdate(DocumentSequencesCompanion.insert(name: 'customer', nextValue: value + 1));
    return 'CUS-${value.toString().padLeft(6, '0')}';
  }

  // ---------------------------------------------------------------- Attachments

  File _file(String id) => File(p.join(attachments.path, id));

  /// The photos of an operation that arrived whole.
  Future<List<File>> photos(String opId) async => [
        for (final row in await (db.select(db.syncAttachments)
              ..where((a) => a.opId.equals(opId) & a.status.equals('complete')))
            .get())
          // A phone's copy says there are photos, which stay on the computer.
          if (_file(row.id) case final file when file.existsSync()) file
      ];

  /// Null unless this device declared the attachment in an operation.
  Future<SyncAttachment?> _attachment(String deviceId, String id) async {
    final query = db.select(db.syncAttachments).join([
      innerJoin(db.syncOperations, db.syncOperations.opId.equalsExp(db.syncAttachments.opId)),
    ])
      ..where(db.syncAttachments.id.equals(id) & db.syncOperations.deviceId.equals(deviceId));
    return (await query.getSingleOrNull())?.readTable(db.syncAttachments);
  }

  Future<AttachmentState?> attachmentState(String deviceId, String id) async {
    final row = await _attachment(deviceId, id);
    if (row == null) return null;
    return (received: row.receivedBytes, complete: row.status == 'complete');
  }

  /// Appends a chunk that starts at [offset]. A chunk at the wrong place is
  /// ignored and the answer says where to continue.
  Future<AttachmentState?> writeChunk(String deviceId, String id, int offset, List<int> bytes) async {
    final row = await _attachment(deviceId, id);
    if (row == null) return null;
    final have = (received: row.receivedBytes, complete: row.status == 'complete');
    if (have.complete || offset != row.receivedBytes || offset + bytes.length > row.sizeBytes) return have;
    await attachments.create(recursive: true);
    final file = _file(id);
    final handle = await file.open(mode: offset == 0 ? FileMode.write : FileMode.append);
    try {
      // Drops anything left by an attempt whose answer was never stored.
      await handle.truncate(offset);
      await handle.setPosition(offset);
      await handle.writeFrom(bytes);
      await handle.flush();
    } finally {
      await handle.close();
    }
    var received = offset + bytes.length;
    var status = 'partial';
    if (received == row.sizeBytes) {
      if (sha256.convert(await file.readAsBytes()).toString() == row.sha256) {
        status = 'complete';
      } else {
        // Damaged on the way: start again.
        await file.delete();
        received = 0;
        status = 'corrupt';
      }
    }
    await (db.update(db.syncAttachments)..where((a) => a.id.equals(id))).write(SyncAttachmentsCompanion(
        receivedBytes: Value(received), status: Value(status), path: Value(file.path)));
    return (received: received, complete: status == 'complete');
  }

  // ---------------------------------------------------------------- Reading

  Future<List<IncomingOperation>> incoming({int limit = 200, String? type, String? tripId}) async {
    final rows = await db.customSelect(
        'SELECT o.op_id, u.display_name, d.device_code, '
        '(SELECT code FROM sync_errors e WHERE e.op_id = o.op_id ORDER BY occurred_at DESC LIMIT 1) AS problem, '
        '(SELECT count(*) FROM sync_attachments a WHERE a.op_id = o.op_id) AS files, '
        "(SELECT count(*) FROM sync_attachments a WHERE a.op_id = o.op_id AND a.status = 'complete') AS complete "
        'FROM sync_operations o JOIN registered_devices d ON d.id = o.device_id '
        'JOIN representatives r ON r.id = o.representative_id JOIN users u ON u.id = r.user_id '
        'WHERE (?1 IS NULL OR o.type = ?1) AND (?2 IS NULL OR o.trip_id = ?2) '
        'ORDER BY o.received_at DESC, o.device_seq DESC LIMIT ?3',
        variables: [Variable<String>(type), Variable<String>(tripId), Variable(limit)]).get();
    final result = <IncomingOperation>[];
    for (final row in rows) {
      final operation = await (db.select(db.syncOperations)
            ..where((o) => o.opId.equals(row.read<String>('op_id'))))
          .getSingle();
      result.add((
        operation: operation,
        representative: row.read<String>('display_name'),
        deviceCode: row.read<String>('device_code'),
        payload: jsonDecode(operation.payload) as Map<String, Object?>,
        problem: row.read<String?>('problem'),
        attachments: row.read<int>('files'),
        attachmentsComplete: row.read<int>('complete'),
      ));
    }
    return result;
  }
}
