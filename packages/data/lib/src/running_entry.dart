import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

/// An entry from a phone names something it may not, or lacks something.
class MalformedEntry implements Exception {
  const MalformedEntry([this.what = '']);
  final String what;
  @override
  String toString() => 'MalformedEntry($what)';
}

/// The record was changed by somebody else after the phone last saw it, in the
/// very [fields] that the entry changes too.
class EntryConflict implements Exception {
  const EntryConflict(this.fields);
  final List<String> fields;
  @override
  String toString() => 'EntryConflict(${fields.join(', ')})';
}

/// How an entry stands. On a phone it waits until the desktop has answered.
abstract final class EntryState {
  static const waiting = 'waiting', accepted = 'accepted', refused = 'refused';

  /// It is on the desktop, for somebody to approve.
  static const held = 'held';

  /// Why something was refused for good: by who decides, or by who entered it.
  static const rejected = 'rejected', withdrawn = 'withdrawn';
  static const ended = {rejected, withdrawn};
}

/// Entries that somebody has to decide: those that wait for approval, and those
/// that could not be carried out. A phone's own have no device.
const entriesToDecide = "device_id <> '' AND (state = 'held' "
    "OR state = 'refused' AND ifnull(code, '') NOT IN ('rejected', 'withdrawn') "
    "AND type NOT LIKE 'entry.%' AND type NOT LIKE 'field.%' AND type NOT LIKE '%.approve' AND type NOT LIKE '%.reject')";

/// Whether [kind] decides on something else. One that came too late concerns
/// nobody but whoever sent it.
bool isDecision(String kind) =>
    kind.startsWith('entry.') || kind.startsWith('field.') || kind.endsWith('.approve') || kind.endsWith('.reject');

/// What an office user entered on a phone, while it is carried out: there, and
/// again on the desktop. Both give it the same ids and numbers, because what is
/// entered next names what this one made.
class RunningEntry {
  RunningEntry({required this.opId, required this.at, this.deviceId, this.series, Map<String, List<String>>? numbers})
      : numbers = numbers ?? {},
        _left = {for (final e in (numbers ?? const {}).entries) e.key: [...e.value]};

  final String opId;

  /// When it was entered, by the phone's clock.
  final int at;

  /// On the desktop, the phone it came from.
  final String? deviceId;

  /// On the phone, what sets its numbers apart from everyone else's.
  final String? series;

  /// Those its papers were given on the phone, by sequence, in order.
  final Map<String, List<String>> numbers;
  final Map<String, List<String>> _left;
  final _made = <String, int>{};

  static RunningEntry? get current => Zone.current[RunningEntry] as RunningEntry?;

  Future<T> run<T>(Future<T> Function() body) => runZoned(body, zoneValues: {RunningEntry: this});

  /// The id of the [name] this entry makes, in the form of the program's others:
  /// the time first, and in place of chance the entry itself.
  String id(String name) {
    final count = _made.update(name, (n) => n + 1, ifAbsent: () => 0);
    final bytes = sha256.convert(utf8.encode(jsonEncode([opId, name, count]))).bytes.sublist(0, 16);
    for (var i = 0; i < 6; i++) {
      bytes[i] = (at ~/ (1 << (8 * (5 - i)))) & 0xff;
    }
    bytes[6] = 0x70 | bytes[6] & 0x0f;
    bytes[8] = 0x80 | bytes[8] & 0x3f;
    final hex = [for (final b in bytes) b.toRadixString(16).padLeft(2, '0')].join();
    return [
      hex.substring(0, 8), hex.substring(8, 12), hex.substring(12, 16), hex.substring(16, 20), hex.substring(20) //
    ].join('-');
  }

  /// The next number the phone gave in [sequence], if there is one left.
  String? given(String sequence, String prefix) {
    final left = _left[sequence];
    if (left == null || left.isEmpty) return null;
    final number = left.removeAt(0);
    if (!number.startsWith('$prefix-')) throw const MalformedEntry('number');
    return number;
  }

  void drew(String sequence, String number) => (numbers[sequence] ??= []).add(number);
}
