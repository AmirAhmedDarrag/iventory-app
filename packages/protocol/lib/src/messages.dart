import 'dart:convert';

const protocolVersion = 1;
const apiPrefix = '/api/v1';
const defaultPort = 8743;
const serviceType = '_khazanti._tcp';

/// Error codes of docs/API_DOCUMENTATION.md, plus two that only the client raises.
abstract final class ApiErrorCode {
  static const invalidRequest = 'invalid_request';
  static const unauthenticated = 'unauthenticated';
  static const deviceNotAuthorized = 'device_not_authorized';
  static const notFound = 'not_found';
  static const payloadTooLarge = 'payload_too_large';
  static const unsupportedVersion = 'unsupported_version';
  static const rateLimited = 'rate_limited';
  static const internal = 'internal';

  static const unreachable = 'unreachable';
  static const untrustedServer = 'untrusted_server';
}

/// The content of the pairing QR code shown by the desktop.
class PairingOffer {
  const PairingOffer(
      {required this.hosts, required this.port, required this.fingerprint, required this.token, this.office = false});

  factory PairingOffer.parse(String text) {
    final Object? json = jsonDecode(text.trim());
    if (json
        case {'v': protocolVersion, 'h': final List<Object?> hosts, 'p': final int port, 'f': final String f, 't': final String t}
        when hosts.isNotEmpty && port > 0 && port < 65536 && RegExp(r'^[0-9a-f]{64}$').hasMatch(f)) {
      return PairingOffer(
          hosts: hosts.cast<String>(), port: port, fingerprint: f, token: t, office: (json as Map)['k'] == _officeKind);
    }
    throw const FormatException('Not a pairing code');
  }

  final List<String> hosts;
  final int port;

  /// SHA-256 of the desktop's certificate, in hex. The only thing the phone trusts.
  final String fingerprint;
  final String token;

  /// For the phone of an office user, not of a representative. The two use
  /// different applications, and neither may use the other's code.
  final bool office;
  static const _officeKind = 'office';

  String encode() => jsonEncode({
        'v': protocolVersion,
        'h': hosts,
        'p': port,
        'f': fingerprint,
        't': token,
        if (office) 'k': _officeKind,
      });
}

/// Short form of a certificate fingerprint for people to compare by eye.
String shortFingerprint(String fingerprint) => [
      for (var i = 0; i < 16; i += 4) fingerprint.substring(i, i + 4).toUpperCase()
    ].join(' ');

/// Answers to `/sync/copy`: what identifies the copy, and when it was read.
const copyMarkHeader = 'x-copy-mark';
const copyTimeHeader = 'x-copy-time';

/// [representativeId] and [representativeCode] are empty for an office user,
/// whose name is then in [representativeName].
class ServerHello {
  const ServerHello(
      {required this.userId,
      required this.representativeId,
      required this.serverEpoch,
      required this.serverTime,
      required this.deviceStatus,
      required this.representativeName,
      required this.representativeCode,
      required this.deviceCode});

  factory ServerHello.fromJson(Map<String, Object?> json) => ServerHello(
        userId: json['userId']! as String,
        representativeId: json['representativeId']! as String,
        serverEpoch: json['serverEpoch']! as String,
        serverTime: DateTime.fromMillisecondsSinceEpoch(json['serverTime']! as int, isUtc: true),
        deviceStatus: json['deviceStatus']! as String,
        representativeName: json['representativeName']! as String,
        representativeCode: json['representativeCode']! as String,
        deviceCode: json['deviceCode']! as String,
      );

  final String userId;
  final String representativeId;
  final String serverEpoch;
  final DateTime serverTime;
  final String deviceStatus;
  final String representativeName;
  final String representativeCode;
  final String deviceCode;

  Map<String, Object?> toJson() => {
        'protocol': protocolVersion,
        'userId': userId,
        'representativeId': representativeId,
        'serverEpoch': serverEpoch,
        'serverTime': serverTime.millisecondsSinceEpoch,
        'deviceStatus': deviceStatus,
        'representativeName': representativeName,
        'representativeCode': representativeCode,
        'deviceCode': deviceCode,
      };
}

const maxOperationsPerBatch = 100;

/// Fewer, because each entry of an office user is carried out before the answer.
const maxEntriesPerBatch = 20;

/// How many entries a phone may ask after at once.
const maxEntriesAsked = 200;
const maxBatchBytes = 1024 * 1024;
const attachmentChunkBytes = 256 * 1024;

/// One outbox row as it travels. The payload is base64 so the hashed bytes are
/// exactly the stored bytes.
class WireOperation {
  const WireOperation(
      {required this.opId,
      required this.deviceSeq,
      required this.tripId,
      required this.type,
      required this.schemaVersion,
      required this.createdAt,
      required this.payload,
      required this.payloadSha256,
      required this.signature});

  final String opId;
  final int deviceSeq;
  final String? tripId;
  final String type;
  final int schemaVersion;
  final int createdAt;
  final String payload;
  final String payloadSha256;
  final List<int> signature;

  Map<String, Object?> toJson() => {
        'opId': opId,
        'deviceSeq': deviceSeq,
        'tripId': tripId,
        'type': type,
        'schemaVersion': schemaVersion,
        'createdAt': createdAt,
        'payload': base64.encode(utf8.encode(payload)),
        'payloadSha256': payloadSha256,
        'signature': base64.encode(signature),
      };

  /// Null when the shape or an encoding is wrong.
  static WireOperation? tryParse(Object? json) {
    if (json
        case {
          'opId': final String opId,
          'deviceSeq': final int deviceSeq,
          'tripId': final String? tripId,
          'type': final String type,
          'schemaVersion': final int schemaVersion,
          'createdAt': final int createdAt,
          'payload': final String payload,
          'payloadSha256': final String hash,
          'signature': final String signature
        }) {
      try {
        return WireOperation(
            opId: opId,
            deviceSeq: deviceSeq,
            tripId: tripId,
            type: type,
            schemaVersion: schemaVersion,
            createdAt: createdAt,
            payload: utf8.decode(base64.decode(payload)),
            payloadSha256: hash,
            signature: base64.decode(signature));
      } on FormatException {
        return null;
      }
    }
    return null;
  }
}

typedef OperationResult = ({String opId, String result, String? code});

/// What became of something an office user entered: [reason] is what whoever
/// rejected it wrote.
typedef EntryResult = ({String opId, String result, String? code, String? reason});
