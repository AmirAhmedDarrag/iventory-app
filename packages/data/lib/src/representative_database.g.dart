// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'representative_database.dart';

// ignore_for_file: type=lint
class LocalUser extends Table with TableInfo<LocalUser, LocalUserData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalUser(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _representativeIdMeta = const VerificationMeta(
    'representativeId',
  );
  late final GeneratedColumn<String> representativeId = GeneratedColumn<String>(
    'representative_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _offlineVerifierMeta = const VerificationMeta(
    'offlineVerifier',
  );
  late final GeneratedColumn<String> offlineVerifier = GeneratedColumn<String>(
    'offline_verifier',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _permissionsJsonMeta = const VerificationMeta(
    'permissionsJson',
  );
  late final GeneratedColumn<String> permissionsJson = GeneratedColumn<String>(
    'permissions_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _maxDiscountBpMeta = const VerificationMeta(
    'maxDiscountBp',
  );
  late final GeneratedColumn<int> maxDiscountBp = GeneratedColumn<int>(
    'max_discount_bp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _mayOverridePriceMeta = const VerificationMeta(
    'mayOverridePrice',
  );
  late final GeneratedColumn<int> mayOverridePrice = GeneratedColumn<int>(
    'may_override_price',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _maySellOnCreditMeta = const VerificationMeta(
    'maySellOnCredit',
  );
  late final GeneratedColumn<int> maySellOnCredit = GeneratedColumn<int>(
    'may_sell_on_credit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _serverCheckedAtMeta = const VerificationMeta(
    'serverCheckedAt',
  );
  late final GeneratedColumn<int> serverCheckedAt = GeneratedColumn<int>(
    'server_checked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    userId,
    representativeId,
    username,
    displayName,
    offlineVerifier,
    permissionsJson,
    maxDiscountBp,
    mayOverridePrice,
    maySellOnCredit,
    serverCheckedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_user';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalUserData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('representative_id')) {
      context.handle(
        _representativeIdMeta,
        representativeId.isAcceptableOrUnknown(
          data['representative_id']!,
          _representativeIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_representativeIdMeta);
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_displayNameMeta);
    }
    if (data.containsKey('offline_verifier')) {
      context.handle(
        _offlineVerifierMeta,
        offlineVerifier.isAcceptableOrUnknown(
          data['offline_verifier']!,
          _offlineVerifierMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_offlineVerifierMeta);
    }
    if (data.containsKey('permissions_json')) {
      context.handle(
        _permissionsJsonMeta,
        permissionsJson.isAcceptableOrUnknown(
          data['permissions_json']!,
          _permissionsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_permissionsJsonMeta);
    }
    if (data.containsKey('max_discount_bp')) {
      context.handle(
        _maxDiscountBpMeta,
        maxDiscountBp.isAcceptableOrUnknown(
          data['max_discount_bp']!,
          _maxDiscountBpMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxDiscountBpMeta);
    }
    if (data.containsKey('may_override_price')) {
      context.handle(
        _mayOverridePriceMeta,
        mayOverridePrice.isAcceptableOrUnknown(
          data['may_override_price']!,
          _mayOverridePriceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_mayOverridePriceMeta);
    }
    if (data.containsKey('may_sell_on_credit')) {
      context.handle(
        _maySellOnCreditMeta,
        maySellOnCredit.isAcceptableOrUnknown(
          data['may_sell_on_credit']!,
          _maySellOnCreditMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maySellOnCreditMeta);
    }
    if (data.containsKey('server_checked_at')) {
      context.handle(
        _serverCheckedAtMeta,
        serverCheckedAt.isAcceptableOrUnknown(
          data['server_checked_at']!,
          _serverCheckedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverCheckedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {userId};
  @override
  LocalUserData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalUserData(
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      representativeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}representative_id'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      offlineVerifier: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}offline_verifier'],
      )!,
      permissionsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}permissions_json'],
      )!,
      maxDiscountBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_discount_bp'],
      )!,
      mayOverridePrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}may_override_price'],
      )!,
      maySellOnCredit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}may_sell_on_credit'],
      )!,
      serverCheckedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}server_checked_at'],
      )!,
    );
  }

  @override
  LocalUser createAlias(String alias) {
    return LocalUser(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalUserData extends DataClass implements Insertable<LocalUserData> {
  final String userId;
  final String representativeId;
  final String username;
  final String displayName;
  final String offlineVerifier;
  final String permissionsJson;
  final int maxDiscountBp;
  final int mayOverridePrice;
  final int maySellOnCredit;
  final int serverCheckedAt;
  const LocalUserData({
    required this.userId,
    required this.representativeId,
    required this.username,
    required this.displayName,
    required this.offlineVerifier,
    required this.permissionsJson,
    required this.maxDiscountBp,
    required this.mayOverridePrice,
    required this.maySellOnCredit,
    required this.serverCheckedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['user_id'] = Variable<String>(userId);
    map['representative_id'] = Variable<String>(representativeId);
    map['username'] = Variable<String>(username);
    map['display_name'] = Variable<String>(displayName);
    map['offline_verifier'] = Variable<String>(offlineVerifier);
    map['permissions_json'] = Variable<String>(permissionsJson);
    map['max_discount_bp'] = Variable<int>(maxDiscountBp);
    map['may_override_price'] = Variable<int>(mayOverridePrice);
    map['may_sell_on_credit'] = Variable<int>(maySellOnCredit);
    map['server_checked_at'] = Variable<int>(serverCheckedAt);
    return map;
  }

  LocalUserCompanion toCompanion(bool nullToAbsent) {
    return LocalUserCompanion(
      userId: Value(userId),
      representativeId: Value(representativeId),
      username: Value(username),
      displayName: Value(displayName),
      offlineVerifier: Value(offlineVerifier),
      permissionsJson: Value(permissionsJson),
      maxDiscountBp: Value(maxDiscountBp),
      mayOverridePrice: Value(mayOverridePrice),
      maySellOnCredit: Value(maySellOnCredit),
      serverCheckedAt: Value(serverCheckedAt),
    );
  }

  factory LocalUserData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalUserData(
      userId: serializer.fromJson<String>(json['user_id']),
      representativeId: serializer.fromJson<String>(json['representative_id']),
      username: serializer.fromJson<String>(json['username']),
      displayName: serializer.fromJson<String>(json['display_name']),
      offlineVerifier: serializer.fromJson<String>(json['offline_verifier']),
      permissionsJson: serializer.fromJson<String>(json['permissions_json']),
      maxDiscountBp: serializer.fromJson<int>(json['max_discount_bp']),
      mayOverridePrice: serializer.fromJson<int>(json['may_override_price']),
      maySellOnCredit: serializer.fromJson<int>(json['may_sell_on_credit']),
      serverCheckedAt: serializer.fromJson<int>(json['server_checked_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'user_id': serializer.toJson<String>(userId),
      'representative_id': serializer.toJson<String>(representativeId),
      'username': serializer.toJson<String>(username),
      'display_name': serializer.toJson<String>(displayName),
      'offline_verifier': serializer.toJson<String>(offlineVerifier),
      'permissions_json': serializer.toJson<String>(permissionsJson),
      'max_discount_bp': serializer.toJson<int>(maxDiscountBp),
      'may_override_price': serializer.toJson<int>(mayOverridePrice),
      'may_sell_on_credit': serializer.toJson<int>(maySellOnCredit),
      'server_checked_at': serializer.toJson<int>(serverCheckedAt),
    };
  }

  LocalUserData copyWith({
    String? userId,
    String? representativeId,
    String? username,
    String? displayName,
    String? offlineVerifier,
    String? permissionsJson,
    int? maxDiscountBp,
    int? mayOverridePrice,
    int? maySellOnCredit,
    int? serverCheckedAt,
  }) => LocalUserData(
    userId: userId ?? this.userId,
    representativeId: representativeId ?? this.representativeId,
    username: username ?? this.username,
    displayName: displayName ?? this.displayName,
    offlineVerifier: offlineVerifier ?? this.offlineVerifier,
    permissionsJson: permissionsJson ?? this.permissionsJson,
    maxDiscountBp: maxDiscountBp ?? this.maxDiscountBp,
    mayOverridePrice: mayOverridePrice ?? this.mayOverridePrice,
    maySellOnCredit: maySellOnCredit ?? this.maySellOnCredit,
    serverCheckedAt: serverCheckedAt ?? this.serverCheckedAt,
  );
  LocalUserData copyWithCompanion(LocalUserCompanion data) {
    return LocalUserData(
      userId: data.userId.present ? data.userId.value : this.userId,
      representativeId: data.representativeId.present
          ? data.representativeId.value
          : this.representativeId,
      username: data.username.present ? data.username.value : this.username,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      offlineVerifier: data.offlineVerifier.present
          ? data.offlineVerifier.value
          : this.offlineVerifier,
      permissionsJson: data.permissionsJson.present
          ? data.permissionsJson.value
          : this.permissionsJson,
      maxDiscountBp: data.maxDiscountBp.present
          ? data.maxDiscountBp.value
          : this.maxDiscountBp,
      mayOverridePrice: data.mayOverridePrice.present
          ? data.mayOverridePrice.value
          : this.mayOverridePrice,
      maySellOnCredit: data.maySellOnCredit.present
          ? data.maySellOnCredit.value
          : this.maySellOnCredit,
      serverCheckedAt: data.serverCheckedAt.present
          ? data.serverCheckedAt.value
          : this.serverCheckedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalUserData(')
          ..write('userId: $userId, ')
          ..write('representativeId: $representativeId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('offlineVerifier: $offlineVerifier, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('maxDiscountBp: $maxDiscountBp, ')
          ..write('mayOverridePrice: $mayOverridePrice, ')
          ..write('maySellOnCredit: $maySellOnCredit, ')
          ..write('serverCheckedAt: $serverCheckedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    userId,
    representativeId,
    username,
    displayName,
    offlineVerifier,
    permissionsJson,
    maxDiscountBp,
    mayOverridePrice,
    maySellOnCredit,
    serverCheckedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalUserData &&
          other.userId == this.userId &&
          other.representativeId == this.representativeId &&
          other.username == this.username &&
          other.displayName == this.displayName &&
          other.offlineVerifier == this.offlineVerifier &&
          other.permissionsJson == this.permissionsJson &&
          other.maxDiscountBp == this.maxDiscountBp &&
          other.mayOverridePrice == this.mayOverridePrice &&
          other.maySellOnCredit == this.maySellOnCredit &&
          other.serverCheckedAt == this.serverCheckedAt);
}

class LocalUserCompanion extends UpdateCompanion<LocalUserData> {
  final Value<String> userId;
  final Value<String> representativeId;
  final Value<String> username;
  final Value<String> displayName;
  final Value<String> offlineVerifier;
  final Value<String> permissionsJson;
  final Value<int> maxDiscountBp;
  final Value<int> mayOverridePrice;
  final Value<int> maySellOnCredit;
  final Value<int> serverCheckedAt;
  final Value<int> rowid;
  const LocalUserCompanion({
    this.userId = const Value.absent(),
    this.representativeId = const Value.absent(),
    this.username = const Value.absent(),
    this.displayName = const Value.absent(),
    this.offlineVerifier = const Value.absent(),
    this.permissionsJson = const Value.absent(),
    this.maxDiscountBp = const Value.absent(),
    this.mayOverridePrice = const Value.absent(),
    this.maySellOnCredit = const Value.absent(),
    this.serverCheckedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalUserCompanion.insert({
    required String userId,
    required String representativeId,
    required String username,
    required String displayName,
    required String offlineVerifier,
    required String permissionsJson,
    required int maxDiscountBp,
    required int mayOverridePrice,
    required int maySellOnCredit,
    required int serverCheckedAt,
    this.rowid = const Value.absent(),
  }) : userId = Value(userId),
       representativeId = Value(representativeId),
       username = Value(username),
       displayName = Value(displayName),
       offlineVerifier = Value(offlineVerifier),
       permissionsJson = Value(permissionsJson),
       maxDiscountBp = Value(maxDiscountBp),
       mayOverridePrice = Value(mayOverridePrice),
       maySellOnCredit = Value(maySellOnCredit),
       serverCheckedAt = Value(serverCheckedAt);
  static Insertable<LocalUserData> custom({
    Expression<String>? userId,
    Expression<String>? representativeId,
    Expression<String>? username,
    Expression<String>? displayName,
    Expression<String>? offlineVerifier,
    Expression<String>? permissionsJson,
    Expression<int>? maxDiscountBp,
    Expression<int>? mayOverridePrice,
    Expression<int>? maySellOnCredit,
    Expression<int>? serverCheckedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (userId != null) 'user_id': userId,
      if (representativeId != null) 'representative_id': representativeId,
      if (username != null) 'username': username,
      if (displayName != null) 'display_name': displayName,
      if (offlineVerifier != null) 'offline_verifier': offlineVerifier,
      if (permissionsJson != null) 'permissions_json': permissionsJson,
      if (maxDiscountBp != null) 'max_discount_bp': maxDiscountBp,
      if (mayOverridePrice != null) 'may_override_price': mayOverridePrice,
      if (maySellOnCredit != null) 'may_sell_on_credit': maySellOnCredit,
      if (serverCheckedAt != null) 'server_checked_at': serverCheckedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalUserCompanion copyWith({
    Value<String>? userId,
    Value<String>? representativeId,
    Value<String>? username,
    Value<String>? displayName,
    Value<String>? offlineVerifier,
    Value<String>? permissionsJson,
    Value<int>? maxDiscountBp,
    Value<int>? mayOverridePrice,
    Value<int>? maySellOnCredit,
    Value<int>? serverCheckedAt,
    Value<int>? rowid,
  }) {
    return LocalUserCompanion(
      userId: userId ?? this.userId,
      representativeId: representativeId ?? this.representativeId,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      offlineVerifier: offlineVerifier ?? this.offlineVerifier,
      permissionsJson: permissionsJson ?? this.permissionsJson,
      maxDiscountBp: maxDiscountBp ?? this.maxDiscountBp,
      mayOverridePrice: mayOverridePrice ?? this.mayOverridePrice,
      maySellOnCredit: maySellOnCredit ?? this.maySellOnCredit,
      serverCheckedAt: serverCheckedAt ?? this.serverCheckedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (representativeId.present) {
      map['representative_id'] = Variable<String>(representativeId.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (offlineVerifier.present) {
      map['offline_verifier'] = Variable<String>(offlineVerifier.value);
    }
    if (permissionsJson.present) {
      map['permissions_json'] = Variable<String>(permissionsJson.value);
    }
    if (maxDiscountBp.present) {
      map['max_discount_bp'] = Variable<int>(maxDiscountBp.value);
    }
    if (mayOverridePrice.present) {
      map['may_override_price'] = Variable<int>(mayOverridePrice.value);
    }
    if (maySellOnCredit.present) {
      map['may_sell_on_credit'] = Variable<int>(maySellOnCredit.value);
    }
    if (serverCheckedAt.present) {
      map['server_checked_at'] = Variable<int>(serverCheckedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalUserCompanion(')
          ..write('userId: $userId, ')
          ..write('representativeId: $representativeId, ')
          ..write('username: $username, ')
          ..write('displayName: $displayName, ')
          ..write('offlineVerifier: $offlineVerifier, ')
          ..write('permissionsJson: $permissionsJson, ')
          ..write('maxDiscountBp: $maxDiscountBp, ')
          ..write('mayOverridePrice: $mayOverridePrice, ')
          ..write('maySellOnCredit: $maySellOnCredit, ')
          ..write('serverCheckedAt: $serverCheckedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalSettings extends Table with TableInfo<LocalSettings, LocalSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalSettings(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  LocalSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSetting(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  LocalSettings createAlias(String alias) {
    return LocalSettings(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalSetting extends DataClass implements Insertable<LocalSetting> {
  final String key;
  final String value;
  const LocalSetting({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  LocalSettingsCompanion toCompanion(bool nullToAbsent) {
    return LocalSettingsCompanion(key: Value(key), value: Value(value));
  }

  factory LocalSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSetting(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  LocalSetting copyWith({String? key, String? value}) =>
      LocalSetting(key: key ?? this.key, value: value ?? this.value);
  LocalSetting copyWithCompanion(LocalSettingsCompanion data) {
    return LocalSetting(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSetting(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSetting &&
          other.key == this.key &&
          other.value == this.value);
}

class LocalSettingsCompanion extends UpdateCompanion<LocalSetting> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const LocalSettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<LocalSetting> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return LocalSettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCategories extends Table
    with TableInfo<LocalCategories, LocalCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCategories(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _nameArMeta = const VerificationMeta('nameAr');
  late final GeneratedColumn<String> nameAr = GeneratedColumn<String>(
    'name_ar',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nameEnMeta = const VerificationMeta('nameEn');
  late final GeneratedColumn<String> nameEn = GeneratedColumn<String>(
    'name_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [id, parentId, nameAr, nameEn];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('name_ar')) {
      context.handle(
        _nameArMeta,
        nameAr.isAcceptableOrUnknown(data['name_ar']!, _nameArMeta),
      );
    } else if (isInserting) {
      context.missing(_nameArMeta);
    }
    if (data.containsKey('name_en')) {
      context.handle(
        _nameEnMeta,
        nameEn.isAcceptableOrUnknown(data['name_en']!, _nameEnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      nameAr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_ar'],
      )!,
      nameEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_en'],
      ),
    );
  }

  @override
  LocalCategories createAlias(String alias) {
    return LocalCategories(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalCategory extends DataClass implements Insertable<LocalCategory> {
  final String id;
  final String? parentId;
  final String nameAr;
  final String? nameEn;
  const LocalCategory({
    required this.id,
    this.parentId,
    required this.nameAr,
    this.nameEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['name_ar'] = Variable<String>(nameAr);
    if (!nullToAbsent || nameEn != null) {
      map['name_en'] = Variable<String>(nameEn);
    }
    return map;
  }

  LocalCategoriesCompanion toCompanion(bool nullToAbsent) {
    return LocalCategoriesCompanion(
      id: Value(id),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      nameAr: Value(nameAr),
      nameEn: nameEn == null && nullToAbsent
          ? const Value.absent()
          : Value(nameEn),
    );
  }

  factory LocalCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCategory(
      id: serializer.fromJson<String>(json['id']),
      parentId: serializer.fromJson<String?>(json['parent_id']),
      nameAr: serializer.fromJson<String>(json['name_ar']),
      nameEn: serializer.fromJson<String?>(json['name_en']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parent_id': serializer.toJson<String?>(parentId),
      'name_ar': serializer.toJson<String>(nameAr),
      'name_en': serializer.toJson<String?>(nameEn),
    };
  }

  LocalCategory copyWith({
    String? id,
    Value<String?> parentId = const Value.absent(),
    String? nameAr,
    Value<String?> nameEn = const Value.absent(),
  }) => LocalCategory(
    id: id ?? this.id,
    parentId: parentId.present ? parentId.value : this.parentId,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn.present ? nameEn.value : this.nameEn,
  );
  LocalCategory copyWithCompanion(LocalCategoriesCompanion data) {
    return LocalCategory(
      id: data.id.present ? data.id.value : this.id,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      nameAr: data.nameAr.present ? data.nameAr.value : this.nameAr,
      nameEn: data.nameEn.present ? data.nameEn.value : this.nameEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCategory(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, parentId, nameAr, nameEn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCategory &&
          other.id == this.id &&
          other.parentId == this.parentId &&
          other.nameAr == this.nameAr &&
          other.nameEn == this.nameEn);
}

class LocalCategoriesCompanion extends UpdateCompanion<LocalCategory> {
  final Value<String> id;
  final Value<String?> parentId;
  final Value<String> nameAr;
  final Value<String?> nameEn;
  final Value<int> rowid;
  const LocalCategoriesCompanion({
    this.id = const Value.absent(),
    this.parentId = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.nameEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCategoriesCompanion.insert({
    required String id,
    this.parentId = const Value.absent(),
    required String nameAr,
    this.nameEn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nameAr = Value(nameAr);
  static Insertable<LocalCategory> custom({
    Expression<String>? id,
    Expression<String>? parentId,
    Expression<String>? nameAr,
    Expression<String>? nameEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentId != null) 'parent_id': parentId,
      if (nameAr != null) 'name_ar': nameAr,
      if (nameEn != null) 'name_en': nameEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String?>? parentId,
    Value<String>? nameAr,
    Value<String?>? nameEn,
    Value<int>? rowid,
  }) {
    return LocalCategoriesCompanion(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (nameAr.present) {
      map['name_ar'] = Variable<String>(nameAr.value);
    }
    if (nameEn.present) {
      map['name_en'] = Variable<String>(nameEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalUnits extends Table with TableInfo<LocalUnits, LocalUnit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalUnits(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameArMeta = const VerificationMeta('nameAr');
  late final GeneratedColumn<String> nameAr = GeneratedColumn<String>(
    'name_ar',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nameEnMeta = const VerificationMeta('nameEn');
  late final GeneratedColumn<String> nameEn = GeneratedColumn<String>(
    'name_en',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _symbolMeta = const VerificationMeta('symbol');
  late final GeneratedColumn<String> symbol = GeneratedColumn<String>(
    'symbol',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, nameAr, nameEn, symbol];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_units';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalUnit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name_ar')) {
      context.handle(
        _nameArMeta,
        nameAr.isAcceptableOrUnknown(data['name_ar']!, _nameArMeta),
      );
    } else if (isInserting) {
      context.missing(_nameArMeta);
    }
    if (data.containsKey('name_en')) {
      context.handle(
        _nameEnMeta,
        nameEn.isAcceptableOrUnknown(data['name_en']!, _nameEnMeta),
      );
    } else if (isInserting) {
      context.missing(_nameEnMeta);
    }
    if (data.containsKey('symbol')) {
      context.handle(
        _symbolMeta,
        symbol.isAcceptableOrUnknown(data['symbol']!, _symbolMeta),
      );
    } else if (isInserting) {
      context.missing(_symbolMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalUnit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalUnit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nameAr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_ar'],
      )!,
      nameEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_en'],
      )!,
      symbol: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}symbol'],
      )!,
    );
  }

  @override
  LocalUnits createAlias(String alias) {
    return LocalUnits(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalUnit extends DataClass implements Insertable<LocalUnit> {
  final String id;
  final String nameAr;
  final String nameEn;
  final String symbol;
  const LocalUnit({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.symbol,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name_ar'] = Variable<String>(nameAr);
    map['name_en'] = Variable<String>(nameEn);
    map['symbol'] = Variable<String>(symbol);
    return map;
  }

  LocalUnitsCompanion toCompanion(bool nullToAbsent) {
    return LocalUnitsCompanion(
      id: Value(id),
      nameAr: Value(nameAr),
      nameEn: Value(nameEn),
      symbol: Value(symbol),
    );
  }

  factory LocalUnit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalUnit(
      id: serializer.fromJson<String>(json['id']),
      nameAr: serializer.fromJson<String>(json['name_ar']),
      nameEn: serializer.fromJson<String>(json['name_en']),
      symbol: serializer.fromJson<String>(json['symbol']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name_ar': serializer.toJson<String>(nameAr),
      'name_en': serializer.toJson<String>(nameEn),
      'symbol': serializer.toJson<String>(symbol),
    };
  }

  LocalUnit copyWith({
    String? id,
    String? nameAr,
    String? nameEn,
    String? symbol,
  }) => LocalUnit(
    id: id ?? this.id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn ?? this.nameEn,
    symbol: symbol ?? this.symbol,
  );
  LocalUnit copyWithCompanion(LocalUnitsCompanion data) {
    return LocalUnit(
      id: data.id.present ? data.id.value : this.id,
      nameAr: data.nameAr.present ? data.nameAr.value : this.nameAr,
      nameEn: data.nameEn.present ? data.nameEn.value : this.nameEn,
      symbol: data.symbol.present ? data.symbol.value : this.symbol,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalUnit(')
          ..write('id: $id, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn, ')
          ..write('symbol: $symbol')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nameAr, nameEn, symbol);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalUnit &&
          other.id == this.id &&
          other.nameAr == this.nameAr &&
          other.nameEn == this.nameEn &&
          other.symbol == this.symbol);
}

class LocalUnitsCompanion extends UpdateCompanion<LocalUnit> {
  final Value<String> id;
  final Value<String> nameAr;
  final Value<String> nameEn;
  final Value<String> symbol;
  final Value<int> rowid;
  const LocalUnitsCompanion({
    this.id = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.nameEn = const Value.absent(),
    this.symbol = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalUnitsCompanion.insert({
    required String id,
    required String nameAr,
    required String nameEn,
    required String symbol,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nameAr = Value(nameAr),
       nameEn = Value(nameEn),
       symbol = Value(symbol);
  static Insertable<LocalUnit> custom({
    Expression<String>? id,
    Expression<String>? nameAr,
    Expression<String>? nameEn,
    Expression<String>? symbol,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nameAr != null) 'name_ar': nameAr,
      if (nameEn != null) 'name_en': nameEn,
      if (symbol != null) 'symbol': symbol,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalUnitsCompanion copyWith({
    Value<String>? id,
    Value<String>? nameAr,
    Value<String>? nameEn,
    Value<String>? symbol,
    Value<int>? rowid,
  }) {
    return LocalUnitsCompanion(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      symbol: symbol ?? this.symbol,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nameAr.present) {
      map['name_ar'] = Variable<String>(nameAr.value);
    }
    if (nameEn.present) {
      map['name_en'] = Variable<String>(nameEn.value);
    }
    if (symbol.present) {
      map['symbol'] = Variable<String>(symbol.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalUnitsCompanion(')
          ..write('id: $id, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn, ')
          ..write('symbol: $symbol, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalProducts extends Table with TableInfo<LocalProducts, LocalProduct> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalProducts(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _skuMeta = const VerificationMeta('sku');
  late final GeneratedColumn<String> sku = GeneratedColumn<String>(
    'sku',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nameArMeta = const VerificationMeta('nameAr');
  late final GeneratedColumn<String> nameAr = GeneratedColumn<String>(
    'name_ar',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nameEnMeta = const VerificationMeta('nameEn');
  late final GeneratedColumn<String> nameEn = GeneratedColumn<String>(
    'name_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _baseUnitIdMeta = const VerificationMeta(
    'baseUnitId',
  );
  late final GeneratedColumn<String> baseUnitId = GeneratedColumn<String>(
    'base_unit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _taxRateBpMeta = const VerificationMeta(
    'taxRateBp',
  );
  late final GeneratedColumn<int> taxRateBp = GeneratedColumn<int>(
    'tax_rate_bp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tracksBatchesMeta = const VerificationMeta(
    'tracksBatches',
  );
  late final GeneratedColumn<int> tracksBatches = GeneratedColumn<int>(
    'tracks_batches',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sku,
    nameAr,
    nameEn,
    categoryId,
    baseUnitId,
    taxRateBp,
    tracksBatches,
    status,
    imagePath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_products';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProduct> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('sku')) {
      context.handle(
        _skuMeta,
        sku.isAcceptableOrUnknown(data['sku']!, _skuMeta),
      );
    } else if (isInserting) {
      context.missing(_skuMeta);
    }
    if (data.containsKey('name_ar')) {
      context.handle(
        _nameArMeta,
        nameAr.isAcceptableOrUnknown(data['name_ar']!, _nameArMeta),
      );
    } else if (isInserting) {
      context.missing(_nameArMeta);
    }
    if (data.containsKey('name_en')) {
      context.handle(
        _nameEnMeta,
        nameEn.isAcceptableOrUnknown(data['name_en']!, _nameEnMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('base_unit_id')) {
      context.handle(
        _baseUnitIdMeta,
        baseUnitId.isAcceptableOrUnknown(
          data['base_unit_id']!,
          _baseUnitIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_baseUnitIdMeta);
    }
    if (data.containsKey('tax_rate_bp')) {
      context.handle(
        _taxRateBpMeta,
        taxRateBp.isAcceptableOrUnknown(data['tax_rate_bp']!, _taxRateBpMeta),
      );
    } else if (isInserting) {
      context.missing(_taxRateBpMeta);
    }
    if (data.containsKey('tracks_batches')) {
      context.handle(
        _tracksBatchesMeta,
        tracksBatches.isAcceptableOrUnknown(
          data['tracks_batches']!,
          _tracksBatchesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_tracksBatchesMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProduct map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProduct(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sku: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sku'],
      )!,
      nameAr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_ar'],
      )!,
      nameEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_en'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      ),
      baseUnitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_unit_id'],
      )!,
      taxRateBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_rate_bp'],
      )!,
      tracksBatches: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tracks_batches'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
    );
  }

  @override
  LocalProducts createAlias(String alias) {
    return LocalProducts(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalProduct extends DataClass implements Insertable<LocalProduct> {
  final String id;
  final String sku;
  final String nameAr;
  final String? nameEn;
  final String? categoryId;
  final String baseUnitId;
  final int taxRateBp;
  final int tracksBatches;
  final String status;
  final String? imagePath;
  const LocalProduct({
    required this.id,
    required this.sku,
    required this.nameAr,
    this.nameEn,
    this.categoryId,
    required this.baseUnitId,
    required this.taxRateBp,
    required this.tracksBatches,
    required this.status,
    this.imagePath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['sku'] = Variable<String>(sku);
    map['name_ar'] = Variable<String>(nameAr);
    if (!nullToAbsent || nameEn != null) {
      map['name_en'] = Variable<String>(nameEn);
    }
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<String>(categoryId);
    }
    map['base_unit_id'] = Variable<String>(baseUnitId);
    map['tax_rate_bp'] = Variable<int>(taxRateBp);
    map['tracks_batches'] = Variable<int>(tracksBatches);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    return map;
  }

  LocalProductsCompanion toCompanion(bool nullToAbsent) {
    return LocalProductsCompanion(
      id: Value(id),
      sku: Value(sku),
      nameAr: Value(nameAr),
      nameEn: nameEn == null && nullToAbsent
          ? const Value.absent()
          : Value(nameEn),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      baseUnitId: Value(baseUnitId),
      taxRateBp: Value(taxRateBp),
      tracksBatches: Value(tracksBatches),
      status: Value(status),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
    );
  }

  factory LocalProduct.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProduct(
      id: serializer.fromJson<String>(json['id']),
      sku: serializer.fromJson<String>(json['sku']),
      nameAr: serializer.fromJson<String>(json['name_ar']),
      nameEn: serializer.fromJson<String?>(json['name_en']),
      categoryId: serializer.fromJson<String?>(json['category_id']),
      baseUnitId: serializer.fromJson<String>(json['base_unit_id']),
      taxRateBp: serializer.fromJson<int>(json['tax_rate_bp']),
      tracksBatches: serializer.fromJson<int>(json['tracks_batches']),
      status: serializer.fromJson<String>(json['status']),
      imagePath: serializer.fromJson<String?>(json['image_path']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sku': serializer.toJson<String>(sku),
      'name_ar': serializer.toJson<String>(nameAr),
      'name_en': serializer.toJson<String?>(nameEn),
      'category_id': serializer.toJson<String?>(categoryId),
      'base_unit_id': serializer.toJson<String>(baseUnitId),
      'tax_rate_bp': serializer.toJson<int>(taxRateBp),
      'tracks_batches': serializer.toJson<int>(tracksBatches),
      'status': serializer.toJson<String>(status),
      'image_path': serializer.toJson<String?>(imagePath),
    };
  }

  LocalProduct copyWith({
    String? id,
    String? sku,
    String? nameAr,
    Value<String?> nameEn = const Value.absent(),
    Value<String?> categoryId = const Value.absent(),
    String? baseUnitId,
    int? taxRateBp,
    int? tracksBatches,
    String? status,
    Value<String?> imagePath = const Value.absent(),
  }) => LocalProduct(
    id: id ?? this.id,
    sku: sku ?? this.sku,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn.present ? nameEn.value : this.nameEn,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    baseUnitId: baseUnitId ?? this.baseUnitId,
    taxRateBp: taxRateBp ?? this.taxRateBp,
    tracksBatches: tracksBatches ?? this.tracksBatches,
    status: status ?? this.status,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
  );
  LocalProduct copyWithCompanion(LocalProductsCompanion data) {
    return LocalProduct(
      id: data.id.present ? data.id.value : this.id,
      sku: data.sku.present ? data.sku.value : this.sku,
      nameAr: data.nameAr.present ? data.nameAr.value : this.nameAr,
      nameEn: data.nameEn.present ? data.nameEn.value : this.nameEn,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      baseUnitId: data.baseUnitId.present
          ? data.baseUnitId.value
          : this.baseUnitId,
      taxRateBp: data.taxRateBp.present ? data.taxRateBp.value : this.taxRateBp,
      tracksBatches: data.tracksBatches.present
          ? data.tracksBatches.value
          : this.tracksBatches,
      status: data.status.present ? data.status.value : this.status,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProduct(')
          ..write('id: $id, ')
          ..write('sku: $sku, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn, ')
          ..write('categoryId: $categoryId, ')
          ..write('baseUnitId: $baseUnitId, ')
          ..write('taxRateBp: $taxRateBp, ')
          ..write('tracksBatches: $tracksBatches, ')
          ..write('status: $status, ')
          ..write('imagePath: $imagePath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sku,
    nameAr,
    nameEn,
    categoryId,
    baseUnitId,
    taxRateBp,
    tracksBatches,
    status,
    imagePath,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProduct &&
          other.id == this.id &&
          other.sku == this.sku &&
          other.nameAr == this.nameAr &&
          other.nameEn == this.nameEn &&
          other.categoryId == this.categoryId &&
          other.baseUnitId == this.baseUnitId &&
          other.taxRateBp == this.taxRateBp &&
          other.tracksBatches == this.tracksBatches &&
          other.status == this.status &&
          other.imagePath == this.imagePath);
}

class LocalProductsCompanion extends UpdateCompanion<LocalProduct> {
  final Value<String> id;
  final Value<String> sku;
  final Value<String> nameAr;
  final Value<String?> nameEn;
  final Value<String?> categoryId;
  final Value<String> baseUnitId;
  final Value<int> taxRateBp;
  final Value<int> tracksBatches;
  final Value<String> status;
  final Value<String?> imagePath;
  final Value<int> rowid;
  const LocalProductsCompanion({
    this.id = const Value.absent(),
    this.sku = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.nameEn = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.baseUnitId = const Value.absent(),
    this.taxRateBp = const Value.absent(),
    this.tracksBatches = const Value.absent(),
    this.status = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProductsCompanion.insert({
    required String id,
    required String sku,
    required String nameAr,
    this.nameEn = const Value.absent(),
    this.categoryId = const Value.absent(),
    required String baseUnitId,
    required int taxRateBp,
    required int tracksBatches,
    required String status,
    this.imagePath = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sku = Value(sku),
       nameAr = Value(nameAr),
       baseUnitId = Value(baseUnitId),
       taxRateBp = Value(taxRateBp),
       tracksBatches = Value(tracksBatches),
       status = Value(status);
  static Insertable<LocalProduct> custom({
    Expression<String>? id,
    Expression<String>? sku,
    Expression<String>? nameAr,
    Expression<String>? nameEn,
    Expression<String>? categoryId,
    Expression<String>? baseUnitId,
    Expression<int>? taxRateBp,
    Expression<int>? tracksBatches,
    Expression<String>? status,
    Expression<String>? imagePath,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sku != null) 'sku': sku,
      if (nameAr != null) 'name_ar': nameAr,
      if (nameEn != null) 'name_en': nameEn,
      if (categoryId != null) 'category_id': categoryId,
      if (baseUnitId != null) 'base_unit_id': baseUnitId,
      if (taxRateBp != null) 'tax_rate_bp': taxRateBp,
      if (tracksBatches != null) 'tracks_batches': tracksBatches,
      if (status != null) 'status': status,
      if (imagePath != null) 'image_path': imagePath,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProductsCompanion copyWith({
    Value<String>? id,
    Value<String>? sku,
    Value<String>? nameAr,
    Value<String?>? nameEn,
    Value<String?>? categoryId,
    Value<String>? baseUnitId,
    Value<int>? taxRateBp,
    Value<int>? tracksBatches,
    Value<String>? status,
    Value<String?>? imagePath,
    Value<int>? rowid,
  }) {
    return LocalProductsCompanion(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      categoryId: categoryId ?? this.categoryId,
      baseUnitId: baseUnitId ?? this.baseUnitId,
      taxRateBp: taxRateBp ?? this.taxRateBp,
      tracksBatches: tracksBatches ?? this.tracksBatches,
      status: status ?? this.status,
      imagePath: imagePath ?? this.imagePath,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sku.present) {
      map['sku'] = Variable<String>(sku.value);
    }
    if (nameAr.present) {
      map['name_ar'] = Variable<String>(nameAr.value);
    }
    if (nameEn.present) {
      map['name_en'] = Variable<String>(nameEn.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (baseUnitId.present) {
      map['base_unit_id'] = Variable<String>(baseUnitId.value);
    }
    if (taxRateBp.present) {
      map['tax_rate_bp'] = Variable<int>(taxRateBp.value);
    }
    if (tracksBatches.present) {
      map['tracks_batches'] = Variable<int>(tracksBatches.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProductsCompanion(')
          ..write('id: $id, ')
          ..write('sku: $sku, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn, ')
          ..write('categoryId: $categoryId, ')
          ..write('baseUnitId: $baseUnitId, ')
          ..write('taxRateBp: $taxRateBp, ')
          ..write('tracksBatches: $tracksBatches, ')
          ..write('status: $status, ')
          ..write('imagePath: $imagePath, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalProductUnits extends Table
    with TableInfo<LocalProductUnits, LocalProductUnit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalProductUnits(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _unitIdMeta = const VerificationMeta('unitId');
  late final GeneratedColumn<String> unitId = GeneratedColumn<String>(
    'unit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _factorMeta = const VerificationMeta('factor');
  late final GeneratedColumn<int> factor = GeneratedColumn<int>(
    'factor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (factor > 0)',
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isDefaultSaleMeta = const VerificationMeta(
    'isDefaultSale',
  );
  late final GeneratedColumn<int> isDefaultSale = GeneratedColumn<int>(
    'is_default_sale',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productId,
    unitId,
    factor,
    barcode,
    isDefaultSale,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_product_units';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalProductUnit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('unit_id')) {
      context.handle(
        _unitIdMeta,
        unitId.isAcceptableOrUnknown(data['unit_id']!, _unitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_unitIdMeta);
    }
    if (data.containsKey('factor')) {
      context.handle(
        _factorMeta,
        factor.isAcceptableOrUnknown(data['factor']!, _factorMeta),
      );
    } else if (isInserting) {
      context.missing(_factorMeta);
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('is_default_sale')) {
      context.handle(
        _isDefaultSaleMeta,
        isDefaultSale.isAcceptableOrUnknown(
          data['is_default_sale']!,
          _isDefaultSaleMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isDefaultSaleMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalProductUnit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalProductUnit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      unitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_id'],
      )!,
      factor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}factor'],
      )!,
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      isDefaultSale: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_default_sale'],
      )!,
    );
  }

  @override
  LocalProductUnits createAlias(String alias) {
    return LocalProductUnits(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalProductUnit extends DataClass
    implements Insertable<LocalProductUnit> {
  final String id;
  final String productId;
  final String unitId;
  final int factor;
  final String? barcode;
  final int isDefaultSale;
  const LocalProductUnit({
    required this.id,
    required this.productId,
    required this.unitId,
    required this.factor,
    this.barcode,
    required this.isDefaultSale,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['unit_id'] = Variable<String>(unitId);
    map['factor'] = Variable<int>(factor);
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['is_default_sale'] = Variable<int>(isDefaultSale);
    return map;
  }

  LocalProductUnitsCompanion toCompanion(bool nullToAbsent) {
    return LocalProductUnitsCompanion(
      id: Value(id),
      productId: Value(productId),
      unitId: Value(unitId),
      factor: Value(factor),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      isDefaultSale: Value(isDefaultSale),
    );
  }

  factory LocalProductUnit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalProductUnit(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['product_id']),
      unitId: serializer.fromJson<String>(json['unit_id']),
      factor: serializer.fromJson<int>(json['factor']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      isDefaultSale: serializer.fromJson<int>(json['is_default_sale']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'product_id': serializer.toJson<String>(productId),
      'unit_id': serializer.toJson<String>(unitId),
      'factor': serializer.toJson<int>(factor),
      'barcode': serializer.toJson<String?>(barcode),
      'is_default_sale': serializer.toJson<int>(isDefaultSale),
    };
  }

  LocalProductUnit copyWith({
    String? id,
    String? productId,
    String? unitId,
    int? factor,
    Value<String?> barcode = const Value.absent(),
    int? isDefaultSale,
  }) => LocalProductUnit(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    unitId: unitId ?? this.unitId,
    factor: factor ?? this.factor,
    barcode: barcode.present ? barcode.value : this.barcode,
    isDefaultSale: isDefaultSale ?? this.isDefaultSale,
  );
  LocalProductUnit copyWithCompanion(LocalProductUnitsCompanion data) {
    return LocalProductUnit(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      unitId: data.unitId.present ? data.unitId.value : this.unitId,
      factor: data.factor.present ? data.factor.value : this.factor,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      isDefaultSale: data.isDefaultSale.present
          ? data.isDefaultSale.value
          : this.isDefaultSale,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalProductUnit(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('unitId: $unitId, ')
          ..write('factor: $factor, ')
          ..write('barcode: $barcode, ')
          ..write('isDefaultSale: $isDefaultSale')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, productId, unitId, factor, barcode, isDefaultSale);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalProductUnit &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.unitId == this.unitId &&
          other.factor == this.factor &&
          other.barcode == this.barcode &&
          other.isDefaultSale == this.isDefaultSale);
}

class LocalProductUnitsCompanion extends UpdateCompanion<LocalProductUnit> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> unitId;
  final Value<int> factor;
  final Value<String?> barcode;
  final Value<int> isDefaultSale;
  final Value<int> rowid;
  const LocalProductUnitsCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.unitId = const Value.absent(),
    this.factor = const Value.absent(),
    this.barcode = const Value.absent(),
    this.isDefaultSale = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalProductUnitsCompanion.insert({
    required String id,
    required String productId,
    required String unitId,
    required int factor,
    this.barcode = const Value.absent(),
    required int isDefaultSale,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       unitId = Value(unitId),
       factor = Value(factor),
       isDefaultSale = Value(isDefaultSale);
  static Insertable<LocalProductUnit> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? unitId,
    Expression<int>? factor,
    Expression<String>? barcode,
    Expression<int>? isDefaultSale,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (unitId != null) 'unit_id': unitId,
      if (factor != null) 'factor': factor,
      if (barcode != null) 'barcode': barcode,
      if (isDefaultSale != null) 'is_default_sale': isDefaultSale,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalProductUnitsCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? unitId,
    Value<int>? factor,
    Value<String?>? barcode,
    Value<int>? isDefaultSale,
    Value<int>? rowid,
  }) {
    return LocalProductUnitsCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      unitId: unitId ?? this.unitId,
      factor: factor ?? this.factor,
      barcode: barcode ?? this.barcode,
      isDefaultSale: isDefaultSale ?? this.isDefaultSale,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (unitId.present) {
      map['unit_id'] = Variable<String>(unitId.value);
    }
    if (factor.present) {
      map['factor'] = Variable<int>(factor.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (isDefaultSale.present) {
      map['is_default_sale'] = Variable<int>(isDefaultSale.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalProductUnitsCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('unitId: $unitId, ')
          ..write('factor: $factor, ')
          ..write('barcode: $barcode, ')
          ..write('isDefaultSale: $isDefaultSale, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalBatches extends Table with TableInfo<LocalBatches, LocalBatche> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalBatches(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _batchNoMeta = const VerificationMeta(
    'batchNo',
  );
  late final GeneratedColumn<String> batchNo = GeneratedColumn<String>(
    'batch_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [id, productId, batchNo, expiryDate];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_batches';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalBatche> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('batch_no')) {
      context.handle(
        _batchNoMeta,
        batchNo.isAcceptableOrUnknown(data['batch_no']!, _batchNoMeta),
      );
    } else if (isInserting) {
      context.missing(_batchNoMeta);
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalBatche map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalBatche(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      batchNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_no'],
      )!,
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}expiry_date'],
      ),
    );
  }

  @override
  LocalBatches createAlias(String alias) {
    return LocalBatches(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalBatche extends DataClass implements Insertable<LocalBatche> {
  final String id;
  final String productId;
  final String batchNo;
  final String? expiryDate;
  const LocalBatche({
    required this.id,
    required this.productId,
    required this.batchNo,
    this.expiryDate,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_id'] = Variable<String>(productId);
    map['batch_no'] = Variable<String>(batchNo);
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    return map;
  }

  LocalBatchesCompanion toCompanion(bool nullToAbsent) {
    return LocalBatchesCompanion(
      id: Value(id),
      productId: Value(productId),
      batchNo: Value(batchNo),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
    );
  }

  factory LocalBatche.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalBatche(
      id: serializer.fromJson<String>(json['id']),
      productId: serializer.fromJson<String>(json['product_id']),
      batchNo: serializer.fromJson<String>(json['batch_no']),
      expiryDate: serializer.fromJson<String?>(json['expiry_date']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'product_id': serializer.toJson<String>(productId),
      'batch_no': serializer.toJson<String>(batchNo),
      'expiry_date': serializer.toJson<String?>(expiryDate),
    };
  }

  LocalBatche copyWith({
    String? id,
    String? productId,
    String? batchNo,
    Value<String?> expiryDate = const Value.absent(),
  }) => LocalBatche(
    id: id ?? this.id,
    productId: productId ?? this.productId,
    batchNo: batchNo ?? this.batchNo,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
  );
  LocalBatche copyWithCompanion(LocalBatchesCompanion data) {
    return LocalBatche(
      id: data.id.present ? data.id.value : this.id,
      productId: data.productId.present ? data.productId.value : this.productId,
      batchNo: data.batchNo.present ? data.batchNo.value : this.batchNo,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalBatche(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('batchNo: $batchNo, ')
          ..write('expiryDate: $expiryDate')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, productId, batchNo, expiryDate);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalBatche &&
          other.id == this.id &&
          other.productId == this.productId &&
          other.batchNo == this.batchNo &&
          other.expiryDate == this.expiryDate);
}

class LocalBatchesCompanion extends UpdateCompanion<LocalBatche> {
  final Value<String> id;
  final Value<String> productId;
  final Value<String> batchNo;
  final Value<String?> expiryDate;
  final Value<int> rowid;
  const LocalBatchesCompanion({
    this.id = const Value.absent(),
    this.productId = const Value.absent(),
    this.batchNo = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalBatchesCompanion.insert({
    required String id,
    required String productId,
    required String batchNo,
    this.expiryDate = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productId = Value(productId),
       batchNo = Value(batchNo);
  static Insertable<LocalBatche> custom({
    Expression<String>? id,
    Expression<String>? productId,
    Expression<String>? batchNo,
    Expression<String>? expiryDate,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productId != null) 'product_id': productId,
      if (batchNo != null) 'batch_no': batchNo,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalBatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? productId,
    Value<String>? batchNo,
    Value<String?>? expiryDate,
    Value<int>? rowid,
  }) {
    return LocalBatchesCompanion(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      batchNo: batchNo ?? this.batchNo,
      expiryDate: expiryDate ?? this.expiryDate,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (batchNo.present) {
      map['batch_no'] = Variable<String>(batchNo.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalBatchesCompanion(')
          ..write('id: $id, ')
          ..write('productId: $productId, ')
          ..write('batchNo: $batchNo, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalPrices extends Table with TableInfo<LocalPrices, LocalPrice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalPrices(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _productUnitIdMeta = const VerificationMeta(
    'productUnitId',
  );
  late final GeneratedColumn<String> productUnitId = GeneratedColumn<String>(
    'product_unit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _minQtyMeta = const VerificationMeta('minQty');
  late final GeneratedColumn<int> minQty = GeneratedColumn<int>(
    'min_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _validFromMeta = const VerificationMeta(
    'validFrom',
  );
  late final GeneratedColumn<int> validFrom = GeneratedColumn<int>(
    'valid_from',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _validToMeta = const VerificationMeta(
    'validTo',
  );
  late final GeneratedColumn<int> validTo = GeneratedColumn<int>(
    'valid_to',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    productUnitId,
    customerId,
    kind,
    amount,
    minQty,
    validFrom,
    validTo,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_prices';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPrice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('product_unit_id')) {
      context.handle(
        _productUnitIdMeta,
        productUnitId.isAcceptableOrUnknown(
          data['product_unit_id']!,
          _productUnitIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_productUnitIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('min_qty')) {
      context.handle(
        _minQtyMeta,
        minQty.isAcceptableOrUnknown(data['min_qty']!, _minQtyMeta),
      );
    }
    if (data.containsKey('valid_from')) {
      context.handle(
        _validFromMeta,
        validFrom.isAcceptableOrUnknown(data['valid_from']!, _validFromMeta),
      );
    } else if (isInserting) {
      context.missing(_validFromMeta);
    }
    if (data.containsKey('valid_to')) {
      context.handle(
        _validToMeta,
        validTo.isAcceptableOrUnknown(data['valid_to']!, _validToMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPrice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPrice(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      productUnitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_unit_id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      ),
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      minQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}min_qty'],
      )!,
      validFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_from'],
      )!,
      validTo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}valid_to'],
      ),
    );
  }

  @override
  LocalPrices createAlias(String alias) {
    return LocalPrices(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalPrice extends DataClass implements Insertable<LocalPrice> {
  final String id;
  final String productUnitId;
  final String? customerId;
  final String kind;
  final int amount;
  final int minQty;
  final int validFrom;
  final int? validTo;
  const LocalPrice({
    required this.id,
    required this.productUnitId,
    this.customerId,
    required this.kind,
    required this.amount,
    required this.minQty,
    required this.validFrom,
    this.validTo,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['product_unit_id'] = Variable<String>(productUnitId);
    if (!nullToAbsent || customerId != null) {
      map['customer_id'] = Variable<String>(customerId);
    }
    map['kind'] = Variable<String>(kind);
    map['amount'] = Variable<int>(amount);
    map['min_qty'] = Variable<int>(minQty);
    map['valid_from'] = Variable<int>(validFrom);
    if (!nullToAbsent || validTo != null) {
      map['valid_to'] = Variable<int>(validTo);
    }
    return map;
  }

  LocalPricesCompanion toCompanion(bool nullToAbsent) {
    return LocalPricesCompanion(
      id: Value(id),
      productUnitId: Value(productUnitId),
      customerId: customerId == null && nullToAbsent
          ? const Value.absent()
          : Value(customerId),
      kind: Value(kind),
      amount: Value(amount),
      minQty: Value(minQty),
      validFrom: Value(validFrom),
      validTo: validTo == null && nullToAbsent
          ? const Value.absent()
          : Value(validTo),
    );
  }

  factory LocalPrice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPrice(
      id: serializer.fromJson<String>(json['id']),
      productUnitId: serializer.fromJson<String>(json['product_unit_id']),
      customerId: serializer.fromJson<String?>(json['customer_id']),
      kind: serializer.fromJson<String>(json['kind']),
      amount: serializer.fromJson<int>(json['amount']),
      minQty: serializer.fromJson<int>(json['min_qty']),
      validFrom: serializer.fromJson<int>(json['valid_from']),
      validTo: serializer.fromJson<int?>(json['valid_to']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'product_unit_id': serializer.toJson<String>(productUnitId),
      'customer_id': serializer.toJson<String?>(customerId),
      'kind': serializer.toJson<String>(kind),
      'amount': serializer.toJson<int>(amount),
      'min_qty': serializer.toJson<int>(minQty),
      'valid_from': serializer.toJson<int>(validFrom),
      'valid_to': serializer.toJson<int?>(validTo),
    };
  }

  LocalPrice copyWith({
    String? id,
    String? productUnitId,
    Value<String?> customerId = const Value.absent(),
    String? kind,
    int? amount,
    int? minQty,
    int? validFrom,
    Value<int?> validTo = const Value.absent(),
  }) => LocalPrice(
    id: id ?? this.id,
    productUnitId: productUnitId ?? this.productUnitId,
    customerId: customerId.present ? customerId.value : this.customerId,
    kind: kind ?? this.kind,
    amount: amount ?? this.amount,
    minQty: minQty ?? this.minQty,
    validFrom: validFrom ?? this.validFrom,
    validTo: validTo.present ? validTo.value : this.validTo,
  );
  LocalPrice copyWithCompanion(LocalPricesCompanion data) {
    return LocalPrice(
      id: data.id.present ? data.id.value : this.id,
      productUnitId: data.productUnitId.present
          ? data.productUnitId.value
          : this.productUnitId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      kind: data.kind.present ? data.kind.value : this.kind,
      amount: data.amount.present ? data.amount.value : this.amount,
      minQty: data.minQty.present ? data.minQty.value : this.minQty,
      validFrom: data.validFrom.present ? data.validFrom.value : this.validFrom,
      validTo: data.validTo.present ? data.validTo.value : this.validTo,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPrice(')
          ..write('id: $id, ')
          ..write('productUnitId: $productUnitId, ')
          ..write('customerId: $customerId, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('minQty: $minQty, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    productUnitId,
    customerId,
    kind,
    amount,
    minQty,
    validFrom,
    validTo,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPrice &&
          other.id == this.id &&
          other.productUnitId == this.productUnitId &&
          other.customerId == this.customerId &&
          other.kind == this.kind &&
          other.amount == this.amount &&
          other.minQty == this.minQty &&
          other.validFrom == this.validFrom &&
          other.validTo == this.validTo);
}

class LocalPricesCompanion extends UpdateCompanion<LocalPrice> {
  final Value<String> id;
  final Value<String> productUnitId;
  final Value<String?> customerId;
  final Value<String> kind;
  final Value<int> amount;
  final Value<int> minQty;
  final Value<int> validFrom;
  final Value<int?> validTo;
  final Value<int> rowid;
  const LocalPricesCompanion({
    this.id = const Value.absent(),
    this.productUnitId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.minQty = const Value.absent(),
    this.validFrom = const Value.absent(),
    this.validTo = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPricesCompanion.insert({
    required String id,
    required String productUnitId,
    this.customerId = const Value.absent(),
    required String kind,
    required int amount,
    this.minQty = const Value.absent(),
    required int validFrom,
    this.validTo = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       productUnitId = Value(productUnitId),
       kind = Value(kind),
       amount = Value(amount),
       validFrom = Value(validFrom);
  static Insertable<LocalPrice> custom({
    Expression<String>? id,
    Expression<String>? productUnitId,
    Expression<String>? customerId,
    Expression<String>? kind,
    Expression<int>? amount,
    Expression<int>? minQty,
    Expression<int>? validFrom,
    Expression<int>? validTo,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (productUnitId != null) 'product_unit_id': productUnitId,
      if (customerId != null) 'customer_id': customerId,
      if (kind != null) 'kind': kind,
      if (amount != null) 'amount': amount,
      if (minQty != null) 'min_qty': minQty,
      if (validFrom != null) 'valid_from': validFrom,
      if (validTo != null) 'valid_to': validTo,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPricesCompanion copyWith({
    Value<String>? id,
    Value<String>? productUnitId,
    Value<String?>? customerId,
    Value<String>? kind,
    Value<int>? amount,
    Value<int>? minQty,
    Value<int>? validFrom,
    Value<int?>? validTo,
    Value<int>? rowid,
  }) {
    return LocalPricesCompanion(
      id: id ?? this.id,
      productUnitId: productUnitId ?? this.productUnitId,
      customerId: customerId ?? this.customerId,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      minQty: minQty ?? this.minQty,
      validFrom: validFrom ?? this.validFrom,
      validTo: validTo ?? this.validTo,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (productUnitId.present) {
      map['product_unit_id'] = Variable<String>(productUnitId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (minQty.present) {
      map['min_qty'] = Variable<int>(minQty.value);
    }
    if (validFrom.present) {
      map['valid_from'] = Variable<int>(validFrom.value);
    }
    if (validTo.present) {
      map['valid_to'] = Variable<int>(validTo.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPricesCompanion(')
          ..write('id: $id, ')
          ..write('productUnitId: $productUnitId, ')
          ..write('customerId: $customerId, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('minQty: $minQty, ')
          ..write('validFrom: $validFrom, ')
          ..write('validTo: $validTo, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalPromotions extends Table
    with TableInfo<LocalPromotions, LocalPromotion> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalPromotions(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _ruleJsonMeta = const VerificationMeta(
    'ruleJson',
  );
  late final GeneratedColumn<String> ruleJson = GeneratedColumn<String>(
    'rule_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _startsAtMeta = const VerificationMeta(
    'startsAt',
  );
  late final GeneratedColumn<int> startsAt = GeneratedColumn<int>(
    'starts_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _endsAtMeta = const VerificationMeta('endsAt');
  late final GeneratedColumn<int> endsAt = GeneratedColumn<int>(
    'ends_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, ruleJson, startsAt, endsAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_promotions';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalPromotion> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('rule_json')) {
      context.handle(
        _ruleJsonMeta,
        ruleJson.isAcceptableOrUnknown(data['rule_json']!, _ruleJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_ruleJsonMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startsAtMeta);
    }
    if (data.containsKey('ends_at')) {
      context.handle(
        _endsAtMeta,
        endsAt.isAcceptableOrUnknown(data['ends_at']!, _endsAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalPromotion map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalPromotion(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      ruleJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rule_json'],
      )!,
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starts_at'],
      )!,
      endsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ends_at'],
      ),
    );
  }

  @override
  LocalPromotions createAlias(String alias) {
    return LocalPromotions(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalPromotion extends DataClass implements Insertable<LocalPromotion> {
  final String id;
  final String kind;
  final String ruleJson;
  final int startsAt;
  final int? endsAt;
  const LocalPromotion({
    required this.id,
    required this.kind,
    required this.ruleJson,
    required this.startsAt,
    this.endsAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['rule_json'] = Variable<String>(ruleJson);
    map['starts_at'] = Variable<int>(startsAt);
    if (!nullToAbsent || endsAt != null) {
      map['ends_at'] = Variable<int>(endsAt);
    }
    return map;
  }

  LocalPromotionsCompanion toCompanion(bool nullToAbsent) {
    return LocalPromotionsCompanion(
      id: Value(id),
      kind: Value(kind),
      ruleJson: Value(ruleJson),
      startsAt: Value(startsAt),
      endsAt: endsAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endsAt),
    );
  }

  factory LocalPromotion.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalPromotion(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      ruleJson: serializer.fromJson<String>(json['rule_json']),
      startsAt: serializer.fromJson<int>(json['starts_at']),
      endsAt: serializer.fromJson<int?>(json['ends_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'rule_json': serializer.toJson<String>(ruleJson),
      'starts_at': serializer.toJson<int>(startsAt),
      'ends_at': serializer.toJson<int?>(endsAt),
    };
  }

  LocalPromotion copyWith({
    String? id,
    String? kind,
    String? ruleJson,
    int? startsAt,
    Value<int?> endsAt = const Value.absent(),
  }) => LocalPromotion(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    ruleJson: ruleJson ?? this.ruleJson,
    startsAt: startsAt ?? this.startsAt,
    endsAt: endsAt.present ? endsAt.value : this.endsAt,
  );
  LocalPromotion copyWithCompanion(LocalPromotionsCompanion data) {
    return LocalPromotion(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      ruleJson: data.ruleJson.present ? data.ruleJson.value : this.ruleJson,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      endsAt: data.endsAt.present ? data.endsAt.value : this.endsAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalPromotion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('ruleJson: $ruleJson, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, ruleJson, startsAt, endsAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalPromotion &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.ruleJson == this.ruleJson &&
          other.startsAt == this.startsAt &&
          other.endsAt == this.endsAt);
}

class LocalPromotionsCompanion extends UpdateCompanion<LocalPromotion> {
  final Value<String> id;
  final Value<String> kind;
  final Value<String> ruleJson;
  final Value<int> startsAt;
  final Value<int?> endsAt;
  final Value<int> rowid;
  const LocalPromotionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.ruleJson = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.endsAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalPromotionsCompanion.insert({
    required String id,
    required String kind,
    required String ruleJson,
    required int startsAt,
    this.endsAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       ruleJson = Value(ruleJson),
       startsAt = Value(startsAt);
  static Insertable<LocalPromotion> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<String>? ruleJson,
    Expression<int>? startsAt,
    Expression<int>? endsAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (ruleJson != null) 'rule_json': ruleJson,
      if (startsAt != null) 'starts_at': startsAt,
      if (endsAt != null) 'ends_at': endsAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalPromotionsCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<String>? ruleJson,
    Value<int>? startsAt,
    Value<int?>? endsAt,
    Value<int>? rowid,
  }) {
    return LocalPromotionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      ruleJson: ruleJson ?? this.ruleJson,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (ruleJson.present) {
      map['rule_json'] = Variable<String>(ruleJson.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<int>(startsAt.value);
    }
    if (endsAt.present) {
      map['ends_at'] = Variable<int>(endsAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalPromotionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('ruleJson: $ruleJson, ')
          ..write('startsAt: $startsAt, ')
          ..write('endsAt: $endsAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCustomers extends Table
    with TableInfo<LocalCustomers, LocalCustomer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCustomers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
    'phone',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creditLimitMeta = const VerificationMeta(
    'creditLimit',
  );
  late final GeneratedColumn<int> creditLimit = GeneratedColumn<int>(
    'credit_limit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    code,
    name,
    category,
    phone,
    address,
    latitude,
    longitude,
    creditLimit,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_customers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCustomer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('credit_limit')) {
      context.handle(
        _creditLimitMeta,
        creditLimit.isAcceptableOrUnknown(
          data['credit_limit']!,
          _creditLimitMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_creditLimitMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCustomer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCustomer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      creditLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_limit'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  LocalCustomers createAlias(String alias) {
    return LocalCustomers(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalCustomer extends DataClass implements Insertable<LocalCustomer> {
  final String id;
  final String? code;
  final String name;
  final String? category;
  final String? phone;
  final String? address;
  final double? latitude;
  final double? longitude;
  final int creditLimit;
  final String status;
  const LocalCustomer({
    required this.id,
    this.code,
    required this.name,
    this.category,
    this.phone,
    this.address,
    this.latitude,
    this.longitude,
    required this.creditLimit,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || code != null) {
      map['code'] = Variable<String>(code);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    map['credit_limit'] = Variable<int>(creditLimit);
    map['status'] = Variable<String>(status);
    return map;
  }

  LocalCustomersCompanion toCompanion(bool nullToAbsent) {
    return LocalCustomersCompanion(
      id: Value(id),
      code: code == null && nullToAbsent ? const Value.absent() : Value(code),
      name: Value(name),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      creditLimit: Value(creditLimit),
      status: Value(status),
    );
  }

  factory LocalCustomer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCustomer(
      id: serializer.fromJson<String>(json['id']),
      code: serializer.fromJson<String?>(json['code']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String?>(json['category']),
      phone: serializer.fromJson<String?>(json['phone']),
      address: serializer.fromJson<String?>(json['address']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      creditLimit: serializer.fromJson<int>(json['credit_limit']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'code': serializer.toJson<String?>(code),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String?>(category),
      'phone': serializer.toJson<String?>(phone),
      'address': serializer.toJson<String?>(address),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'credit_limit': serializer.toJson<int>(creditLimit),
      'status': serializer.toJson<String>(status),
    };
  }

  LocalCustomer copyWith({
    String? id,
    Value<String?> code = const Value.absent(),
    String? name,
    Value<String?> category = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    Value<String?> address = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    int? creditLimit,
    String? status,
  }) => LocalCustomer(
    id: id ?? this.id,
    code: code.present ? code.value : this.code,
    name: name ?? this.name,
    category: category.present ? category.value : this.category,
    phone: phone.present ? phone.value : this.phone,
    address: address.present ? address.value : this.address,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    creditLimit: creditLimit ?? this.creditLimit,
    status: status ?? this.status,
  );
  LocalCustomer copyWithCompanion(LocalCustomersCompanion data) {
    return LocalCustomer(
      id: data.id.present ? data.id.value : this.id,
      code: data.code.present ? data.code.value : this.code,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      phone: data.phone.present ? data.phone.value : this.phone,
      address: data.address.present ? data.address.value : this.address,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      creditLimit: data.creditLimit.present
          ? data.creditLimit.value
          : this.creditLimit,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomer(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    code,
    name,
    category,
    phone,
    address,
    latitude,
    longitude,
    creditLimit,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCustomer &&
          other.id == this.id &&
          other.code == this.code &&
          other.name == this.name &&
          other.category == this.category &&
          other.phone == this.phone &&
          other.address == this.address &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.creditLimit == this.creditLimit &&
          other.status == this.status);
}

class LocalCustomersCompanion extends UpdateCompanion<LocalCustomer> {
  final Value<String> id;
  final Value<String?> code;
  final Value<String> name;
  final Value<String?> category;
  final Value<String?> phone;
  final Value<String?> address;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<int> creditLimit;
  final Value<String> status;
  final Value<int> rowid;
  const LocalCustomersCompanion({
    this.id = const Value.absent(),
    this.code = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.creditLimit = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCustomersCompanion.insert({
    required String id,
    this.code = const Value.absent(),
    required String name,
    this.category = const Value.absent(),
    this.phone = const Value.absent(),
    this.address = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    required int creditLimit,
    required String status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       creditLimit = Value(creditLimit),
       status = Value(status);
  static Insertable<LocalCustomer> custom({
    Expression<String>? id,
    Expression<String>? code,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? phone,
    Expression<String>? address,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<int>? creditLimit,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (code != null) 'code': code,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (phone != null) 'phone': phone,
      if (address != null) 'address': address,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (creditLimit != null) 'credit_limit': creditLimit,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCustomersCompanion copyWith({
    Value<String>? id,
    Value<String?>? code,
    Value<String>? name,
    Value<String?>? category,
    Value<String?>? phone,
    Value<String?>? address,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<int>? creditLimit,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return LocalCustomersCompanion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      category: category ?? this.category,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      creditLimit: creditLimit ?? this.creditLimit,
      status: status ?? this.status,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (creditLimit.present) {
      map['credit_limit'] = Variable<int>(creditLimit.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomersCompanion(')
          ..write('id: $id, ')
          ..write('code: $code, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('phone: $phone, ')
          ..write('address: $address, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('creditLimit: $creditLimit, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCustomerBalances extends Table
    with TableInfo<LocalCustomerBalances, LocalCustomerBalance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCustomerBalances(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _postedBalanceMeta = const VerificationMeta(
    'postedBalance',
  );
  late final GeneratedColumn<int> postedBalance = GeneratedColumn<int>(
    'posted_balance',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _asOfMeta = const VerificationMeta('asOf');
  late final GeneratedColumn<int> asOf = GeneratedColumn<int>(
    'as_of',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [customerId, postedBalance, asOf];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_customer_balances';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCustomerBalance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('posted_balance')) {
      context.handle(
        _postedBalanceMeta,
        postedBalance.isAcceptableOrUnknown(
          data['posted_balance']!,
          _postedBalanceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_postedBalanceMeta);
    }
    if (data.containsKey('as_of')) {
      context.handle(
        _asOfMeta,
        asOf.isAcceptableOrUnknown(data['as_of']!, _asOfMeta),
      );
    } else if (isInserting) {
      context.missing(_asOfMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {customerId};
  @override
  LocalCustomerBalance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCustomerBalance(
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      postedBalance: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}posted_balance'],
      )!,
      asOf: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}as_of'],
      )!,
    );
  }

  @override
  LocalCustomerBalances createAlias(String alias) {
    return LocalCustomerBalances(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalCustomerBalance extends DataClass
    implements Insertable<LocalCustomerBalance> {
  final String customerId;
  final int postedBalance;
  final int asOf;
  const LocalCustomerBalance({
    required this.customerId,
    required this.postedBalance,
    required this.asOf,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['customer_id'] = Variable<String>(customerId);
    map['posted_balance'] = Variable<int>(postedBalance);
    map['as_of'] = Variable<int>(asOf);
    return map;
  }

  LocalCustomerBalancesCompanion toCompanion(bool nullToAbsent) {
    return LocalCustomerBalancesCompanion(
      customerId: Value(customerId),
      postedBalance: Value(postedBalance),
      asOf: Value(asOf),
    );
  }

  factory LocalCustomerBalance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCustomerBalance(
      customerId: serializer.fromJson<String>(json['customer_id']),
      postedBalance: serializer.fromJson<int>(json['posted_balance']),
      asOf: serializer.fromJson<int>(json['as_of']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'customer_id': serializer.toJson<String>(customerId),
      'posted_balance': serializer.toJson<int>(postedBalance),
      'as_of': serializer.toJson<int>(asOf),
    };
  }

  LocalCustomerBalance copyWith({
    String? customerId,
    int? postedBalance,
    int? asOf,
  }) => LocalCustomerBalance(
    customerId: customerId ?? this.customerId,
    postedBalance: postedBalance ?? this.postedBalance,
    asOf: asOf ?? this.asOf,
  );
  LocalCustomerBalance copyWithCompanion(LocalCustomerBalancesCompanion data) {
    return LocalCustomerBalance(
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      postedBalance: data.postedBalance.present
          ? data.postedBalance.value
          : this.postedBalance,
      asOf: data.asOf.present ? data.asOf.value : this.asOf,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomerBalance(')
          ..write('customerId: $customerId, ')
          ..write('postedBalance: $postedBalance, ')
          ..write('asOf: $asOf')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(customerId, postedBalance, asOf);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCustomerBalance &&
          other.customerId == this.customerId &&
          other.postedBalance == this.postedBalance &&
          other.asOf == this.asOf);
}

class LocalCustomerBalancesCompanion
    extends UpdateCompanion<LocalCustomerBalance> {
  final Value<String> customerId;
  final Value<int> postedBalance;
  final Value<int> asOf;
  final Value<int> rowid;
  const LocalCustomerBalancesCompanion({
    this.customerId = const Value.absent(),
    this.postedBalance = const Value.absent(),
    this.asOf = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCustomerBalancesCompanion.insert({
    required String customerId,
    required int postedBalance,
    required int asOf,
    this.rowid = const Value.absent(),
  }) : customerId = Value(customerId),
       postedBalance = Value(postedBalance),
       asOf = Value(asOf);
  static Insertable<LocalCustomerBalance> custom({
    Expression<String>? customerId,
    Expression<int>? postedBalance,
    Expression<int>? asOf,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (customerId != null) 'customer_id': customerId,
      if (postedBalance != null) 'posted_balance': postedBalance,
      if (asOf != null) 'as_of': asOf,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCustomerBalancesCompanion copyWith({
    Value<String>? customerId,
    Value<int>? postedBalance,
    Value<int>? asOf,
    Value<int>? rowid,
  }) {
    return LocalCustomerBalancesCompanion(
      customerId: customerId ?? this.customerId,
      postedBalance: postedBalance ?? this.postedBalance,
      asOf: asOf ?? this.asOf,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (postedBalance.present) {
      map['posted_balance'] = Variable<int>(postedBalance.value);
    }
    if (asOf.present) {
      map['as_of'] = Variable<int>(asOf.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomerBalancesCompanion(')
          ..write('customerId: $customerId, ')
          ..write('postedBalance: $postedBalance, ')
          ..write('asOf: $asOf, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCustomerHistory extends Table
    with TableInfo<LocalCustomerHistory, LocalCustomerHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCustomerHistory(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _linesJsonMeta = const VerificationMeta(
    'linesJson',
  );
  late final GeneratedColumn<String> linesJson = GeneratedColumn<String>(
    'lines_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    customerId,
    kind,
    number,
    amount,
    occurredAt,
    linesJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_customer_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCustomerHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('lines_json')) {
      context.handle(
        _linesJsonMeta,
        linesJson.isAcceptableOrUnknown(data['lines_json']!, _linesJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCustomerHistoryData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCustomerHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at'],
      )!,
      linesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lines_json'],
      ),
    );
  }

  @override
  LocalCustomerHistory createAlias(String alias) {
    return LocalCustomerHistory(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalCustomerHistoryData extends DataClass
    implements Insertable<LocalCustomerHistoryData> {
  final String id;
  final String customerId;
  final String kind;
  final String number;
  final int amount;
  final int occurredAt;
  final String? linesJson;
  const LocalCustomerHistoryData({
    required this.id,
    required this.customerId,
    required this.kind,
    required this.number,
    required this.amount,
    required this.occurredAt,
    this.linesJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['customer_id'] = Variable<String>(customerId);
    map['kind'] = Variable<String>(kind);
    map['number'] = Variable<String>(number);
    map['amount'] = Variable<int>(amount);
    map['occurred_at'] = Variable<int>(occurredAt);
    if (!nullToAbsent || linesJson != null) {
      map['lines_json'] = Variable<String>(linesJson);
    }
    return map;
  }

  LocalCustomerHistoryCompanion toCompanion(bool nullToAbsent) {
    return LocalCustomerHistoryCompanion(
      id: Value(id),
      customerId: Value(customerId),
      kind: Value(kind),
      number: Value(number),
      amount: Value(amount),
      occurredAt: Value(occurredAt),
      linesJson: linesJson == null && nullToAbsent
          ? const Value.absent()
          : Value(linesJson),
    );
  }

  factory LocalCustomerHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCustomerHistoryData(
      id: serializer.fromJson<String>(json['id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      kind: serializer.fromJson<String>(json['kind']),
      number: serializer.fromJson<String>(json['number']),
      amount: serializer.fromJson<int>(json['amount']),
      occurredAt: serializer.fromJson<int>(json['occurred_at']),
      linesJson: serializer.fromJson<String?>(json['lines_json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'customer_id': serializer.toJson<String>(customerId),
      'kind': serializer.toJson<String>(kind),
      'number': serializer.toJson<String>(number),
      'amount': serializer.toJson<int>(amount),
      'occurred_at': serializer.toJson<int>(occurredAt),
      'lines_json': serializer.toJson<String?>(linesJson),
    };
  }

  LocalCustomerHistoryData copyWith({
    String? id,
    String? customerId,
    String? kind,
    String? number,
    int? amount,
    int? occurredAt,
    Value<String?> linesJson = const Value.absent(),
  }) => LocalCustomerHistoryData(
    id: id ?? this.id,
    customerId: customerId ?? this.customerId,
    kind: kind ?? this.kind,
    number: number ?? this.number,
    amount: amount ?? this.amount,
    occurredAt: occurredAt ?? this.occurredAt,
    linesJson: linesJson.present ? linesJson.value : this.linesJson,
  );
  LocalCustomerHistoryData copyWithCompanion(
    LocalCustomerHistoryCompanion data,
  ) {
    return LocalCustomerHistoryData(
      id: data.id.present ? data.id.value : this.id,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      kind: data.kind.present ? data.kind.value : this.kind,
      number: data.number.present ? data.number.value : this.number,
      amount: data.amount.present ? data.amount.value : this.amount,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      linesJson: data.linesJson.present ? data.linesJson.value : this.linesJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomerHistoryData(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('kind: $kind, ')
          ..write('number: $number, ')
          ..write('amount: $amount, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('linesJson: $linesJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, customerId, kind, number, amount, occurredAt, linesJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCustomerHistoryData &&
          other.id == this.id &&
          other.customerId == this.customerId &&
          other.kind == this.kind &&
          other.number == this.number &&
          other.amount == this.amount &&
          other.occurredAt == this.occurredAt &&
          other.linesJson == this.linesJson);
}

class LocalCustomerHistoryCompanion
    extends UpdateCompanion<LocalCustomerHistoryData> {
  final Value<String> id;
  final Value<String> customerId;
  final Value<String> kind;
  final Value<String> number;
  final Value<int> amount;
  final Value<int> occurredAt;
  final Value<String?> linesJson;
  final Value<int> rowid;
  const LocalCustomerHistoryCompanion({
    this.id = const Value.absent(),
    this.customerId = const Value.absent(),
    this.kind = const Value.absent(),
    this.number = const Value.absent(),
    this.amount = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.linesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCustomerHistoryCompanion.insert({
    required String id,
    required String customerId,
    required String kind,
    required String number,
    required int amount,
    required int occurredAt,
    this.linesJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       customerId = Value(customerId),
       kind = Value(kind),
       number = Value(number),
       amount = Value(amount),
       occurredAt = Value(occurredAt);
  static Insertable<LocalCustomerHistoryData> custom({
    Expression<String>? id,
    Expression<String>? customerId,
    Expression<String>? kind,
    Expression<String>? number,
    Expression<int>? amount,
    Expression<int>? occurredAt,
    Expression<String>? linesJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (customerId != null) 'customer_id': customerId,
      if (kind != null) 'kind': kind,
      if (number != null) 'number': number,
      if (amount != null) 'amount': amount,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (linesJson != null) 'lines_json': linesJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCustomerHistoryCompanion copyWith({
    Value<String>? id,
    Value<String>? customerId,
    Value<String>? kind,
    Value<String>? number,
    Value<int>? amount,
    Value<int>? occurredAt,
    Value<String?>? linesJson,
    Value<int>? rowid,
  }) {
    return LocalCustomerHistoryCompanion(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      kind: kind ?? this.kind,
      number: number ?? this.number,
      amount: amount ?? this.amount,
      occurredAt: occurredAt ?? this.occurredAt,
      linesJson: linesJson ?? this.linesJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (linesJson.present) {
      map['lines_json'] = Variable<String>(linesJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCustomerHistoryCompanion(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('kind: $kind, ')
          ..write('number: $number, ')
          ..write('amount: $amount, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('linesJson: $linesJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalExpenseCategories extends Table
    with TableInfo<LocalExpenseCategories, LocalExpenseCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalExpenseCategories(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameArMeta = const VerificationMeta('nameAr');
  late final GeneratedColumn<String> nameAr = GeneratedColumn<String>(
    'name_ar',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _nameEnMeta = const VerificationMeta('nameEn');
  late final GeneratedColumn<String> nameEn = GeneratedColumn<String>(
    'name_en',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [id, nameAr, nameEn];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_expense_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalExpenseCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name_ar')) {
      context.handle(
        _nameArMeta,
        nameAr.isAcceptableOrUnknown(data['name_ar']!, _nameArMeta),
      );
    } else if (isInserting) {
      context.missing(_nameArMeta);
    }
    if (data.containsKey('name_en')) {
      context.handle(
        _nameEnMeta,
        nameEn.isAcceptableOrUnknown(data['name_en']!, _nameEnMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalExpenseCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalExpenseCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      nameAr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_ar'],
      )!,
      nameEn: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_en'],
      ),
    );
  }

  @override
  LocalExpenseCategories createAlias(String alias) {
    return LocalExpenseCategories(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalExpenseCategory extends DataClass
    implements Insertable<LocalExpenseCategory> {
  final String id;
  final String nameAr;
  final String? nameEn;
  const LocalExpenseCategory({
    required this.id,
    required this.nameAr,
    this.nameEn,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name_ar'] = Variable<String>(nameAr);
    if (!nullToAbsent || nameEn != null) {
      map['name_en'] = Variable<String>(nameEn);
    }
    return map;
  }

  LocalExpenseCategoriesCompanion toCompanion(bool nullToAbsent) {
    return LocalExpenseCategoriesCompanion(
      id: Value(id),
      nameAr: Value(nameAr),
      nameEn: nameEn == null && nullToAbsent
          ? const Value.absent()
          : Value(nameEn),
    );
  }

  factory LocalExpenseCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalExpenseCategory(
      id: serializer.fromJson<String>(json['id']),
      nameAr: serializer.fromJson<String>(json['name_ar']),
      nameEn: serializer.fromJson<String?>(json['name_en']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name_ar': serializer.toJson<String>(nameAr),
      'name_en': serializer.toJson<String?>(nameEn),
    };
  }

  LocalExpenseCategory copyWith({
    String? id,
    String? nameAr,
    Value<String?> nameEn = const Value.absent(),
  }) => LocalExpenseCategory(
    id: id ?? this.id,
    nameAr: nameAr ?? this.nameAr,
    nameEn: nameEn.present ? nameEn.value : this.nameEn,
  );
  LocalExpenseCategory copyWithCompanion(LocalExpenseCategoriesCompanion data) {
    return LocalExpenseCategory(
      id: data.id.present ? data.id.value : this.id,
      nameAr: data.nameAr.present ? data.nameAr.value : this.nameAr,
      nameEn: data.nameEn.present ? data.nameEn.value : this.nameEn,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalExpenseCategory(')
          ..write('id: $id, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, nameAr, nameEn);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalExpenseCategory &&
          other.id == this.id &&
          other.nameAr == this.nameAr &&
          other.nameEn == this.nameEn);
}

class LocalExpenseCategoriesCompanion
    extends UpdateCompanion<LocalExpenseCategory> {
  final Value<String> id;
  final Value<String> nameAr;
  final Value<String?> nameEn;
  final Value<int> rowid;
  const LocalExpenseCategoriesCompanion({
    this.id = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.nameEn = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalExpenseCategoriesCompanion.insert({
    required String id,
    required String nameAr,
    this.nameEn = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       nameAr = Value(nameAr);
  static Insertable<LocalExpenseCategory> custom({
    Expression<String>? id,
    Expression<String>? nameAr,
    Expression<String>? nameEn,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (nameAr != null) 'name_ar': nameAr,
      if (nameEn != null) 'name_en': nameEn,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalExpenseCategoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? nameAr,
    Value<String?>? nameEn,
    Value<int>? rowid,
  }) {
    return LocalExpenseCategoriesCompanion(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (nameAr.present) {
      map['name_ar'] = Variable<String>(nameAr.value);
    }
    if (nameEn.present) {
      map['name_en'] = Variable<String>(nameEn.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalExpenseCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('nameAr: $nameAr, ')
          ..write('nameEn: $nameEn, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalRoutes extends Table with TableInfo<LocalRoutes, LocalRoute> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalRoutes(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalRoute> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalRoute map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalRoute(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  LocalRoutes createAlias(String alias) {
    return LocalRoutes(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalRoute extends DataClass implements Insertable<LocalRoute> {
  final String id;
  final String name;
  const LocalRoute({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  LocalRoutesCompanion toCompanion(bool nullToAbsent) {
    return LocalRoutesCompanion(id: Value(id), name: Value(name));
  }

  factory LocalRoute.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalRoute(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  LocalRoute copyWith({String? id, String? name}) =>
      LocalRoute(id: id ?? this.id, name: name ?? this.name);
  LocalRoute copyWithCompanion(LocalRoutesCompanion data) {
    return LocalRoute(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalRoute(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalRoute && other.id == this.id && other.name == this.name);
}

class LocalRoutesCompanion extends UpdateCompanion<LocalRoute> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> rowid;
  const LocalRoutesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalRoutesCompanion.insert({
    required String id,
    required String name,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name);
  static Insertable<LocalRoute> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalRoutesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? rowid,
  }) {
    return LocalRoutesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalRoutesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalRouteCustomers extends Table
    with TableInfo<LocalRouteCustomers, LocalRouteCustomer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalRouteCustomers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  late final GeneratedColumn<String> routeId = GeneratedColumn<String>(
    'route_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _visitOrderMeta = const VerificationMeta(
    'visitOrder',
  );
  late final GeneratedColumn<int> visitOrder = GeneratedColumn<int>(
    'visit_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [routeId, customerId, visitOrder];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_route_customers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalRouteCustomer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_routeIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('visit_order')) {
      context.handle(
        _visitOrderMeta,
        visitOrder.isAcceptableOrUnknown(data['visit_order']!, _visitOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_visitOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {routeId, customerId};
  @override
  LocalRouteCustomer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalRouteCustomer(
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      visitOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}visit_order'],
      )!,
    );
  }

  @override
  LocalRouteCustomers createAlias(String alias) {
    return LocalRouteCustomers(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (route_id, customer_id)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LocalRouteCustomer extends DataClass
    implements Insertable<LocalRouteCustomer> {
  final String routeId;
  final String customerId;
  final int visitOrder;
  const LocalRouteCustomer({
    required this.routeId,
    required this.customerId,
    required this.visitOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['route_id'] = Variable<String>(routeId);
    map['customer_id'] = Variable<String>(customerId);
    map['visit_order'] = Variable<int>(visitOrder);
    return map;
  }

  LocalRouteCustomersCompanion toCompanion(bool nullToAbsent) {
    return LocalRouteCustomersCompanion(
      routeId: Value(routeId),
      customerId: Value(customerId),
      visitOrder: Value(visitOrder),
    );
  }

  factory LocalRouteCustomer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalRouteCustomer(
      routeId: serializer.fromJson<String>(json['route_id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      visitOrder: serializer.fromJson<int>(json['visit_order']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'route_id': serializer.toJson<String>(routeId),
      'customer_id': serializer.toJson<String>(customerId),
      'visit_order': serializer.toJson<int>(visitOrder),
    };
  }

  LocalRouteCustomer copyWith({
    String? routeId,
    String? customerId,
    int? visitOrder,
  }) => LocalRouteCustomer(
    routeId: routeId ?? this.routeId,
    customerId: customerId ?? this.customerId,
    visitOrder: visitOrder ?? this.visitOrder,
  );
  LocalRouteCustomer copyWithCompanion(LocalRouteCustomersCompanion data) {
    return LocalRouteCustomer(
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      visitOrder: data.visitOrder.present
          ? data.visitOrder.value
          : this.visitOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalRouteCustomer(')
          ..write('routeId: $routeId, ')
          ..write('customerId: $customerId, ')
          ..write('visitOrder: $visitOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(routeId, customerId, visitOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalRouteCustomer &&
          other.routeId == this.routeId &&
          other.customerId == this.customerId &&
          other.visitOrder == this.visitOrder);
}

class LocalRouteCustomersCompanion extends UpdateCompanion<LocalRouteCustomer> {
  final Value<String> routeId;
  final Value<String> customerId;
  final Value<int> visitOrder;
  final Value<int> rowid;
  const LocalRouteCustomersCompanion({
    this.routeId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.visitOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalRouteCustomersCompanion.insert({
    required String routeId,
    required String customerId,
    required int visitOrder,
    this.rowid = const Value.absent(),
  }) : routeId = Value(routeId),
       customerId = Value(customerId),
       visitOrder = Value(visitOrder);
  static Insertable<LocalRouteCustomer> custom({
    Expression<String>? routeId,
    Expression<String>? customerId,
    Expression<int>? visitOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (routeId != null) 'route_id': routeId,
      if (customerId != null) 'customer_id': customerId,
      if (visitOrder != null) 'visit_order': visitOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalRouteCustomersCompanion copyWith({
    Value<String>? routeId,
    Value<String>? customerId,
    Value<int>? visitOrder,
    Value<int>? rowid,
  }) {
    return LocalRouteCustomersCompanion(
      routeId: routeId ?? this.routeId,
      customerId: customerId ?? this.customerId,
      visitOrder: visitOrder ?? this.visitOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (routeId.present) {
      map['route_id'] = Variable<String>(routeId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (visitOrder.present) {
      map['visit_order'] = Variable<int>(visitOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalRouteCustomersCompanion(')
          ..write('routeId: $routeId, ')
          ..write('customerId: $customerId, ')
          ..write('visitOrder: $visitOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalTrips extends Table with TableInfo<LocalTrips, LocalTrip> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalTrips(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _routeIdMeta = const VerificationMeta(
    'routeId',
  );
  late final GeneratedColumn<String> routeId = GeneratedColumn<String>(
    'route_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _scheduledDateMeta = const VerificationMeta(
    'scheduledDate',
  );
  late final GeneratedColumn<String> scheduledDate = GeneratedColumn<String>(
    'scheduled_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _customersJsonMeta = const VerificationMeta(
    'customersJson',
  );
  late final GeneratedColumn<String> customersJson = GeneratedColumn<String>(
    'customers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    number,
    routeId,
    scheduledDate,
    status,
    customersJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_trips';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalTrip> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('route_id')) {
      context.handle(
        _routeIdMeta,
        routeId.isAcceptableOrUnknown(data['route_id']!, _routeIdMeta),
      );
    }
    if (data.containsKey('scheduled_date')) {
      context.handle(
        _scheduledDateMeta,
        scheduledDate.isAcceptableOrUnknown(
          data['scheduled_date']!,
          _scheduledDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledDateMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('customers_json')) {
      context.handle(
        _customersJsonMeta,
        customersJson.isAcceptableOrUnknown(
          data['customers_json']!,
          _customersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_customersJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalTrip map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalTrip(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      routeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route_id'],
      ),
      scheduledDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_date'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      customersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customers_json'],
      )!,
    );
  }

  @override
  LocalTrips createAlias(String alias) {
    return LocalTrips(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalTrip extends DataClass implements Insertable<LocalTrip> {
  final String id;
  final String number;
  final String? routeId;
  final String scheduledDate;
  final String status;
  final String customersJson;
  const LocalTrip({
    required this.id,
    required this.number,
    this.routeId,
    required this.scheduledDate,
    required this.status,
    required this.customersJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['number'] = Variable<String>(number);
    if (!nullToAbsent || routeId != null) {
      map['route_id'] = Variable<String>(routeId);
    }
    map['scheduled_date'] = Variable<String>(scheduledDate);
    map['status'] = Variable<String>(status);
    map['customers_json'] = Variable<String>(customersJson);
    return map;
  }

  LocalTripsCompanion toCompanion(bool nullToAbsent) {
    return LocalTripsCompanion(
      id: Value(id),
      number: Value(number),
      routeId: routeId == null && nullToAbsent
          ? const Value.absent()
          : Value(routeId),
      scheduledDate: Value(scheduledDate),
      status: Value(status),
      customersJson: Value(customersJson),
    );
  }

  factory LocalTrip.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalTrip(
      id: serializer.fromJson<String>(json['id']),
      number: serializer.fromJson<String>(json['number']),
      routeId: serializer.fromJson<String?>(json['route_id']),
      scheduledDate: serializer.fromJson<String>(json['scheduled_date']),
      status: serializer.fromJson<String>(json['status']),
      customersJson: serializer.fromJson<String>(json['customers_json']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'number': serializer.toJson<String>(number),
      'route_id': serializer.toJson<String?>(routeId),
      'scheduled_date': serializer.toJson<String>(scheduledDate),
      'status': serializer.toJson<String>(status),
      'customers_json': serializer.toJson<String>(customersJson),
    };
  }

  LocalTrip copyWith({
    String? id,
    String? number,
    Value<String?> routeId = const Value.absent(),
    String? scheduledDate,
    String? status,
    String? customersJson,
  }) => LocalTrip(
    id: id ?? this.id,
    number: number ?? this.number,
    routeId: routeId.present ? routeId.value : this.routeId,
    scheduledDate: scheduledDate ?? this.scheduledDate,
    status: status ?? this.status,
    customersJson: customersJson ?? this.customersJson,
  );
  LocalTrip copyWithCompanion(LocalTripsCompanion data) {
    return LocalTrip(
      id: data.id.present ? data.id.value : this.id,
      number: data.number.present ? data.number.value : this.number,
      routeId: data.routeId.present ? data.routeId.value : this.routeId,
      scheduledDate: data.scheduledDate.present
          ? data.scheduledDate.value
          : this.scheduledDate,
      status: data.status.present ? data.status.value : this.status,
      customersJson: data.customersJson.present
          ? data.customersJson.value
          : this.customersJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalTrip(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('routeId: $routeId, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('status: $status, ')
          ..write('customersJson: $customersJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, number, routeId, scheduledDate, status, customersJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalTrip &&
          other.id == this.id &&
          other.number == this.number &&
          other.routeId == this.routeId &&
          other.scheduledDate == this.scheduledDate &&
          other.status == this.status &&
          other.customersJson == this.customersJson);
}

class LocalTripsCompanion extends UpdateCompanion<LocalTrip> {
  final Value<String> id;
  final Value<String> number;
  final Value<String?> routeId;
  final Value<String> scheduledDate;
  final Value<String> status;
  final Value<String> customersJson;
  final Value<int> rowid;
  const LocalTripsCompanion({
    this.id = const Value.absent(),
    this.number = const Value.absent(),
    this.routeId = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.status = const Value.absent(),
    this.customersJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalTripsCompanion.insert({
    required String id,
    required String number,
    this.routeId = const Value.absent(),
    required String scheduledDate,
    required String status,
    required String customersJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       number = Value(number),
       scheduledDate = Value(scheduledDate),
       status = Value(status),
       customersJson = Value(customersJson);
  static Insertable<LocalTrip> custom({
    Expression<String>? id,
    Expression<String>? number,
    Expression<String>? routeId,
    Expression<String>? scheduledDate,
    Expression<String>? status,
    Expression<String>? customersJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (number != null) 'number': number,
      if (routeId != null) 'route_id': routeId,
      if (scheduledDate != null) 'scheduled_date': scheduledDate,
      if (status != null) 'status': status,
      if (customersJson != null) 'customers_json': customersJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalTripsCompanion copyWith({
    Value<String>? id,
    Value<String>? number,
    Value<String?>? routeId,
    Value<String>? scheduledDate,
    Value<String>? status,
    Value<String>? customersJson,
    Value<int>? rowid,
  }) {
    return LocalTripsCompanion(
      id: id ?? this.id,
      number: number ?? this.number,
      routeId: routeId ?? this.routeId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      status: status ?? this.status,
      customersJson: customersJson ?? this.customersJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (routeId.present) {
      map['route_id'] = Variable<String>(routeId.value);
    }
    if (scheduledDate.present) {
      map['scheduled_date'] = Variable<String>(scheduledDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (customersJson.present) {
      map['customers_json'] = Variable<String>(customersJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalTripsCompanion(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('routeId: $routeId, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('status: $status, ')
          ..write('customersJson: $customersJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalDispatchOrders extends Table
    with TableInfo<LocalDispatchOrders, LocalDispatchOrder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalDispatchOrders(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _itemsJsonMeta = const VerificationMeta(
    'itemsJson',
  );
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
    'items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _confirmedAtMeta = const VerificationMeta(
    'confirmedAt',
  );
  late final GeneratedColumn<int> confirmedAt = GeneratedColumn<int>(
    'confirmed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    number,
    tripId,
    status,
    itemsJson,
    confirmedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_dispatch_orders';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalDispatchOrder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('items_json')) {
      context.handle(
        _itemsJsonMeta,
        itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_itemsJsonMeta);
    }
    if (data.containsKey('confirmed_at')) {
      context.handle(
        _confirmedAtMeta,
        confirmedAt.isAcceptableOrUnknown(
          data['confirmed_at']!,
          _confirmedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalDispatchOrder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalDispatchOrder(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      itemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items_json'],
      )!,
      confirmedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}confirmed_at'],
      ),
    );
  }

  @override
  LocalDispatchOrders createAlias(String alias) {
    return LocalDispatchOrders(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalDispatchOrder extends DataClass
    implements Insertable<LocalDispatchOrder> {
  final String id;
  final String number;
  final String tripId;
  final String status;
  final String itemsJson;
  final int? confirmedAt;
  const LocalDispatchOrder({
    required this.id,
    required this.number,
    required this.tripId,
    required this.status,
    required this.itemsJson,
    this.confirmedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['number'] = Variable<String>(number);
    map['trip_id'] = Variable<String>(tripId);
    map['status'] = Variable<String>(status);
    map['items_json'] = Variable<String>(itemsJson);
    if (!nullToAbsent || confirmedAt != null) {
      map['confirmed_at'] = Variable<int>(confirmedAt);
    }
    return map;
  }

  LocalDispatchOrdersCompanion toCompanion(bool nullToAbsent) {
    return LocalDispatchOrdersCompanion(
      id: Value(id),
      number: Value(number),
      tripId: Value(tripId),
      status: Value(status),
      itemsJson: Value(itemsJson),
      confirmedAt: confirmedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(confirmedAt),
    );
  }

  factory LocalDispatchOrder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalDispatchOrder(
      id: serializer.fromJson<String>(json['id']),
      number: serializer.fromJson<String>(json['number']),
      tripId: serializer.fromJson<String>(json['trip_id']),
      status: serializer.fromJson<String>(json['status']),
      itemsJson: serializer.fromJson<String>(json['items_json']),
      confirmedAt: serializer.fromJson<int?>(json['confirmed_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'number': serializer.toJson<String>(number),
      'trip_id': serializer.toJson<String>(tripId),
      'status': serializer.toJson<String>(status),
      'items_json': serializer.toJson<String>(itemsJson),
      'confirmed_at': serializer.toJson<int?>(confirmedAt),
    };
  }

  LocalDispatchOrder copyWith({
    String? id,
    String? number,
    String? tripId,
    String? status,
    String? itemsJson,
    Value<int?> confirmedAt = const Value.absent(),
  }) => LocalDispatchOrder(
    id: id ?? this.id,
    number: number ?? this.number,
    tripId: tripId ?? this.tripId,
    status: status ?? this.status,
    itemsJson: itemsJson ?? this.itemsJson,
    confirmedAt: confirmedAt.present ? confirmedAt.value : this.confirmedAt,
  );
  LocalDispatchOrder copyWithCompanion(LocalDispatchOrdersCompanion data) {
    return LocalDispatchOrder(
      id: data.id.present ? data.id.value : this.id,
      number: data.number.present ? data.number.value : this.number,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      status: data.status.present ? data.status.value : this.status,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      confirmedAt: data.confirmedAt.present
          ? data.confirmedAt.value
          : this.confirmedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalDispatchOrder(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('tripId: $tripId, ')
          ..write('status: $status, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('confirmedAt: $confirmedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, number, tripId, status, itemsJson, confirmedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalDispatchOrder &&
          other.id == this.id &&
          other.number == this.number &&
          other.tripId == this.tripId &&
          other.status == this.status &&
          other.itemsJson == this.itemsJson &&
          other.confirmedAt == this.confirmedAt);
}

class LocalDispatchOrdersCompanion extends UpdateCompanion<LocalDispatchOrder> {
  final Value<String> id;
  final Value<String> number;
  final Value<String> tripId;
  final Value<String> status;
  final Value<String> itemsJson;
  final Value<int?> confirmedAt;
  final Value<int> rowid;
  const LocalDispatchOrdersCompanion({
    this.id = const Value.absent(),
    this.number = const Value.absent(),
    this.tripId = const Value.absent(),
    this.status = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.confirmedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalDispatchOrdersCompanion.insert({
    required String id,
    required String number,
    required String tripId,
    required String status,
    required String itemsJson,
    this.confirmedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       number = Value(number),
       tripId = Value(tripId),
       status = Value(status),
       itemsJson = Value(itemsJson);
  static Insertable<LocalDispatchOrder> custom({
    Expression<String>? id,
    Expression<String>? number,
    Expression<String>? tripId,
    Expression<String>? status,
    Expression<String>? itemsJson,
    Expression<int>? confirmedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (number != null) 'number': number,
      if (tripId != null) 'trip_id': tripId,
      if (status != null) 'status': status,
      if (itemsJson != null) 'items_json': itemsJson,
      if (confirmedAt != null) 'confirmed_at': confirmedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalDispatchOrdersCompanion copyWith({
    Value<String>? id,
    Value<String>? number,
    Value<String>? tripId,
    Value<String>? status,
    Value<String>? itemsJson,
    Value<int?>? confirmedAt,
    Value<int>? rowid,
  }) {
    return LocalDispatchOrdersCompanion(
      id: id ?? this.id,
      number: number ?? this.number,
      tripId: tripId ?? this.tripId,
      status: status ?? this.status,
      itemsJson: itemsJson ?? this.itemsJson,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (confirmedAt.present) {
      map['confirmed_at'] = Variable<int>(confirmedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalDispatchOrdersCompanion(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('tripId: $tripId, ')
          ..write('status: $status, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('confirmedAt: $confirmedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalInventoryMovements extends Table
    with TableInfo<LocalInventoryMovements, LocalInventoryMovement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalInventoryMovements(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bucketMeta = const VerificationMeta('bucket');
  late final GeneratedColumn<String> bucket = GeneratedColumn<String>(
    'bucket',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (bucket IN (\'sellable\', \'damaged\', \'expired\', \'quarantine\'))',
  );
  static const VerificationMeta _qtyDeltaMeta = const VerificationMeta(
    'qtyDelta',
  );
  late final GeneratedColumn<int> qtyDelta = GeneratedColumn<int>(
    'qty_delta',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (qty_delta <> 0)',
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sourceIdMeta = const VerificationMeta(
    'sourceId',
  );
  late final GeneratedColumn<String> sourceId = GeneratedColumn<String>(
    'source_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (origin IN (\'server\', \'device\'))',
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  late final GeneratedColumn<int> occurredAt = GeneratedColumn<int>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    productId,
    batchId,
    bucket,
    qtyDelta,
    sourceType,
    sourceId,
    origin,
    occurredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_inventory_movements';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalInventoryMovement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('bucket')) {
      context.handle(
        _bucketMeta,
        bucket.isAcceptableOrUnknown(data['bucket']!, _bucketMeta),
      );
    } else if (isInserting) {
      context.missing(_bucketMeta);
    }
    if (data.containsKey('qty_delta')) {
      context.handle(
        _qtyDeltaMeta,
        qtyDelta.isAcceptableOrUnknown(data['qty_delta']!, _qtyDeltaMeta),
      );
    } else if (isInserting) {
      context.missing(_qtyDeltaMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('source_id')) {
      context.handle(
        _sourceIdMeta,
        sourceId.isAcceptableOrUnknown(data['source_id']!, _sourceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceIdMeta);
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalInventoryMovement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalInventoryMovement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      )!,
      bucket: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bucket'],
      )!,
      qtyDelta: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty_delta'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      sourceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_id'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}occurred_at'],
      )!,
    );
  }

  @override
  LocalInventoryMovements createAlias(String alias) {
    return LocalInventoryMovements(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalInventoryMovement extends DataClass
    implements Insertable<LocalInventoryMovement> {
  final String id;
  final String type;
  final String productId;
  final String batchId;
  final String bucket;
  final int qtyDelta;
  final String sourceType;
  final String sourceId;
  final String origin;
  final int occurredAt;
  const LocalInventoryMovement({
    required this.id,
    required this.type,
    required this.productId,
    required this.batchId,
    required this.bucket,
    required this.qtyDelta,
    required this.sourceType,
    required this.sourceId,
    required this.origin,
    required this.occurredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['type'] = Variable<String>(type);
    map['product_id'] = Variable<String>(productId);
    map['batch_id'] = Variable<String>(batchId);
    map['bucket'] = Variable<String>(bucket);
    map['qty_delta'] = Variable<int>(qtyDelta);
    map['source_type'] = Variable<String>(sourceType);
    map['source_id'] = Variable<String>(sourceId);
    map['origin'] = Variable<String>(origin);
    map['occurred_at'] = Variable<int>(occurredAt);
    return map;
  }

  LocalInventoryMovementsCompanion toCompanion(bool nullToAbsent) {
    return LocalInventoryMovementsCompanion(
      id: Value(id),
      type: Value(type),
      productId: Value(productId),
      batchId: Value(batchId),
      bucket: Value(bucket),
      qtyDelta: Value(qtyDelta),
      sourceType: Value(sourceType),
      sourceId: Value(sourceId),
      origin: Value(origin),
      occurredAt: Value(occurredAt),
    );
  }

  factory LocalInventoryMovement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalInventoryMovement(
      id: serializer.fromJson<String>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      productId: serializer.fromJson<String>(json['product_id']),
      batchId: serializer.fromJson<String>(json['batch_id']),
      bucket: serializer.fromJson<String>(json['bucket']),
      qtyDelta: serializer.fromJson<int>(json['qty_delta']),
      sourceType: serializer.fromJson<String>(json['source_type']),
      sourceId: serializer.fromJson<String>(json['source_id']),
      origin: serializer.fromJson<String>(json['origin']),
      occurredAt: serializer.fromJson<int>(json['occurred_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'type': serializer.toJson<String>(type),
      'product_id': serializer.toJson<String>(productId),
      'batch_id': serializer.toJson<String>(batchId),
      'bucket': serializer.toJson<String>(bucket),
      'qty_delta': serializer.toJson<int>(qtyDelta),
      'source_type': serializer.toJson<String>(sourceType),
      'source_id': serializer.toJson<String>(sourceId),
      'origin': serializer.toJson<String>(origin),
      'occurred_at': serializer.toJson<int>(occurredAt),
    };
  }

  LocalInventoryMovement copyWith({
    String? id,
    String? type,
    String? productId,
    String? batchId,
    String? bucket,
    int? qtyDelta,
    String? sourceType,
    String? sourceId,
    String? origin,
    int? occurredAt,
  }) => LocalInventoryMovement(
    id: id ?? this.id,
    type: type ?? this.type,
    productId: productId ?? this.productId,
    batchId: batchId ?? this.batchId,
    bucket: bucket ?? this.bucket,
    qtyDelta: qtyDelta ?? this.qtyDelta,
    sourceType: sourceType ?? this.sourceType,
    sourceId: sourceId ?? this.sourceId,
    origin: origin ?? this.origin,
    occurredAt: occurredAt ?? this.occurredAt,
  );
  LocalInventoryMovement copyWithCompanion(
    LocalInventoryMovementsCompanion data,
  ) {
    return LocalInventoryMovement(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      productId: data.productId.present ? data.productId.value : this.productId,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      bucket: data.bucket.present ? data.bucket.value : this.bucket,
      qtyDelta: data.qtyDelta.present ? data.qtyDelta.value : this.qtyDelta,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      sourceId: data.sourceId.present ? data.sourceId.value : this.sourceId,
      origin: data.origin.present ? data.origin.value : this.origin,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalInventoryMovement(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('bucket: $bucket, ')
          ..write('qtyDelta: $qtyDelta, ')
          ..write('sourceType: $sourceType, ')
          ..write('sourceId: $sourceId, ')
          ..write('origin: $origin, ')
          ..write('occurredAt: $occurredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    productId,
    batchId,
    bucket,
    qtyDelta,
    sourceType,
    sourceId,
    origin,
    occurredAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalInventoryMovement &&
          other.id == this.id &&
          other.type == this.type &&
          other.productId == this.productId &&
          other.batchId == this.batchId &&
          other.bucket == this.bucket &&
          other.qtyDelta == this.qtyDelta &&
          other.sourceType == this.sourceType &&
          other.sourceId == this.sourceId &&
          other.origin == this.origin &&
          other.occurredAt == this.occurredAt);
}

class LocalInventoryMovementsCompanion
    extends UpdateCompanion<LocalInventoryMovement> {
  final Value<String> id;
  final Value<String> type;
  final Value<String> productId;
  final Value<String> batchId;
  final Value<String> bucket;
  final Value<int> qtyDelta;
  final Value<String> sourceType;
  final Value<String> sourceId;
  final Value<String> origin;
  final Value<int> occurredAt;
  final Value<int> rowid;
  const LocalInventoryMovementsCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.productId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.bucket = const Value.absent(),
    this.qtyDelta = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.sourceId = const Value.absent(),
    this.origin = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalInventoryMovementsCompanion.insert({
    required String id,
    required String type,
    required String productId,
    required String batchId,
    required String bucket,
    required int qtyDelta,
    required String sourceType,
    required String sourceId,
    required String origin,
    required int occurredAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       type = Value(type),
       productId = Value(productId),
       batchId = Value(batchId),
       bucket = Value(bucket),
       qtyDelta = Value(qtyDelta),
       sourceType = Value(sourceType),
       sourceId = Value(sourceId),
       origin = Value(origin),
       occurredAt = Value(occurredAt);
  static Insertable<LocalInventoryMovement> custom({
    Expression<String>? id,
    Expression<String>? type,
    Expression<String>? productId,
    Expression<String>? batchId,
    Expression<String>? bucket,
    Expression<int>? qtyDelta,
    Expression<String>? sourceType,
    Expression<String>? sourceId,
    Expression<String>? origin,
    Expression<int>? occurredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (productId != null) 'product_id': productId,
      if (batchId != null) 'batch_id': batchId,
      if (bucket != null) 'bucket': bucket,
      if (qtyDelta != null) 'qty_delta': qtyDelta,
      if (sourceType != null) 'source_type': sourceType,
      if (sourceId != null) 'source_id': sourceId,
      if (origin != null) 'origin': origin,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalInventoryMovementsCompanion copyWith({
    Value<String>? id,
    Value<String>? type,
    Value<String>? productId,
    Value<String>? batchId,
    Value<String>? bucket,
    Value<int>? qtyDelta,
    Value<String>? sourceType,
    Value<String>? sourceId,
    Value<String>? origin,
    Value<int>? occurredAt,
    Value<int>? rowid,
  }) {
    return LocalInventoryMovementsCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      productId: productId ?? this.productId,
      batchId: batchId ?? this.batchId,
      bucket: bucket ?? this.bucket,
      qtyDelta: qtyDelta ?? this.qtyDelta,
      sourceType: sourceType ?? this.sourceType,
      sourceId: sourceId ?? this.sourceId,
      origin: origin ?? this.origin,
      occurredAt: occurredAt ?? this.occurredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (bucket.present) {
      map['bucket'] = Variable<String>(bucket.value);
    }
    if (qtyDelta.present) {
      map['qty_delta'] = Variable<int>(qtyDelta.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (sourceId.present) {
      map['source_id'] = Variable<String>(sourceId.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<int>(occurredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalInventoryMovementsCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('bucket: $bucket, ')
          ..write('qtyDelta: $qtyDelta, ')
          ..write('sourceType: $sourceType, ')
          ..write('sourceId: $sourceId, ')
          ..write('origin: $origin, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalStock extends Table with TableInfo<LocalStock, LocalStockData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalStock(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bucketMeta = const VerificationMeta('bucket');
  late final GeneratedColumn<String> bucket = GeneratedColumn<String>(
    'bucket',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _qtyMeta = const VerificationMeta('qty');
  late final GeneratedColumn<int> qty = GeneratedColumn<int>(
    'qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (qty >= 0)',
  );
  @override
  List<GeneratedColumn> get $columns => [productId, batchId, bucket, qty];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_stock';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalStockData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('bucket')) {
      context.handle(
        _bucketMeta,
        bucket.isAcceptableOrUnknown(data['bucket']!, _bucketMeta),
      );
    } else if (isInserting) {
      context.missing(_bucketMeta);
    }
    if (data.containsKey('qty')) {
      context.handle(
        _qtyMeta,
        qty.isAcceptableOrUnknown(data['qty']!, _qtyMeta),
      );
    } else if (isInserting) {
      context.missing(_qtyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {productId, batchId, bucket};
  @override
  LocalStockData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalStockData(
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      )!,
      bucket: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bucket'],
      )!,
      qty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}qty'],
      )!,
    );
  }

  @override
  LocalStock createAlias(String alias) {
    return LocalStock(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (product_id, batch_id, bucket)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LocalStockData extends DataClass implements Insertable<LocalStockData> {
  final String productId;
  final String batchId;
  final String bucket;
  final int qty;
  const LocalStockData({
    required this.productId,
    required this.batchId,
    required this.bucket,
    required this.qty,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['product_id'] = Variable<String>(productId);
    map['batch_id'] = Variable<String>(batchId);
    map['bucket'] = Variable<String>(bucket);
    map['qty'] = Variable<int>(qty);
    return map;
  }

  LocalStockCompanion toCompanion(bool nullToAbsent) {
    return LocalStockCompanion(
      productId: Value(productId),
      batchId: Value(batchId),
      bucket: Value(bucket),
      qty: Value(qty),
    );
  }

  factory LocalStockData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalStockData(
      productId: serializer.fromJson<String>(json['product_id']),
      batchId: serializer.fromJson<String>(json['batch_id']),
      bucket: serializer.fromJson<String>(json['bucket']),
      qty: serializer.fromJson<int>(json['qty']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'product_id': serializer.toJson<String>(productId),
      'batch_id': serializer.toJson<String>(batchId),
      'bucket': serializer.toJson<String>(bucket),
      'qty': serializer.toJson<int>(qty),
    };
  }

  LocalStockData copyWith({
    String? productId,
    String? batchId,
    String? bucket,
    int? qty,
  }) => LocalStockData(
    productId: productId ?? this.productId,
    batchId: batchId ?? this.batchId,
    bucket: bucket ?? this.bucket,
    qty: qty ?? this.qty,
  );
  LocalStockData copyWithCompanion(LocalStockCompanion data) {
    return LocalStockData(
      productId: data.productId.present ? data.productId.value : this.productId,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      bucket: data.bucket.present ? data.bucket.value : this.bucket,
      qty: data.qty.present ? data.qty.value : this.qty,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockData(')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('bucket: $bucket, ')
          ..write('qty: $qty')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(productId, batchId, bucket, qty);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalStockData &&
          other.productId == this.productId &&
          other.batchId == this.batchId &&
          other.bucket == this.bucket &&
          other.qty == this.qty);
}

class LocalStockCompanion extends UpdateCompanion<LocalStockData> {
  final Value<String> productId;
  final Value<String> batchId;
  final Value<String> bucket;
  final Value<int> qty;
  final Value<int> rowid;
  const LocalStockCompanion({
    this.productId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.bucket = const Value.absent(),
    this.qty = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalStockCompanion.insert({
    required String productId,
    required String batchId,
    required String bucket,
    required int qty,
    this.rowid = const Value.absent(),
  }) : productId = Value(productId),
       batchId = Value(batchId),
       bucket = Value(bucket),
       qty = Value(qty);
  static Insertable<LocalStockData> custom({
    Expression<String>? productId,
    Expression<String>? batchId,
    Expression<String>? bucket,
    Expression<int>? qty,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (productId != null) 'product_id': productId,
      if (batchId != null) 'batch_id': batchId,
      if (bucket != null) 'bucket': bucket,
      if (qty != null) 'qty': qty,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalStockCompanion copyWith({
    Value<String>? productId,
    Value<String>? batchId,
    Value<String>? bucket,
    Value<int>? qty,
    Value<int>? rowid,
  }) {
    return LocalStockCompanion(
      productId: productId ?? this.productId,
      batchId: batchId ?? this.batchId,
      bucket: bucket ?? this.bucket,
      qty: qty ?? this.qty,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (bucket.present) {
      map['bucket'] = Variable<String>(bucket.value);
    }
    if (qty.present) {
      map['qty'] = Variable<int>(qty.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalStockCompanion(')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('bucket: $bucket, ')
          ..write('qty: $qty, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalInvoices extends Table with TableInfo<LocalInvoices, LocalInvoice> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalInvoices(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _paymentTermsMeta = const VerificationMeta(
    'paymentTerms',
  );
  late final GeneratedColumn<String> paymentTerms = GeneratedColumn<String>(
    'payment_terms',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _subtotalMeta = const VerificationMeta(
    'subtotal',
  );
  late final GeneratedColumn<int> subtotal = GeneratedColumn<int>(
    'subtotal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _discountTotalMeta = const VerificationMeta(
    'discountTotal',
  );
  late final GeneratedColumn<int> discountTotal = GeneratedColumn<int>(
    'discount_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _taxTotalMeta = const VerificationMeta(
    'taxTotal',
  );
  late final GeneratedColumn<int> taxTotal = GeneratedColumn<int>(
    'tax_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _totalMeta = const VerificationMeta('total');
  late final GeneratedColumn<int> total = GeneratedColumn<int>(
    'total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _paidMeta = const VerificationMeta('paid');
  late final GeneratedColumn<int> paid = GeneratedColumn<int>(
    'paid',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _issuedAtMeta = const VerificationMeta(
    'issuedAt',
  );
  late final GeneratedColumn<int> issuedAt = GeneratedColumn<int>(
    'issued_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    number,
    opId,
    customerId,
    tripId,
    paymentTerms,
    subtotal,
    discountTotal,
    taxTotal,
    total,
    paid,
    issuedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_invoices';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalInvoice> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('payment_terms')) {
      context.handle(
        _paymentTermsMeta,
        paymentTerms.isAcceptableOrUnknown(
          data['payment_terms']!,
          _paymentTermsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_paymentTermsMeta);
    }
    if (data.containsKey('subtotal')) {
      context.handle(
        _subtotalMeta,
        subtotal.isAcceptableOrUnknown(data['subtotal']!, _subtotalMeta),
      );
    } else if (isInserting) {
      context.missing(_subtotalMeta);
    }
    if (data.containsKey('discount_total')) {
      context.handle(
        _discountTotalMeta,
        discountTotal.isAcceptableOrUnknown(
          data['discount_total']!,
          _discountTotalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discountTotalMeta);
    }
    if (data.containsKey('tax_total')) {
      context.handle(
        _taxTotalMeta,
        taxTotal.isAcceptableOrUnknown(data['tax_total']!, _taxTotalMeta),
      );
    } else if (isInserting) {
      context.missing(_taxTotalMeta);
    }
    if (data.containsKey('total')) {
      context.handle(
        _totalMeta,
        total.isAcceptableOrUnknown(data['total']!, _totalMeta),
      );
    } else if (isInserting) {
      context.missing(_totalMeta);
    }
    if (data.containsKey('paid')) {
      context.handle(
        _paidMeta,
        paid.isAcceptableOrUnknown(data['paid']!, _paidMeta),
      );
    } else if (isInserting) {
      context.missing(_paidMeta);
    }
    if (data.containsKey('issued_at')) {
      context.handle(
        _issuedAtMeta,
        issuedAt.isAcceptableOrUnknown(data['issued_at']!, _issuedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_issuedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalInvoice map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalInvoice(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      paymentTerms: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_terms'],
      )!,
      subtotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}subtotal'],
      )!,
      discountTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount_total'],
      )!,
      taxTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_total'],
      )!,
      total: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total'],
      )!,
      paid: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paid'],
      )!,
      issuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}issued_at'],
      )!,
    );
  }

  @override
  LocalInvoices createAlias(String alias) {
    return LocalInvoices(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalInvoice extends DataClass implements Insertable<LocalInvoice> {
  final String id;
  final String number;
  final String opId;
  final String customerId;
  final String? tripId;
  final String paymentTerms;
  final int subtotal;
  final int discountTotal;
  final int taxTotal;
  final int total;
  final int paid;
  final int issuedAt;
  const LocalInvoice({
    required this.id,
    required this.number,
    required this.opId,
    required this.customerId,
    this.tripId,
    required this.paymentTerms,
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
    required this.total,
    required this.paid,
    required this.issuedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['number'] = Variable<String>(number);
    map['op_id'] = Variable<String>(opId);
    map['customer_id'] = Variable<String>(customerId);
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    map['payment_terms'] = Variable<String>(paymentTerms);
    map['subtotal'] = Variable<int>(subtotal);
    map['discount_total'] = Variable<int>(discountTotal);
    map['tax_total'] = Variable<int>(taxTotal);
    map['total'] = Variable<int>(total);
    map['paid'] = Variable<int>(paid);
    map['issued_at'] = Variable<int>(issuedAt);
    return map;
  }

  LocalInvoicesCompanion toCompanion(bool nullToAbsent) {
    return LocalInvoicesCompanion(
      id: Value(id),
      number: Value(number),
      opId: Value(opId),
      customerId: Value(customerId),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      paymentTerms: Value(paymentTerms),
      subtotal: Value(subtotal),
      discountTotal: Value(discountTotal),
      taxTotal: Value(taxTotal),
      total: Value(total),
      paid: Value(paid),
      issuedAt: Value(issuedAt),
    );
  }

  factory LocalInvoice.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalInvoice(
      id: serializer.fromJson<String>(json['id']),
      number: serializer.fromJson<String>(json['number']),
      opId: serializer.fromJson<String>(json['op_id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      tripId: serializer.fromJson<String?>(json['trip_id']),
      paymentTerms: serializer.fromJson<String>(json['payment_terms']),
      subtotal: serializer.fromJson<int>(json['subtotal']),
      discountTotal: serializer.fromJson<int>(json['discount_total']),
      taxTotal: serializer.fromJson<int>(json['tax_total']),
      total: serializer.fromJson<int>(json['total']),
      paid: serializer.fromJson<int>(json['paid']),
      issuedAt: serializer.fromJson<int>(json['issued_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'number': serializer.toJson<String>(number),
      'op_id': serializer.toJson<String>(opId),
      'customer_id': serializer.toJson<String>(customerId),
      'trip_id': serializer.toJson<String?>(tripId),
      'payment_terms': serializer.toJson<String>(paymentTerms),
      'subtotal': serializer.toJson<int>(subtotal),
      'discount_total': serializer.toJson<int>(discountTotal),
      'tax_total': serializer.toJson<int>(taxTotal),
      'total': serializer.toJson<int>(total),
      'paid': serializer.toJson<int>(paid),
      'issued_at': serializer.toJson<int>(issuedAt),
    };
  }

  LocalInvoice copyWith({
    String? id,
    String? number,
    String? opId,
    String? customerId,
    Value<String?> tripId = const Value.absent(),
    String? paymentTerms,
    int? subtotal,
    int? discountTotal,
    int? taxTotal,
    int? total,
    int? paid,
    int? issuedAt,
  }) => LocalInvoice(
    id: id ?? this.id,
    number: number ?? this.number,
    opId: opId ?? this.opId,
    customerId: customerId ?? this.customerId,
    tripId: tripId.present ? tripId.value : this.tripId,
    paymentTerms: paymentTerms ?? this.paymentTerms,
    subtotal: subtotal ?? this.subtotal,
    discountTotal: discountTotal ?? this.discountTotal,
    taxTotal: taxTotal ?? this.taxTotal,
    total: total ?? this.total,
    paid: paid ?? this.paid,
    issuedAt: issuedAt ?? this.issuedAt,
  );
  LocalInvoice copyWithCompanion(LocalInvoicesCompanion data) {
    return LocalInvoice(
      id: data.id.present ? data.id.value : this.id,
      number: data.number.present ? data.number.value : this.number,
      opId: data.opId.present ? data.opId.value : this.opId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      paymentTerms: data.paymentTerms.present
          ? data.paymentTerms.value
          : this.paymentTerms,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      discountTotal: data.discountTotal.present
          ? data.discountTotal.value
          : this.discountTotal,
      taxTotal: data.taxTotal.present ? data.taxTotal.value : this.taxTotal,
      total: data.total.present ? data.total.value : this.total,
      paid: data.paid.present ? data.paid.value : this.paid,
      issuedAt: data.issuedAt.present ? data.issuedAt.value : this.issuedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalInvoice(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('tripId: $tripId, ')
          ..write('paymentTerms: $paymentTerms, ')
          ..write('subtotal: $subtotal, ')
          ..write('discountTotal: $discountTotal, ')
          ..write('taxTotal: $taxTotal, ')
          ..write('total: $total, ')
          ..write('paid: $paid, ')
          ..write('issuedAt: $issuedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    number,
    opId,
    customerId,
    tripId,
    paymentTerms,
    subtotal,
    discountTotal,
    taxTotal,
    total,
    paid,
    issuedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalInvoice &&
          other.id == this.id &&
          other.number == this.number &&
          other.opId == this.opId &&
          other.customerId == this.customerId &&
          other.tripId == this.tripId &&
          other.paymentTerms == this.paymentTerms &&
          other.subtotal == this.subtotal &&
          other.discountTotal == this.discountTotal &&
          other.taxTotal == this.taxTotal &&
          other.total == this.total &&
          other.paid == this.paid &&
          other.issuedAt == this.issuedAt);
}

class LocalInvoicesCompanion extends UpdateCompanion<LocalInvoice> {
  final Value<String> id;
  final Value<String> number;
  final Value<String> opId;
  final Value<String> customerId;
  final Value<String?> tripId;
  final Value<String> paymentTerms;
  final Value<int> subtotal;
  final Value<int> discountTotal;
  final Value<int> taxTotal;
  final Value<int> total;
  final Value<int> paid;
  final Value<int> issuedAt;
  final Value<int> rowid;
  const LocalInvoicesCompanion({
    this.id = const Value.absent(),
    this.number = const Value.absent(),
    this.opId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.paymentTerms = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.discountTotal = const Value.absent(),
    this.taxTotal = const Value.absent(),
    this.total = const Value.absent(),
    this.paid = const Value.absent(),
    this.issuedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalInvoicesCompanion.insert({
    required String id,
    required String number,
    required String opId,
    required String customerId,
    this.tripId = const Value.absent(),
    required String paymentTerms,
    required int subtotal,
    required int discountTotal,
    required int taxTotal,
    required int total,
    required int paid,
    required int issuedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       number = Value(number),
       opId = Value(opId),
       customerId = Value(customerId),
       paymentTerms = Value(paymentTerms),
       subtotal = Value(subtotal),
       discountTotal = Value(discountTotal),
       taxTotal = Value(taxTotal),
       total = Value(total),
       paid = Value(paid),
       issuedAt = Value(issuedAt);
  static Insertable<LocalInvoice> custom({
    Expression<String>? id,
    Expression<String>? number,
    Expression<String>? opId,
    Expression<String>? customerId,
    Expression<String>? tripId,
    Expression<String>? paymentTerms,
    Expression<int>? subtotal,
    Expression<int>? discountTotal,
    Expression<int>? taxTotal,
    Expression<int>? total,
    Expression<int>? paid,
    Expression<int>? issuedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (number != null) 'number': number,
      if (opId != null) 'op_id': opId,
      if (customerId != null) 'customer_id': customerId,
      if (tripId != null) 'trip_id': tripId,
      if (paymentTerms != null) 'payment_terms': paymentTerms,
      if (subtotal != null) 'subtotal': subtotal,
      if (discountTotal != null) 'discount_total': discountTotal,
      if (taxTotal != null) 'tax_total': taxTotal,
      if (total != null) 'total': total,
      if (paid != null) 'paid': paid,
      if (issuedAt != null) 'issued_at': issuedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalInvoicesCompanion copyWith({
    Value<String>? id,
    Value<String>? number,
    Value<String>? opId,
    Value<String>? customerId,
    Value<String?>? tripId,
    Value<String>? paymentTerms,
    Value<int>? subtotal,
    Value<int>? discountTotal,
    Value<int>? taxTotal,
    Value<int>? total,
    Value<int>? paid,
    Value<int>? issuedAt,
    Value<int>? rowid,
  }) {
    return LocalInvoicesCompanion(
      id: id ?? this.id,
      number: number ?? this.number,
      opId: opId ?? this.opId,
      customerId: customerId ?? this.customerId,
      tripId: tripId ?? this.tripId,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      subtotal: subtotal ?? this.subtotal,
      discountTotal: discountTotal ?? this.discountTotal,
      taxTotal: taxTotal ?? this.taxTotal,
      total: total ?? this.total,
      paid: paid ?? this.paid,
      issuedAt: issuedAt ?? this.issuedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (paymentTerms.present) {
      map['payment_terms'] = Variable<String>(paymentTerms.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<int>(subtotal.value);
    }
    if (discountTotal.present) {
      map['discount_total'] = Variable<int>(discountTotal.value);
    }
    if (taxTotal.present) {
      map['tax_total'] = Variable<int>(taxTotal.value);
    }
    if (total.present) {
      map['total'] = Variable<int>(total.value);
    }
    if (paid.present) {
      map['paid'] = Variable<int>(paid.value);
    }
    if (issuedAt.present) {
      map['issued_at'] = Variable<int>(issuedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalInvoicesCompanion(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('tripId: $tripId, ')
          ..write('paymentTerms: $paymentTerms, ')
          ..write('subtotal: $subtotal, ')
          ..write('discountTotal: $discountTotal, ')
          ..write('taxTotal: $taxTotal, ')
          ..write('total: $total, ')
          ..write('paid: $paid, ')
          ..write('issuedAt: $issuedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalInvoiceItems extends Table
    with TableInfo<LocalInvoiceItems, LocalInvoiceItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalInvoiceItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _invoiceIdMeta = const VerificationMeta(
    'invoiceId',
  );
  late final GeneratedColumn<String> invoiceId = GeneratedColumn<String>(
    'invoice_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES local_invoices(id)',
  );
  static const VerificationMeta _lineNoMeta = const VerificationMeta('lineNo');
  late final GeneratedColumn<int> lineNo = GeneratedColumn<int>(
    'line_no',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _productNameSnapshotMeta =
      const VerificationMeta('productNameSnapshot');
  late final GeneratedColumn<String> productNameSnapshot =
      GeneratedColumn<String>(
        'product_name_snapshot',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      );
  static const VerificationMeta _unitIdMeta = const VerificationMeta('unitId');
  late final GeneratedColumn<String> unitId = GeneratedColumn<String>(
    'unit_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _unitFactorMeta = const VerificationMeta(
    'unitFactor',
  );
  late final GeneratedColumn<int> unitFactor = GeneratedColumn<int>(
    'unit_factor',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _unitQtyMeta = const VerificationMeta(
    'unitQty',
  );
  late final GeneratedColumn<int> unitQty = GeneratedColumn<int>(
    'unit_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _baseQtyMeta = const VerificationMeta(
    'baseQty',
  );
  late final GeneratedColumn<int> baseQty = GeneratedColumn<int>(
    'base_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _listPriceMeta = const VerificationMeta(
    'listPrice',
  );
  late final GeneratedColumn<int> listPrice = GeneratedColumn<int>(
    'list_price',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _unitPriceMeta = const VerificationMeta(
    'unitPrice',
  );
  late final GeneratedColumn<int> unitPrice = GeneratedColumn<int>(
    'unit_price',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _priceSourceMeta = const VerificationMeta(
    'priceSource',
  );
  late final GeneratedColumn<String> priceSource = GeneratedColumn<String>(
    'price_source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _discountMeta = const VerificationMeta(
    'discount',
  );
  late final GeneratedColumn<int> discount = GeneratedColumn<int>(
    'discount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _taxRateBpMeta = const VerificationMeta(
    'taxRateBp',
  );
  late final GeneratedColumn<int> taxRateBp = GeneratedColumn<int>(
    'tax_rate_bp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _taxMeta = const VerificationMeta('tax');
  late final GeneratedColumn<int> tax = GeneratedColumn<int>(
    'tax',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _lineTotalMeta = const VerificationMeta(
    'lineTotal',
  );
  late final GeneratedColumn<int> lineTotal = GeneratedColumn<int>(
    'line_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _promotionIdMeta = const VerificationMeta(
    'promotionId',
  );
  late final GeneratedColumn<String> promotionId = GeneratedColumn<String>(
    'promotion_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _isFreeMeta = const VerificationMeta('isFree');
  late final GeneratedColumn<int> isFree = GeneratedColumn<int>(
    'is_free',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    invoiceId,
    lineNo,
    productId,
    batchId,
    productNameSnapshot,
    unitId,
    unitFactor,
    unitQty,
    baseQty,
    listPrice,
    unitPrice,
    priceSource,
    discount,
    taxRateBp,
    tax,
    lineTotal,
    promotionId,
    isFree,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_invoice_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalInvoiceItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('invoice_id')) {
      context.handle(
        _invoiceIdMeta,
        invoiceId.isAcceptableOrUnknown(data['invoice_id']!, _invoiceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_invoiceIdMeta);
    }
    if (data.containsKey('line_no')) {
      context.handle(
        _lineNoMeta,
        lineNo.isAcceptableOrUnknown(data['line_no']!, _lineNoMeta),
      );
    } else if (isInserting) {
      context.missing(_lineNoMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('product_name_snapshot')) {
      context.handle(
        _productNameSnapshotMeta,
        productNameSnapshot.isAcceptableOrUnknown(
          data['product_name_snapshot']!,
          _productNameSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_productNameSnapshotMeta);
    }
    if (data.containsKey('unit_id')) {
      context.handle(
        _unitIdMeta,
        unitId.isAcceptableOrUnknown(data['unit_id']!, _unitIdMeta),
      );
    } else if (isInserting) {
      context.missing(_unitIdMeta);
    }
    if (data.containsKey('unit_factor')) {
      context.handle(
        _unitFactorMeta,
        unitFactor.isAcceptableOrUnknown(data['unit_factor']!, _unitFactorMeta),
      );
    } else if (isInserting) {
      context.missing(_unitFactorMeta);
    }
    if (data.containsKey('unit_qty')) {
      context.handle(
        _unitQtyMeta,
        unitQty.isAcceptableOrUnknown(data['unit_qty']!, _unitQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_unitQtyMeta);
    }
    if (data.containsKey('base_qty')) {
      context.handle(
        _baseQtyMeta,
        baseQty.isAcceptableOrUnknown(data['base_qty']!, _baseQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_baseQtyMeta);
    }
    if (data.containsKey('list_price')) {
      context.handle(
        _listPriceMeta,
        listPrice.isAcceptableOrUnknown(data['list_price']!, _listPriceMeta),
      );
    } else if (isInserting) {
      context.missing(_listPriceMeta);
    }
    if (data.containsKey('unit_price')) {
      context.handle(
        _unitPriceMeta,
        unitPrice.isAcceptableOrUnknown(data['unit_price']!, _unitPriceMeta),
      );
    } else if (isInserting) {
      context.missing(_unitPriceMeta);
    }
    if (data.containsKey('price_source')) {
      context.handle(
        _priceSourceMeta,
        priceSource.isAcceptableOrUnknown(
          data['price_source']!,
          _priceSourceMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_priceSourceMeta);
    }
    if (data.containsKey('discount')) {
      context.handle(
        _discountMeta,
        discount.isAcceptableOrUnknown(data['discount']!, _discountMeta),
      );
    } else if (isInserting) {
      context.missing(_discountMeta);
    }
    if (data.containsKey('tax_rate_bp')) {
      context.handle(
        _taxRateBpMeta,
        taxRateBp.isAcceptableOrUnknown(data['tax_rate_bp']!, _taxRateBpMeta),
      );
    } else if (isInserting) {
      context.missing(_taxRateBpMeta);
    }
    if (data.containsKey('tax')) {
      context.handle(
        _taxMeta,
        tax.isAcceptableOrUnknown(data['tax']!, _taxMeta),
      );
    } else if (isInserting) {
      context.missing(_taxMeta);
    }
    if (data.containsKey('line_total')) {
      context.handle(
        _lineTotalMeta,
        lineTotal.isAcceptableOrUnknown(data['line_total']!, _lineTotalMeta),
      );
    } else if (isInserting) {
      context.missing(_lineTotalMeta);
    }
    if (data.containsKey('promotion_id')) {
      context.handle(
        _promotionIdMeta,
        promotionId.isAcceptableOrUnknown(
          data['promotion_id']!,
          _promotionIdMeta,
        ),
      );
    }
    if (data.containsKey('is_free')) {
      context.handle(
        _isFreeMeta,
        isFree.isAcceptableOrUnknown(data['is_free']!, _isFreeMeta),
      );
    } else if (isInserting) {
      context.missing(_isFreeMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {invoiceId, lineNo},
  ];
  @override
  LocalInvoiceItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalInvoiceItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      invoiceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invoice_id'],
      )!,
      lineNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_no'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      )!,
      productNameSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_name_snapshot'],
      )!,
      unitId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit_id'],
      )!,
      unitFactor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_factor'],
      )!,
      unitQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_qty'],
      )!,
      baseQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_qty'],
      )!,
      listPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}list_price'],
      )!,
      unitPrice: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unit_price'],
      )!,
      priceSource: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}price_source'],
      )!,
      discount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}discount'],
      )!,
      taxRateBp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax_rate_bp'],
      )!,
      tax: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tax'],
      )!,
      lineTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_total'],
      )!,
      promotionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}promotion_id'],
      ),
      isFree: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}is_free'],
      )!,
    );
  }

  @override
  LocalInvoiceItems createAlias(String alias) {
    return LocalInvoiceItems(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  List<String> get customConstraints => const ['UNIQUE (invoice_id, line_no)'];
  @override
  bool get dontWriteConstraints => true;
}

class LocalInvoiceItem extends DataClass
    implements Insertable<LocalInvoiceItem> {
  final String id;
  final String invoiceId;
  final int lineNo;
  final String productId;
  final String batchId;
  final String productNameSnapshot;
  final String unitId;
  final int unitFactor;
  final int unitQty;
  final int baseQty;
  final int listPrice;
  final int unitPrice;
  final String priceSource;
  final int discount;
  final int taxRateBp;
  final int tax;
  final int lineTotal;
  final String? promotionId;
  final int isFree;
  const LocalInvoiceItem({
    required this.id,
    required this.invoiceId,
    required this.lineNo,
    required this.productId,
    required this.batchId,
    required this.productNameSnapshot,
    required this.unitId,
    required this.unitFactor,
    required this.unitQty,
    required this.baseQty,
    required this.listPrice,
    required this.unitPrice,
    required this.priceSource,
    required this.discount,
    required this.taxRateBp,
    required this.tax,
    required this.lineTotal,
    this.promotionId,
    required this.isFree,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['invoice_id'] = Variable<String>(invoiceId);
    map['line_no'] = Variable<int>(lineNo);
    map['product_id'] = Variable<String>(productId);
    map['batch_id'] = Variable<String>(batchId);
    map['product_name_snapshot'] = Variable<String>(productNameSnapshot);
    map['unit_id'] = Variable<String>(unitId);
    map['unit_factor'] = Variable<int>(unitFactor);
    map['unit_qty'] = Variable<int>(unitQty);
    map['base_qty'] = Variable<int>(baseQty);
    map['list_price'] = Variable<int>(listPrice);
    map['unit_price'] = Variable<int>(unitPrice);
    map['price_source'] = Variable<String>(priceSource);
    map['discount'] = Variable<int>(discount);
    map['tax_rate_bp'] = Variable<int>(taxRateBp);
    map['tax'] = Variable<int>(tax);
    map['line_total'] = Variable<int>(lineTotal);
    if (!nullToAbsent || promotionId != null) {
      map['promotion_id'] = Variable<String>(promotionId);
    }
    map['is_free'] = Variable<int>(isFree);
    return map;
  }

  LocalInvoiceItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalInvoiceItemsCompanion(
      id: Value(id),
      invoiceId: Value(invoiceId),
      lineNo: Value(lineNo),
      productId: Value(productId),
      batchId: Value(batchId),
      productNameSnapshot: Value(productNameSnapshot),
      unitId: Value(unitId),
      unitFactor: Value(unitFactor),
      unitQty: Value(unitQty),
      baseQty: Value(baseQty),
      listPrice: Value(listPrice),
      unitPrice: Value(unitPrice),
      priceSource: Value(priceSource),
      discount: Value(discount),
      taxRateBp: Value(taxRateBp),
      tax: Value(tax),
      lineTotal: Value(lineTotal),
      promotionId: promotionId == null && nullToAbsent
          ? const Value.absent()
          : Value(promotionId),
      isFree: Value(isFree),
    );
  }

  factory LocalInvoiceItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalInvoiceItem(
      id: serializer.fromJson<String>(json['id']),
      invoiceId: serializer.fromJson<String>(json['invoice_id']),
      lineNo: serializer.fromJson<int>(json['line_no']),
      productId: serializer.fromJson<String>(json['product_id']),
      batchId: serializer.fromJson<String>(json['batch_id']),
      productNameSnapshot: serializer.fromJson<String>(
        json['product_name_snapshot'],
      ),
      unitId: serializer.fromJson<String>(json['unit_id']),
      unitFactor: serializer.fromJson<int>(json['unit_factor']),
      unitQty: serializer.fromJson<int>(json['unit_qty']),
      baseQty: serializer.fromJson<int>(json['base_qty']),
      listPrice: serializer.fromJson<int>(json['list_price']),
      unitPrice: serializer.fromJson<int>(json['unit_price']),
      priceSource: serializer.fromJson<String>(json['price_source']),
      discount: serializer.fromJson<int>(json['discount']),
      taxRateBp: serializer.fromJson<int>(json['tax_rate_bp']),
      tax: serializer.fromJson<int>(json['tax']),
      lineTotal: serializer.fromJson<int>(json['line_total']),
      promotionId: serializer.fromJson<String?>(json['promotion_id']),
      isFree: serializer.fromJson<int>(json['is_free']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'invoice_id': serializer.toJson<String>(invoiceId),
      'line_no': serializer.toJson<int>(lineNo),
      'product_id': serializer.toJson<String>(productId),
      'batch_id': serializer.toJson<String>(batchId),
      'product_name_snapshot': serializer.toJson<String>(productNameSnapshot),
      'unit_id': serializer.toJson<String>(unitId),
      'unit_factor': serializer.toJson<int>(unitFactor),
      'unit_qty': serializer.toJson<int>(unitQty),
      'base_qty': serializer.toJson<int>(baseQty),
      'list_price': serializer.toJson<int>(listPrice),
      'unit_price': serializer.toJson<int>(unitPrice),
      'price_source': serializer.toJson<String>(priceSource),
      'discount': serializer.toJson<int>(discount),
      'tax_rate_bp': serializer.toJson<int>(taxRateBp),
      'tax': serializer.toJson<int>(tax),
      'line_total': serializer.toJson<int>(lineTotal),
      'promotion_id': serializer.toJson<String?>(promotionId),
      'is_free': serializer.toJson<int>(isFree),
    };
  }

  LocalInvoiceItem copyWith({
    String? id,
    String? invoiceId,
    int? lineNo,
    String? productId,
    String? batchId,
    String? productNameSnapshot,
    String? unitId,
    int? unitFactor,
    int? unitQty,
    int? baseQty,
    int? listPrice,
    int? unitPrice,
    String? priceSource,
    int? discount,
    int? taxRateBp,
    int? tax,
    int? lineTotal,
    Value<String?> promotionId = const Value.absent(),
    int? isFree,
  }) => LocalInvoiceItem(
    id: id ?? this.id,
    invoiceId: invoiceId ?? this.invoiceId,
    lineNo: lineNo ?? this.lineNo,
    productId: productId ?? this.productId,
    batchId: batchId ?? this.batchId,
    productNameSnapshot: productNameSnapshot ?? this.productNameSnapshot,
    unitId: unitId ?? this.unitId,
    unitFactor: unitFactor ?? this.unitFactor,
    unitQty: unitQty ?? this.unitQty,
    baseQty: baseQty ?? this.baseQty,
    listPrice: listPrice ?? this.listPrice,
    unitPrice: unitPrice ?? this.unitPrice,
    priceSource: priceSource ?? this.priceSource,
    discount: discount ?? this.discount,
    taxRateBp: taxRateBp ?? this.taxRateBp,
    tax: tax ?? this.tax,
    lineTotal: lineTotal ?? this.lineTotal,
    promotionId: promotionId.present ? promotionId.value : this.promotionId,
    isFree: isFree ?? this.isFree,
  );
  LocalInvoiceItem copyWithCompanion(LocalInvoiceItemsCompanion data) {
    return LocalInvoiceItem(
      id: data.id.present ? data.id.value : this.id,
      invoiceId: data.invoiceId.present ? data.invoiceId.value : this.invoiceId,
      lineNo: data.lineNo.present ? data.lineNo.value : this.lineNo,
      productId: data.productId.present ? data.productId.value : this.productId,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      productNameSnapshot: data.productNameSnapshot.present
          ? data.productNameSnapshot.value
          : this.productNameSnapshot,
      unitId: data.unitId.present ? data.unitId.value : this.unitId,
      unitFactor: data.unitFactor.present
          ? data.unitFactor.value
          : this.unitFactor,
      unitQty: data.unitQty.present ? data.unitQty.value : this.unitQty,
      baseQty: data.baseQty.present ? data.baseQty.value : this.baseQty,
      listPrice: data.listPrice.present ? data.listPrice.value : this.listPrice,
      unitPrice: data.unitPrice.present ? data.unitPrice.value : this.unitPrice,
      priceSource: data.priceSource.present
          ? data.priceSource.value
          : this.priceSource,
      discount: data.discount.present ? data.discount.value : this.discount,
      taxRateBp: data.taxRateBp.present ? data.taxRateBp.value : this.taxRateBp,
      tax: data.tax.present ? data.tax.value : this.tax,
      lineTotal: data.lineTotal.present ? data.lineTotal.value : this.lineTotal,
      promotionId: data.promotionId.present
          ? data.promotionId.value
          : this.promotionId,
      isFree: data.isFree.present ? data.isFree.value : this.isFree,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalInvoiceItem(')
          ..write('id: $id, ')
          ..write('invoiceId: $invoiceId, ')
          ..write('lineNo: $lineNo, ')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('productNameSnapshot: $productNameSnapshot, ')
          ..write('unitId: $unitId, ')
          ..write('unitFactor: $unitFactor, ')
          ..write('unitQty: $unitQty, ')
          ..write('baseQty: $baseQty, ')
          ..write('listPrice: $listPrice, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('priceSource: $priceSource, ')
          ..write('discount: $discount, ')
          ..write('taxRateBp: $taxRateBp, ')
          ..write('tax: $tax, ')
          ..write('lineTotal: $lineTotal, ')
          ..write('promotionId: $promotionId, ')
          ..write('isFree: $isFree')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    invoiceId,
    lineNo,
    productId,
    batchId,
    productNameSnapshot,
    unitId,
    unitFactor,
    unitQty,
    baseQty,
    listPrice,
    unitPrice,
    priceSource,
    discount,
    taxRateBp,
    tax,
    lineTotal,
    promotionId,
    isFree,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalInvoiceItem &&
          other.id == this.id &&
          other.invoiceId == this.invoiceId &&
          other.lineNo == this.lineNo &&
          other.productId == this.productId &&
          other.batchId == this.batchId &&
          other.productNameSnapshot == this.productNameSnapshot &&
          other.unitId == this.unitId &&
          other.unitFactor == this.unitFactor &&
          other.unitQty == this.unitQty &&
          other.baseQty == this.baseQty &&
          other.listPrice == this.listPrice &&
          other.unitPrice == this.unitPrice &&
          other.priceSource == this.priceSource &&
          other.discount == this.discount &&
          other.taxRateBp == this.taxRateBp &&
          other.tax == this.tax &&
          other.lineTotal == this.lineTotal &&
          other.promotionId == this.promotionId &&
          other.isFree == this.isFree);
}

class LocalInvoiceItemsCompanion extends UpdateCompanion<LocalInvoiceItem> {
  final Value<String> id;
  final Value<String> invoiceId;
  final Value<int> lineNo;
  final Value<String> productId;
  final Value<String> batchId;
  final Value<String> productNameSnapshot;
  final Value<String> unitId;
  final Value<int> unitFactor;
  final Value<int> unitQty;
  final Value<int> baseQty;
  final Value<int> listPrice;
  final Value<int> unitPrice;
  final Value<String> priceSource;
  final Value<int> discount;
  final Value<int> taxRateBp;
  final Value<int> tax;
  final Value<int> lineTotal;
  final Value<String?> promotionId;
  final Value<int> isFree;
  final Value<int> rowid;
  const LocalInvoiceItemsCompanion({
    this.id = const Value.absent(),
    this.invoiceId = const Value.absent(),
    this.lineNo = const Value.absent(),
    this.productId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.productNameSnapshot = const Value.absent(),
    this.unitId = const Value.absent(),
    this.unitFactor = const Value.absent(),
    this.unitQty = const Value.absent(),
    this.baseQty = const Value.absent(),
    this.listPrice = const Value.absent(),
    this.unitPrice = const Value.absent(),
    this.priceSource = const Value.absent(),
    this.discount = const Value.absent(),
    this.taxRateBp = const Value.absent(),
    this.tax = const Value.absent(),
    this.lineTotal = const Value.absent(),
    this.promotionId = const Value.absent(),
    this.isFree = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalInvoiceItemsCompanion.insert({
    required String id,
    required String invoiceId,
    required int lineNo,
    required String productId,
    required String batchId,
    required String productNameSnapshot,
    required String unitId,
    required int unitFactor,
    required int unitQty,
    required int baseQty,
    required int listPrice,
    required int unitPrice,
    required String priceSource,
    required int discount,
    required int taxRateBp,
    required int tax,
    required int lineTotal,
    this.promotionId = const Value.absent(),
    required int isFree,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       invoiceId = Value(invoiceId),
       lineNo = Value(lineNo),
       productId = Value(productId),
       batchId = Value(batchId),
       productNameSnapshot = Value(productNameSnapshot),
       unitId = Value(unitId),
       unitFactor = Value(unitFactor),
       unitQty = Value(unitQty),
       baseQty = Value(baseQty),
       listPrice = Value(listPrice),
       unitPrice = Value(unitPrice),
       priceSource = Value(priceSource),
       discount = Value(discount),
       taxRateBp = Value(taxRateBp),
       tax = Value(tax),
       lineTotal = Value(lineTotal),
       isFree = Value(isFree);
  static Insertable<LocalInvoiceItem> custom({
    Expression<String>? id,
    Expression<String>? invoiceId,
    Expression<int>? lineNo,
    Expression<String>? productId,
    Expression<String>? batchId,
    Expression<String>? productNameSnapshot,
    Expression<String>? unitId,
    Expression<int>? unitFactor,
    Expression<int>? unitQty,
    Expression<int>? baseQty,
    Expression<int>? listPrice,
    Expression<int>? unitPrice,
    Expression<String>? priceSource,
    Expression<int>? discount,
    Expression<int>? taxRateBp,
    Expression<int>? tax,
    Expression<int>? lineTotal,
    Expression<String>? promotionId,
    Expression<int>? isFree,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (invoiceId != null) 'invoice_id': invoiceId,
      if (lineNo != null) 'line_no': lineNo,
      if (productId != null) 'product_id': productId,
      if (batchId != null) 'batch_id': batchId,
      if (productNameSnapshot != null)
        'product_name_snapshot': productNameSnapshot,
      if (unitId != null) 'unit_id': unitId,
      if (unitFactor != null) 'unit_factor': unitFactor,
      if (unitQty != null) 'unit_qty': unitQty,
      if (baseQty != null) 'base_qty': baseQty,
      if (listPrice != null) 'list_price': listPrice,
      if (unitPrice != null) 'unit_price': unitPrice,
      if (priceSource != null) 'price_source': priceSource,
      if (discount != null) 'discount': discount,
      if (taxRateBp != null) 'tax_rate_bp': taxRateBp,
      if (tax != null) 'tax': tax,
      if (lineTotal != null) 'line_total': lineTotal,
      if (promotionId != null) 'promotion_id': promotionId,
      if (isFree != null) 'is_free': isFree,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalInvoiceItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? invoiceId,
    Value<int>? lineNo,
    Value<String>? productId,
    Value<String>? batchId,
    Value<String>? productNameSnapshot,
    Value<String>? unitId,
    Value<int>? unitFactor,
    Value<int>? unitQty,
    Value<int>? baseQty,
    Value<int>? listPrice,
    Value<int>? unitPrice,
    Value<String>? priceSource,
    Value<int>? discount,
    Value<int>? taxRateBp,
    Value<int>? tax,
    Value<int>? lineTotal,
    Value<String?>? promotionId,
    Value<int>? isFree,
    Value<int>? rowid,
  }) {
    return LocalInvoiceItemsCompanion(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      lineNo: lineNo ?? this.lineNo,
      productId: productId ?? this.productId,
      batchId: batchId ?? this.batchId,
      productNameSnapshot: productNameSnapshot ?? this.productNameSnapshot,
      unitId: unitId ?? this.unitId,
      unitFactor: unitFactor ?? this.unitFactor,
      unitQty: unitQty ?? this.unitQty,
      baseQty: baseQty ?? this.baseQty,
      listPrice: listPrice ?? this.listPrice,
      unitPrice: unitPrice ?? this.unitPrice,
      priceSource: priceSource ?? this.priceSource,
      discount: discount ?? this.discount,
      taxRateBp: taxRateBp ?? this.taxRateBp,
      tax: tax ?? this.tax,
      lineTotal: lineTotal ?? this.lineTotal,
      promotionId: promotionId ?? this.promotionId,
      isFree: isFree ?? this.isFree,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (invoiceId.present) {
      map['invoice_id'] = Variable<String>(invoiceId.value);
    }
    if (lineNo.present) {
      map['line_no'] = Variable<int>(lineNo.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (productNameSnapshot.present) {
      map['product_name_snapshot'] = Variable<String>(
        productNameSnapshot.value,
      );
    }
    if (unitId.present) {
      map['unit_id'] = Variable<String>(unitId.value);
    }
    if (unitFactor.present) {
      map['unit_factor'] = Variable<int>(unitFactor.value);
    }
    if (unitQty.present) {
      map['unit_qty'] = Variable<int>(unitQty.value);
    }
    if (baseQty.present) {
      map['base_qty'] = Variable<int>(baseQty.value);
    }
    if (listPrice.present) {
      map['list_price'] = Variable<int>(listPrice.value);
    }
    if (unitPrice.present) {
      map['unit_price'] = Variable<int>(unitPrice.value);
    }
    if (priceSource.present) {
      map['price_source'] = Variable<String>(priceSource.value);
    }
    if (discount.present) {
      map['discount'] = Variable<int>(discount.value);
    }
    if (taxRateBp.present) {
      map['tax_rate_bp'] = Variable<int>(taxRateBp.value);
    }
    if (tax.present) {
      map['tax'] = Variable<int>(tax.value);
    }
    if (lineTotal.present) {
      map['line_total'] = Variable<int>(lineTotal.value);
    }
    if (promotionId.present) {
      map['promotion_id'] = Variable<String>(promotionId.value);
    }
    if (isFree.present) {
      map['is_free'] = Variable<int>(isFree.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalInvoiceItemsCompanion(')
          ..write('id: $id, ')
          ..write('invoiceId: $invoiceId, ')
          ..write('lineNo: $lineNo, ')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('productNameSnapshot: $productNameSnapshot, ')
          ..write('unitId: $unitId, ')
          ..write('unitFactor: $unitFactor, ')
          ..write('unitQty: $unitQty, ')
          ..write('baseQty: $baseQty, ')
          ..write('listPrice: $listPrice, ')
          ..write('unitPrice: $unitPrice, ')
          ..write('priceSource: $priceSource, ')
          ..write('discount: $discount, ')
          ..write('taxRateBp: $taxRateBp, ')
          ..write('tax: $tax, ')
          ..write('lineTotal: $lineTotal, ')
          ..write('promotionId: $promotionId, ')
          ..write('isFree: $isFree, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalCollections extends Table
    with TableInfo<LocalCollections, LocalCollection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalCollections(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _invoiceIdMeta = const VerificationMeta(
    'invoiceId',
  );
  late final GeneratedColumn<String> invoiceId = GeneratedColumn<String>(
    'invoice_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (amount > 0)',
  );
  static const VerificationMeta _methodMeta = const VerificationMeta('method');
  late final GeneratedColumn<String> method = GeneratedColumn<String>(
    'method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _bankReferenceMeta = const VerificationMeta(
    'bankReference',
  );
  late final GeneratedColumn<String> bankReference = GeneratedColumn<String>(
    'bank_reference',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _collectedAtMeta = const VerificationMeta(
    'collectedAt',
  );
  late final GeneratedColumn<int> collectedAt = GeneratedColumn<int>(
    'collected_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    number,
    opId,
    customerId,
    invoiceId,
    amount,
    method,
    bankReference,
    collectedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalCollection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('invoice_id')) {
      context.handle(
        _invoiceIdMeta,
        invoiceId.isAcceptableOrUnknown(data['invoice_id']!, _invoiceIdMeta),
      );
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('method')) {
      context.handle(
        _methodMeta,
        method.isAcceptableOrUnknown(data['method']!, _methodMeta),
      );
    } else if (isInserting) {
      context.missing(_methodMeta);
    }
    if (data.containsKey('bank_reference')) {
      context.handle(
        _bankReferenceMeta,
        bankReference.isAcceptableOrUnknown(
          data['bank_reference']!,
          _bankReferenceMeta,
        ),
      );
    }
    if (data.containsKey('collected_at')) {
      context.handle(
        _collectedAtMeta,
        collectedAt.isAcceptableOrUnknown(
          data['collected_at']!,
          _collectedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_collectedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalCollection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalCollection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      invoiceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invoice_id'],
      ),
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      method: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}method'],
      )!,
      bankReference: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_reference'],
      ),
      collectedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}collected_at'],
      )!,
    );
  }

  @override
  LocalCollections createAlias(String alias) {
    return LocalCollections(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalCollection extends DataClass implements Insertable<LocalCollection> {
  final String id;
  final String number;
  final String opId;
  final String customerId;
  final String? invoiceId;
  final int amount;
  final String method;
  final String? bankReference;
  final int collectedAt;
  const LocalCollection({
    required this.id,
    required this.number,
    required this.opId,
    required this.customerId,
    this.invoiceId,
    required this.amount,
    required this.method,
    this.bankReference,
    required this.collectedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['number'] = Variable<String>(number);
    map['op_id'] = Variable<String>(opId);
    map['customer_id'] = Variable<String>(customerId);
    if (!nullToAbsent || invoiceId != null) {
      map['invoice_id'] = Variable<String>(invoiceId);
    }
    map['amount'] = Variable<int>(amount);
    map['method'] = Variable<String>(method);
    if (!nullToAbsent || bankReference != null) {
      map['bank_reference'] = Variable<String>(bankReference);
    }
    map['collected_at'] = Variable<int>(collectedAt);
    return map;
  }

  LocalCollectionsCompanion toCompanion(bool nullToAbsent) {
    return LocalCollectionsCompanion(
      id: Value(id),
      number: Value(number),
      opId: Value(opId),
      customerId: Value(customerId),
      invoiceId: invoiceId == null && nullToAbsent
          ? const Value.absent()
          : Value(invoiceId),
      amount: Value(amount),
      method: Value(method),
      bankReference: bankReference == null && nullToAbsent
          ? const Value.absent()
          : Value(bankReference),
      collectedAt: Value(collectedAt),
    );
  }

  factory LocalCollection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalCollection(
      id: serializer.fromJson<String>(json['id']),
      number: serializer.fromJson<String>(json['number']),
      opId: serializer.fromJson<String>(json['op_id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      invoiceId: serializer.fromJson<String?>(json['invoice_id']),
      amount: serializer.fromJson<int>(json['amount']),
      method: serializer.fromJson<String>(json['method']),
      bankReference: serializer.fromJson<String?>(json['bank_reference']),
      collectedAt: serializer.fromJson<int>(json['collected_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'number': serializer.toJson<String>(number),
      'op_id': serializer.toJson<String>(opId),
      'customer_id': serializer.toJson<String>(customerId),
      'invoice_id': serializer.toJson<String?>(invoiceId),
      'amount': serializer.toJson<int>(amount),
      'method': serializer.toJson<String>(method),
      'bank_reference': serializer.toJson<String?>(bankReference),
      'collected_at': serializer.toJson<int>(collectedAt),
    };
  }

  LocalCollection copyWith({
    String? id,
    String? number,
    String? opId,
    String? customerId,
    Value<String?> invoiceId = const Value.absent(),
    int? amount,
    String? method,
    Value<String?> bankReference = const Value.absent(),
    int? collectedAt,
  }) => LocalCollection(
    id: id ?? this.id,
    number: number ?? this.number,
    opId: opId ?? this.opId,
    customerId: customerId ?? this.customerId,
    invoiceId: invoiceId.present ? invoiceId.value : this.invoiceId,
    amount: amount ?? this.amount,
    method: method ?? this.method,
    bankReference: bankReference.present
        ? bankReference.value
        : this.bankReference,
    collectedAt: collectedAt ?? this.collectedAt,
  );
  LocalCollection copyWithCompanion(LocalCollectionsCompanion data) {
    return LocalCollection(
      id: data.id.present ? data.id.value : this.id,
      number: data.number.present ? data.number.value : this.number,
      opId: data.opId.present ? data.opId.value : this.opId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      invoiceId: data.invoiceId.present ? data.invoiceId.value : this.invoiceId,
      amount: data.amount.present ? data.amount.value : this.amount,
      method: data.method.present ? data.method.value : this.method,
      bankReference: data.bankReference.present
          ? data.bankReference.value
          : this.bankReference,
      collectedAt: data.collectedAt.present
          ? data.collectedAt.value
          : this.collectedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalCollection(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('invoiceId: $invoiceId, ')
          ..write('amount: $amount, ')
          ..write('method: $method, ')
          ..write('bankReference: $bankReference, ')
          ..write('collectedAt: $collectedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    number,
    opId,
    customerId,
    invoiceId,
    amount,
    method,
    bankReference,
    collectedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalCollection &&
          other.id == this.id &&
          other.number == this.number &&
          other.opId == this.opId &&
          other.customerId == this.customerId &&
          other.invoiceId == this.invoiceId &&
          other.amount == this.amount &&
          other.method == this.method &&
          other.bankReference == this.bankReference &&
          other.collectedAt == this.collectedAt);
}

class LocalCollectionsCompanion extends UpdateCompanion<LocalCollection> {
  final Value<String> id;
  final Value<String> number;
  final Value<String> opId;
  final Value<String> customerId;
  final Value<String?> invoiceId;
  final Value<int> amount;
  final Value<String> method;
  final Value<String?> bankReference;
  final Value<int> collectedAt;
  final Value<int> rowid;
  const LocalCollectionsCompanion({
    this.id = const Value.absent(),
    this.number = const Value.absent(),
    this.opId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.invoiceId = const Value.absent(),
    this.amount = const Value.absent(),
    this.method = const Value.absent(),
    this.bankReference = const Value.absent(),
    this.collectedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalCollectionsCompanion.insert({
    required String id,
    required String number,
    required String opId,
    required String customerId,
    this.invoiceId = const Value.absent(),
    required int amount,
    required String method,
    this.bankReference = const Value.absent(),
    required int collectedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       number = Value(number),
       opId = Value(opId),
       customerId = Value(customerId),
       amount = Value(amount),
       method = Value(method),
       collectedAt = Value(collectedAt);
  static Insertable<LocalCollection> custom({
    Expression<String>? id,
    Expression<String>? number,
    Expression<String>? opId,
    Expression<String>? customerId,
    Expression<String>? invoiceId,
    Expression<int>? amount,
    Expression<String>? method,
    Expression<String>? bankReference,
    Expression<int>? collectedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (number != null) 'number': number,
      if (opId != null) 'op_id': opId,
      if (customerId != null) 'customer_id': customerId,
      if (invoiceId != null) 'invoice_id': invoiceId,
      if (amount != null) 'amount': amount,
      if (method != null) 'method': method,
      if (bankReference != null) 'bank_reference': bankReference,
      if (collectedAt != null) 'collected_at': collectedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalCollectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? number,
    Value<String>? opId,
    Value<String>? customerId,
    Value<String?>? invoiceId,
    Value<int>? amount,
    Value<String>? method,
    Value<String?>? bankReference,
    Value<int>? collectedAt,
    Value<int>? rowid,
  }) {
    return LocalCollectionsCompanion(
      id: id ?? this.id,
      number: number ?? this.number,
      opId: opId ?? this.opId,
      customerId: customerId ?? this.customerId,
      invoiceId: invoiceId ?? this.invoiceId,
      amount: amount ?? this.amount,
      method: method ?? this.method,
      bankReference: bankReference ?? this.bankReference,
      collectedAt: collectedAt ?? this.collectedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (invoiceId.present) {
      map['invoice_id'] = Variable<String>(invoiceId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (method.present) {
      map['method'] = Variable<String>(method.value);
    }
    if (bankReference.present) {
      map['bank_reference'] = Variable<String>(bankReference.value);
    }
    if (collectedAt.present) {
      map['collected_at'] = Variable<int>(collectedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalCollectionsCompanion(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('invoiceId: $invoiceId, ')
          ..write('amount: $amount, ')
          ..write('method: $method, ')
          ..write('bankReference: $bankReference, ')
          ..write('collectedAt: $collectedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalReturns extends Table with TableInfo<LocalReturns, LocalReturn> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalReturns(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _invoiceRefMeta = const VerificationMeta(
    'invoiceRef',
  );
  late final GeneratedColumn<String> invoiceRef = GeneratedColumn<String>(
    'invoice_ref',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _creditTotalMeta = const VerificationMeta(
    'creditTotal',
  );
  late final GeneratedColumn<int> creditTotal = GeneratedColumn<int>(
    'credit_total',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _returnedAtMeta = const VerificationMeta(
    'returnedAt',
  );
  late final GeneratedColumn<int> returnedAt = GeneratedColumn<int>(
    'returned_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    number,
    opId,
    customerId,
    invoiceRef,
    creditTotal,
    returnedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_returns';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalReturn> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('invoice_ref')) {
      context.handle(
        _invoiceRefMeta,
        invoiceRef.isAcceptableOrUnknown(data['invoice_ref']!, _invoiceRefMeta),
      );
    }
    if (data.containsKey('credit_total')) {
      context.handle(
        _creditTotalMeta,
        creditTotal.isAcceptableOrUnknown(
          data['credit_total']!,
          _creditTotalMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_creditTotalMeta);
    }
    if (data.containsKey('returned_at')) {
      context.handle(
        _returnedAtMeta,
        returnedAt.isAcceptableOrUnknown(data['returned_at']!, _returnedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_returnedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalReturn map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalReturn(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      invoiceRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invoice_ref'],
      ),
      creditTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit_total'],
      )!,
      returnedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}returned_at'],
      )!,
    );
  }

  @override
  LocalReturns createAlias(String alias) {
    return LocalReturns(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalReturn extends DataClass implements Insertable<LocalReturn> {
  final String id;
  final String number;
  final String opId;
  final String customerId;
  final String? invoiceRef;
  final int creditTotal;
  final int returnedAt;
  const LocalReturn({
    required this.id,
    required this.number,
    required this.opId,
    required this.customerId,
    this.invoiceRef,
    required this.creditTotal,
    required this.returnedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['number'] = Variable<String>(number);
    map['op_id'] = Variable<String>(opId);
    map['customer_id'] = Variable<String>(customerId);
    if (!nullToAbsent || invoiceRef != null) {
      map['invoice_ref'] = Variable<String>(invoiceRef);
    }
    map['credit_total'] = Variable<int>(creditTotal);
    map['returned_at'] = Variable<int>(returnedAt);
    return map;
  }

  LocalReturnsCompanion toCompanion(bool nullToAbsent) {
    return LocalReturnsCompanion(
      id: Value(id),
      number: Value(number),
      opId: Value(opId),
      customerId: Value(customerId),
      invoiceRef: invoiceRef == null && nullToAbsent
          ? const Value.absent()
          : Value(invoiceRef),
      creditTotal: Value(creditTotal),
      returnedAt: Value(returnedAt),
    );
  }

  factory LocalReturn.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalReturn(
      id: serializer.fromJson<String>(json['id']),
      number: serializer.fromJson<String>(json['number']),
      opId: serializer.fromJson<String>(json['op_id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      invoiceRef: serializer.fromJson<String?>(json['invoice_ref']),
      creditTotal: serializer.fromJson<int>(json['credit_total']),
      returnedAt: serializer.fromJson<int>(json['returned_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'number': serializer.toJson<String>(number),
      'op_id': serializer.toJson<String>(opId),
      'customer_id': serializer.toJson<String>(customerId),
      'invoice_ref': serializer.toJson<String?>(invoiceRef),
      'credit_total': serializer.toJson<int>(creditTotal),
      'returned_at': serializer.toJson<int>(returnedAt),
    };
  }

  LocalReturn copyWith({
    String? id,
    String? number,
    String? opId,
    String? customerId,
    Value<String?> invoiceRef = const Value.absent(),
    int? creditTotal,
    int? returnedAt,
  }) => LocalReturn(
    id: id ?? this.id,
    number: number ?? this.number,
    opId: opId ?? this.opId,
    customerId: customerId ?? this.customerId,
    invoiceRef: invoiceRef.present ? invoiceRef.value : this.invoiceRef,
    creditTotal: creditTotal ?? this.creditTotal,
    returnedAt: returnedAt ?? this.returnedAt,
  );
  LocalReturn copyWithCompanion(LocalReturnsCompanion data) {
    return LocalReturn(
      id: data.id.present ? data.id.value : this.id,
      number: data.number.present ? data.number.value : this.number,
      opId: data.opId.present ? data.opId.value : this.opId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      invoiceRef: data.invoiceRef.present
          ? data.invoiceRef.value
          : this.invoiceRef,
      creditTotal: data.creditTotal.present
          ? data.creditTotal.value
          : this.creditTotal,
      returnedAt: data.returnedAt.present
          ? data.returnedAt.value
          : this.returnedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalReturn(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('invoiceRef: $invoiceRef, ')
          ..write('creditTotal: $creditTotal, ')
          ..write('returnedAt: $returnedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    number,
    opId,
    customerId,
    invoiceRef,
    creditTotal,
    returnedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalReturn &&
          other.id == this.id &&
          other.number == this.number &&
          other.opId == this.opId &&
          other.customerId == this.customerId &&
          other.invoiceRef == this.invoiceRef &&
          other.creditTotal == this.creditTotal &&
          other.returnedAt == this.returnedAt);
}

class LocalReturnsCompanion extends UpdateCompanion<LocalReturn> {
  final Value<String> id;
  final Value<String> number;
  final Value<String> opId;
  final Value<String> customerId;
  final Value<String?> invoiceRef;
  final Value<int> creditTotal;
  final Value<int> returnedAt;
  final Value<int> rowid;
  const LocalReturnsCompanion({
    this.id = const Value.absent(),
    this.number = const Value.absent(),
    this.opId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.invoiceRef = const Value.absent(),
    this.creditTotal = const Value.absent(),
    this.returnedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalReturnsCompanion.insert({
    required String id,
    required String number,
    required String opId,
    required String customerId,
    this.invoiceRef = const Value.absent(),
    required int creditTotal,
    required int returnedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       number = Value(number),
       opId = Value(opId),
       customerId = Value(customerId),
       creditTotal = Value(creditTotal),
       returnedAt = Value(returnedAt);
  static Insertable<LocalReturn> custom({
    Expression<String>? id,
    Expression<String>? number,
    Expression<String>? opId,
    Expression<String>? customerId,
    Expression<String>? invoiceRef,
    Expression<int>? creditTotal,
    Expression<int>? returnedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (number != null) 'number': number,
      if (opId != null) 'op_id': opId,
      if (customerId != null) 'customer_id': customerId,
      if (invoiceRef != null) 'invoice_ref': invoiceRef,
      if (creditTotal != null) 'credit_total': creditTotal,
      if (returnedAt != null) 'returned_at': returnedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalReturnsCompanion copyWith({
    Value<String>? id,
    Value<String>? number,
    Value<String>? opId,
    Value<String>? customerId,
    Value<String?>? invoiceRef,
    Value<int>? creditTotal,
    Value<int>? returnedAt,
    Value<int>? rowid,
  }) {
    return LocalReturnsCompanion(
      id: id ?? this.id,
      number: number ?? this.number,
      opId: opId ?? this.opId,
      customerId: customerId ?? this.customerId,
      invoiceRef: invoiceRef ?? this.invoiceRef,
      creditTotal: creditTotal ?? this.creditTotal,
      returnedAt: returnedAt ?? this.returnedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (invoiceRef.present) {
      map['invoice_ref'] = Variable<String>(invoiceRef.value);
    }
    if (creditTotal.present) {
      map['credit_total'] = Variable<int>(creditTotal.value);
    }
    if (returnedAt.present) {
      map['returned_at'] = Variable<int>(returnedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalReturnsCompanion(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('invoiceRef: $invoiceRef, ')
          ..write('creditTotal: $creditTotal, ')
          ..write('returnedAt: $returnedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalReturnItems extends Table
    with TableInfo<LocalReturnItems, LocalReturnItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalReturnItems(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _returnIdMeta = const VerificationMeta(
    'returnId',
  );
  late final GeneratedColumn<String> returnId = GeneratedColumn<String>(
    'return_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES local_returns(id)',
  );
  static const VerificationMeta _productIdMeta = const VerificationMeta(
    'productId',
  );
  late final GeneratedColumn<String> productId = GeneratedColumn<String>(
    'product_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _batchIdMeta = const VerificationMeta(
    'batchId',
  );
  late final GeneratedColumn<String> batchId = GeneratedColumn<String>(
    'batch_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _baseQtyMeta = const VerificationMeta(
    'baseQty',
  );
  late final GeneratedColumn<int> baseQty = GeneratedColumn<int>(
    'base_qty',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (base_qty > 0)',
  );
  static const VerificationMeta _creditMeta = const VerificationMeta('credit');
  late final GeneratedColumn<int> credit = GeneratedColumn<int>(
    'credit',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _declaredConditionMeta = const VerificationMeta(
    'declaredCondition',
  );
  late final GeneratedColumn<String> declaredCondition =
      GeneratedColumn<String>(
        'declared_condition',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
        $customConstraints: 'NOT NULL',
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    returnId,
    productId,
    batchId,
    baseQty,
    credit,
    reason,
    declaredCondition,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_return_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalReturnItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('return_id')) {
      context.handle(
        _returnIdMeta,
        returnId.isAcceptableOrUnknown(data['return_id']!, _returnIdMeta),
      );
    } else if (isInserting) {
      context.missing(_returnIdMeta);
    }
    if (data.containsKey('product_id')) {
      context.handle(
        _productIdMeta,
        productId.isAcceptableOrUnknown(data['product_id']!, _productIdMeta),
      );
    } else if (isInserting) {
      context.missing(_productIdMeta);
    }
    if (data.containsKey('batch_id')) {
      context.handle(
        _batchIdMeta,
        batchId.isAcceptableOrUnknown(data['batch_id']!, _batchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_batchIdMeta);
    }
    if (data.containsKey('base_qty')) {
      context.handle(
        _baseQtyMeta,
        baseQty.isAcceptableOrUnknown(data['base_qty']!, _baseQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_baseQtyMeta);
    }
    if (data.containsKey('credit')) {
      context.handle(
        _creditMeta,
        credit.isAcceptableOrUnknown(data['credit']!, _creditMeta),
      );
    } else if (isInserting) {
      context.missing(_creditMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('declared_condition')) {
      context.handle(
        _declaredConditionMeta,
        declaredCondition.isAcceptableOrUnknown(
          data['declared_condition']!,
          _declaredConditionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_declaredConditionMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalReturnItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalReturnItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      returnId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}return_id'],
      )!,
      productId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}product_id'],
      )!,
      batchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}batch_id'],
      )!,
      baseQty: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_qty'],
      )!,
      credit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}credit'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      declaredCondition: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}declared_condition'],
      )!,
    );
  }

  @override
  LocalReturnItems createAlias(String alias) {
    return LocalReturnItems(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalReturnItem extends DataClass implements Insertable<LocalReturnItem> {
  final String id;
  final String returnId;
  final String productId;
  final String batchId;
  final int baseQty;
  final int credit;
  final String reason;
  final String declaredCondition;
  const LocalReturnItem({
    required this.id,
    required this.returnId,
    required this.productId,
    required this.batchId,
    required this.baseQty,
    required this.credit,
    required this.reason,
    required this.declaredCondition,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['return_id'] = Variable<String>(returnId);
    map['product_id'] = Variable<String>(productId);
    map['batch_id'] = Variable<String>(batchId);
    map['base_qty'] = Variable<int>(baseQty);
    map['credit'] = Variable<int>(credit);
    map['reason'] = Variable<String>(reason);
    map['declared_condition'] = Variable<String>(declaredCondition);
    return map;
  }

  LocalReturnItemsCompanion toCompanion(bool nullToAbsent) {
    return LocalReturnItemsCompanion(
      id: Value(id),
      returnId: Value(returnId),
      productId: Value(productId),
      batchId: Value(batchId),
      baseQty: Value(baseQty),
      credit: Value(credit),
      reason: Value(reason),
      declaredCondition: Value(declaredCondition),
    );
  }

  factory LocalReturnItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalReturnItem(
      id: serializer.fromJson<String>(json['id']),
      returnId: serializer.fromJson<String>(json['return_id']),
      productId: serializer.fromJson<String>(json['product_id']),
      batchId: serializer.fromJson<String>(json['batch_id']),
      baseQty: serializer.fromJson<int>(json['base_qty']),
      credit: serializer.fromJson<int>(json['credit']),
      reason: serializer.fromJson<String>(json['reason']),
      declaredCondition: serializer.fromJson<String>(
        json['declared_condition'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'return_id': serializer.toJson<String>(returnId),
      'product_id': serializer.toJson<String>(productId),
      'batch_id': serializer.toJson<String>(batchId),
      'base_qty': serializer.toJson<int>(baseQty),
      'credit': serializer.toJson<int>(credit),
      'reason': serializer.toJson<String>(reason),
      'declared_condition': serializer.toJson<String>(declaredCondition),
    };
  }

  LocalReturnItem copyWith({
    String? id,
    String? returnId,
    String? productId,
    String? batchId,
    int? baseQty,
    int? credit,
    String? reason,
    String? declaredCondition,
  }) => LocalReturnItem(
    id: id ?? this.id,
    returnId: returnId ?? this.returnId,
    productId: productId ?? this.productId,
    batchId: batchId ?? this.batchId,
    baseQty: baseQty ?? this.baseQty,
    credit: credit ?? this.credit,
    reason: reason ?? this.reason,
    declaredCondition: declaredCondition ?? this.declaredCondition,
  );
  LocalReturnItem copyWithCompanion(LocalReturnItemsCompanion data) {
    return LocalReturnItem(
      id: data.id.present ? data.id.value : this.id,
      returnId: data.returnId.present ? data.returnId.value : this.returnId,
      productId: data.productId.present ? data.productId.value : this.productId,
      batchId: data.batchId.present ? data.batchId.value : this.batchId,
      baseQty: data.baseQty.present ? data.baseQty.value : this.baseQty,
      credit: data.credit.present ? data.credit.value : this.credit,
      reason: data.reason.present ? data.reason.value : this.reason,
      declaredCondition: data.declaredCondition.present
          ? data.declaredCondition.value
          : this.declaredCondition,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalReturnItem(')
          ..write('id: $id, ')
          ..write('returnId: $returnId, ')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('baseQty: $baseQty, ')
          ..write('credit: $credit, ')
          ..write('reason: $reason, ')
          ..write('declaredCondition: $declaredCondition')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    returnId,
    productId,
    batchId,
    baseQty,
    credit,
    reason,
    declaredCondition,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalReturnItem &&
          other.id == this.id &&
          other.returnId == this.returnId &&
          other.productId == this.productId &&
          other.batchId == this.batchId &&
          other.baseQty == this.baseQty &&
          other.credit == this.credit &&
          other.reason == this.reason &&
          other.declaredCondition == this.declaredCondition);
}

class LocalReturnItemsCompanion extends UpdateCompanion<LocalReturnItem> {
  final Value<String> id;
  final Value<String> returnId;
  final Value<String> productId;
  final Value<String> batchId;
  final Value<int> baseQty;
  final Value<int> credit;
  final Value<String> reason;
  final Value<String> declaredCondition;
  final Value<int> rowid;
  const LocalReturnItemsCompanion({
    this.id = const Value.absent(),
    this.returnId = const Value.absent(),
    this.productId = const Value.absent(),
    this.batchId = const Value.absent(),
    this.baseQty = const Value.absent(),
    this.credit = const Value.absent(),
    this.reason = const Value.absent(),
    this.declaredCondition = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalReturnItemsCompanion.insert({
    required String id,
    required String returnId,
    required String productId,
    required String batchId,
    required int baseQty,
    required int credit,
    required String reason,
    required String declaredCondition,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       returnId = Value(returnId),
       productId = Value(productId),
       batchId = Value(batchId),
       baseQty = Value(baseQty),
       credit = Value(credit),
       reason = Value(reason),
       declaredCondition = Value(declaredCondition);
  static Insertable<LocalReturnItem> custom({
    Expression<String>? id,
    Expression<String>? returnId,
    Expression<String>? productId,
    Expression<String>? batchId,
    Expression<int>? baseQty,
    Expression<int>? credit,
    Expression<String>? reason,
    Expression<String>? declaredCondition,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (returnId != null) 'return_id': returnId,
      if (productId != null) 'product_id': productId,
      if (batchId != null) 'batch_id': batchId,
      if (baseQty != null) 'base_qty': baseQty,
      if (credit != null) 'credit': credit,
      if (reason != null) 'reason': reason,
      if (declaredCondition != null) 'declared_condition': declaredCondition,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalReturnItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? returnId,
    Value<String>? productId,
    Value<String>? batchId,
    Value<int>? baseQty,
    Value<int>? credit,
    Value<String>? reason,
    Value<String>? declaredCondition,
    Value<int>? rowid,
  }) {
    return LocalReturnItemsCompanion(
      id: id ?? this.id,
      returnId: returnId ?? this.returnId,
      productId: productId ?? this.productId,
      batchId: batchId ?? this.batchId,
      baseQty: baseQty ?? this.baseQty,
      credit: credit ?? this.credit,
      reason: reason ?? this.reason,
      declaredCondition: declaredCondition ?? this.declaredCondition,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (returnId.present) {
      map['return_id'] = Variable<String>(returnId.value);
    }
    if (productId.present) {
      map['product_id'] = Variable<String>(productId.value);
    }
    if (batchId.present) {
      map['batch_id'] = Variable<String>(batchId.value);
    }
    if (baseQty.present) {
      map['base_qty'] = Variable<int>(baseQty.value);
    }
    if (credit.present) {
      map['credit'] = Variable<int>(credit.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (declaredCondition.present) {
      map['declared_condition'] = Variable<String>(declaredCondition.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalReturnItemsCompanion(')
          ..write('id: $id, ')
          ..write('returnId: $returnId, ')
          ..write('productId: $productId, ')
          ..write('batchId: $batchId, ')
          ..write('baseQty: $baseQty, ')
          ..write('credit: $credit, ')
          ..write('reason: $reason, ')
          ..write('declaredCondition: $declaredCondition, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalExpenses extends Table with TableInfo<LocalExpenses, LocalExpense> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalExpenses(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _numberMeta = const VerificationMeta('number');
  late final GeneratedColumn<String> number = GeneratedColumn<String>(
    'number',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _amountMeta = const VerificationMeta('amount');
  late final GeneratedColumn<int> amount = GeneratedColumn<int>(
    'amount',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (amount > 0)',
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _spentAtMeta = const VerificationMeta(
    'spentAt',
  );
  late final GeneratedColumn<int> spentAt = GeneratedColumn<int>(
    'spent_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    number,
    opId,
    categoryId,
    amount,
    description,
    spentAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_expenses';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalExpense> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('number')) {
      context.handle(
        _numberMeta,
        number.isAcceptableOrUnknown(data['number']!, _numberMeta),
      );
    } else if (isInserting) {
      context.missing(_numberMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('amount')) {
      context.handle(
        _amountMeta,
        amount.isAcceptableOrUnknown(data['amount']!, _amountMeta),
      );
    } else if (isInserting) {
      context.missing(_amountMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('spent_at')) {
      context.handle(
        _spentAtMeta,
        spentAt.isAcceptableOrUnknown(data['spent_at']!, _spentAtMeta),
      );
    } else if (isInserting) {
      context.missing(_spentAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalExpense map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalExpense(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      number: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}number'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      amount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}amount'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      spentAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}spent_at'],
      )!,
    );
  }

  @override
  LocalExpenses createAlias(String alias) {
    return LocalExpenses(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalExpense extends DataClass implements Insertable<LocalExpense> {
  final String id;
  final String number;
  final String opId;
  final String categoryId;
  final int amount;
  final String? description;
  final int spentAt;
  const LocalExpense({
    required this.id,
    required this.number,
    required this.opId,
    required this.categoryId,
    required this.amount,
    this.description,
    required this.spentAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['number'] = Variable<String>(number);
    map['op_id'] = Variable<String>(opId);
    map['category_id'] = Variable<String>(categoryId);
    map['amount'] = Variable<int>(amount);
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['spent_at'] = Variable<int>(spentAt);
    return map;
  }

  LocalExpensesCompanion toCompanion(bool nullToAbsent) {
    return LocalExpensesCompanion(
      id: Value(id),
      number: Value(number),
      opId: Value(opId),
      categoryId: Value(categoryId),
      amount: Value(amount),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      spentAt: Value(spentAt),
    );
  }

  factory LocalExpense.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalExpense(
      id: serializer.fromJson<String>(json['id']),
      number: serializer.fromJson<String>(json['number']),
      opId: serializer.fromJson<String>(json['op_id']),
      categoryId: serializer.fromJson<String>(json['category_id']),
      amount: serializer.fromJson<int>(json['amount']),
      description: serializer.fromJson<String?>(json['description']),
      spentAt: serializer.fromJson<int>(json['spent_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'number': serializer.toJson<String>(number),
      'op_id': serializer.toJson<String>(opId),
      'category_id': serializer.toJson<String>(categoryId),
      'amount': serializer.toJson<int>(amount),
      'description': serializer.toJson<String?>(description),
      'spent_at': serializer.toJson<int>(spentAt),
    };
  }

  LocalExpense copyWith({
    String? id,
    String? number,
    String? opId,
    String? categoryId,
    int? amount,
    Value<String?> description = const Value.absent(),
    int? spentAt,
  }) => LocalExpense(
    id: id ?? this.id,
    number: number ?? this.number,
    opId: opId ?? this.opId,
    categoryId: categoryId ?? this.categoryId,
    amount: amount ?? this.amount,
    description: description.present ? description.value : this.description,
    spentAt: spentAt ?? this.spentAt,
  );
  LocalExpense copyWithCompanion(LocalExpensesCompanion data) {
    return LocalExpense(
      id: data.id.present ? data.id.value : this.id,
      number: data.number.present ? data.number.value : this.number,
      opId: data.opId.present ? data.opId.value : this.opId,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      amount: data.amount.present ? data.amount.value : this.amount,
      description: data.description.present
          ? data.description.value
          : this.description,
      spentAt: data.spentAt.present ? data.spentAt.value : this.spentAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalExpense(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amount: $amount, ')
          ..write('description: $description, ')
          ..write('spentAt: $spentAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, number, opId, categoryId, amount, description, spentAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalExpense &&
          other.id == this.id &&
          other.number == this.number &&
          other.opId == this.opId &&
          other.categoryId == this.categoryId &&
          other.amount == this.amount &&
          other.description == this.description &&
          other.spentAt == this.spentAt);
}

class LocalExpensesCompanion extends UpdateCompanion<LocalExpense> {
  final Value<String> id;
  final Value<String> number;
  final Value<String> opId;
  final Value<String> categoryId;
  final Value<int> amount;
  final Value<String?> description;
  final Value<int> spentAt;
  final Value<int> rowid;
  const LocalExpensesCompanion({
    this.id = const Value.absent(),
    this.number = const Value.absent(),
    this.opId = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.amount = const Value.absent(),
    this.description = const Value.absent(),
    this.spentAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalExpensesCompanion.insert({
    required String id,
    required String number,
    required String opId,
    required String categoryId,
    required int amount,
    this.description = const Value.absent(),
    required int spentAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       number = Value(number),
       opId = Value(opId),
       categoryId = Value(categoryId),
       amount = Value(amount),
       spentAt = Value(spentAt);
  static Insertable<LocalExpense> custom({
    Expression<String>? id,
    Expression<String>? number,
    Expression<String>? opId,
    Expression<String>? categoryId,
    Expression<int>? amount,
    Expression<String>? description,
    Expression<int>? spentAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (number != null) 'number': number,
      if (opId != null) 'op_id': opId,
      if (categoryId != null) 'category_id': categoryId,
      if (amount != null) 'amount': amount,
      if (description != null) 'description': description,
      if (spentAt != null) 'spent_at': spentAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalExpensesCompanion copyWith({
    Value<String>? id,
    Value<String>? number,
    Value<String>? opId,
    Value<String>? categoryId,
    Value<int>? amount,
    Value<String?>? description,
    Value<int>? spentAt,
    Value<int>? rowid,
  }) {
    return LocalExpensesCompanion(
      id: id ?? this.id,
      number: number ?? this.number,
      opId: opId ?? this.opId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      spentAt: spentAt ?? this.spentAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (number.present) {
      map['number'] = Variable<String>(number.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (amount.present) {
      map['amount'] = Variable<int>(amount.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (spentAt.present) {
      map['spent_at'] = Variable<int>(spentAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalExpensesCompanion(')
          ..write('id: $id, ')
          ..write('number: $number, ')
          ..write('opId: $opId, ')
          ..write('categoryId: $categoryId, ')
          ..write('amount: $amount, ')
          ..write('description: $description, ')
          ..write('spentAt: $spentAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalVisits extends Table with TableInfo<LocalVisits, LocalVisit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalVisits(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'UNIQUE',
  );
  static const VerificationMeta _customerIdMeta = const VerificationMeta(
    'customerId',
  );
  late final GeneratedColumn<String> customerId = GeneratedColumn<String>(
    'customer_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _checkedInAtMeta = const VerificationMeta(
    'checkedInAt',
  );
  late final GeneratedColumn<int> checkedInAt = GeneratedColumn<int>(
    'checked_in_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _checkedOutAtMeta = const VerificationMeta(
    'checkedOutAt',
  );
  late final GeneratedColumn<int> checkedOutAt = GeneratedColumn<int>(
    'checked_out_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _outcomeMeta = const VerificationMeta(
    'outcome',
  );
  late final GeneratedColumn<String> outcome = GeneratedColumn<String>(
    'outcome',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    opId,
    customerId,
    tripId,
    checkedInAt,
    checkedOutAt,
    latitude,
    longitude,
    outcome,
    reason,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_visits';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalVisit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('checked_in_at')) {
      context.handle(
        _checkedInAtMeta,
        checkedInAt.isAcceptableOrUnknown(
          data['checked_in_at']!,
          _checkedInAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_checkedInAtMeta);
    }
    if (data.containsKey('checked_out_at')) {
      context.handle(
        _checkedOutAtMeta,
        checkedOutAt.isAcceptableOrUnknown(
          data['checked_out_at']!,
          _checkedOutAtMeta,
        ),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('outcome')) {
      context.handle(
        _outcomeMeta,
        outcome.isAcceptableOrUnknown(data['outcome']!, _outcomeMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalVisit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalVisit(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      ),
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      checkedInAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}checked_in_at'],
      )!,
      checkedOutAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}checked_out_at'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      outcome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  LocalVisits createAlias(String alias) {
    return LocalVisits(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalVisit extends DataClass implements Insertable<LocalVisit> {
  final String id;
  final String? opId;
  final String customerId;
  final String? tripId;
  final int checkedInAt;
  final int? checkedOutAt;
  final double? latitude;
  final double? longitude;
  final String? outcome;
  final String? reason;
  final String? note;
  const LocalVisit({
    required this.id,
    this.opId,
    required this.customerId,
    this.tripId,
    required this.checkedInAt,
    this.checkedOutAt,
    this.latitude,
    this.longitude,
    this.outcome,
    this.reason,
    this.note,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || opId != null) {
      map['op_id'] = Variable<String>(opId);
    }
    map['customer_id'] = Variable<String>(customerId);
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    map['checked_in_at'] = Variable<int>(checkedInAt);
    if (!nullToAbsent || checkedOutAt != null) {
      map['checked_out_at'] = Variable<int>(checkedOutAt);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || outcome != null) {
      map['outcome'] = Variable<String>(outcome);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  LocalVisitsCompanion toCompanion(bool nullToAbsent) {
    return LocalVisitsCompanion(
      id: Value(id),
      opId: opId == null && nullToAbsent ? const Value.absent() : Value(opId),
      customerId: Value(customerId),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      checkedInAt: Value(checkedInAt),
      checkedOutAt: checkedOutAt == null && nullToAbsent
          ? const Value.absent()
          : Value(checkedOutAt),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      outcome: outcome == null && nullToAbsent
          ? const Value.absent()
          : Value(outcome),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory LocalVisit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalVisit(
      id: serializer.fromJson<String>(json['id']),
      opId: serializer.fromJson<String?>(json['op_id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      tripId: serializer.fromJson<String?>(json['trip_id']),
      checkedInAt: serializer.fromJson<int>(json['checked_in_at']),
      checkedOutAt: serializer.fromJson<int?>(json['checked_out_at']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      outcome: serializer.fromJson<String?>(json['outcome']),
      reason: serializer.fromJson<String?>(json['reason']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'op_id': serializer.toJson<String?>(opId),
      'customer_id': serializer.toJson<String>(customerId),
      'trip_id': serializer.toJson<String?>(tripId),
      'checked_in_at': serializer.toJson<int>(checkedInAt),
      'checked_out_at': serializer.toJson<int?>(checkedOutAt),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'outcome': serializer.toJson<String?>(outcome),
      'reason': serializer.toJson<String?>(reason),
      'note': serializer.toJson<String?>(note),
    };
  }

  LocalVisit copyWith({
    String? id,
    Value<String?> opId = const Value.absent(),
    String? customerId,
    Value<String?> tripId = const Value.absent(),
    int? checkedInAt,
    Value<int?> checkedOutAt = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> outcome = const Value.absent(),
    Value<String?> reason = const Value.absent(),
    Value<String?> note = const Value.absent(),
  }) => LocalVisit(
    id: id ?? this.id,
    opId: opId.present ? opId.value : this.opId,
    customerId: customerId ?? this.customerId,
    tripId: tripId.present ? tripId.value : this.tripId,
    checkedInAt: checkedInAt ?? this.checkedInAt,
    checkedOutAt: checkedOutAt.present ? checkedOutAt.value : this.checkedOutAt,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    outcome: outcome.present ? outcome.value : this.outcome,
    reason: reason.present ? reason.value : this.reason,
    note: note.present ? note.value : this.note,
  );
  LocalVisit copyWithCompanion(LocalVisitsCompanion data) {
    return LocalVisit(
      id: data.id.present ? data.id.value : this.id,
      opId: data.opId.present ? data.opId.value : this.opId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      checkedInAt: data.checkedInAt.present
          ? data.checkedInAt.value
          : this.checkedInAt,
      checkedOutAt: data.checkedOutAt.present
          ? data.checkedOutAt.value
          : this.checkedOutAt,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      reason: data.reason.present ? data.reason.value : this.reason,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalVisit(')
          ..write('id: $id, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('tripId: $tripId, ')
          ..write('checkedInAt: $checkedInAt, ')
          ..write('checkedOutAt: $checkedOutAt, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('outcome: $outcome, ')
          ..write('reason: $reason, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    opId,
    customerId,
    tripId,
    checkedInAt,
    checkedOutAt,
    latitude,
    longitude,
    outcome,
    reason,
    note,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalVisit &&
          other.id == this.id &&
          other.opId == this.opId &&
          other.customerId == this.customerId &&
          other.tripId == this.tripId &&
          other.checkedInAt == this.checkedInAt &&
          other.checkedOutAt == this.checkedOutAt &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.outcome == this.outcome &&
          other.reason == this.reason &&
          other.note == this.note);
}

class LocalVisitsCompanion extends UpdateCompanion<LocalVisit> {
  final Value<String> id;
  final Value<String?> opId;
  final Value<String> customerId;
  final Value<String?> tripId;
  final Value<int> checkedInAt;
  final Value<int?> checkedOutAt;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> outcome;
  final Value<String?> reason;
  final Value<String?> note;
  final Value<int> rowid;
  const LocalVisitsCompanion({
    this.id = const Value.absent(),
    this.opId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.checkedInAt = const Value.absent(),
    this.checkedOutAt = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.outcome = const Value.absent(),
    this.reason = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalVisitsCompanion.insert({
    required String id,
    this.opId = const Value.absent(),
    required String customerId,
    this.tripId = const Value.absent(),
    required int checkedInAt,
    this.checkedOutAt = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.outcome = const Value.absent(),
    this.reason = const Value.absent(),
    this.note = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       customerId = Value(customerId),
       checkedInAt = Value(checkedInAt);
  static Insertable<LocalVisit> custom({
    Expression<String>? id,
    Expression<String>? opId,
    Expression<String>? customerId,
    Expression<String>? tripId,
    Expression<int>? checkedInAt,
    Expression<int>? checkedOutAt,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? outcome,
    Expression<String>? reason,
    Expression<String>? note,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (opId != null) 'op_id': opId,
      if (customerId != null) 'customer_id': customerId,
      if (tripId != null) 'trip_id': tripId,
      if (checkedInAt != null) 'checked_in_at': checkedInAt,
      if (checkedOutAt != null) 'checked_out_at': checkedOutAt,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (outcome != null) 'outcome': outcome,
      if (reason != null) 'reason': reason,
      if (note != null) 'note': note,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalVisitsCompanion copyWith({
    Value<String>? id,
    Value<String?>? opId,
    Value<String>? customerId,
    Value<String?>? tripId,
    Value<int>? checkedInAt,
    Value<int?>? checkedOutAt,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? outcome,
    Value<String?>? reason,
    Value<String?>? note,
    Value<int>? rowid,
  }) {
    return LocalVisitsCompanion(
      id: id ?? this.id,
      opId: opId ?? this.opId,
      customerId: customerId ?? this.customerId,
      tripId: tripId ?? this.tripId,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      checkedOutAt: checkedOutAt ?? this.checkedOutAt,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      outcome: outcome ?? this.outcome,
      reason: reason ?? this.reason,
      note: note ?? this.note,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (checkedInAt.present) {
      map['checked_in_at'] = Variable<int>(checkedInAt.value);
    }
    if (checkedOutAt.present) {
      map['checked_out_at'] = Variable<int>(checkedOutAt.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(outcome.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalVisitsCompanion(')
          ..write('id: $id, ')
          ..write('opId: $opId, ')
          ..write('customerId: $customerId, ')
          ..write('tripId: $tripId, ')
          ..write('checkedInAt: $checkedInAt, ')
          ..write('checkedOutAt: $checkedOutAt, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('outcome: $outcome, ')
          ..write('reason: $reason, ')
          ..write('note: $note, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalSettlements extends Table
    with TableInfo<LocalSettlements, LocalSettlement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalSettlements(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _expectedCashMeta = const VerificationMeta(
    'expectedCash',
  );
  late final GeneratedColumn<int> expectedCash = GeneratedColumn<int>(
    'expected_cash',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _actualCashMeta = const VerificationMeta(
    'actualCash',
  );
  late final GeneratedColumn<int> actualCash = GeneratedColumn<int>(
    'actual_cash',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _itemsJsonMeta = const VerificationMeta(
    'itemsJson',
  );
  late final GeneratedColumn<String> itemsJson = GeneratedColumn<String>(
    'items_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _submittedAtMeta = const VerificationMeta(
    'submittedAt',
  );
  late final GeneratedColumn<int> submittedAt = GeneratedColumn<int>(
    'submitted_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    opId,
    tripId,
    expectedCash,
    actualCash,
    itemsJson,
    note,
    submittedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_settlements';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalSettlement> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    } else if (isInserting) {
      context.missing(_tripIdMeta);
    }
    if (data.containsKey('expected_cash')) {
      context.handle(
        _expectedCashMeta,
        expectedCash.isAcceptableOrUnknown(
          data['expected_cash']!,
          _expectedCashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_expectedCashMeta);
    }
    if (data.containsKey('actual_cash')) {
      context.handle(
        _actualCashMeta,
        actualCash.isAcceptableOrUnknown(data['actual_cash']!, _actualCashMeta),
      );
    } else if (isInserting) {
      context.missing(_actualCashMeta);
    }
    if (data.containsKey('items_json')) {
      context.handle(
        _itemsJsonMeta,
        itemsJson.isAcceptableOrUnknown(data['items_json']!, _itemsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_itemsJsonMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('submitted_at')) {
      context.handle(
        _submittedAtMeta,
        submittedAt.isAcceptableOrUnknown(
          data['submitted_at']!,
          _submittedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_submittedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalSettlement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalSettlement(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      )!,
      expectedCash: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expected_cash'],
      )!,
      actualCash: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}actual_cash'],
      )!,
      itemsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items_json'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      submittedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}submitted_at'],
      )!,
    );
  }

  @override
  LocalSettlements createAlias(String alias) {
    return LocalSettlements(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalSettlement extends DataClass implements Insertable<LocalSettlement> {
  final String id;
  final String opId;
  final String tripId;
  final int expectedCash;
  final int actualCash;
  final String itemsJson;
  final String? note;
  final int submittedAt;
  const LocalSettlement({
    required this.id,
    required this.opId,
    required this.tripId,
    required this.expectedCash,
    required this.actualCash,
    required this.itemsJson,
    this.note,
    required this.submittedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['op_id'] = Variable<String>(opId);
    map['trip_id'] = Variable<String>(tripId);
    map['expected_cash'] = Variable<int>(expectedCash);
    map['actual_cash'] = Variable<int>(actualCash);
    map['items_json'] = Variable<String>(itemsJson);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['submitted_at'] = Variable<int>(submittedAt);
    return map;
  }

  LocalSettlementsCompanion toCompanion(bool nullToAbsent) {
    return LocalSettlementsCompanion(
      id: Value(id),
      opId: Value(opId),
      tripId: Value(tripId),
      expectedCash: Value(expectedCash),
      actualCash: Value(actualCash),
      itemsJson: Value(itemsJson),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      submittedAt: Value(submittedAt),
    );
  }

  factory LocalSettlement.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalSettlement(
      id: serializer.fromJson<String>(json['id']),
      opId: serializer.fromJson<String>(json['op_id']),
      tripId: serializer.fromJson<String>(json['trip_id']),
      expectedCash: serializer.fromJson<int>(json['expected_cash']),
      actualCash: serializer.fromJson<int>(json['actual_cash']),
      itemsJson: serializer.fromJson<String>(json['items_json']),
      note: serializer.fromJson<String?>(json['note']),
      submittedAt: serializer.fromJson<int>(json['submitted_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'op_id': serializer.toJson<String>(opId),
      'trip_id': serializer.toJson<String>(tripId),
      'expected_cash': serializer.toJson<int>(expectedCash),
      'actual_cash': serializer.toJson<int>(actualCash),
      'items_json': serializer.toJson<String>(itemsJson),
      'note': serializer.toJson<String?>(note),
      'submitted_at': serializer.toJson<int>(submittedAt),
    };
  }

  LocalSettlement copyWith({
    String? id,
    String? opId,
    String? tripId,
    int? expectedCash,
    int? actualCash,
    String? itemsJson,
    Value<String?> note = const Value.absent(),
    int? submittedAt,
  }) => LocalSettlement(
    id: id ?? this.id,
    opId: opId ?? this.opId,
    tripId: tripId ?? this.tripId,
    expectedCash: expectedCash ?? this.expectedCash,
    actualCash: actualCash ?? this.actualCash,
    itemsJson: itemsJson ?? this.itemsJson,
    note: note.present ? note.value : this.note,
    submittedAt: submittedAt ?? this.submittedAt,
  );
  LocalSettlement copyWithCompanion(LocalSettlementsCompanion data) {
    return LocalSettlement(
      id: data.id.present ? data.id.value : this.id,
      opId: data.opId.present ? data.opId.value : this.opId,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      expectedCash: data.expectedCash.present
          ? data.expectedCash.value
          : this.expectedCash,
      actualCash: data.actualCash.present
          ? data.actualCash.value
          : this.actualCash,
      itemsJson: data.itemsJson.present ? data.itemsJson.value : this.itemsJson,
      note: data.note.present ? data.note.value : this.note,
      submittedAt: data.submittedAt.present
          ? data.submittedAt.value
          : this.submittedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettlement(')
          ..write('id: $id, ')
          ..write('opId: $opId, ')
          ..write('tripId: $tripId, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('actualCash: $actualCash, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('note: $note, ')
          ..write('submittedAt: $submittedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    opId,
    tripId,
    expectedCash,
    actualCash,
    itemsJson,
    note,
    submittedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalSettlement &&
          other.id == this.id &&
          other.opId == this.opId &&
          other.tripId == this.tripId &&
          other.expectedCash == this.expectedCash &&
          other.actualCash == this.actualCash &&
          other.itemsJson == this.itemsJson &&
          other.note == this.note &&
          other.submittedAt == this.submittedAt);
}

class LocalSettlementsCompanion extends UpdateCompanion<LocalSettlement> {
  final Value<String> id;
  final Value<String> opId;
  final Value<String> tripId;
  final Value<int> expectedCash;
  final Value<int> actualCash;
  final Value<String> itemsJson;
  final Value<String?> note;
  final Value<int> submittedAt;
  final Value<int> rowid;
  const LocalSettlementsCompanion({
    this.id = const Value.absent(),
    this.opId = const Value.absent(),
    this.tripId = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.actualCash = const Value.absent(),
    this.itemsJson = const Value.absent(),
    this.note = const Value.absent(),
    this.submittedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalSettlementsCompanion.insert({
    required String id,
    required String opId,
    required String tripId,
    required int expectedCash,
    required int actualCash,
    required String itemsJson,
    this.note = const Value.absent(),
    required int submittedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       opId = Value(opId),
       tripId = Value(tripId),
       expectedCash = Value(expectedCash),
       actualCash = Value(actualCash),
       itemsJson = Value(itemsJson),
       submittedAt = Value(submittedAt);
  static Insertable<LocalSettlement> custom({
    Expression<String>? id,
    Expression<String>? opId,
    Expression<String>? tripId,
    Expression<int>? expectedCash,
    Expression<int>? actualCash,
    Expression<String>? itemsJson,
    Expression<String>? note,
    Expression<int>? submittedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (opId != null) 'op_id': opId,
      if (tripId != null) 'trip_id': tripId,
      if (expectedCash != null) 'expected_cash': expectedCash,
      if (actualCash != null) 'actual_cash': actualCash,
      if (itemsJson != null) 'items_json': itemsJson,
      if (note != null) 'note': note,
      if (submittedAt != null) 'submitted_at': submittedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalSettlementsCompanion copyWith({
    Value<String>? id,
    Value<String>? opId,
    Value<String>? tripId,
    Value<int>? expectedCash,
    Value<int>? actualCash,
    Value<String>? itemsJson,
    Value<String?>? note,
    Value<int>? submittedAt,
    Value<int>? rowid,
  }) {
    return LocalSettlementsCompanion(
      id: id ?? this.id,
      opId: opId ?? this.opId,
      tripId: tripId ?? this.tripId,
      expectedCash: expectedCash ?? this.expectedCash,
      actualCash: actualCash ?? this.actualCash,
      itemsJson: itemsJson ?? this.itemsJson,
      note: note ?? this.note,
      submittedAt: submittedAt ?? this.submittedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (expectedCash.present) {
      map['expected_cash'] = Variable<int>(expectedCash.value);
    }
    if (actualCash.present) {
      map['actual_cash'] = Variable<int>(actualCash.value);
    }
    if (itemsJson.present) {
      map['items_json'] = Variable<String>(itemsJson.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (submittedAt.present) {
      map['submitted_at'] = Variable<int>(submittedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalSettlementsCompanion(')
          ..write('id: $id, ')
          ..write('opId: $opId, ')
          ..write('tripId: $tripId, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('actualCash: $actualCash, ')
          ..write('itemsJson: $itemsJson, ')
          ..write('note: $note, ')
          ..write('submittedAt: $submittedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SyncOutbox extends Table with TableInfo<SyncOutbox, SyncOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncOutbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _deviceSeqMeta = const VerificationMeta(
    'deviceSeq',
  );
  late final GeneratedColumn<int> deviceSeq = GeneratedColumn<int>(
    'device_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _schemaVersionMeta = const VerificationMeta(
    'schemaVersion',
  );
  late final GeneratedColumn<int> schemaVersion = GeneratedColumn<int>(
    'schema_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _tripIdMeta = const VerificationMeta('tripId');
  late final GeneratedColumn<String> tripId = GeneratedColumn<String>(
    'trip_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _payloadSha256Meta = const VerificationMeta(
    'payloadSha256',
  );
  late final GeneratedColumn<String> payloadSha256 = GeneratedColumn<String>(
    'payload_sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _signatureMeta = const VerificationMeta(
    'signature',
  );
  late final GeneratedColumn<Uint8List> signature = GeneratedColumn<Uint8List>(
    'signature',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _transferStateMeta = const VerificationMeta(
    'transferState',
  );
  late final GeneratedColumn<String> transferState = GeneratedColumn<String>(
    'transfer_state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (transfer_state IN (\'pending\', \'uploading\', \'received\', \'failed\'))',
  );
  static const VerificationMeta _reviewStateMeta = const VerificationMeta(
    'reviewState',
  );
  late final GeneratedColumn<String> reviewState = GeneratedColumn<String>(
    'review_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'CHECK (review_state IN (\'received\', \'under_review\', \'clarification\', \'flagged\', \'approved\', \'rejected\', \'conflict\'))',
  );
  static const VerificationMeta _reviewReasonMeta = const VerificationMeta(
    'reviewReason',
  );
  late final GeneratedColumn<String> reviewReason = GeneratedColumn<String>(
    'review_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  late final GeneratedColumn<int> nextAttemptAt = GeneratedColumn<int>(
    'next_attempt_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _serverEpochMeta = const VerificationMeta(
    'serverEpoch',
  );
  late final GeneratedColumn<String> serverEpoch = GeneratedColumn<String>(
    'server_epoch',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    opId,
    deviceSeq,
    type,
    schemaVersion,
    tripId,
    payload,
    payloadSha256,
    signature,
    createdAt,
    transferState,
    reviewState,
    reviewReason,
    retryCount,
    nextAttemptAt,
    lastError,
    serverEpoch,
    receivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('device_seq')) {
      context.handle(
        _deviceSeqMeta,
        deviceSeq.isAcceptableOrUnknown(data['device_seq']!, _deviceSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceSeqMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('schema_version')) {
      context.handle(
        _schemaVersionMeta,
        schemaVersion.isAcceptableOrUnknown(
          data['schema_version']!,
          _schemaVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_schemaVersionMeta);
    }
    if (data.containsKey('trip_id')) {
      context.handle(
        _tripIdMeta,
        tripId.isAcceptableOrUnknown(data['trip_id']!, _tripIdMeta),
      );
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('payload_sha256')) {
      context.handle(
        _payloadSha256Meta,
        payloadSha256.isAcceptableOrUnknown(
          data['payload_sha256']!,
          _payloadSha256Meta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadSha256Meta);
    }
    if (data.containsKey('signature')) {
      context.handle(
        _signatureMeta,
        signature.isAcceptableOrUnknown(data['signature']!, _signatureMeta),
      );
    } else if (isInserting) {
      context.missing(_signatureMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('transfer_state')) {
      context.handle(
        _transferStateMeta,
        transferState.isAcceptableOrUnknown(
          data['transfer_state']!,
          _transferStateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_transferStateMeta);
    }
    if (data.containsKey('review_state')) {
      context.handle(
        _reviewStateMeta,
        reviewState.isAcceptableOrUnknown(
          data['review_state']!,
          _reviewStateMeta,
        ),
      );
    }
    if (data.containsKey('review_reason')) {
      context.handle(
        _reviewReasonMeta,
        reviewReason.isAcceptableOrUnknown(
          data['review_reason']!,
          _reviewReasonMeta,
        ),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('server_epoch')) {
      context.handle(
        _serverEpochMeta,
        serverEpoch.isAcceptableOrUnknown(
          data['server_epoch']!,
          _serverEpochMeta,
        ),
      );
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {opId};
  @override
  SyncOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxData(
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      deviceSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}device_seq'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      schemaVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}schema_version'],
      )!,
      tripId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trip_id'],
      ),
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      payloadSha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_sha256'],
      )!,
      signature: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}signature'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      transferState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}transfer_state'],
      )!,
      reviewState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_state'],
      ),
      reviewReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}review_reason'],
      ),
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_attempt_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      serverEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_epoch'],
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at'],
      ),
    );
  }

  @override
  SyncOutbox createAlias(String alias) {
    return SyncOutbox(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class SyncOutboxData extends DataClass implements Insertable<SyncOutboxData> {
  final String opId;
  final int deviceSeq;
  final String type;
  final int schemaVersion;
  final String? tripId;
  final String payload;
  final String payloadSha256;
  final Uint8List signature;
  final int createdAt;
  final String transferState;
  final String? reviewState;
  final String? reviewReason;
  final int retryCount;
  final int? nextAttemptAt;
  final String? lastError;
  final String? serverEpoch;
  final int? receivedAt;
  const SyncOutboxData({
    required this.opId,
    required this.deviceSeq,
    required this.type,
    required this.schemaVersion,
    this.tripId,
    required this.payload,
    required this.payloadSha256,
    required this.signature,
    required this.createdAt,
    required this.transferState,
    this.reviewState,
    this.reviewReason,
    required this.retryCount,
    this.nextAttemptAt,
    this.lastError,
    this.serverEpoch,
    this.receivedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['op_id'] = Variable<String>(opId);
    map['device_seq'] = Variable<int>(deviceSeq);
    map['type'] = Variable<String>(type);
    map['schema_version'] = Variable<int>(schemaVersion);
    if (!nullToAbsent || tripId != null) {
      map['trip_id'] = Variable<String>(tripId);
    }
    map['payload'] = Variable<String>(payload);
    map['payload_sha256'] = Variable<String>(payloadSha256);
    map['signature'] = Variable<Uint8List>(signature);
    map['created_at'] = Variable<int>(createdAt);
    map['transfer_state'] = Variable<String>(transferState);
    if (!nullToAbsent || reviewState != null) {
      map['review_state'] = Variable<String>(reviewState);
    }
    if (!nullToAbsent || reviewReason != null) {
      map['review_reason'] = Variable<String>(reviewReason);
    }
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || serverEpoch != null) {
      map['server_epoch'] = Variable<String>(serverEpoch);
    }
    if (!nullToAbsent || receivedAt != null) {
      map['received_at'] = Variable<int>(receivedAt);
    }
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      opId: Value(opId),
      deviceSeq: Value(deviceSeq),
      type: Value(type),
      schemaVersion: Value(schemaVersion),
      tripId: tripId == null && nullToAbsent
          ? const Value.absent()
          : Value(tripId),
      payload: Value(payload),
      payloadSha256: Value(payloadSha256),
      signature: Value(signature),
      createdAt: Value(createdAt),
      transferState: Value(transferState),
      reviewState: reviewState == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewState),
      reviewReason: reviewReason == null && nullToAbsent
          ? const Value.absent()
          : Value(reviewReason),
      retryCount: Value(retryCount),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      serverEpoch: serverEpoch == null && nullToAbsent
          ? const Value.absent()
          : Value(serverEpoch),
      receivedAt: receivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(receivedAt),
    );
  }

  factory SyncOutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxData(
      opId: serializer.fromJson<String>(json['op_id']),
      deviceSeq: serializer.fromJson<int>(json['device_seq']),
      type: serializer.fromJson<String>(json['type']),
      schemaVersion: serializer.fromJson<int>(json['schema_version']),
      tripId: serializer.fromJson<String?>(json['trip_id']),
      payload: serializer.fromJson<String>(json['payload']),
      payloadSha256: serializer.fromJson<String>(json['payload_sha256']),
      signature: serializer.fromJson<Uint8List>(json['signature']),
      createdAt: serializer.fromJson<int>(json['created_at']),
      transferState: serializer.fromJson<String>(json['transfer_state']),
      reviewState: serializer.fromJson<String?>(json['review_state']),
      reviewReason: serializer.fromJson<String?>(json['review_reason']),
      retryCount: serializer.fromJson<int>(json['retry_count']),
      nextAttemptAt: serializer.fromJson<int?>(json['next_attempt_at']),
      lastError: serializer.fromJson<String?>(json['last_error']),
      serverEpoch: serializer.fromJson<String?>(json['server_epoch']),
      receivedAt: serializer.fromJson<int?>(json['received_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'op_id': serializer.toJson<String>(opId),
      'device_seq': serializer.toJson<int>(deviceSeq),
      'type': serializer.toJson<String>(type),
      'schema_version': serializer.toJson<int>(schemaVersion),
      'trip_id': serializer.toJson<String?>(tripId),
      'payload': serializer.toJson<String>(payload),
      'payload_sha256': serializer.toJson<String>(payloadSha256),
      'signature': serializer.toJson<Uint8List>(signature),
      'created_at': serializer.toJson<int>(createdAt),
      'transfer_state': serializer.toJson<String>(transferState),
      'review_state': serializer.toJson<String?>(reviewState),
      'review_reason': serializer.toJson<String?>(reviewReason),
      'retry_count': serializer.toJson<int>(retryCount),
      'next_attempt_at': serializer.toJson<int?>(nextAttemptAt),
      'last_error': serializer.toJson<String?>(lastError),
      'server_epoch': serializer.toJson<String?>(serverEpoch),
      'received_at': serializer.toJson<int?>(receivedAt),
    };
  }

  SyncOutboxData copyWith({
    String? opId,
    int? deviceSeq,
    String? type,
    int? schemaVersion,
    Value<String?> tripId = const Value.absent(),
    String? payload,
    String? payloadSha256,
    Uint8List? signature,
    int? createdAt,
    String? transferState,
    Value<String?> reviewState = const Value.absent(),
    Value<String?> reviewReason = const Value.absent(),
    int? retryCount,
    Value<int?> nextAttemptAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    Value<String?> serverEpoch = const Value.absent(),
    Value<int?> receivedAt = const Value.absent(),
  }) => SyncOutboxData(
    opId: opId ?? this.opId,
    deviceSeq: deviceSeq ?? this.deviceSeq,
    type: type ?? this.type,
    schemaVersion: schemaVersion ?? this.schemaVersion,
    tripId: tripId.present ? tripId.value : this.tripId,
    payload: payload ?? this.payload,
    payloadSha256: payloadSha256 ?? this.payloadSha256,
    signature: signature ?? this.signature,
    createdAt: createdAt ?? this.createdAt,
    transferState: transferState ?? this.transferState,
    reviewState: reviewState.present ? reviewState.value : this.reviewState,
    reviewReason: reviewReason.present ? reviewReason.value : this.reviewReason,
    retryCount: retryCount ?? this.retryCount,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    serverEpoch: serverEpoch.present ? serverEpoch.value : this.serverEpoch,
    receivedAt: receivedAt.present ? receivedAt.value : this.receivedAt,
  );
  SyncOutboxData copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxData(
      opId: data.opId.present ? data.opId.value : this.opId,
      deviceSeq: data.deviceSeq.present ? data.deviceSeq.value : this.deviceSeq,
      type: data.type.present ? data.type.value : this.type,
      schemaVersion: data.schemaVersion.present
          ? data.schemaVersion.value
          : this.schemaVersion,
      tripId: data.tripId.present ? data.tripId.value : this.tripId,
      payload: data.payload.present ? data.payload.value : this.payload,
      payloadSha256: data.payloadSha256.present
          ? data.payloadSha256.value
          : this.payloadSha256,
      signature: data.signature.present ? data.signature.value : this.signature,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      transferState: data.transferState.present
          ? data.transferState.value
          : this.transferState,
      reviewState: data.reviewState.present
          ? data.reviewState.value
          : this.reviewState,
      reviewReason: data.reviewReason.present
          ? data.reviewReason.value
          : this.reviewReason,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      serverEpoch: data.serverEpoch.present
          ? data.serverEpoch.value
          : this.serverEpoch,
      receivedAt: data.receivedAt.present
          ? data.receivedAt.value
          : this.receivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxData(')
          ..write('opId: $opId, ')
          ..write('deviceSeq: $deviceSeq, ')
          ..write('type: $type, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('tripId: $tripId, ')
          ..write('payload: $payload, ')
          ..write('payloadSha256: $payloadSha256, ')
          ..write('signature: $signature, ')
          ..write('createdAt: $createdAt, ')
          ..write('transferState: $transferState, ')
          ..write('reviewState: $reviewState, ')
          ..write('reviewReason: $reviewReason, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('serverEpoch: $serverEpoch, ')
          ..write('receivedAt: $receivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    opId,
    deviceSeq,
    type,
    schemaVersion,
    tripId,
    payload,
    payloadSha256,
    $driftBlobEquality.hash(signature),
    createdAt,
    transferState,
    reviewState,
    reviewReason,
    retryCount,
    nextAttemptAt,
    lastError,
    serverEpoch,
    receivedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxData &&
          other.opId == this.opId &&
          other.deviceSeq == this.deviceSeq &&
          other.type == this.type &&
          other.schemaVersion == this.schemaVersion &&
          other.tripId == this.tripId &&
          other.payload == this.payload &&
          other.payloadSha256 == this.payloadSha256 &&
          $driftBlobEquality.equals(other.signature, this.signature) &&
          other.createdAt == this.createdAt &&
          other.transferState == this.transferState &&
          other.reviewState == this.reviewState &&
          other.reviewReason == this.reviewReason &&
          other.retryCount == this.retryCount &&
          other.nextAttemptAt == this.nextAttemptAt &&
          other.lastError == this.lastError &&
          other.serverEpoch == this.serverEpoch &&
          other.receivedAt == this.receivedAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxData> {
  final Value<String> opId;
  final Value<int> deviceSeq;
  final Value<String> type;
  final Value<int> schemaVersion;
  final Value<String?> tripId;
  final Value<String> payload;
  final Value<String> payloadSha256;
  final Value<Uint8List> signature;
  final Value<int> createdAt;
  final Value<String> transferState;
  final Value<String?> reviewState;
  final Value<String?> reviewReason;
  final Value<int> retryCount;
  final Value<int?> nextAttemptAt;
  final Value<String?> lastError;
  final Value<String?> serverEpoch;
  final Value<int?> receivedAt;
  final Value<int> rowid;
  const SyncOutboxCompanion({
    this.opId = const Value.absent(),
    this.deviceSeq = const Value.absent(),
    this.type = const Value.absent(),
    this.schemaVersion = const Value.absent(),
    this.tripId = const Value.absent(),
    this.payload = const Value.absent(),
    this.payloadSha256 = const Value.absent(),
    this.signature = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.transferState = const Value.absent(),
    this.reviewState = const Value.absent(),
    this.reviewReason = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.serverEpoch = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    required String opId,
    required int deviceSeq,
    required String type,
    required int schemaVersion,
    this.tripId = const Value.absent(),
    required String payload,
    required String payloadSha256,
    required Uint8List signature,
    required int createdAt,
    required String transferState,
    this.reviewState = const Value.absent(),
    this.reviewReason = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.serverEpoch = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : opId = Value(opId),
       deviceSeq = Value(deviceSeq),
       type = Value(type),
       schemaVersion = Value(schemaVersion),
       payload = Value(payload),
       payloadSha256 = Value(payloadSha256),
       signature = Value(signature),
       createdAt = Value(createdAt),
       transferState = Value(transferState);
  static Insertable<SyncOutboxData> custom({
    Expression<String>? opId,
    Expression<int>? deviceSeq,
    Expression<String>? type,
    Expression<int>? schemaVersion,
    Expression<String>? tripId,
    Expression<String>? payload,
    Expression<String>? payloadSha256,
    Expression<Uint8List>? signature,
    Expression<int>? createdAt,
    Expression<String>? transferState,
    Expression<String>? reviewState,
    Expression<String>? reviewReason,
    Expression<int>? retryCount,
    Expression<int>? nextAttemptAt,
    Expression<String>? lastError,
    Expression<String>? serverEpoch,
    Expression<int>? receivedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (opId != null) 'op_id': opId,
      if (deviceSeq != null) 'device_seq': deviceSeq,
      if (type != null) 'type': type,
      if (schemaVersion != null) 'schema_version': schemaVersion,
      if (tripId != null) 'trip_id': tripId,
      if (payload != null) 'payload': payload,
      if (payloadSha256 != null) 'payload_sha256': payloadSha256,
      if (signature != null) 'signature': signature,
      if (createdAt != null) 'created_at': createdAt,
      if (transferState != null) 'transfer_state': transferState,
      if (reviewState != null) 'review_state': reviewState,
      if (reviewReason != null) 'review_reason': reviewReason,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (lastError != null) 'last_error': lastError,
      if (serverEpoch != null) 'server_epoch': serverEpoch,
      if (receivedAt != null) 'received_at': receivedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<String>? opId,
    Value<int>? deviceSeq,
    Value<String>? type,
    Value<int>? schemaVersion,
    Value<String?>? tripId,
    Value<String>? payload,
    Value<String>? payloadSha256,
    Value<Uint8List>? signature,
    Value<int>? createdAt,
    Value<String>? transferState,
    Value<String?>? reviewState,
    Value<String?>? reviewReason,
    Value<int>? retryCount,
    Value<int?>? nextAttemptAt,
    Value<String?>? lastError,
    Value<String?>? serverEpoch,
    Value<int?>? receivedAt,
    Value<int>? rowid,
  }) {
    return SyncOutboxCompanion(
      opId: opId ?? this.opId,
      deviceSeq: deviceSeq ?? this.deviceSeq,
      type: type ?? this.type,
      schemaVersion: schemaVersion ?? this.schemaVersion,
      tripId: tripId ?? this.tripId,
      payload: payload ?? this.payload,
      payloadSha256: payloadSha256 ?? this.payloadSha256,
      signature: signature ?? this.signature,
      createdAt: createdAt ?? this.createdAt,
      transferState: transferState ?? this.transferState,
      reviewState: reviewState ?? this.reviewState,
      reviewReason: reviewReason ?? this.reviewReason,
      retryCount: retryCount ?? this.retryCount,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      lastError: lastError ?? this.lastError,
      serverEpoch: serverEpoch ?? this.serverEpoch,
      receivedAt: receivedAt ?? this.receivedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (deviceSeq.present) {
      map['device_seq'] = Variable<int>(deviceSeq.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (schemaVersion.present) {
      map['schema_version'] = Variable<int>(schemaVersion.value);
    }
    if (tripId.present) {
      map['trip_id'] = Variable<String>(tripId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (payloadSha256.present) {
      map['payload_sha256'] = Variable<String>(payloadSha256.value);
    }
    if (signature.present) {
      map['signature'] = Variable<Uint8List>(signature.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (transferState.present) {
      map['transfer_state'] = Variable<String>(transferState.value);
    }
    if (reviewState.present) {
      map['review_state'] = Variable<String>(reviewState.value);
    }
    if (reviewReason.present) {
      map['review_reason'] = Variable<String>(reviewReason.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<int>(nextAttemptAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (serverEpoch.present) {
      map['server_epoch'] = Variable<String>(serverEpoch.value);
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('opId: $opId, ')
          ..write('deviceSeq: $deviceSeq, ')
          ..write('type: $type, ')
          ..write('schemaVersion: $schemaVersion, ')
          ..write('tripId: $tripId, ')
          ..write('payload: $payload, ')
          ..write('payloadSha256: $payloadSha256, ')
          ..write('signature: $signature, ')
          ..write('createdAt: $createdAt, ')
          ..write('transferState: $transferState, ')
          ..write('reviewState: $reviewState, ')
          ..write('reviewReason: $reviewReason, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('lastError: $lastError, ')
          ..write('serverEpoch: $serverEpoch, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SyncInbox extends Table with TableInfo<SyncInbox, SyncInboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncInbox(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _serverEpochMeta = const VerificationMeta(
    'serverEpoch',
  );
  late final GeneratedColumn<String> serverEpoch = GeneratedColumn<String>(
    'server_epoch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _changeSeqMeta = const VerificationMeta(
    'changeSeq',
  );
  late final GeneratedColumn<int> changeSeq = GeneratedColumn<int>(
    'change_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
    'entity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _dataMeta = const VerificationMeta('data');
  late final GeneratedColumn<String> data = GeneratedColumn<String>(
    'data',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _appliedAtMeta = const VerificationMeta(
    'appliedAt',
  );
  late final GeneratedColumn<int> appliedAt = GeneratedColumn<int>(
    'applied_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    serverEpoch,
    changeSeq,
    entity,
    entityId,
    action,
    data,
    appliedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_inbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncInboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('server_epoch')) {
      context.handle(
        _serverEpochMeta,
        serverEpoch.isAcceptableOrUnknown(
          data['server_epoch']!,
          _serverEpochMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_serverEpochMeta);
    }
    if (data.containsKey('change_seq')) {
      context.handle(
        _changeSeqMeta,
        changeSeq.isAcceptableOrUnknown(data['change_seq']!, _changeSeqMeta),
      );
    } else if (isInserting) {
      context.missing(_changeSeqMeta);
    }
    if (data.containsKey('entity')) {
      context.handle(
        _entityMeta,
        entity.isAcceptableOrUnknown(data['entity']!, _entityMeta),
      );
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('data')) {
      context.handle(
        _dataMeta,
        this.data.isAcceptableOrUnknown(data['data']!, _dataMeta),
      );
    }
    if (data.containsKey('applied_at')) {
      context.handle(
        _appliedAtMeta,
        appliedAt.isAcceptableOrUnknown(data['applied_at']!, _appliedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {serverEpoch, changeSeq};
  @override
  SyncInboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncInboxData(
      serverEpoch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_epoch'],
      )!,
      changeSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}change_seq'],
      )!,
      entity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      data: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data'],
      ),
      appliedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}applied_at'],
      ),
    );
  }

  @override
  SyncInbox createAlias(String alias) {
    return SyncInbox(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  List<String> get customConstraints => const [
    'PRIMARY KEY (server_epoch, change_seq)',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class SyncInboxData extends DataClass implements Insertable<SyncInboxData> {
  final String serverEpoch;
  final int changeSeq;
  final String entity;
  final String entityId;
  final String action;
  final String? data;
  final int? appliedAt;
  const SyncInboxData({
    required this.serverEpoch,
    required this.changeSeq,
    required this.entity,
    required this.entityId,
    required this.action,
    this.data,
    this.appliedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['server_epoch'] = Variable<String>(serverEpoch);
    map['change_seq'] = Variable<int>(changeSeq);
    map['entity'] = Variable<String>(entity);
    map['entity_id'] = Variable<String>(entityId);
    map['action'] = Variable<String>(action);
    if (!nullToAbsent || data != null) {
      map['data'] = Variable<String>(data);
    }
    if (!nullToAbsent || appliedAt != null) {
      map['applied_at'] = Variable<int>(appliedAt);
    }
    return map;
  }

  SyncInboxCompanion toCompanion(bool nullToAbsent) {
    return SyncInboxCompanion(
      serverEpoch: Value(serverEpoch),
      changeSeq: Value(changeSeq),
      entity: Value(entity),
      entityId: Value(entityId),
      action: Value(action),
      data: data == null && nullToAbsent ? const Value.absent() : Value(data),
      appliedAt: appliedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(appliedAt),
    );
  }

  factory SyncInboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncInboxData(
      serverEpoch: serializer.fromJson<String>(json['server_epoch']),
      changeSeq: serializer.fromJson<int>(json['change_seq']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entity_id']),
      action: serializer.fromJson<String>(json['action']),
      data: serializer.fromJson<String?>(json['data']),
      appliedAt: serializer.fromJson<int?>(json['applied_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'server_epoch': serializer.toJson<String>(serverEpoch),
      'change_seq': serializer.toJson<int>(changeSeq),
      'entity': serializer.toJson<String>(entity),
      'entity_id': serializer.toJson<String>(entityId),
      'action': serializer.toJson<String>(action),
      'data': serializer.toJson<String?>(data),
      'applied_at': serializer.toJson<int?>(appliedAt),
    };
  }

  SyncInboxData copyWith({
    String? serverEpoch,
    int? changeSeq,
    String? entity,
    String? entityId,
    String? action,
    Value<String?> data = const Value.absent(),
    Value<int?> appliedAt = const Value.absent(),
  }) => SyncInboxData(
    serverEpoch: serverEpoch ?? this.serverEpoch,
    changeSeq: changeSeq ?? this.changeSeq,
    entity: entity ?? this.entity,
    entityId: entityId ?? this.entityId,
    action: action ?? this.action,
    data: data.present ? data.value : this.data,
    appliedAt: appliedAt.present ? appliedAt.value : this.appliedAt,
  );
  SyncInboxData copyWithCompanion(SyncInboxCompanion data) {
    return SyncInboxData(
      serverEpoch: data.serverEpoch.present
          ? data.serverEpoch.value
          : this.serverEpoch,
      changeSeq: data.changeSeq.present ? data.changeSeq.value : this.changeSeq,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      action: data.action.present ? data.action.value : this.action,
      data: data.data.present ? data.data.value : this.data,
      appliedAt: data.appliedAt.present ? data.appliedAt.value : this.appliedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncInboxData(')
          ..write('serverEpoch: $serverEpoch, ')
          ..write('changeSeq: $changeSeq, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('data: $data, ')
          ..write('appliedAt: $appliedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    serverEpoch,
    changeSeq,
    entity,
    entityId,
    action,
    data,
    appliedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncInboxData &&
          other.serverEpoch == this.serverEpoch &&
          other.changeSeq == this.changeSeq &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.action == this.action &&
          other.data == this.data &&
          other.appliedAt == this.appliedAt);
}

class SyncInboxCompanion extends UpdateCompanion<SyncInboxData> {
  final Value<String> serverEpoch;
  final Value<int> changeSeq;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> action;
  final Value<String?> data;
  final Value<int?> appliedAt;
  final Value<int> rowid;
  const SyncInboxCompanion({
    this.serverEpoch = const Value.absent(),
    this.changeSeq = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.action = const Value.absent(),
    this.data = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncInboxCompanion.insert({
    required String serverEpoch,
    required int changeSeq,
    required String entity,
    required String entityId,
    required String action,
    this.data = const Value.absent(),
    this.appliedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : serverEpoch = Value(serverEpoch),
       changeSeq = Value(changeSeq),
       entity = Value(entity),
       entityId = Value(entityId),
       action = Value(action);
  static Insertable<SyncInboxData> custom({
    Expression<String>? serverEpoch,
    Expression<int>? changeSeq,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? action,
    Expression<String>? data,
    Expression<int>? appliedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (serverEpoch != null) 'server_epoch': serverEpoch,
      if (changeSeq != null) 'change_seq': changeSeq,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (action != null) 'action': action,
      if (data != null) 'data': data,
      if (appliedAt != null) 'applied_at': appliedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncInboxCompanion copyWith({
    Value<String>? serverEpoch,
    Value<int>? changeSeq,
    Value<String>? entity,
    Value<String>? entityId,
    Value<String>? action,
    Value<String?>? data,
    Value<int?>? appliedAt,
    Value<int>? rowid,
  }) {
    return SyncInboxCompanion(
      serverEpoch: serverEpoch ?? this.serverEpoch,
      changeSeq: changeSeq ?? this.changeSeq,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      action: action ?? this.action,
      data: data ?? this.data,
      appliedAt: appliedAt ?? this.appliedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (serverEpoch.present) {
      map['server_epoch'] = Variable<String>(serverEpoch.value);
    }
    if (changeSeq.present) {
      map['change_seq'] = Variable<int>(changeSeq.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (data.present) {
      map['data'] = Variable<String>(data.value);
    }
    if (appliedAt.present) {
      map['applied_at'] = Variable<int>(appliedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncInboxCompanion(')
          ..write('serverEpoch: $serverEpoch, ')
          ..write('changeSeq: $changeSeq, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('data: $data, ')
          ..write('appliedAt: $appliedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class SyncHistory extends Table with TableInfo<SyncHistory, SyncHistoryData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  SyncHistory(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta(
    'finishedAt',
  );
  late final GeneratedColumn<int> finishedAt = GeneratedColumn<int>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta(
    'uploaded',
  );
  late final GeneratedColumn<int> uploaded = GeneratedColumn<int>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _downloadedMeta = const VerificationMeta(
    'downloaded',
  );
  late final GeneratedColumn<int> downloaded = GeneratedColumn<int>(
    'downloaded',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startedAt,
    finishedAt,
    uploaded,
    downloaded,
    error,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncHistoryData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    if (data.containsKey('downloaded')) {
      context.handle(
        _downloadedMeta,
        downloaded.isAcceptableOrUnknown(data['downloaded']!, _downloadedMeta),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncHistoryData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncHistoryData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}finished_at'],
      ),
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uploaded'],
      )!,
      downloaded: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}downloaded'],
      )!,
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
    );
  }

  @override
  SyncHistory createAlias(String alias) {
    return SyncHistory(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class SyncHistoryData extends DataClass implements Insertable<SyncHistoryData> {
  final String id;
  final int startedAt;
  final int? finishedAt;
  final int uploaded;
  final int downloaded;
  final String? error;
  const SyncHistoryData({
    required this.id,
    required this.startedAt,
    this.finishedAt,
    required this.uploaded,
    required this.downloaded,
    this.error,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<int>(startedAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(finishedAt);
    }
    map['uploaded'] = Variable<int>(uploaded);
    map['downloaded'] = Variable<int>(downloaded);
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    return map;
  }

  SyncHistoryCompanion toCompanion(bool nullToAbsent) {
    return SyncHistoryCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      finishedAt: finishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(finishedAt),
      uploaded: Value(uploaded),
      downloaded: Value(downloaded),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
    );
  }

  factory SyncHistoryData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncHistoryData(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<int>(json['started_at']),
      finishedAt: serializer.fromJson<int?>(json['finished_at']),
      uploaded: serializer.fromJson<int>(json['uploaded']),
      downloaded: serializer.fromJson<int>(json['downloaded']),
      error: serializer.fromJson<String?>(json['error']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'started_at': serializer.toJson<int>(startedAt),
      'finished_at': serializer.toJson<int?>(finishedAt),
      'uploaded': serializer.toJson<int>(uploaded),
      'downloaded': serializer.toJson<int>(downloaded),
      'error': serializer.toJson<String?>(error),
    };
  }

  SyncHistoryData copyWith({
    String? id,
    int? startedAt,
    Value<int?> finishedAt = const Value.absent(),
    int? uploaded,
    int? downloaded,
    Value<String?> error = const Value.absent(),
  }) => SyncHistoryData(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
    uploaded: uploaded ?? this.uploaded,
    downloaded: downloaded ?? this.downloaded,
    error: error.present ? error.value : this.error,
  );
  SyncHistoryData copyWithCompanion(SyncHistoryCompanion data) {
    return SyncHistoryData(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      finishedAt: data.finishedAt.present
          ? data.finishedAt.value
          : this.finishedAt,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
      downloaded: data.downloaded.present
          ? data.downloaded.value
          : this.downloaded,
      error: data.error.present ? data.error.value : this.error,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncHistoryData(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('uploaded: $uploaded, ')
          ..write('downloaded: $downloaded, ')
          ..write('error: $error')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, startedAt, finishedAt, uploaded, downloaded, error);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncHistoryData &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.finishedAt == this.finishedAt &&
          other.uploaded == this.uploaded &&
          other.downloaded == this.downloaded &&
          other.error == this.error);
}

class SyncHistoryCompanion extends UpdateCompanion<SyncHistoryData> {
  final Value<String> id;
  final Value<int> startedAt;
  final Value<int?> finishedAt;
  final Value<int> uploaded;
  final Value<int> downloaded;
  final Value<String?> error;
  final Value<int> rowid;
  const SyncHistoryCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncHistoryCompanion.insert({
    required String id,
    required int startedAt,
    this.finishedAt = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.downloaded = const Value.absent(),
    this.error = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       startedAt = Value(startedAt);
  static Insertable<SyncHistoryData> custom({
    Expression<String>? id,
    Expression<int>? startedAt,
    Expression<int>? finishedAt,
    Expression<int>? uploaded,
    Expression<int>? downloaded,
    Expression<String>? error,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (uploaded != null) 'uploaded': uploaded,
      if (downloaded != null) 'downloaded': downloaded,
      if (error != null) 'error': error,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncHistoryCompanion copyWith({
    Value<String>? id,
    Value<int>? startedAt,
    Value<int?>? finishedAt,
    Value<int>? uploaded,
    Value<int>? downloaded,
    Value<String?>? error,
    Value<int>? rowid,
  }) {
    return SyncHistoryCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
      uploaded: uploaded ?? this.uploaded,
      downloaded: downloaded ?? this.downloaded,
      error: error ?? this.error,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(finishedAt.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<int>(uploaded.value);
    }
    if (downloaded.present) {
      map['downloaded'] = Variable<int>(downloaded.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncHistoryCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('uploaded: $uploaded, ')
          ..write('downloaded: $downloaded, ')
          ..write('error: $error, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class LocalAttachments extends Table
    with TableInfo<LocalAttachments, LocalAttachment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  LocalAttachments(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _opIdMeta = const VerificationMeta('opId');
  late final GeneratedColumn<String> opId = GeneratedColumn<String>(
    'op_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sha256Meta = const VerificationMeta('sha256');
  late final GeneratedColumn<String> sha256 = GeneratedColumn<String>(
    'sha256',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _sizeBytesMeta = const VerificationMeta(
    'sizeBytes',
  );
  late final GeneratedColumn<int> sizeBytes = GeneratedColumn<int>(
    'size_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _uploadedBytesMeta = const VerificationMeta(
    'uploadedBytes',
  );
  late final GeneratedColumn<int> uploadedBytes = GeneratedColumn<int>(
    'uploaded_bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (state IN (\'pending\', \'uploading\', \'received\', \'failed\'))',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    opId,
    kind,
    path,
    sha256,
    sizeBytes,
    uploadedBytes,
    state,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_attachments';
  @override
  VerificationContext validateIntegrity(
    Insertable<LocalAttachment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('op_id')) {
      context.handle(
        _opIdMeta,
        opId.isAcceptableOrUnknown(data['op_id']!, _opIdMeta),
      );
    } else if (isInserting) {
      context.missing(_opIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('sha256')) {
      context.handle(
        _sha256Meta,
        sha256.isAcceptableOrUnknown(data['sha256']!, _sha256Meta),
      );
    } else if (isInserting) {
      context.missing(_sha256Meta);
    }
    if (data.containsKey('size_bytes')) {
      context.handle(
        _sizeBytesMeta,
        sizeBytes.isAcceptableOrUnknown(data['size_bytes']!, _sizeBytesMeta),
      );
    } else if (isInserting) {
      context.missing(_sizeBytesMeta);
    }
    if (data.containsKey('uploaded_bytes')) {
      context.handle(
        _uploadedBytesMeta,
        uploadedBytes.isAcceptableOrUnknown(
          data['uploaded_bytes']!,
          _uploadedBytesMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    } else if (isInserting) {
      context.missing(_stateMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalAttachment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalAttachment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      opId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      sha256: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sha256'],
      )!,
      sizeBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}size_bytes'],
      )!,
      uploadedBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uploaded_bytes'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
    );
  }

  @override
  LocalAttachments createAlias(String alias) {
    return LocalAttachments(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class LocalAttachment extends DataClass implements Insertable<LocalAttachment> {
  final String id;
  final String opId;
  final String kind;
  final String path;
  final String sha256;
  final int sizeBytes;
  final int uploadedBytes;
  final String state;
  const LocalAttachment({
    required this.id,
    required this.opId,
    required this.kind,
    required this.path,
    required this.sha256,
    required this.sizeBytes,
    required this.uploadedBytes,
    required this.state,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['op_id'] = Variable<String>(opId);
    map['kind'] = Variable<String>(kind);
    map['path'] = Variable<String>(path);
    map['sha256'] = Variable<String>(sha256);
    map['size_bytes'] = Variable<int>(sizeBytes);
    map['uploaded_bytes'] = Variable<int>(uploadedBytes);
    map['state'] = Variable<String>(state);
    return map;
  }

  LocalAttachmentsCompanion toCompanion(bool nullToAbsent) {
    return LocalAttachmentsCompanion(
      id: Value(id),
      opId: Value(opId),
      kind: Value(kind),
      path: Value(path),
      sha256: Value(sha256),
      sizeBytes: Value(sizeBytes),
      uploadedBytes: Value(uploadedBytes),
      state: Value(state),
    );
  }

  factory LocalAttachment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalAttachment(
      id: serializer.fromJson<String>(json['id']),
      opId: serializer.fromJson<String>(json['op_id']),
      kind: serializer.fromJson<String>(json['kind']),
      path: serializer.fromJson<String>(json['path']),
      sha256: serializer.fromJson<String>(json['sha256']),
      sizeBytes: serializer.fromJson<int>(json['size_bytes']),
      uploadedBytes: serializer.fromJson<int>(json['uploaded_bytes']),
      state: serializer.fromJson<String>(json['state']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'op_id': serializer.toJson<String>(opId),
      'kind': serializer.toJson<String>(kind),
      'path': serializer.toJson<String>(path),
      'sha256': serializer.toJson<String>(sha256),
      'size_bytes': serializer.toJson<int>(sizeBytes),
      'uploaded_bytes': serializer.toJson<int>(uploadedBytes),
      'state': serializer.toJson<String>(state),
    };
  }

  LocalAttachment copyWith({
    String? id,
    String? opId,
    String? kind,
    String? path,
    String? sha256,
    int? sizeBytes,
    int? uploadedBytes,
    String? state,
  }) => LocalAttachment(
    id: id ?? this.id,
    opId: opId ?? this.opId,
    kind: kind ?? this.kind,
    path: path ?? this.path,
    sha256: sha256 ?? this.sha256,
    sizeBytes: sizeBytes ?? this.sizeBytes,
    uploadedBytes: uploadedBytes ?? this.uploadedBytes,
    state: state ?? this.state,
  );
  LocalAttachment copyWithCompanion(LocalAttachmentsCompanion data) {
    return LocalAttachment(
      id: data.id.present ? data.id.value : this.id,
      opId: data.opId.present ? data.opId.value : this.opId,
      kind: data.kind.present ? data.kind.value : this.kind,
      path: data.path.present ? data.path.value : this.path,
      sha256: data.sha256.present ? data.sha256.value : this.sha256,
      sizeBytes: data.sizeBytes.present ? data.sizeBytes.value : this.sizeBytes,
      uploadedBytes: data.uploadedBytes.present
          ? data.uploadedBytes.value
          : this.uploadedBytes,
      state: data.state.present ? data.state.value : this.state,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalAttachment(')
          ..write('id: $id, ')
          ..write('opId: $opId, ')
          ..write('kind: $kind, ')
          ..write('path: $path, ')
          ..write('sha256: $sha256, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('uploadedBytes: $uploadedBytes, ')
          ..write('state: $state')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    opId,
    kind,
    path,
    sha256,
    sizeBytes,
    uploadedBytes,
    state,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalAttachment &&
          other.id == this.id &&
          other.opId == this.opId &&
          other.kind == this.kind &&
          other.path == this.path &&
          other.sha256 == this.sha256 &&
          other.sizeBytes == this.sizeBytes &&
          other.uploadedBytes == this.uploadedBytes &&
          other.state == this.state);
}

class LocalAttachmentsCompanion extends UpdateCompanion<LocalAttachment> {
  final Value<String> id;
  final Value<String> opId;
  final Value<String> kind;
  final Value<String> path;
  final Value<String> sha256;
  final Value<int> sizeBytes;
  final Value<int> uploadedBytes;
  final Value<String> state;
  final Value<int> rowid;
  const LocalAttachmentsCompanion({
    this.id = const Value.absent(),
    this.opId = const Value.absent(),
    this.kind = const Value.absent(),
    this.path = const Value.absent(),
    this.sha256 = const Value.absent(),
    this.sizeBytes = const Value.absent(),
    this.uploadedBytes = const Value.absent(),
    this.state = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalAttachmentsCompanion.insert({
    required String id,
    required String opId,
    required String kind,
    required String path,
    required String sha256,
    required int sizeBytes,
    this.uploadedBytes = const Value.absent(),
    required String state,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       opId = Value(opId),
       kind = Value(kind),
       path = Value(path),
       sha256 = Value(sha256),
       sizeBytes = Value(sizeBytes),
       state = Value(state);
  static Insertable<LocalAttachment> custom({
    Expression<String>? id,
    Expression<String>? opId,
    Expression<String>? kind,
    Expression<String>? path,
    Expression<String>? sha256,
    Expression<int>? sizeBytes,
    Expression<int>? uploadedBytes,
    Expression<String>? state,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (opId != null) 'op_id': opId,
      if (kind != null) 'kind': kind,
      if (path != null) 'path': path,
      if (sha256 != null) 'sha256': sha256,
      if (sizeBytes != null) 'size_bytes': sizeBytes,
      if (uploadedBytes != null) 'uploaded_bytes': uploadedBytes,
      if (state != null) 'state': state,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalAttachmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? opId,
    Value<String>? kind,
    Value<String>? path,
    Value<String>? sha256,
    Value<int>? sizeBytes,
    Value<int>? uploadedBytes,
    Value<String>? state,
    Value<int>? rowid,
  }) {
    return LocalAttachmentsCompanion(
      id: id ?? this.id,
      opId: opId ?? this.opId,
      kind: kind ?? this.kind,
      path: path ?? this.path,
      sha256: sha256 ?? this.sha256,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      uploadedBytes: uploadedBytes ?? this.uploadedBytes,
      state: state ?? this.state,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (opId.present) {
      map['op_id'] = Variable<String>(opId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (sha256.present) {
      map['sha256'] = Variable<String>(sha256.value);
    }
    if (sizeBytes.present) {
      map['size_bytes'] = Variable<int>(sizeBytes.value);
    }
    if (uploadedBytes.present) {
      map['uploaded_bytes'] = Variable<int>(uploadedBytes.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocalAttachmentsCompanion(')
          ..write('id: $id, ')
          ..write('opId: $opId, ')
          ..write('kind: $kind, ')
          ..write('path: $path, ')
          ..write('sha256: $sha256, ')
          ..write('sizeBytes: $sizeBytes, ')
          ..write('uploadedBytes: $uploadedBytes, ')
          ..write('state: $state, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$RepresentativeDatabase extends GeneratedDatabase {
  _$RepresentativeDatabase(QueryExecutor e) : super(e);
  $RepresentativeDatabaseManager get managers =>
      $RepresentativeDatabaseManager(this);
  late final LocalUser localUser = LocalUser(this);
  late final LocalSettings localSettings = LocalSettings(this);
  late final LocalCategories localCategories = LocalCategories(this);
  late final LocalUnits localUnits = LocalUnits(this);
  late final LocalProducts localProducts = LocalProducts(this);
  late final LocalProductUnits localProductUnits = LocalProductUnits(this);
  late final Index ixLocalBarcode = Index(
    'ix_local_barcode',
    'CREATE INDEX ix_local_barcode ON local_product_units (barcode)',
  );
  late final LocalBatches localBatches = LocalBatches(this);
  late final LocalPrices localPrices = LocalPrices(this);
  late final LocalPromotions localPromotions = LocalPromotions(this);
  late final LocalCustomers localCustomers = LocalCustomers(this);
  late final LocalCustomerBalances localCustomerBalances =
      LocalCustomerBalances(this);
  late final LocalCustomerHistory localCustomerHistory = LocalCustomerHistory(
    this,
  );
  late final LocalExpenseCategories localExpenseCategories =
      LocalExpenseCategories(this);
  late final LocalRoutes localRoutes = LocalRoutes(this);
  late final LocalRouteCustomers localRouteCustomers = LocalRouteCustomers(
    this,
  );
  late final LocalTrips localTrips = LocalTrips(this);
  late final LocalDispatchOrders localDispatchOrders = LocalDispatchOrders(
    this,
  );
  late final LocalInventoryMovements localInventoryMovements =
      LocalInventoryMovements(this);
  late final LocalStock localStock = LocalStock(this);
  late final LocalInvoices localInvoices = LocalInvoices(this);
  late final LocalInvoiceItems localInvoiceItems = LocalInvoiceItems(this);
  late final LocalCollections localCollections = LocalCollections(this);
  late final LocalReturns localReturns = LocalReturns(this);
  late final LocalReturnItems localReturnItems = LocalReturnItems(this);
  late final LocalExpenses localExpenses = LocalExpenses(this);
  late final LocalVisits localVisits = LocalVisits(this);
  late final LocalSettlements localSettlements = LocalSettlements(this);
  late final SyncOutbox syncOutbox = SyncOutbox(this);
  late final SyncInbox syncInbox = SyncInbox(this);
  late final SyncHistory syncHistory = SyncHistory(this);
  late final LocalAttachments localAttachments = LocalAttachments(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    localUser,
    localSettings,
    localCategories,
    localUnits,
    localProducts,
    localProductUnits,
    ixLocalBarcode,
    localBatches,
    localPrices,
    localPromotions,
    localCustomers,
    localCustomerBalances,
    localCustomerHistory,
    localExpenseCategories,
    localRoutes,
    localRouteCustomers,
    localTrips,
    localDispatchOrders,
    localInventoryMovements,
    localStock,
    localInvoices,
    localInvoiceItems,
    localCollections,
    localReturns,
    localReturnItems,
    localExpenses,
    localVisits,
    localSettlements,
    syncOutbox,
    syncInbox,
    syncHistory,
    localAttachments,
  ];
}

typedef $LocalUserCreateCompanionBuilder = LocalUserCompanion Function({
  required String userId,
  required String representativeId,
  required String username,
  required String displayName,
  required String offlineVerifier,
  required String permissionsJson,
  required int maxDiscountBp,
  required int mayOverridePrice,
  required int maySellOnCredit,
  required int serverCheckedAt,
  Value<int> rowid,
});
typedef $LocalUserUpdateCompanionBuilder = LocalUserCompanion Function({
  Value<String> userId,
  Value<String> representativeId,
  Value<String> username,
  Value<String> displayName,
  Value<String> offlineVerifier,
  Value<String> permissionsJson,
  Value<int> maxDiscountBp,
  Value<int> mayOverridePrice,
  Value<int> maySellOnCredit,
  Value<int> serverCheckedAt,
  Value<int> rowid,
});

class $LocalUserFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalUser> {
  $LocalUserFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get representativeId => $composableBuilder(
    column: $table.representativeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offlineVerifier => $composableBuilder(
    column: $table.offlineVerifier,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxDiscountBp => $composableBuilder(
    column: $table.maxDiscountBp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mayOverridePrice => $composableBuilder(
    column: $table.mayOverridePrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maySellOnCredit => $composableBuilder(
    column: $table.maySellOnCredit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get serverCheckedAt => $composableBuilder(
    column: $table.serverCheckedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalUserOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalUser> {
  $LocalUserOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get representativeId => $composableBuilder(
    column: $table.representativeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offlineVerifier => $composableBuilder(
    column: $table.offlineVerifier,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxDiscountBp => $composableBuilder(
    column: $table.maxDiscountBp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mayOverridePrice => $composableBuilder(
    column: $table.mayOverridePrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maySellOnCredit => $composableBuilder(
    column: $table.maySellOnCredit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get serverCheckedAt => $composableBuilder(
    column: $table.serverCheckedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalUserAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalUser> {
  $LocalUserAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get representativeId => $composableBuilder(
    column: $table.representativeId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get offlineVerifier => $composableBuilder(
    column: $table.offlineVerifier,
    builder: (column) => column,
  );

  GeneratedColumn<String> get permissionsJson => $composableBuilder(
    column: $table.permissionsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxDiscountBp => $composableBuilder(
    column: $table.maxDiscountBp,
    builder: (column) => column,
  );

  GeneratedColumn<int> get mayOverridePrice => $composableBuilder(
    column: $table.mayOverridePrice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maySellOnCredit => $composableBuilder(
    column: $table.maySellOnCredit,
    builder: (column) => column,
  );

  GeneratedColumn<int> get serverCheckedAt => $composableBuilder(
    column: $table.serverCheckedAt,
    builder: (column) => column,
  );
}

class $LocalUserTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalUser,
          LocalUserData,
          $LocalUserFilterComposer,
          $LocalUserOrderingComposer,
          $LocalUserAnnotationComposer,
          $LocalUserCreateCompanionBuilder,
          $LocalUserUpdateCompanionBuilder,
          (
            LocalUserData,
            BaseReferences<_$RepresentativeDatabase, LocalUser, LocalUserData>,
          ),
          LocalUserData,
          PrefetchHooks Function()
        > {
  $LocalUserTableManager(_$RepresentativeDatabase db, LocalUser table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalUserFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalUserOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalUserAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> userId = const Value.absent(),
                Value<String> representativeId = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> offlineVerifier = const Value.absent(),
                Value<String> permissionsJson = const Value.absent(),
                Value<int> maxDiscountBp = const Value.absent(),
                Value<int> mayOverridePrice = const Value.absent(),
                Value<int> maySellOnCredit = const Value.absent(),
                Value<int> serverCheckedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalUserCompanion(
                userId: userId,
                representativeId: representativeId,
                username: username,
                displayName: displayName,
                offlineVerifier: offlineVerifier,
                permissionsJson: permissionsJson,
                maxDiscountBp: maxDiscountBp,
                mayOverridePrice: mayOverridePrice,
                maySellOnCredit: maySellOnCredit,
                serverCheckedAt: serverCheckedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String userId,
                required String representativeId,
                required String username,
                required String displayName,
                required String offlineVerifier,
                required String permissionsJson,
                required int maxDiscountBp,
                required int mayOverridePrice,
                required int maySellOnCredit,
                required int serverCheckedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalUserCompanion.insert(
                userId: userId,
                representativeId: representativeId,
                username: username,
                displayName: displayName,
                offlineVerifier: offlineVerifier,
                permissionsJson: permissionsJson,
                maxDiscountBp: maxDiscountBp,
                mayOverridePrice: mayOverridePrice,
                maySellOnCredit: maySellOnCredit,
                serverCheckedAt: serverCheckedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalUser, LocalUserData>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalUser,
                    LocalUserData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalUserProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalUser,
      LocalUserData,
      $LocalUserFilterComposer,
      $LocalUserOrderingComposer,
      $LocalUserAnnotationComposer,
      $LocalUserCreateCompanionBuilder,
      $LocalUserUpdateCompanionBuilder,
      (
        LocalUserData,
        BaseReferences<_$RepresentativeDatabase, LocalUser, LocalUserData>,
      ),
      LocalUserData,
      PrefetchHooks Function()
    >;
typedef $LocalSettingsCreateCompanionBuilder = LocalSettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $LocalSettingsUpdateCompanionBuilder = LocalSettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $LocalSettingsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalSettings> {
  $LocalSettingsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalSettingsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalSettings> {
  $LocalSettingsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalSettingsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalSettings> {
  $LocalSettingsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $LocalSettingsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalSettings,
          LocalSetting,
          $LocalSettingsFilterComposer,
          $LocalSettingsOrderingComposer,
          $LocalSettingsAnnotationComposer,
          $LocalSettingsCreateCompanionBuilder,
          $LocalSettingsUpdateCompanionBuilder,
          (
            LocalSetting,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalSettings,
              LocalSetting
            >,
          ),
          LocalSetting,
          PrefetchHooks Function()
        > {
  $LocalSettingsTableManager(_$RepresentativeDatabase db, LocalSettings table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalSettingsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalSettingsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalSettingsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => LocalSettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => LocalSettingsCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalSettings, LocalSetting>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalSettings,
                    LocalSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalSettingsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalSettings,
      LocalSetting,
      $LocalSettingsFilterComposer,
      $LocalSettingsOrderingComposer,
      $LocalSettingsAnnotationComposer,
      $LocalSettingsCreateCompanionBuilder,
      $LocalSettingsUpdateCompanionBuilder,
      (
        LocalSetting,
        BaseReferences<_$RepresentativeDatabase, LocalSettings, LocalSetting>,
      ),
      LocalSetting,
      PrefetchHooks Function()
    >;
typedef $LocalCategoriesCreateCompanionBuilder =
    LocalCategoriesCompanion Function({
      required String id,
      Value<String?> parentId,
      required String nameAr,
      Value<String?> nameEn,
      Value<int> rowid,
    });
typedef $LocalCategoriesUpdateCompanionBuilder =
    LocalCategoriesCompanion Function({
      Value<String> id,
      Value<String?> parentId,
      Value<String> nameAr,
      Value<String?> nameEn,
      Value<int> rowid,
    });

class $LocalCategoriesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalCategories> {
  $LocalCategoriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalCategoriesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalCategories> {
  $LocalCategoriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalCategoriesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalCategories> {
  $LocalCategoriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get nameAr =>
      $composableBuilder(column: $table.nameAr, builder: (column) => column);

  GeneratedColumn<String> get nameEn =>
      $composableBuilder(column: $table.nameEn, builder: (column) => column);
}

class $LocalCategoriesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalCategories,
          LocalCategory,
          $LocalCategoriesFilterComposer,
          $LocalCategoriesOrderingComposer,
          $LocalCategoriesAnnotationComposer,
          $LocalCategoriesCreateCompanionBuilder,
          $LocalCategoriesUpdateCompanionBuilder,
          (
            LocalCategory,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalCategories,
              LocalCategory
            >,
          ),
          LocalCategory,
          PrefetchHooks Function()
        > {
  $LocalCategoriesTableManager(
    _$RepresentativeDatabase db,
    LocalCategories table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalCategoriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalCategoriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalCategoriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> nameAr = const Value.absent(),
                Value<String?> nameEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCategoriesCompanion(
                id: id,
                parentId: parentId,
                nameAr: nameAr,
                nameEn: nameEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> parentId = const Value.absent(),
                required String nameAr,
                Value<String?> nameEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCategoriesCompanion.insert(
                id: id,
                parentId: parentId,
                nameAr: nameAr,
                nameEn: nameEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalCategories, LocalCategory>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalCategories,
                    LocalCategory
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalCategoriesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalCategories,
      LocalCategory,
      $LocalCategoriesFilterComposer,
      $LocalCategoriesOrderingComposer,
      $LocalCategoriesAnnotationComposer,
      $LocalCategoriesCreateCompanionBuilder,
      $LocalCategoriesUpdateCompanionBuilder,
      (
        LocalCategory,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalCategories,
          LocalCategory
        >,
      ),
      LocalCategory,
      PrefetchHooks Function()
    >;
typedef $LocalUnitsCreateCompanionBuilder = LocalUnitsCompanion Function({
  required String id,
  required String nameAr,
  required String nameEn,
  required String symbol,
  Value<int> rowid,
});
typedef $LocalUnitsUpdateCompanionBuilder = LocalUnitsCompanion Function({
  Value<String> id,
  Value<String> nameAr,
  Value<String> nameEn,
  Value<String> symbol,
  Value<int> rowid,
});

class $LocalUnitsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalUnits> {
  $LocalUnitsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get symbol => $composableBuilder(
    column: $table.symbol,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalUnitsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalUnits> {
  $LocalUnitsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get symbol => $composableBuilder(
    column: $table.symbol,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalUnitsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalUnits> {
  $LocalUnitsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nameAr =>
      $composableBuilder(column: $table.nameAr, builder: (column) => column);

  GeneratedColumn<String> get nameEn =>
      $composableBuilder(column: $table.nameEn, builder: (column) => column);

  GeneratedColumn<String> get symbol =>
      $composableBuilder(column: $table.symbol, builder: (column) => column);
}

class $LocalUnitsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalUnits,
          LocalUnit,
          $LocalUnitsFilterComposer,
          $LocalUnitsOrderingComposer,
          $LocalUnitsAnnotationComposer,
          $LocalUnitsCreateCompanionBuilder,
          $LocalUnitsUpdateCompanionBuilder,
          (
            LocalUnit,
            BaseReferences<_$RepresentativeDatabase, LocalUnits, LocalUnit>,
          ),
          LocalUnit,
          PrefetchHooks Function()
        > {
  $LocalUnitsTableManager(_$RepresentativeDatabase db, LocalUnits table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalUnitsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalUnitsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalUnitsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nameAr = const Value.absent(),
                Value<String> nameEn = const Value.absent(),
                Value<String> symbol = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalUnitsCompanion(
                id: id,
                nameAr: nameAr,
                nameEn: nameEn,
                symbol: symbol,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nameAr,
                required String nameEn,
                required String symbol,
                Value<int> rowid = const Value.absent(),
              }) => LocalUnitsCompanion.insert(
                id: id,
                nameAr: nameAr,
                nameEn: nameEn,
                symbol: symbol,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalUnits, LocalUnit>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalUnits,
                    LocalUnit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalUnitsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalUnits,
      LocalUnit,
      $LocalUnitsFilterComposer,
      $LocalUnitsOrderingComposer,
      $LocalUnitsAnnotationComposer,
      $LocalUnitsCreateCompanionBuilder,
      $LocalUnitsUpdateCompanionBuilder,
      (
        LocalUnit,
        BaseReferences<_$RepresentativeDatabase, LocalUnits, LocalUnit>,
      ),
      LocalUnit,
      PrefetchHooks Function()
    >;
typedef $LocalProductsCreateCompanionBuilder = LocalProductsCompanion Function({
  required String id,
  required String sku,
  required String nameAr,
  Value<String?> nameEn,
  Value<String?> categoryId,
  required String baseUnitId,
  required int taxRateBp,
  required int tracksBatches,
  required String status,
  Value<String?> imagePath,
  Value<int> rowid,
});
typedef $LocalProductsUpdateCompanionBuilder = LocalProductsCompanion Function({
  Value<String> id,
  Value<String> sku,
  Value<String> nameAr,
  Value<String?> nameEn,
  Value<String?> categoryId,
  Value<String> baseUnitId,
  Value<int> taxRateBp,
  Value<int> tracksBatches,
  Value<String> status,
  Value<String?> imagePath,
  Value<int> rowid,
});

class $LocalProductsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalProducts> {
  $LocalProductsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUnitId => $composableBuilder(
    column: $table.baseUnitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxRateBp => $composableBuilder(
    column: $table.taxRateBp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tracksBatches => $composableBuilder(
    column: $table.tracksBatches,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalProductsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalProducts> {
  $LocalProductsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sku => $composableBuilder(
    column: $table.sku,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUnitId => $composableBuilder(
    column: $table.baseUnitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxRateBp => $composableBuilder(
    column: $table.taxRateBp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tracksBatches => $composableBuilder(
    column: $table.tracksBatches,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalProductsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalProducts> {
  $LocalProductsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sku =>
      $composableBuilder(column: $table.sku, builder: (column) => column);

  GeneratedColumn<String> get nameAr =>
      $composableBuilder(column: $table.nameAr, builder: (column) => column);

  GeneratedColumn<String> get nameEn =>
      $composableBuilder(column: $table.nameEn, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseUnitId => $composableBuilder(
    column: $table.baseUnitId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxRateBp =>
      $composableBuilder(column: $table.taxRateBp, builder: (column) => column);

  GeneratedColumn<int> get tracksBatches => $composableBuilder(
    column: $table.tracksBatches,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);
}

class $LocalProductsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalProducts,
          LocalProduct,
          $LocalProductsFilterComposer,
          $LocalProductsOrderingComposer,
          $LocalProductsAnnotationComposer,
          $LocalProductsCreateCompanionBuilder,
          $LocalProductsUpdateCompanionBuilder,
          (
            LocalProduct,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalProducts,
              LocalProduct
            >,
          ),
          LocalProduct,
          PrefetchHooks Function()
        > {
  $LocalProductsTableManager(_$RepresentativeDatabase db, LocalProducts table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalProductsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalProductsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalProductsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sku = const Value.absent(),
                Value<String> nameAr = const Value.absent(),
                Value<String?> nameEn = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                Value<String> baseUnitId = const Value.absent(),
                Value<int> taxRateBp = const Value.absent(),
                Value<int> tracksBatches = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProductsCompanion(
                id: id,
                sku: sku,
                nameAr: nameAr,
                nameEn: nameEn,
                categoryId: categoryId,
                baseUnitId: baseUnitId,
                taxRateBp: taxRateBp,
                tracksBatches: tracksBatches,
                status: status,
                imagePath: imagePath,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sku,
                required String nameAr,
                Value<String?> nameEn = const Value.absent(),
                Value<String?> categoryId = const Value.absent(),
                required String baseUnitId,
                required int taxRateBp,
                required int tracksBatches,
                required String status,
                Value<String?> imagePath = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProductsCompanion.insert(
                id: id,
                sku: sku,
                nameAr: nameAr,
                nameEn: nameEn,
                categoryId: categoryId,
                baseUnitId: baseUnitId,
                taxRateBp: taxRateBp,
                tracksBatches: tracksBatches,
                status: status,
                imagePath: imagePath,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalProducts, LocalProduct>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalProducts,
                    LocalProduct
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalProductsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalProducts,
      LocalProduct,
      $LocalProductsFilterComposer,
      $LocalProductsOrderingComposer,
      $LocalProductsAnnotationComposer,
      $LocalProductsCreateCompanionBuilder,
      $LocalProductsUpdateCompanionBuilder,
      (
        LocalProduct,
        BaseReferences<_$RepresentativeDatabase, LocalProducts, LocalProduct>,
      ),
      LocalProduct,
      PrefetchHooks Function()
    >;
typedef $LocalProductUnitsCreateCompanionBuilder =
    LocalProductUnitsCompanion Function({
      required String id,
      required String productId,
      required String unitId,
      required int factor,
      Value<String?> barcode,
      required int isDefaultSale,
      Value<int> rowid,
    });
typedef $LocalProductUnitsUpdateCompanionBuilder =
    LocalProductUnitsCompanion Function({
      Value<String> id,
      Value<String> productId,
      Value<String> unitId,
      Value<int> factor,
      Value<String?> barcode,
      Value<int> isDefaultSale,
      Value<int> rowid,
    });

class $LocalProductUnitsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalProductUnits> {
  $LocalProductUnitsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get factor => $composableBuilder(
    column: $table.factor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isDefaultSale => $composableBuilder(
    column: $table.isDefaultSale,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalProductUnitsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalProductUnits> {
  $LocalProductUnitsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get factor => $composableBuilder(
    column: $table.factor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isDefaultSale => $composableBuilder(
    column: $table.isDefaultSale,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalProductUnitsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalProductUnits> {
  $LocalProductUnitsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get unitId =>
      $composableBuilder(column: $table.unitId, builder: (column) => column);

  GeneratedColumn<int> get factor =>
      $composableBuilder(column: $table.factor, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<int> get isDefaultSale => $composableBuilder(
    column: $table.isDefaultSale,
    builder: (column) => column,
  );
}

class $LocalProductUnitsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalProductUnits,
          LocalProductUnit,
          $LocalProductUnitsFilterComposer,
          $LocalProductUnitsOrderingComposer,
          $LocalProductUnitsAnnotationComposer,
          $LocalProductUnitsCreateCompanionBuilder,
          $LocalProductUnitsUpdateCompanionBuilder,
          (
            LocalProductUnit,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalProductUnits,
              LocalProductUnit
            >,
          ),
          LocalProductUnit,
          PrefetchHooks Function()
        > {
  $LocalProductUnitsTableManager(
    _$RepresentativeDatabase db,
    LocalProductUnits table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalProductUnitsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalProductUnitsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalProductUnitsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> unitId = const Value.absent(),
                Value<int> factor = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<int> isDefaultSale = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalProductUnitsCompanion(
                id: id,
                productId: productId,
                unitId: unitId,
                factor: factor,
                barcode: barcode,
                isDefaultSale: isDefaultSale,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String unitId,
                required int factor,
                Value<String?> barcode = const Value.absent(),
                required int isDefaultSale,
                Value<int> rowid = const Value.absent(),
              }) => LocalProductUnitsCompanion.insert(
                id: id,
                productId: productId,
                unitId: unitId,
                factor: factor,
                barcode: barcode,
                isDefaultSale: isDefaultSale,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalProductUnits, LocalProductUnit>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalProductUnits,
                    LocalProductUnit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalProductUnitsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalProductUnits,
      LocalProductUnit,
      $LocalProductUnitsFilterComposer,
      $LocalProductUnitsOrderingComposer,
      $LocalProductUnitsAnnotationComposer,
      $LocalProductUnitsCreateCompanionBuilder,
      $LocalProductUnitsUpdateCompanionBuilder,
      (
        LocalProductUnit,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalProductUnits,
          LocalProductUnit
        >,
      ),
      LocalProductUnit,
      PrefetchHooks Function()
    >;
typedef $LocalBatchesCreateCompanionBuilder = LocalBatchesCompanion Function({
  required String id,
  required String productId,
  required String batchNo,
  Value<String?> expiryDate,
  Value<int> rowid,
});
typedef $LocalBatchesUpdateCompanionBuilder = LocalBatchesCompanion Function({
  Value<String> id,
  Value<String> productId,
  Value<String> batchNo,
  Value<String?> expiryDate,
  Value<int> rowid,
});

class $LocalBatchesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalBatches> {
  $LocalBatchesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchNo => $composableBuilder(
    column: $table.batchNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalBatchesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalBatches> {
  $LocalBatchesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchNo => $composableBuilder(
    column: $table.batchNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalBatchesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalBatches> {
  $LocalBatchesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get batchNo =>
      $composableBuilder(column: $table.batchNo, builder: (column) => column);

  GeneratedColumn<String> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );
}

class $LocalBatchesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalBatches,
          LocalBatche,
          $LocalBatchesFilterComposer,
          $LocalBatchesOrderingComposer,
          $LocalBatchesAnnotationComposer,
          $LocalBatchesCreateCompanionBuilder,
          $LocalBatchesUpdateCompanionBuilder,
          (
            LocalBatche,
            BaseReferences<_$RepresentativeDatabase, LocalBatches, LocalBatche>,
          ),
          LocalBatche,
          PrefetchHooks Function()
        > {
  $LocalBatchesTableManager(_$RepresentativeDatabase db, LocalBatches table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalBatchesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalBatchesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalBatchesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> batchNo = const Value.absent(),
                Value<String?> expiryDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBatchesCompanion(
                id: id,
                productId: productId,
                batchNo: batchNo,
                expiryDate: expiryDate,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productId,
                required String batchNo,
                Value<String?> expiryDate = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalBatchesCompanion.insert(
                id: id,
                productId: productId,
                batchNo: batchNo,
                expiryDate: expiryDate,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalBatches, LocalBatche>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalBatches,
                    LocalBatche
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalBatchesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalBatches,
      LocalBatche,
      $LocalBatchesFilterComposer,
      $LocalBatchesOrderingComposer,
      $LocalBatchesAnnotationComposer,
      $LocalBatchesCreateCompanionBuilder,
      $LocalBatchesUpdateCompanionBuilder,
      (
        LocalBatche,
        BaseReferences<_$RepresentativeDatabase, LocalBatches, LocalBatche>,
      ),
      LocalBatche,
      PrefetchHooks Function()
    >;
typedef $LocalPricesCreateCompanionBuilder = LocalPricesCompanion Function({
  required String id,
  required String productUnitId,
  Value<String?> customerId,
  required String kind,
  required int amount,
  Value<int> minQty,
  required int validFrom,
  Value<int?> validTo,
  Value<int> rowid,
});
typedef $LocalPricesUpdateCompanionBuilder = LocalPricesCompanion Function({
  Value<String> id,
  Value<String> productUnitId,
  Value<String?> customerId,
  Value<String> kind,
  Value<int> amount,
  Value<int> minQty,
  Value<int> validFrom,
  Value<int?> validTo,
  Value<int> rowid,
});

class $LocalPricesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalPrices> {
  $LocalPricesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productUnitId => $composableBuilder(
    column: $table.productUnitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minQty => $composableBuilder(
    column: $table.minQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalPricesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalPrices> {
  $LocalPricesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productUnitId => $composableBuilder(
    column: $table.productUnitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minQty => $composableBuilder(
    column: $table.minQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validFrom => $composableBuilder(
    column: $table.validFrom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get validTo => $composableBuilder(
    column: $table.validTo,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalPricesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalPrices> {
  $LocalPricesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productUnitId => $composableBuilder(
    column: $table.productUnitId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get minQty =>
      $composableBuilder(column: $table.minQty, builder: (column) => column);

  GeneratedColumn<int> get validFrom =>
      $composableBuilder(column: $table.validFrom, builder: (column) => column);

  GeneratedColumn<int> get validTo =>
      $composableBuilder(column: $table.validTo, builder: (column) => column);
}

class $LocalPricesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalPrices,
          LocalPrice,
          $LocalPricesFilterComposer,
          $LocalPricesOrderingComposer,
          $LocalPricesAnnotationComposer,
          $LocalPricesCreateCompanionBuilder,
          $LocalPricesUpdateCompanionBuilder,
          (
            LocalPrice,
            BaseReferences<_$RepresentativeDatabase, LocalPrices, LocalPrice>,
          ),
          LocalPrice,
          PrefetchHooks Function()
        > {
  $LocalPricesTableManager(_$RepresentativeDatabase db, LocalPrices table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalPricesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalPricesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalPricesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> productUnitId = const Value.absent(),
                Value<String?> customerId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> minQty = const Value.absent(),
                Value<int> validFrom = const Value.absent(),
                Value<int?> validTo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPricesCompanion(
                id: id,
                productUnitId: productUnitId,
                customerId: customerId,
                kind: kind,
                amount: amount,
                minQty: minQty,
                validFrom: validFrom,
                validTo: validTo,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String productUnitId,
                Value<String?> customerId = const Value.absent(),
                required String kind,
                required int amount,
                Value<int> minQty = const Value.absent(),
                required int validFrom,
                Value<int?> validTo = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPricesCompanion.insert(
                id: id,
                productUnitId: productUnitId,
                customerId: customerId,
                kind: kind,
                amount: amount,
                minQty: minQty,
                validFrom: validFrom,
                validTo: validTo,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalPrices, LocalPrice>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalPrices,
                    LocalPrice
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalPricesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalPrices,
      LocalPrice,
      $LocalPricesFilterComposer,
      $LocalPricesOrderingComposer,
      $LocalPricesAnnotationComposer,
      $LocalPricesCreateCompanionBuilder,
      $LocalPricesUpdateCompanionBuilder,
      (
        LocalPrice,
        BaseReferences<_$RepresentativeDatabase, LocalPrices, LocalPrice>,
      ),
      LocalPrice,
      PrefetchHooks Function()
    >;
typedef $LocalPromotionsCreateCompanionBuilder =
    LocalPromotionsCompanion Function({
      required String id,
      required String kind,
      required String ruleJson,
      required int startsAt,
      Value<int?> endsAt,
      Value<int> rowid,
    });
typedef $LocalPromotionsUpdateCompanionBuilder =
    LocalPromotionsCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<String> ruleJson,
      Value<int> startsAt,
      Value<int?> endsAt,
      Value<int> rowid,
    });

class $LocalPromotionsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalPromotions> {
  $LocalPromotionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ruleJson => $composableBuilder(
    column: $table.ruleJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalPromotionsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalPromotions> {
  $LocalPromotionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ruleJson => $composableBuilder(
    column: $table.ruleJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endsAt => $composableBuilder(
    column: $table.endsAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalPromotionsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalPromotions> {
  $LocalPromotionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get ruleJson =>
      $composableBuilder(column: $table.ruleJson, builder: (column) => column);

  GeneratedColumn<int> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<int> get endsAt =>
      $composableBuilder(column: $table.endsAt, builder: (column) => column);
}

class $LocalPromotionsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalPromotions,
          LocalPromotion,
          $LocalPromotionsFilterComposer,
          $LocalPromotionsOrderingComposer,
          $LocalPromotionsAnnotationComposer,
          $LocalPromotionsCreateCompanionBuilder,
          $LocalPromotionsUpdateCompanionBuilder,
          (
            LocalPromotion,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalPromotions,
              LocalPromotion
            >,
          ),
          LocalPromotion,
          PrefetchHooks Function()
        > {
  $LocalPromotionsTableManager(
    _$RepresentativeDatabase db,
    LocalPromotions table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalPromotionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalPromotionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalPromotionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> ruleJson = const Value.absent(),
                Value<int> startsAt = const Value.absent(),
                Value<int?> endsAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPromotionsCompanion(
                id: id,
                kind: kind,
                ruleJson: ruleJson,
                startsAt: startsAt,
                endsAt: endsAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required String ruleJson,
                required int startsAt,
                Value<int?> endsAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalPromotionsCompanion.insert(
                id: id,
                kind: kind,
                ruleJson: ruleJson,
                startsAt: startsAt,
                endsAt: endsAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalPromotions, LocalPromotion>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalPromotions,
                    LocalPromotion
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalPromotionsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalPromotions,
      LocalPromotion,
      $LocalPromotionsFilterComposer,
      $LocalPromotionsOrderingComposer,
      $LocalPromotionsAnnotationComposer,
      $LocalPromotionsCreateCompanionBuilder,
      $LocalPromotionsUpdateCompanionBuilder,
      (
        LocalPromotion,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalPromotions,
          LocalPromotion
        >,
      ),
      LocalPromotion,
      PrefetchHooks Function()
    >;
typedef $LocalCustomersCreateCompanionBuilder =
    LocalCustomersCompanion Function({
      required String id,
      Value<String?> code,
      required String name,
      Value<String?> category,
      Value<String?> phone,
      Value<String?> address,
      Value<double?> latitude,
      Value<double?> longitude,
      required int creditLimit,
      required String status,
      Value<int> rowid,
    });
typedef $LocalCustomersUpdateCompanionBuilder =
    LocalCustomersCompanion Function({
      Value<String> id,
      Value<String?> code,
      Value<String> name,
      Value<String?> category,
      Value<String?> phone,
      Value<String?> address,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<int> creditLimit,
      Value<String> status,
      Value<int> rowid,
    });

class $LocalCustomersFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomers> {
  $LocalCustomersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalCustomersOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomers> {
  $LocalCustomersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalCustomersAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomers> {
  $LocalCustomersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<int> get creditLimit => $composableBuilder(
    column: $table.creditLimit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);
}

class $LocalCustomersTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalCustomers,
          LocalCustomer,
          $LocalCustomersFilterComposer,
          $LocalCustomersOrderingComposer,
          $LocalCustomersAnnotationComposer,
          $LocalCustomersCreateCompanionBuilder,
          $LocalCustomersUpdateCompanionBuilder,
          (
            LocalCustomer,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalCustomers,
              LocalCustomer
            >,
          ),
          LocalCustomer,
          PrefetchHooks Function()
        > {
  $LocalCustomersTableManager(_$RepresentativeDatabase db, LocalCustomers table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalCustomersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalCustomersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalCustomersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> code = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<int> creditLimit = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomersCompanion(
                id: id,
                code: code,
                name: name,
                category: category,
                phone: phone,
                address: address,
                latitude: latitude,
                longitude: longitude,
                creditLimit: creditLimit,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> code = const Value.absent(),
                required String name,
                Value<String?> category = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                required int creditLimit,
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomersCompanion.insert(
                id: id,
                code: code,
                name: name,
                category: category,
                phone: phone,
                address: address,
                latitude: latitude,
                longitude: longitude,
                creditLimit: creditLimit,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalCustomers, LocalCustomer>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalCustomers,
                    LocalCustomer
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalCustomersProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalCustomers,
      LocalCustomer,
      $LocalCustomersFilterComposer,
      $LocalCustomersOrderingComposer,
      $LocalCustomersAnnotationComposer,
      $LocalCustomersCreateCompanionBuilder,
      $LocalCustomersUpdateCompanionBuilder,
      (
        LocalCustomer,
        BaseReferences<_$RepresentativeDatabase, LocalCustomers, LocalCustomer>,
      ),
      LocalCustomer,
      PrefetchHooks Function()
    >;
typedef $LocalCustomerBalancesCreateCompanionBuilder =
    LocalCustomerBalancesCompanion Function({
      required String customerId,
      required int postedBalance,
      required int asOf,
      Value<int> rowid,
    });
typedef $LocalCustomerBalancesUpdateCompanionBuilder =
    LocalCustomerBalancesCompanion Function({
      Value<String> customerId,
      Value<int> postedBalance,
      Value<int> asOf,
      Value<int> rowid,
    });

class $LocalCustomerBalancesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomerBalances> {
  $LocalCustomerBalancesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get postedBalance => $composableBuilder(
    column: $table.postedBalance,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalCustomerBalancesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomerBalances> {
  $LocalCustomerBalancesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get postedBalance => $composableBuilder(
    column: $table.postedBalance,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get asOf => $composableBuilder(
    column: $table.asOf,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalCustomerBalancesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomerBalances> {
  $LocalCustomerBalancesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get postedBalance => $composableBuilder(
    column: $table.postedBalance,
    builder: (column) => column,
  );

  GeneratedColumn<int> get asOf =>
      $composableBuilder(column: $table.asOf, builder: (column) => column);
}

class $LocalCustomerBalancesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalCustomerBalances,
          LocalCustomerBalance,
          $LocalCustomerBalancesFilterComposer,
          $LocalCustomerBalancesOrderingComposer,
          $LocalCustomerBalancesAnnotationComposer,
          $LocalCustomerBalancesCreateCompanionBuilder,
          $LocalCustomerBalancesUpdateCompanionBuilder,
          (
            LocalCustomerBalance,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalCustomerBalances,
              LocalCustomerBalance
            >,
          ),
          LocalCustomerBalance,
          PrefetchHooks Function()
        > {
  $LocalCustomerBalancesTableManager(
    _$RepresentativeDatabase db,
    LocalCustomerBalances table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalCustomerBalancesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalCustomerBalancesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalCustomerBalancesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> customerId = const Value.absent(),
                Value<int> postedBalance = const Value.absent(),
                Value<int> asOf = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomerBalancesCompanion(
                customerId: customerId,
                postedBalance: postedBalance,
                asOf: asOf,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String customerId,
                required int postedBalance,
                required int asOf,
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomerBalancesCompanion.insert(
                customerId: customerId,
                postedBalance: postedBalance,
                asOf: asOf,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalCustomerBalances, LocalCustomerBalance>(
                    table,
                  ),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalCustomerBalances,
                    LocalCustomerBalance
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalCustomerBalancesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalCustomerBalances,
      LocalCustomerBalance,
      $LocalCustomerBalancesFilterComposer,
      $LocalCustomerBalancesOrderingComposer,
      $LocalCustomerBalancesAnnotationComposer,
      $LocalCustomerBalancesCreateCompanionBuilder,
      $LocalCustomerBalancesUpdateCompanionBuilder,
      (
        LocalCustomerBalance,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalCustomerBalances,
          LocalCustomerBalance
        >,
      ),
      LocalCustomerBalance,
      PrefetchHooks Function()
    >;
typedef $LocalCustomerHistoryCreateCompanionBuilder =
    LocalCustomerHistoryCompanion Function({
      required String id,
      required String customerId,
      required String kind,
      required String number,
      required int amount,
      required int occurredAt,
      Value<String?> linesJson,
      Value<int> rowid,
    });
typedef $LocalCustomerHistoryUpdateCompanionBuilder =
    LocalCustomerHistoryCompanion Function({
      Value<String> id,
      Value<String> customerId,
      Value<String> kind,
      Value<String> number,
      Value<int> amount,
      Value<int> occurredAt,
      Value<String?> linesJson,
      Value<int> rowid,
    });

class $LocalCustomerHistoryFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomerHistory> {
  $LocalCustomerHistoryFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get linesJson => $composableBuilder(
    column: $table.linesJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalCustomerHistoryOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomerHistory> {
  $LocalCustomerHistoryOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get linesJson => $composableBuilder(
    column: $table.linesJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalCustomerHistoryAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalCustomerHistory> {
  $LocalCustomerHistoryAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get linesJson =>
      $composableBuilder(column: $table.linesJson, builder: (column) => column);
}

class $LocalCustomerHistoryTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalCustomerHistory,
          LocalCustomerHistoryData,
          $LocalCustomerHistoryFilterComposer,
          $LocalCustomerHistoryOrderingComposer,
          $LocalCustomerHistoryAnnotationComposer,
          $LocalCustomerHistoryCreateCompanionBuilder,
          $LocalCustomerHistoryUpdateCompanionBuilder,
          (
            LocalCustomerHistoryData,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalCustomerHistory,
              LocalCustomerHistoryData
            >,
          ),
          LocalCustomerHistoryData,
          PrefetchHooks Function()
        > {
  $LocalCustomerHistoryTableManager(
    _$RepresentativeDatabase db,
    LocalCustomerHistory table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalCustomerHistoryFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalCustomerHistoryOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalCustomerHistoryAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<String?> linesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomerHistoryCompanion(
                id: id,
                customerId: customerId,
                kind: kind,
                number: number,
                amount: amount,
                occurredAt: occurredAt,
                linesJson: linesJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String customerId,
                required String kind,
                required String number,
                required int amount,
                required int occurredAt,
                Value<String?> linesJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCustomerHistoryCompanion.insert(
                id: id,
                customerId: customerId,
                kind: kind,
                number: number,
                amount: amount,
                occurredAt: occurredAt,
                linesJson: linesJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalCustomerHistory, LocalCustomerHistoryData>(
                    table,
                  ),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalCustomerHistory,
                    LocalCustomerHistoryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalCustomerHistoryProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalCustomerHistory,
      LocalCustomerHistoryData,
      $LocalCustomerHistoryFilterComposer,
      $LocalCustomerHistoryOrderingComposer,
      $LocalCustomerHistoryAnnotationComposer,
      $LocalCustomerHistoryCreateCompanionBuilder,
      $LocalCustomerHistoryUpdateCompanionBuilder,
      (
        LocalCustomerHistoryData,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalCustomerHistory,
          LocalCustomerHistoryData
        >,
      ),
      LocalCustomerHistoryData,
      PrefetchHooks Function()
    >;
typedef $LocalExpenseCategoriesCreateCompanionBuilder =
    LocalExpenseCategoriesCompanion Function({
      required String id,
      required String nameAr,
      Value<String?> nameEn,
      Value<int> rowid,
    });
typedef $LocalExpenseCategoriesUpdateCompanionBuilder =
    LocalExpenseCategoriesCompanion Function({
      Value<String> id,
      Value<String> nameAr,
      Value<String?> nameEn,
      Value<int> rowid,
    });

class $LocalExpenseCategoriesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalExpenseCategories> {
  $LocalExpenseCategoriesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalExpenseCategoriesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalExpenseCategories> {
  $LocalExpenseCategoriesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameAr => $composableBuilder(
    column: $table.nameAr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameEn => $composableBuilder(
    column: $table.nameEn,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalExpenseCategoriesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalExpenseCategories> {
  $LocalExpenseCategoriesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get nameAr =>
      $composableBuilder(column: $table.nameAr, builder: (column) => column);

  GeneratedColumn<String> get nameEn =>
      $composableBuilder(column: $table.nameEn, builder: (column) => column);
}

class $LocalExpenseCategoriesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalExpenseCategories,
          LocalExpenseCategory,
          $LocalExpenseCategoriesFilterComposer,
          $LocalExpenseCategoriesOrderingComposer,
          $LocalExpenseCategoriesAnnotationComposer,
          $LocalExpenseCategoriesCreateCompanionBuilder,
          $LocalExpenseCategoriesUpdateCompanionBuilder,
          (
            LocalExpenseCategory,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalExpenseCategories,
              LocalExpenseCategory
            >,
          ),
          LocalExpenseCategory,
          PrefetchHooks Function()
        > {
  $LocalExpenseCategoriesTableManager(
    _$RepresentativeDatabase db,
    LocalExpenseCategories table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalExpenseCategoriesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalExpenseCategoriesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalExpenseCategoriesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> nameAr = const Value.absent(),
                Value<String?> nameEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalExpenseCategoriesCompanion(
                id: id,
                nameAr: nameAr,
                nameEn: nameEn,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String nameAr,
                Value<String?> nameEn = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalExpenseCategoriesCompanion.insert(
                id: id,
                nameAr: nameAr,
                nameEn: nameEn,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalExpenseCategories, LocalExpenseCategory>(
                    table,
                  ),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalExpenseCategories,
                    LocalExpenseCategory
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalExpenseCategoriesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalExpenseCategories,
      LocalExpenseCategory,
      $LocalExpenseCategoriesFilterComposer,
      $LocalExpenseCategoriesOrderingComposer,
      $LocalExpenseCategoriesAnnotationComposer,
      $LocalExpenseCategoriesCreateCompanionBuilder,
      $LocalExpenseCategoriesUpdateCompanionBuilder,
      (
        LocalExpenseCategory,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalExpenseCategories,
          LocalExpenseCategory
        >,
      ),
      LocalExpenseCategory,
      PrefetchHooks Function()
    >;
typedef $LocalRoutesCreateCompanionBuilder = LocalRoutesCompanion Function({
  required String id,
  required String name,
  Value<int> rowid,
});
typedef $LocalRoutesUpdateCompanionBuilder = LocalRoutesCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<int> rowid,
});

class $LocalRoutesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalRoutes> {
  $LocalRoutesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalRoutesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalRoutes> {
  $LocalRoutesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalRoutesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalRoutes> {
  $LocalRoutesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $LocalRoutesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalRoutes,
          LocalRoute,
          $LocalRoutesFilterComposer,
          $LocalRoutesOrderingComposer,
          $LocalRoutesAnnotationComposer,
          $LocalRoutesCreateCompanionBuilder,
          $LocalRoutesUpdateCompanionBuilder,
          (
            LocalRoute,
            BaseReferences<_$RepresentativeDatabase, LocalRoutes, LocalRoute>,
          ),
          LocalRoute,
          PrefetchHooks Function()
        > {
  $LocalRoutesTableManager(_$RepresentativeDatabase db, LocalRoutes table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalRoutesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalRoutesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalRoutesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => LocalRoutesCompanion(id: id, name: name, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String name,
            Value<int> rowid = const Value.absent(),
          }) => LocalRoutesCompanion.insert(id: id, name: name, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalRoutes, LocalRoute>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalRoutes,
                    LocalRoute
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalRoutesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalRoutes,
      LocalRoute,
      $LocalRoutesFilterComposer,
      $LocalRoutesOrderingComposer,
      $LocalRoutesAnnotationComposer,
      $LocalRoutesCreateCompanionBuilder,
      $LocalRoutesUpdateCompanionBuilder,
      (
        LocalRoute,
        BaseReferences<_$RepresentativeDatabase, LocalRoutes, LocalRoute>,
      ),
      LocalRoute,
      PrefetchHooks Function()
    >;
typedef $LocalRouteCustomersCreateCompanionBuilder =
    LocalRouteCustomersCompanion Function({
      required String routeId,
      required String customerId,
      required int visitOrder,
      Value<int> rowid,
    });
typedef $LocalRouteCustomersUpdateCompanionBuilder =
    LocalRouteCustomersCompanion Function({
      Value<String> routeId,
      Value<String> customerId,
      Value<int> visitOrder,
      Value<int> rowid,
    });

class $LocalRouteCustomersFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalRouteCustomers> {
  $LocalRouteCustomersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get visitOrder => $composableBuilder(
    column: $table.visitOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalRouteCustomersOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalRouteCustomers> {
  $LocalRouteCustomersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get visitOrder => $composableBuilder(
    column: $table.visitOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalRouteCustomersAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalRouteCustomers> {
  $LocalRouteCustomersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get routeId =>
      $composableBuilder(column: $table.routeId, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get visitOrder => $composableBuilder(
    column: $table.visitOrder,
    builder: (column) => column,
  );
}

class $LocalRouteCustomersTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalRouteCustomers,
          LocalRouteCustomer,
          $LocalRouteCustomersFilterComposer,
          $LocalRouteCustomersOrderingComposer,
          $LocalRouteCustomersAnnotationComposer,
          $LocalRouteCustomersCreateCompanionBuilder,
          $LocalRouteCustomersUpdateCompanionBuilder,
          (
            LocalRouteCustomer,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalRouteCustomers,
              LocalRouteCustomer
            >,
          ),
          LocalRouteCustomer,
          PrefetchHooks Function()
        > {
  $LocalRouteCustomersTableManager(
    _$RepresentativeDatabase db,
    LocalRouteCustomers table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalRouteCustomersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalRouteCustomersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalRouteCustomersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> routeId = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<int> visitOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalRouteCustomersCompanion(
                routeId: routeId,
                customerId: customerId,
                visitOrder: visitOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String routeId,
                required String customerId,
                required int visitOrder,
                Value<int> rowid = const Value.absent(),
              }) => LocalRouteCustomersCompanion.insert(
                routeId: routeId,
                customerId: customerId,
                visitOrder: visitOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalRouteCustomers, LocalRouteCustomer>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalRouteCustomers,
                    LocalRouteCustomer
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalRouteCustomersProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalRouteCustomers,
      LocalRouteCustomer,
      $LocalRouteCustomersFilterComposer,
      $LocalRouteCustomersOrderingComposer,
      $LocalRouteCustomersAnnotationComposer,
      $LocalRouteCustomersCreateCompanionBuilder,
      $LocalRouteCustomersUpdateCompanionBuilder,
      (
        LocalRouteCustomer,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalRouteCustomers,
          LocalRouteCustomer
        >,
      ),
      LocalRouteCustomer,
      PrefetchHooks Function()
    >;
typedef $LocalTripsCreateCompanionBuilder = LocalTripsCompanion Function({
  required String id,
  required String number,
  Value<String?> routeId,
  required String scheduledDate,
  required String status,
  required String customersJson,
  Value<int> rowid,
});
typedef $LocalTripsUpdateCompanionBuilder = LocalTripsCompanion Function({
  Value<String> id,
  Value<String> number,
  Value<String?> routeId,
  Value<String> scheduledDate,
  Value<String> status,
  Value<String> customersJson,
  Value<int> rowid,
});

class $LocalTripsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalTrips> {
  $LocalTripsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customersJson => $composableBuilder(
    column: $table.customersJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalTripsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalTrips> {
  $LocalTripsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get routeId => $composableBuilder(
    column: $table.routeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customersJson => $composableBuilder(
    column: $table.customersJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalTripsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalTrips> {
  $LocalTripsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get routeId =>
      $composableBuilder(column: $table.routeId, builder: (column) => column);

  GeneratedColumn<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get customersJson => $composableBuilder(
    column: $table.customersJson,
    builder: (column) => column,
  );
}

class $LocalTripsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalTrips,
          LocalTrip,
          $LocalTripsFilterComposer,
          $LocalTripsOrderingComposer,
          $LocalTripsAnnotationComposer,
          $LocalTripsCreateCompanionBuilder,
          $LocalTripsUpdateCompanionBuilder,
          (
            LocalTrip,
            BaseReferences<_$RepresentativeDatabase, LocalTrips, LocalTrip>,
          ),
          LocalTrip,
          PrefetchHooks Function()
        > {
  $LocalTripsTableManager(_$RepresentativeDatabase db, LocalTrips table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalTripsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalTripsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalTripsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String?> routeId = const Value.absent(),
                Value<String> scheduledDate = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> customersJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalTripsCompanion(
                id: id,
                number: number,
                routeId: routeId,
                scheduledDate: scheduledDate,
                status: status,
                customersJson: customersJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String number,
                Value<String?> routeId = const Value.absent(),
                required String scheduledDate,
                required String status,
                required String customersJson,
                Value<int> rowid = const Value.absent(),
              }) => LocalTripsCompanion.insert(
                id: id,
                number: number,
                routeId: routeId,
                scheduledDate: scheduledDate,
                status: status,
                customersJson: customersJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalTrips, LocalTrip>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalTrips,
                    LocalTrip
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalTripsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalTrips,
      LocalTrip,
      $LocalTripsFilterComposer,
      $LocalTripsOrderingComposer,
      $LocalTripsAnnotationComposer,
      $LocalTripsCreateCompanionBuilder,
      $LocalTripsUpdateCompanionBuilder,
      (
        LocalTrip,
        BaseReferences<_$RepresentativeDatabase, LocalTrips, LocalTrip>,
      ),
      LocalTrip,
      PrefetchHooks Function()
    >;
typedef $LocalDispatchOrdersCreateCompanionBuilder =
    LocalDispatchOrdersCompanion Function({
      required String id,
      required String number,
      required String tripId,
      required String status,
      required String itemsJson,
      Value<int?> confirmedAt,
      Value<int> rowid,
    });
typedef $LocalDispatchOrdersUpdateCompanionBuilder =
    LocalDispatchOrdersCompanion Function({
      Value<String> id,
      Value<String> number,
      Value<String> tripId,
      Value<String> status,
      Value<String> itemsJson,
      Value<int?> confirmedAt,
      Value<int> rowid,
    });

class $LocalDispatchOrdersFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalDispatchOrders> {
  $LocalDispatchOrdersFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalDispatchOrdersOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalDispatchOrders> {
  $LocalDispatchOrdersOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalDispatchOrdersAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalDispatchOrders> {
  $LocalDispatchOrdersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<int> get confirmedAt => $composableBuilder(
    column: $table.confirmedAt,
    builder: (column) => column,
  );
}

class $LocalDispatchOrdersTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalDispatchOrders,
          LocalDispatchOrder,
          $LocalDispatchOrdersFilterComposer,
          $LocalDispatchOrdersOrderingComposer,
          $LocalDispatchOrdersAnnotationComposer,
          $LocalDispatchOrdersCreateCompanionBuilder,
          $LocalDispatchOrdersUpdateCompanionBuilder,
          (
            LocalDispatchOrder,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalDispatchOrders,
              LocalDispatchOrder
            >,
          ),
          LocalDispatchOrder,
          PrefetchHooks Function()
        > {
  $LocalDispatchOrdersTableManager(
    _$RepresentativeDatabase db,
    LocalDispatchOrders table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalDispatchOrdersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalDispatchOrdersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalDispatchOrdersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String> tripId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<int?> confirmedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalDispatchOrdersCompanion(
                id: id,
                number: number,
                tripId: tripId,
                status: status,
                itemsJson: itemsJson,
                confirmedAt: confirmedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String number,
                required String tripId,
                required String status,
                required String itemsJson,
                Value<int?> confirmedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalDispatchOrdersCompanion.insert(
                id: id,
                number: number,
                tripId: tripId,
                status: status,
                itemsJson: itemsJson,
                confirmedAt: confirmedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalDispatchOrders, LocalDispatchOrder>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalDispatchOrders,
                    LocalDispatchOrder
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalDispatchOrdersProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalDispatchOrders,
      LocalDispatchOrder,
      $LocalDispatchOrdersFilterComposer,
      $LocalDispatchOrdersOrderingComposer,
      $LocalDispatchOrdersAnnotationComposer,
      $LocalDispatchOrdersCreateCompanionBuilder,
      $LocalDispatchOrdersUpdateCompanionBuilder,
      (
        LocalDispatchOrder,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalDispatchOrders,
          LocalDispatchOrder
        >,
      ),
      LocalDispatchOrder,
      PrefetchHooks Function()
    >;
typedef $LocalInventoryMovementsCreateCompanionBuilder =
    LocalInventoryMovementsCompanion Function({
      required String id,
      required String type,
      required String productId,
      required String batchId,
      required String bucket,
      required int qtyDelta,
      required String sourceType,
      required String sourceId,
      required String origin,
      required int occurredAt,
      Value<int> rowid,
    });
typedef $LocalInventoryMovementsUpdateCompanionBuilder =
    LocalInventoryMovementsCompanion Function({
      Value<String> id,
      Value<String> type,
      Value<String> productId,
      Value<String> batchId,
      Value<String> bucket,
      Value<int> qtyDelta,
      Value<String> sourceType,
      Value<String> sourceId,
      Value<String> origin,
      Value<int> occurredAt,
      Value<int> rowid,
    });

class $LocalInventoryMovementsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalInventoryMovements> {
  $LocalInventoryMovementsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qtyDelta => $composableBuilder(
    column: $table.qtyDelta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalInventoryMovementsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalInventoryMovements> {
  $LocalInventoryMovementsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qtyDelta => $composableBuilder(
    column: $table.qtyDelta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceId => $composableBuilder(
    column: $table.sourceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalInventoryMovementsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalInventoryMovements> {
  $LocalInventoryMovementsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<String> get bucket =>
      $composableBuilder(column: $table.bucket, builder: (column) => column);

  GeneratedColumn<int> get qtyDelta =>
      $composableBuilder(column: $table.qtyDelta, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceId =>
      $composableBuilder(column: $table.sourceId, builder: (column) => column);

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<int> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );
}

class $LocalInventoryMovementsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalInventoryMovements,
          LocalInventoryMovement,
          $LocalInventoryMovementsFilterComposer,
          $LocalInventoryMovementsOrderingComposer,
          $LocalInventoryMovementsAnnotationComposer,
          $LocalInventoryMovementsCreateCompanionBuilder,
          $LocalInventoryMovementsUpdateCompanionBuilder,
          (
            LocalInventoryMovement,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalInventoryMovements,
              LocalInventoryMovement
            >,
          ),
          LocalInventoryMovement,
          PrefetchHooks Function()
        > {
  $LocalInventoryMovementsTableManager(
    _$RepresentativeDatabase db,
    LocalInventoryMovements table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalInventoryMovementsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalInventoryMovementsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalInventoryMovementsAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<String> bucket = const Value.absent(),
                Value<int> qtyDelta = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String> sourceId = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<int> occurredAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalInventoryMovementsCompanion(
                id: id,
                type: type,
                productId: productId,
                batchId: batchId,
                bucket: bucket,
                qtyDelta: qtyDelta,
                sourceType: sourceType,
                sourceId: sourceId,
                origin: origin,
                occurredAt: occurredAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String type,
                required String productId,
                required String batchId,
                required String bucket,
                required int qtyDelta,
                required String sourceType,
                required String sourceId,
                required String origin,
                required int occurredAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalInventoryMovementsCompanion.insert(
                id: id,
                type: type,
                productId: productId,
                batchId: batchId,
                bucket: bucket,
                qtyDelta: qtyDelta,
                sourceType: sourceType,
                sourceId: sourceId,
                origin: origin,
                occurredAt: occurredAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalInventoryMovements, LocalInventoryMovement>(
                    table,
                  ),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalInventoryMovements,
                    LocalInventoryMovement
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalInventoryMovementsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalInventoryMovements,
      LocalInventoryMovement,
      $LocalInventoryMovementsFilterComposer,
      $LocalInventoryMovementsOrderingComposer,
      $LocalInventoryMovementsAnnotationComposer,
      $LocalInventoryMovementsCreateCompanionBuilder,
      $LocalInventoryMovementsUpdateCompanionBuilder,
      (
        LocalInventoryMovement,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalInventoryMovements,
          LocalInventoryMovement
        >,
      ),
      LocalInventoryMovement,
      PrefetchHooks Function()
    >;
typedef $LocalStockCreateCompanionBuilder = LocalStockCompanion Function({
  required String productId,
  required String batchId,
  required String bucket,
  required int qty,
  Value<int> rowid,
});
typedef $LocalStockUpdateCompanionBuilder = LocalStockCompanion Function({
  Value<String> productId,
  Value<String> batchId,
  Value<String> bucket,
  Value<int> qty,
  Value<int> rowid,
});

class $LocalStockFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalStock> {
  $LocalStockFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalStockOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalStock> {
  $LocalStockOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bucket => $composableBuilder(
    column: $table.bucket,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get qty => $composableBuilder(
    column: $table.qty,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalStockAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalStock> {
  $LocalStockAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<String> get bucket =>
      $composableBuilder(column: $table.bucket, builder: (column) => column);

  GeneratedColumn<int> get qty =>
      $composableBuilder(column: $table.qty, builder: (column) => column);
}

class $LocalStockTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalStock,
          LocalStockData,
          $LocalStockFilterComposer,
          $LocalStockOrderingComposer,
          $LocalStockAnnotationComposer,
          $LocalStockCreateCompanionBuilder,
          $LocalStockUpdateCompanionBuilder,
          (
            LocalStockData,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalStock,
              LocalStockData
            >,
          ),
          LocalStockData,
          PrefetchHooks Function()
        > {
  $LocalStockTableManager(_$RepresentativeDatabase db, LocalStock table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalStockFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalStockOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalStockAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> productId = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<String> bucket = const Value.absent(),
                Value<int> qty = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalStockCompanion(
                productId: productId,
                batchId: batchId,
                bucket: bucket,
                qty: qty,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String productId,
                required String batchId,
                required String bucket,
                required int qty,
                Value<int> rowid = const Value.absent(),
              }) => LocalStockCompanion.insert(
                productId: productId,
                batchId: batchId,
                bucket: bucket,
                qty: qty,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalStock, LocalStockData>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalStock,
                    LocalStockData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalStockProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalStock,
      LocalStockData,
      $LocalStockFilterComposer,
      $LocalStockOrderingComposer,
      $LocalStockAnnotationComposer,
      $LocalStockCreateCompanionBuilder,
      $LocalStockUpdateCompanionBuilder,
      (
        LocalStockData,
        BaseReferences<_$RepresentativeDatabase, LocalStock, LocalStockData>,
      ),
      LocalStockData,
      PrefetchHooks Function()
    >;
typedef $LocalInvoicesCreateCompanionBuilder = LocalInvoicesCompanion Function({
  required String id,
  required String number,
  required String opId,
  required String customerId,
  Value<String?> tripId,
  required String paymentTerms,
  required int subtotal,
  required int discountTotal,
  required int taxTotal,
  required int total,
  required int paid,
  required int issuedAt,
  Value<int> rowid,
});
typedef $LocalInvoicesUpdateCompanionBuilder = LocalInvoicesCompanion Function({
  Value<String> id,
  Value<String> number,
  Value<String> opId,
  Value<String> customerId,
  Value<String?> tripId,
  Value<String> paymentTerms,
  Value<int> subtotal,
  Value<int> discountTotal,
  Value<int> taxTotal,
  Value<int> total,
  Value<int> paid,
  Value<int> issuedAt,
  Value<int> rowid,
});

final class $LocalInvoicesReferences
    extends
        BaseReferences<_$RepresentativeDatabase, LocalInvoices, LocalInvoice> {
  $LocalInvoicesReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<LocalInvoiceItems, List<LocalInvoiceItem>>
  _localInvoiceItemsRefsTable(_$RepresentativeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localInvoiceItems,
        aliasName: 'local_invoices__id__local_invoice_items__invoice_id',
      );

  $LocalInvoiceItemsProcessedTableManager get localInvoiceItemsRefs {
    final manager = $LocalInvoiceItemsTableManager(
      $_db,
      $_db.localInvoiceItems,
    ).filter((f) => f.invoiceId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _localInvoiceItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalInvoicesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalInvoices> {
  $LocalInvoicesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentTerms => $composableBuilder(
    column: $table.paymentTerms,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discountTotal => $composableBuilder(
    column: $table.discountTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxTotal => $composableBuilder(
    column: $table.taxTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get paid => $composableBuilder(
    column: $table.paid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get issuedAt => $composableBuilder(
    column: $table.issuedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localInvoiceItemsRefs(
    Expression<bool> Function($LocalInvoiceItemsFilterComposer f) f,
  ) {
    final $LocalInvoiceItemsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localInvoiceItems,
      getReferencedColumn: (t) => t.invoiceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalInvoiceItemsFilterComposer(
            $db: $db,
            $table: $db.localInvoiceItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalInvoicesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalInvoices> {
  $LocalInvoicesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentTerms => $composableBuilder(
    column: $table.paymentTerms,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get subtotal => $composableBuilder(
    column: $table.subtotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discountTotal => $composableBuilder(
    column: $table.discountTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxTotal => $composableBuilder(
    column: $table.taxTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get total => $composableBuilder(
    column: $table.total,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get paid => $composableBuilder(
    column: $table.paid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get issuedAt => $composableBuilder(
    column: $table.issuedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalInvoicesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalInvoices> {
  $LocalInvoicesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<String> get paymentTerms => $composableBuilder(
    column: $table.paymentTerms,
    builder: (column) => column,
  );

  GeneratedColumn<int> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumn<int> get discountTotal => $composableBuilder(
    column: $table.discountTotal,
    builder: (column) => column,
  );

  GeneratedColumn<int> get taxTotal =>
      $composableBuilder(column: $table.taxTotal, builder: (column) => column);

  GeneratedColumn<int> get total =>
      $composableBuilder(column: $table.total, builder: (column) => column);

  GeneratedColumn<int> get paid =>
      $composableBuilder(column: $table.paid, builder: (column) => column);

  GeneratedColumn<int> get issuedAt =>
      $composableBuilder(column: $table.issuedAt, builder: (column) => column);

  Expression<T> localInvoiceItemsRefs<T extends Object>(
    Expression<T> Function($LocalInvoiceItemsAnnotationComposer a) f,
  ) {
    final $LocalInvoiceItemsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localInvoiceItems,
      getReferencedColumn: (t) => t.invoiceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalInvoiceItemsAnnotationComposer(
            $db: $db,
            $table: $db.localInvoiceItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalInvoicesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalInvoices,
          LocalInvoice,
          $LocalInvoicesFilterComposer,
          $LocalInvoicesOrderingComposer,
          $LocalInvoicesAnnotationComposer,
          $LocalInvoicesCreateCompanionBuilder,
          $LocalInvoicesUpdateCompanionBuilder,
          (LocalInvoice, $LocalInvoicesReferences),
          LocalInvoice,
          PrefetchHooks Function({bool localInvoiceItemsRefs})
        > {
  $LocalInvoicesTableManager(_$RepresentativeDatabase db, LocalInvoices table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalInvoicesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalInvoicesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalInvoicesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String> opId = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String> paymentTerms = const Value.absent(),
                Value<int> subtotal = const Value.absent(),
                Value<int> discountTotal = const Value.absent(),
                Value<int> taxTotal = const Value.absent(),
                Value<int> total = const Value.absent(),
                Value<int> paid = const Value.absent(),
                Value<int> issuedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalInvoicesCompanion(
                id: id,
                number: number,
                opId: opId,
                customerId: customerId,
                tripId: tripId,
                paymentTerms: paymentTerms,
                subtotal: subtotal,
                discountTotal: discountTotal,
                taxTotal: taxTotal,
                total: total,
                paid: paid,
                issuedAt: issuedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String number,
                required String opId,
                required String customerId,
                Value<String?> tripId = const Value.absent(),
                required String paymentTerms,
                required int subtotal,
                required int discountTotal,
                required int taxTotal,
                required int total,
                required int paid,
                required int issuedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalInvoicesCompanion.insert(
                id: id,
                number: number,
                opId: opId,
                customerId: customerId,
                tripId: tripId,
                paymentTerms: paymentTerms,
                subtotal: subtotal,
                discountTotal: discountTotal,
                taxTotal: taxTotal,
                total: total,
                paid: paid,
                issuedAt: issuedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalInvoices, LocalInvoice>(table),
                  $LocalInvoicesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localInvoiceItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localInvoiceItemsRefs) db.localInvoiceItems,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localInvoiceItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalInvoice,
                      LocalInvoices,
                      LocalInvoiceItem,
                      LocalInvoiceItems
                    >(
                      currentTable: table,
                      referencedTable: $LocalInvoicesReferences
                          ._localInvoiceItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $LocalInvoicesReferences(
                        db,
                        table,
                        p0,
                      ).localInvoiceItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'invoice_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $LocalInvoicesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalInvoices,
      LocalInvoice,
      $LocalInvoicesFilterComposer,
      $LocalInvoicesOrderingComposer,
      $LocalInvoicesAnnotationComposer,
      $LocalInvoicesCreateCompanionBuilder,
      $LocalInvoicesUpdateCompanionBuilder,
      (LocalInvoice, $LocalInvoicesReferences),
      LocalInvoice,
      PrefetchHooks Function({bool localInvoiceItemsRefs})
    >;
typedef $LocalInvoiceItemsCreateCompanionBuilder =
    LocalInvoiceItemsCompanion Function({
      required String id,
      required String invoiceId,
      required int lineNo,
      required String productId,
      required String batchId,
      required String productNameSnapshot,
      required String unitId,
      required int unitFactor,
      required int unitQty,
      required int baseQty,
      required int listPrice,
      required int unitPrice,
      required String priceSource,
      required int discount,
      required int taxRateBp,
      required int tax,
      required int lineTotal,
      Value<String?> promotionId,
      required int isFree,
      Value<int> rowid,
    });
typedef $LocalInvoiceItemsUpdateCompanionBuilder =
    LocalInvoiceItemsCompanion Function({
      Value<String> id,
      Value<String> invoiceId,
      Value<int> lineNo,
      Value<String> productId,
      Value<String> batchId,
      Value<String> productNameSnapshot,
      Value<String> unitId,
      Value<int> unitFactor,
      Value<int> unitQty,
      Value<int> baseQty,
      Value<int> listPrice,
      Value<int> unitPrice,
      Value<String> priceSource,
      Value<int> discount,
      Value<int> taxRateBp,
      Value<int> tax,
      Value<int> lineTotal,
      Value<String?> promotionId,
      Value<int> isFree,
      Value<int> rowid,
    });

final class $LocalInvoiceItemsReferences
    extends
        BaseReferences<
          _$RepresentativeDatabase,
          LocalInvoiceItems,
          LocalInvoiceItem
        > {
  $LocalInvoiceItemsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalInvoices _invoiceIdTable(_$RepresentativeDatabase db) => db
      .localInvoices
      .createAlias('local_invoice_items__invoice_id__local_invoices__id');

  $LocalInvoicesProcessedTableManager get invoiceId {
    final $_column = $_itemColumn<String>('invoice_id')!;

    final manager = $LocalInvoicesTableManager(
      $_db,
      $_db.localInvoices,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_invoiceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalInvoiceItemsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalInvoiceItems> {
  $LocalInvoiceItemsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineNo => $composableBuilder(
    column: $table.lineNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productNameSnapshot => $composableBuilder(
    column: $table.productNameSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitFactor => $composableBuilder(
    column: $table.unitFactor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitQty => $composableBuilder(
    column: $table.unitQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseQty => $composableBuilder(
    column: $table.baseQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get listPrice => $composableBuilder(
    column: $table.listPrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unitPrice => $composableBuilder(
    column: $table.unitPrice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priceSource => $composableBuilder(
    column: $table.priceSource,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get discount => $composableBuilder(
    column: $table.discount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get taxRateBp => $composableBuilder(
    column: $table.taxRateBp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tax => $composableBuilder(
    column: $table.tax,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineTotal => $composableBuilder(
    column: $table.lineTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promotionId => $composableBuilder(
    column: $table.promotionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get isFree => $composableBuilder(
    column: $table.isFree,
    builder: (column) => ColumnFilters(column),
  );

  $LocalInvoicesFilterComposer get invoiceId {
    final $LocalInvoicesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.invoiceId,
      referencedTable: $db.localInvoices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalInvoicesFilterComposer(
            $db: $db,
            $table: $db.localInvoices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalInvoiceItemsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalInvoiceItems> {
  $LocalInvoiceItemsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineNo => $composableBuilder(
    column: $table.lineNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productNameSnapshot => $composableBuilder(
    column: $table.productNameSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unitId => $composableBuilder(
    column: $table.unitId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitFactor => $composableBuilder(
    column: $table.unitFactor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitQty => $composableBuilder(
    column: $table.unitQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseQty => $composableBuilder(
    column: $table.baseQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get listPrice => $composableBuilder(
    column: $table.listPrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unitPrice => $composableBuilder(
    column: $table.unitPrice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priceSource => $composableBuilder(
    column: $table.priceSource,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get discount => $composableBuilder(
    column: $table.discount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get taxRateBp => $composableBuilder(
    column: $table.taxRateBp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tax => $composableBuilder(
    column: $table.tax,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineTotal => $composableBuilder(
    column: $table.lineTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promotionId => $composableBuilder(
    column: $table.promotionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get isFree => $composableBuilder(
    column: $table.isFree,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalInvoicesOrderingComposer get invoiceId {
    final $LocalInvoicesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.invoiceId,
      referencedTable: $db.localInvoices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalInvoicesOrderingComposer(
            $db: $db,
            $table: $db.localInvoices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalInvoiceItemsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalInvoiceItems> {
  $LocalInvoiceItemsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get lineNo =>
      $composableBuilder(column: $table.lineNo, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<String> get productNameSnapshot => $composableBuilder(
    column: $table.productNameSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unitId =>
      $composableBuilder(column: $table.unitId, builder: (column) => column);

  GeneratedColumn<int> get unitFactor => $composableBuilder(
    column: $table.unitFactor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unitQty =>
      $composableBuilder(column: $table.unitQty, builder: (column) => column);

  GeneratedColumn<int> get baseQty =>
      $composableBuilder(column: $table.baseQty, builder: (column) => column);

  GeneratedColumn<int> get listPrice =>
      $composableBuilder(column: $table.listPrice, builder: (column) => column);

  GeneratedColumn<int> get unitPrice =>
      $composableBuilder(column: $table.unitPrice, builder: (column) => column);

  GeneratedColumn<String> get priceSource => $composableBuilder(
    column: $table.priceSource,
    builder: (column) => column,
  );

  GeneratedColumn<int> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => column);

  GeneratedColumn<int> get taxRateBp =>
      $composableBuilder(column: $table.taxRateBp, builder: (column) => column);

  GeneratedColumn<int> get tax =>
      $composableBuilder(column: $table.tax, builder: (column) => column);

  GeneratedColumn<int> get lineTotal =>
      $composableBuilder(column: $table.lineTotal, builder: (column) => column);

  GeneratedColumn<String> get promotionId => $composableBuilder(
    column: $table.promotionId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get isFree =>
      $composableBuilder(column: $table.isFree, builder: (column) => column);

  $LocalInvoicesAnnotationComposer get invoiceId {
    final $LocalInvoicesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.invoiceId,
      referencedTable: $db.localInvoices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalInvoicesAnnotationComposer(
            $db: $db,
            $table: $db.localInvoices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalInvoiceItemsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalInvoiceItems,
          LocalInvoiceItem,
          $LocalInvoiceItemsFilterComposer,
          $LocalInvoiceItemsOrderingComposer,
          $LocalInvoiceItemsAnnotationComposer,
          $LocalInvoiceItemsCreateCompanionBuilder,
          $LocalInvoiceItemsUpdateCompanionBuilder,
          (LocalInvoiceItem, $LocalInvoiceItemsReferences),
          LocalInvoiceItem,
          PrefetchHooks Function({bool invoiceId})
        > {
  $LocalInvoiceItemsTableManager(
    _$RepresentativeDatabase db,
    LocalInvoiceItems table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalInvoiceItemsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalInvoiceItemsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalInvoiceItemsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> invoiceId = const Value.absent(),
                Value<int> lineNo = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<String> productNameSnapshot = const Value.absent(),
                Value<String> unitId = const Value.absent(),
                Value<int> unitFactor = const Value.absent(),
                Value<int> unitQty = const Value.absent(),
                Value<int> baseQty = const Value.absent(),
                Value<int> listPrice = const Value.absent(),
                Value<int> unitPrice = const Value.absent(),
                Value<String> priceSource = const Value.absent(),
                Value<int> discount = const Value.absent(),
                Value<int> taxRateBp = const Value.absent(),
                Value<int> tax = const Value.absent(),
                Value<int> lineTotal = const Value.absent(),
                Value<String?> promotionId = const Value.absent(),
                Value<int> isFree = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalInvoiceItemsCompanion(
                id: id,
                invoiceId: invoiceId,
                lineNo: lineNo,
                productId: productId,
                batchId: batchId,
                productNameSnapshot: productNameSnapshot,
                unitId: unitId,
                unitFactor: unitFactor,
                unitQty: unitQty,
                baseQty: baseQty,
                listPrice: listPrice,
                unitPrice: unitPrice,
                priceSource: priceSource,
                discount: discount,
                taxRateBp: taxRateBp,
                tax: tax,
                lineTotal: lineTotal,
                promotionId: promotionId,
                isFree: isFree,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String invoiceId,
                required int lineNo,
                required String productId,
                required String batchId,
                required String productNameSnapshot,
                required String unitId,
                required int unitFactor,
                required int unitQty,
                required int baseQty,
                required int listPrice,
                required int unitPrice,
                required String priceSource,
                required int discount,
                required int taxRateBp,
                required int tax,
                required int lineTotal,
                Value<String?> promotionId = const Value.absent(),
                required int isFree,
                Value<int> rowid = const Value.absent(),
              }) => LocalInvoiceItemsCompanion.insert(
                id: id,
                invoiceId: invoiceId,
                lineNo: lineNo,
                productId: productId,
                batchId: batchId,
                productNameSnapshot: productNameSnapshot,
                unitId: unitId,
                unitFactor: unitFactor,
                unitQty: unitQty,
                baseQty: baseQty,
                listPrice: listPrice,
                unitPrice: unitPrice,
                priceSource: priceSource,
                discount: discount,
                taxRateBp: taxRateBp,
                tax: tax,
                lineTotal: lineTotal,
                promotionId: promotionId,
                isFree: isFree,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalInvoiceItems, LocalInvoiceItem>(table),
                  $LocalInvoiceItemsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({invoiceId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (invoiceId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.invoiceId,
                        referencedTable: $LocalInvoiceItemsReferences
                            ._invoiceIdTable(db),
                        referencedColumn: $LocalInvoiceItemsReferences
                            ._invoiceIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalInvoiceItemsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalInvoiceItems,
      LocalInvoiceItem,
      $LocalInvoiceItemsFilterComposer,
      $LocalInvoiceItemsOrderingComposer,
      $LocalInvoiceItemsAnnotationComposer,
      $LocalInvoiceItemsCreateCompanionBuilder,
      $LocalInvoiceItemsUpdateCompanionBuilder,
      (LocalInvoiceItem, $LocalInvoiceItemsReferences),
      LocalInvoiceItem,
      PrefetchHooks Function({bool invoiceId})
    >;
typedef $LocalCollectionsCreateCompanionBuilder =
    LocalCollectionsCompanion Function({
      required String id,
      required String number,
      required String opId,
      required String customerId,
      Value<String?> invoiceId,
      required int amount,
      required String method,
      Value<String?> bankReference,
      required int collectedAt,
      Value<int> rowid,
    });
typedef $LocalCollectionsUpdateCompanionBuilder =
    LocalCollectionsCompanion Function({
      Value<String> id,
      Value<String> number,
      Value<String> opId,
      Value<String> customerId,
      Value<String?> invoiceId,
      Value<int> amount,
      Value<String> method,
      Value<String?> bankReference,
      Value<int> collectedAt,
      Value<int> rowid,
    });

class $LocalCollectionsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalCollections> {
  $LocalCollectionsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get invoiceId => $composableBuilder(
    column: $table.invoiceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get collectedAt => $composableBuilder(
    column: $table.collectedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalCollectionsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalCollections> {
  $LocalCollectionsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get invoiceId => $composableBuilder(
    column: $table.invoiceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get method => $composableBuilder(
    column: $table.method,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get collectedAt => $composableBuilder(
    column: $table.collectedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalCollectionsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalCollections> {
  $LocalCollectionsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get invoiceId =>
      $composableBuilder(column: $table.invoiceId, builder: (column) => column);

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get method =>
      $composableBuilder(column: $table.method, builder: (column) => column);

  GeneratedColumn<String> get bankReference => $composableBuilder(
    column: $table.bankReference,
    builder: (column) => column,
  );

  GeneratedColumn<int> get collectedAt => $composableBuilder(
    column: $table.collectedAt,
    builder: (column) => column,
  );
}

class $LocalCollectionsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalCollections,
          LocalCollection,
          $LocalCollectionsFilterComposer,
          $LocalCollectionsOrderingComposer,
          $LocalCollectionsAnnotationComposer,
          $LocalCollectionsCreateCompanionBuilder,
          $LocalCollectionsUpdateCompanionBuilder,
          (
            LocalCollection,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalCollections,
              LocalCollection
            >,
          ),
          LocalCollection,
          PrefetchHooks Function()
        > {
  $LocalCollectionsTableManager(
    _$RepresentativeDatabase db,
    LocalCollections table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalCollectionsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalCollectionsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalCollectionsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String> opId = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String?> invoiceId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String> method = const Value.absent(),
                Value<String?> bankReference = const Value.absent(),
                Value<int> collectedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalCollectionsCompanion(
                id: id,
                number: number,
                opId: opId,
                customerId: customerId,
                invoiceId: invoiceId,
                amount: amount,
                method: method,
                bankReference: bankReference,
                collectedAt: collectedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String number,
                required String opId,
                required String customerId,
                Value<String?> invoiceId = const Value.absent(),
                required int amount,
                required String method,
                Value<String?> bankReference = const Value.absent(),
                required int collectedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalCollectionsCompanion.insert(
                id: id,
                number: number,
                opId: opId,
                customerId: customerId,
                invoiceId: invoiceId,
                amount: amount,
                method: method,
                bankReference: bankReference,
                collectedAt: collectedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalCollections, LocalCollection>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalCollections,
                    LocalCollection
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalCollectionsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalCollections,
      LocalCollection,
      $LocalCollectionsFilterComposer,
      $LocalCollectionsOrderingComposer,
      $LocalCollectionsAnnotationComposer,
      $LocalCollectionsCreateCompanionBuilder,
      $LocalCollectionsUpdateCompanionBuilder,
      (
        LocalCollection,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalCollections,
          LocalCollection
        >,
      ),
      LocalCollection,
      PrefetchHooks Function()
    >;
typedef $LocalReturnsCreateCompanionBuilder = LocalReturnsCompanion Function({
  required String id,
  required String number,
  required String opId,
  required String customerId,
  Value<String?> invoiceRef,
  required int creditTotal,
  required int returnedAt,
  Value<int> rowid,
});
typedef $LocalReturnsUpdateCompanionBuilder = LocalReturnsCompanion Function({
  Value<String> id,
  Value<String> number,
  Value<String> opId,
  Value<String> customerId,
  Value<String?> invoiceRef,
  Value<int> creditTotal,
  Value<int> returnedAt,
  Value<int> rowid,
});

final class $LocalReturnsReferences
    extends
        BaseReferences<_$RepresentativeDatabase, LocalReturns, LocalReturn> {
  $LocalReturnsReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<LocalReturnItems, List<LocalReturnItem>>
  _localReturnItemsRefsTable(_$RepresentativeDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.localReturnItems,
        aliasName: 'local_returns__id__local_return_items__return_id',
      );

  $LocalReturnItemsProcessedTableManager get localReturnItemsRefs {
    final manager = $LocalReturnItemsTableManager(
      $_db,
      $_db.localReturnItems,
    ).filter((f) => f.returnId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _localReturnItemsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LocalReturnsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalReturns> {
  $LocalReturnsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get invoiceRef => $composableBuilder(
    column: $table.invoiceRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get creditTotal => $composableBuilder(
    column: $table.creditTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get returnedAt => $composableBuilder(
    column: $table.returnedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> localReturnItemsRefs(
    Expression<bool> Function($LocalReturnItemsFilterComposer f) f,
  ) {
    final $LocalReturnItemsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localReturnItems,
      getReferencedColumn: (t) => t.returnId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalReturnItemsFilterComposer(
            $db: $db,
            $table: $db.localReturnItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalReturnsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalReturns> {
  $LocalReturnsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get invoiceRef => $composableBuilder(
    column: $table.invoiceRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get creditTotal => $composableBuilder(
    column: $table.creditTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get returnedAt => $composableBuilder(
    column: $table.returnedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalReturnsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalReturns> {
  $LocalReturnsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get invoiceRef => $composableBuilder(
    column: $table.invoiceRef,
    builder: (column) => column,
  );

  GeneratedColumn<int> get creditTotal => $composableBuilder(
    column: $table.creditTotal,
    builder: (column) => column,
  );

  GeneratedColumn<int> get returnedAt => $composableBuilder(
    column: $table.returnedAt,
    builder: (column) => column,
  );

  Expression<T> localReturnItemsRefs<T extends Object>(
    Expression<T> Function($LocalReturnItemsAnnotationComposer a) f,
  ) {
    final $LocalReturnItemsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.localReturnItems,
      getReferencedColumn: (t) => t.returnId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalReturnItemsAnnotationComposer(
            $db: $db,
            $table: $db.localReturnItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LocalReturnsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalReturns,
          LocalReturn,
          $LocalReturnsFilterComposer,
          $LocalReturnsOrderingComposer,
          $LocalReturnsAnnotationComposer,
          $LocalReturnsCreateCompanionBuilder,
          $LocalReturnsUpdateCompanionBuilder,
          (LocalReturn, $LocalReturnsReferences),
          LocalReturn,
          PrefetchHooks Function({bool localReturnItemsRefs})
        > {
  $LocalReturnsTableManager(_$RepresentativeDatabase db, LocalReturns table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalReturnsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalReturnsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalReturnsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String> opId = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String?> invoiceRef = const Value.absent(),
                Value<int> creditTotal = const Value.absent(),
                Value<int> returnedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalReturnsCompanion(
                id: id,
                number: number,
                opId: opId,
                customerId: customerId,
                invoiceRef: invoiceRef,
                creditTotal: creditTotal,
                returnedAt: returnedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String number,
                required String opId,
                required String customerId,
                Value<String?> invoiceRef = const Value.absent(),
                required int creditTotal,
                required int returnedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalReturnsCompanion.insert(
                id: id,
                number: number,
                opId: opId,
                customerId: customerId,
                invoiceRef: invoiceRef,
                creditTotal: creditTotal,
                returnedAt: returnedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalReturns, LocalReturn>(table),
                  $LocalReturnsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localReturnItemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localReturnItemsRefs) db.localReturnItems,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localReturnItemsRefs)
                    await $_getPrefetchedDataByColumns<
                      LocalReturn,
                      LocalReturns,
                      LocalReturnItem,
                      LocalReturnItems
                    >(
                      currentTable: table,
                      referencedTable: $LocalReturnsReferences
                          ._localReturnItemsRefsTable(db),
                      managerFromTypedResult: (p0) => $LocalReturnsReferences(
                        db,
                        table,
                        p0,
                      ).localReturnItemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'return_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $LocalReturnsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalReturns,
      LocalReturn,
      $LocalReturnsFilterComposer,
      $LocalReturnsOrderingComposer,
      $LocalReturnsAnnotationComposer,
      $LocalReturnsCreateCompanionBuilder,
      $LocalReturnsUpdateCompanionBuilder,
      (LocalReturn, $LocalReturnsReferences),
      LocalReturn,
      PrefetchHooks Function({bool localReturnItemsRefs})
    >;
typedef $LocalReturnItemsCreateCompanionBuilder =
    LocalReturnItemsCompanion Function({
      required String id,
      required String returnId,
      required String productId,
      required String batchId,
      required int baseQty,
      required int credit,
      required String reason,
      required String declaredCondition,
      Value<int> rowid,
    });
typedef $LocalReturnItemsUpdateCompanionBuilder =
    LocalReturnItemsCompanion Function({
      Value<String> id,
      Value<String> returnId,
      Value<String> productId,
      Value<String> batchId,
      Value<int> baseQty,
      Value<int> credit,
      Value<String> reason,
      Value<String> declaredCondition,
      Value<int> rowid,
    });

final class $LocalReturnItemsReferences
    extends
        BaseReferences<
          _$RepresentativeDatabase,
          LocalReturnItems,
          LocalReturnItem
        > {
  $LocalReturnItemsReferences(super.$_db, super.$_table, super.$_typedResult);

  static LocalReturns _returnIdTable(_$RepresentativeDatabase db) => db
      .localReturns
      .createAlias('local_return_items__return_id__local_returns__id');

  $LocalReturnsProcessedTableManager get returnId {
    final $_column = $_itemColumn<String>('return_id')!;

    final manager = $LocalReturnsTableManager(
      $_db,
      $_db.localReturns,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_returnIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $LocalReturnItemsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalReturnItems> {
  $LocalReturnItemsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseQty => $composableBuilder(
    column: $table.baseQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get credit => $composableBuilder(
    column: $table.credit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get declaredCondition => $composableBuilder(
    column: $table.declaredCondition,
    builder: (column) => ColumnFilters(column),
  );

  $LocalReturnsFilterComposer get returnId {
    final $LocalReturnsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.returnId,
      referencedTable: $db.localReturns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalReturnsFilterComposer(
            $db: $db,
            $table: $db.localReturns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalReturnItemsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalReturnItems> {
  $LocalReturnItemsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get productId => $composableBuilder(
    column: $table.productId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get batchId => $composableBuilder(
    column: $table.batchId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseQty => $composableBuilder(
    column: $table.baseQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get credit => $composableBuilder(
    column: $table.credit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get declaredCondition => $composableBuilder(
    column: $table.declaredCondition,
    builder: (column) => ColumnOrderings(column),
  );

  $LocalReturnsOrderingComposer get returnId {
    final $LocalReturnsOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.returnId,
      referencedTable: $db.localReturns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalReturnsOrderingComposer(
            $db: $db,
            $table: $db.localReturns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalReturnItemsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalReturnItems> {
  $LocalReturnItemsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get productId =>
      $composableBuilder(column: $table.productId, builder: (column) => column);

  GeneratedColumn<String> get batchId =>
      $composableBuilder(column: $table.batchId, builder: (column) => column);

  GeneratedColumn<int> get baseQty =>
      $composableBuilder(column: $table.baseQty, builder: (column) => column);

  GeneratedColumn<int> get credit =>
      $composableBuilder(column: $table.credit, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get declaredCondition => $composableBuilder(
    column: $table.declaredCondition,
    builder: (column) => column,
  );

  $LocalReturnsAnnotationComposer get returnId {
    final $LocalReturnsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.returnId,
      referencedTable: $db.localReturns,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LocalReturnsAnnotationComposer(
            $db: $db,
            $table: $db.localReturns,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LocalReturnItemsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalReturnItems,
          LocalReturnItem,
          $LocalReturnItemsFilterComposer,
          $LocalReturnItemsOrderingComposer,
          $LocalReturnItemsAnnotationComposer,
          $LocalReturnItemsCreateCompanionBuilder,
          $LocalReturnItemsUpdateCompanionBuilder,
          (LocalReturnItem, $LocalReturnItemsReferences),
          LocalReturnItem,
          PrefetchHooks Function({bool returnId})
        > {
  $LocalReturnItemsTableManager(
    _$RepresentativeDatabase db,
    LocalReturnItems table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalReturnItemsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalReturnItemsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalReturnItemsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> returnId = const Value.absent(),
                Value<String> productId = const Value.absent(),
                Value<String> batchId = const Value.absent(),
                Value<int> baseQty = const Value.absent(),
                Value<int> credit = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String> declaredCondition = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalReturnItemsCompanion(
                id: id,
                returnId: returnId,
                productId: productId,
                batchId: batchId,
                baseQty: baseQty,
                credit: credit,
                reason: reason,
                declaredCondition: declaredCondition,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String returnId,
                required String productId,
                required String batchId,
                required int baseQty,
                required int credit,
                required String reason,
                required String declaredCondition,
                Value<int> rowid = const Value.absent(),
              }) => LocalReturnItemsCompanion.insert(
                id: id,
                returnId: returnId,
                productId: productId,
                batchId: batchId,
                baseQty: baseQty,
                credit: credit,
                reason: reason,
                declaredCondition: declaredCondition,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalReturnItems, LocalReturnItem>(table),
                  $LocalReturnItemsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({returnId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (returnId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.returnId,
                        referencedTable: $LocalReturnItemsReferences
                            ._returnIdTable(db),
                        referencedColumn: $LocalReturnItemsReferences
                            ._returnIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $LocalReturnItemsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalReturnItems,
      LocalReturnItem,
      $LocalReturnItemsFilterComposer,
      $LocalReturnItemsOrderingComposer,
      $LocalReturnItemsAnnotationComposer,
      $LocalReturnItemsCreateCompanionBuilder,
      $LocalReturnItemsUpdateCompanionBuilder,
      (LocalReturnItem, $LocalReturnItemsReferences),
      LocalReturnItem,
      PrefetchHooks Function({bool returnId})
    >;
typedef $LocalExpensesCreateCompanionBuilder = LocalExpensesCompanion Function({
  required String id,
  required String number,
  required String opId,
  required String categoryId,
  required int amount,
  Value<String?> description,
  required int spentAt,
  Value<int> rowid,
});
typedef $LocalExpensesUpdateCompanionBuilder = LocalExpensesCompanion Function({
  Value<String> id,
  Value<String> number,
  Value<String> opId,
  Value<String> categoryId,
  Value<int> amount,
  Value<String?> description,
  Value<int> spentAt,
  Value<int> rowid,
});

class $LocalExpensesFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalExpenses> {
  $LocalExpensesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get spentAt => $composableBuilder(
    column: $table.spentAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalExpensesOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalExpenses> {
  $LocalExpensesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get number => $composableBuilder(
    column: $table.number,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get amount => $composableBuilder(
    column: $table.amount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get spentAt => $composableBuilder(
    column: $table.spentAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalExpensesAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalExpenses> {
  $LocalExpensesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get number =>
      $composableBuilder(column: $table.number, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<int> get spentAt =>
      $composableBuilder(column: $table.spentAt, builder: (column) => column);
}

class $LocalExpensesTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalExpenses,
          LocalExpense,
          $LocalExpensesFilterComposer,
          $LocalExpensesOrderingComposer,
          $LocalExpensesAnnotationComposer,
          $LocalExpensesCreateCompanionBuilder,
          $LocalExpensesUpdateCompanionBuilder,
          (
            LocalExpense,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalExpenses,
              LocalExpense
            >,
          ),
          LocalExpense,
          PrefetchHooks Function()
        > {
  $LocalExpensesTableManager(_$RepresentativeDatabase db, LocalExpenses table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalExpensesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalExpensesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalExpensesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> number = const Value.absent(),
                Value<String> opId = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<int> amount = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<int> spentAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalExpensesCompanion(
                id: id,
                number: number,
                opId: opId,
                categoryId: categoryId,
                amount: amount,
                description: description,
                spentAt: spentAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String number,
                required String opId,
                required String categoryId,
                required int amount,
                Value<String?> description = const Value.absent(),
                required int spentAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalExpensesCompanion.insert(
                id: id,
                number: number,
                opId: opId,
                categoryId: categoryId,
                amount: amount,
                description: description,
                spentAt: spentAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalExpenses, LocalExpense>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalExpenses,
                    LocalExpense
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalExpensesProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalExpenses,
      LocalExpense,
      $LocalExpensesFilterComposer,
      $LocalExpensesOrderingComposer,
      $LocalExpensesAnnotationComposer,
      $LocalExpensesCreateCompanionBuilder,
      $LocalExpensesUpdateCompanionBuilder,
      (
        LocalExpense,
        BaseReferences<_$RepresentativeDatabase, LocalExpenses, LocalExpense>,
      ),
      LocalExpense,
      PrefetchHooks Function()
    >;
typedef $LocalVisitsCreateCompanionBuilder = LocalVisitsCompanion Function({
  required String id,
  Value<String?> opId,
  required String customerId,
  Value<String?> tripId,
  required int checkedInAt,
  Value<int?> checkedOutAt,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<String?> outcome,
  Value<String?> reason,
  Value<String?> note,
  Value<int> rowid,
});
typedef $LocalVisitsUpdateCompanionBuilder = LocalVisitsCompanion Function({
  Value<String> id,
  Value<String?> opId,
  Value<String> customerId,
  Value<String?> tripId,
  Value<int> checkedInAt,
  Value<int?> checkedOutAt,
  Value<double?> latitude,
  Value<double?> longitude,
  Value<String?> outcome,
  Value<String?> reason,
  Value<String?> note,
  Value<int> rowid,
});

class $LocalVisitsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalVisits> {
  $LocalVisitsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get checkedInAt => $composableBuilder(
    column: $table.checkedInAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get checkedOutAt => $composableBuilder(
    column: $table.checkedOutAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalVisitsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalVisits> {
  $LocalVisitsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get checkedInAt => $composableBuilder(
    column: $table.checkedInAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get checkedOutAt => $composableBuilder(
    column: $table.checkedOutAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalVisitsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalVisits> {
  $LocalVisitsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get customerId => $composableBuilder(
    column: $table.customerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<int> get checkedInAt => $composableBuilder(
    column: $table.checkedInAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get checkedOutAt => $composableBuilder(
    column: $table.checkedOutAt,
    builder: (column) => column,
  );

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);
}

class $LocalVisitsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalVisits,
          LocalVisit,
          $LocalVisitsFilterComposer,
          $LocalVisitsOrderingComposer,
          $LocalVisitsAnnotationComposer,
          $LocalVisitsCreateCompanionBuilder,
          $LocalVisitsUpdateCompanionBuilder,
          (
            LocalVisit,
            BaseReferences<_$RepresentativeDatabase, LocalVisits, LocalVisit>,
          ),
          LocalVisit,
          PrefetchHooks Function()
        > {
  $LocalVisitsTableManager(_$RepresentativeDatabase db, LocalVisits table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalVisitsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalVisitsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalVisitsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> opId = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<int> checkedInAt = const Value.absent(),
                Value<int?> checkedOutAt = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> outcome = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVisitsCompanion(
                id: id,
                opId: opId,
                customerId: customerId,
                tripId: tripId,
                checkedInAt: checkedInAt,
                checkedOutAt: checkedOutAt,
                latitude: latitude,
                longitude: longitude,
                outcome: outcome,
                reason: reason,
                note: note,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> opId = const Value.absent(),
                required String customerId,
                Value<String?> tripId = const Value.absent(),
                required int checkedInAt,
                Value<int?> checkedOutAt = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> outcome = const Value.absent(),
                Value<String?> reason = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalVisitsCompanion.insert(
                id: id,
                opId: opId,
                customerId: customerId,
                tripId: tripId,
                checkedInAt: checkedInAt,
                checkedOutAt: checkedOutAt,
                latitude: latitude,
                longitude: longitude,
                outcome: outcome,
                reason: reason,
                note: note,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalVisits, LocalVisit>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalVisits,
                    LocalVisit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalVisitsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalVisits,
      LocalVisit,
      $LocalVisitsFilterComposer,
      $LocalVisitsOrderingComposer,
      $LocalVisitsAnnotationComposer,
      $LocalVisitsCreateCompanionBuilder,
      $LocalVisitsUpdateCompanionBuilder,
      (
        LocalVisit,
        BaseReferences<_$RepresentativeDatabase, LocalVisits, LocalVisit>,
      ),
      LocalVisit,
      PrefetchHooks Function()
    >;
typedef $LocalSettlementsCreateCompanionBuilder =
    LocalSettlementsCompanion Function({
      required String id,
      required String opId,
      required String tripId,
      required int expectedCash,
      required int actualCash,
      required String itemsJson,
      Value<String?> note,
      required int submittedAt,
      Value<int> rowid,
    });
typedef $LocalSettlementsUpdateCompanionBuilder =
    LocalSettlementsCompanion Function({
      Value<String> id,
      Value<String> opId,
      Value<String> tripId,
      Value<int> expectedCash,
      Value<int> actualCash,
      Value<String> itemsJson,
      Value<String?> note,
      Value<int> submittedAt,
      Value<int> rowid,
    });

class $LocalSettlementsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalSettlements> {
  $LocalSettlementsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expectedCash => $composableBuilder(
    column: $table.expectedCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actualCash => $composableBuilder(
    column: $table.actualCash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get submittedAt => $composableBuilder(
    column: $table.submittedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalSettlementsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalSettlements> {
  $LocalSettlementsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expectedCash => $composableBuilder(
    column: $table.expectedCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actualCash => $composableBuilder(
    column: $table.actualCash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemsJson => $composableBuilder(
    column: $table.itemsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get submittedAt => $composableBuilder(
    column: $table.submittedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalSettlementsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalSettlements> {
  $LocalSettlementsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<int> get expectedCash => $composableBuilder(
    column: $table.expectedCash,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actualCash => $composableBuilder(
    column: $table.actualCash,
    builder: (column) => column,
  );

  GeneratedColumn<String> get itemsJson =>
      $composableBuilder(column: $table.itemsJson, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get submittedAt => $composableBuilder(
    column: $table.submittedAt,
    builder: (column) => column,
  );
}

class $LocalSettlementsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalSettlements,
          LocalSettlement,
          $LocalSettlementsFilterComposer,
          $LocalSettlementsOrderingComposer,
          $LocalSettlementsAnnotationComposer,
          $LocalSettlementsCreateCompanionBuilder,
          $LocalSettlementsUpdateCompanionBuilder,
          (
            LocalSettlement,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalSettlements,
              LocalSettlement
            >,
          ),
          LocalSettlement,
          PrefetchHooks Function()
        > {
  $LocalSettlementsTableManager(
    _$RepresentativeDatabase db,
    LocalSettlements table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalSettlementsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalSettlementsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalSettlementsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> opId = const Value.absent(),
                Value<String> tripId = const Value.absent(),
                Value<int> expectedCash = const Value.absent(),
                Value<int> actualCash = const Value.absent(),
                Value<String> itemsJson = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> submittedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalSettlementsCompanion(
                id: id,
                opId: opId,
                tripId: tripId,
                expectedCash: expectedCash,
                actualCash: actualCash,
                itemsJson: itemsJson,
                note: note,
                submittedAt: submittedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String opId,
                required String tripId,
                required int expectedCash,
                required int actualCash,
                required String itemsJson,
                Value<String?> note = const Value.absent(),
                required int submittedAt,
                Value<int> rowid = const Value.absent(),
              }) => LocalSettlementsCompanion.insert(
                id: id,
                opId: opId,
                tripId: tripId,
                expectedCash: expectedCash,
                actualCash: actualCash,
                itemsJson: itemsJson,
                note: note,
                submittedAt: submittedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalSettlements, LocalSettlement>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalSettlements,
                    LocalSettlement
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalSettlementsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalSettlements,
      LocalSettlement,
      $LocalSettlementsFilterComposer,
      $LocalSettlementsOrderingComposer,
      $LocalSettlementsAnnotationComposer,
      $LocalSettlementsCreateCompanionBuilder,
      $LocalSettlementsUpdateCompanionBuilder,
      (
        LocalSettlement,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalSettlements,
          LocalSettlement
        >,
      ),
      LocalSettlement,
      PrefetchHooks Function()
    >;
typedef $SyncOutboxCreateCompanionBuilder = SyncOutboxCompanion Function({
  required String opId,
  required int deviceSeq,
  required String type,
  required int schemaVersion,
  Value<String?> tripId,
  required String payload,
  required String payloadSha256,
  required Uint8List signature,
  required int createdAt,
  required String transferState,
  Value<String?> reviewState,
  Value<String?> reviewReason,
  Value<int> retryCount,
  Value<int?> nextAttemptAt,
  Value<String?> lastError,
  Value<String?> serverEpoch,
  Value<int?> receivedAt,
  Value<int> rowid,
});
typedef $SyncOutboxUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<String> opId,
  Value<int> deviceSeq,
  Value<String> type,
  Value<int> schemaVersion,
  Value<String?> tripId,
  Value<String> payload,
  Value<String> payloadSha256,
  Value<Uint8List> signature,
  Value<int> createdAt,
  Value<String> transferState,
  Value<String?> reviewState,
  Value<String?> reviewReason,
  Value<int> retryCount,
  Value<int?> nextAttemptAt,
  Value<String?> lastError,
  Value<String?> serverEpoch,
  Value<int?> receivedAt,
  Value<int> rowid,
});

class $SyncOutboxFilterComposer
    extends Composer<_$RepresentativeDatabase, SyncOutbox> {
  $SyncOutboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deviceSeq => $composableBuilder(
    column: $table.deviceSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadSha256 => $composableBuilder(
    column: $table.payloadSha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get transferState => $composableBuilder(
    column: $table.transferState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewState => $composableBuilder(
    column: $table.reviewState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverEpoch => $composableBuilder(
    column: $table.serverEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $SyncOutboxOrderingComposer
    extends Composer<_$RepresentativeDatabase, SyncOutbox> {
  $SyncOutboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deviceSeq => $composableBuilder(
    column: $table.deviceSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tripId => $composableBuilder(
    column: $table.tripId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadSha256 => $composableBuilder(
    column: $table.payloadSha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get signature => $composableBuilder(
    column: $table.signature,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get transferState => $composableBuilder(
    column: $table.transferState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewState => $composableBuilder(
    column: $table.reviewState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverEpoch => $composableBuilder(
    column: $table.serverEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SyncOutboxAnnotationComposer
    extends Composer<_$RepresentativeDatabase, SyncOutbox> {
  $SyncOutboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<int> get deviceSeq =>
      $composableBuilder(column: $table.deviceSeq, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get schemaVersion => $composableBuilder(
    column: $table.schemaVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tripId =>
      $composableBuilder(column: $table.tripId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get payloadSha256 => $composableBuilder(
    column: $table.payloadSha256,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get signature =>
      $composableBuilder(column: $table.signature, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get transferState => $composableBuilder(
    column: $table.transferState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewState => $composableBuilder(
    column: $table.reviewState,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reviewReason => $composableBuilder(
    column: $table.reviewReason,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get serverEpoch => $composableBuilder(
    column: $table.serverEpoch,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );
}

class $SyncOutboxTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          SyncOutbox,
          SyncOutboxData,
          $SyncOutboxFilterComposer,
          $SyncOutboxOrderingComposer,
          $SyncOutboxAnnotationComposer,
          $SyncOutboxCreateCompanionBuilder,
          $SyncOutboxUpdateCompanionBuilder,
          (
            SyncOutboxData,
            BaseReferences<
              _$RepresentativeDatabase,
              SyncOutbox,
              SyncOutboxData
            >,
          ),
          SyncOutboxData,
          PrefetchHooks Function()
        > {
  $SyncOutboxTableManager(_$RepresentativeDatabase db, SyncOutbox table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncOutboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncOutboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncOutboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> opId = const Value.absent(),
                Value<int> deviceSeq = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<int> schemaVersion = const Value.absent(),
                Value<String?> tripId = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<String> payloadSha256 = const Value.absent(),
                Value<Uint8List> signature = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<String> transferState = const Value.absent(),
                Value<String?> reviewState = const Value.absent(),
                Value<String?> reviewReason = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<int?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> serverEpoch = const Value.absent(),
                Value<int?> receivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion(
                opId: opId,
                deviceSeq: deviceSeq,
                type: type,
                schemaVersion: schemaVersion,
                tripId: tripId,
                payload: payload,
                payloadSha256: payloadSha256,
                signature: signature,
                createdAt: createdAt,
                transferState: transferState,
                reviewState: reviewState,
                reviewReason: reviewReason,
                retryCount: retryCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                serverEpoch: serverEpoch,
                receivedAt: receivedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String opId,
                required int deviceSeq,
                required String type,
                required int schemaVersion,
                Value<String?> tripId = const Value.absent(),
                required String payload,
                required String payloadSha256,
                required Uint8List signature,
                required int createdAt,
                required String transferState,
                Value<String?> reviewState = const Value.absent(),
                Value<String?> reviewReason = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<int?> nextAttemptAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> serverEpoch = const Value.absent(),
                Value<int?> receivedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                opId: opId,
                deviceSeq: deviceSeq,
                type: type,
                schemaVersion: schemaVersion,
                tripId: tripId,
                payload: payload,
                payloadSha256: payloadSha256,
                signature: signature,
                createdAt: createdAt,
                transferState: transferState,
                reviewState: reviewState,
                reviewReason: reviewReason,
                retryCount: retryCount,
                nextAttemptAt: nextAttemptAt,
                lastError: lastError,
                serverEpoch: serverEpoch,
                receivedAt: receivedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SyncOutbox, SyncOutboxData>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    SyncOutbox,
                    SyncOutboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncOutboxProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      SyncOutbox,
      SyncOutboxData,
      $SyncOutboxFilterComposer,
      $SyncOutboxOrderingComposer,
      $SyncOutboxAnnotationComposer,
      $SyncOutboxCreateCompanionBuilder,
      $SyncOutboxUpdateCompanionBuilder,
      (
        SyncOutboxData,
        BaseReferences<_$RepresentativeDatabase, SyncOutbox, SyncOutboxData>,
      ),
      SyncOutboxData,
      PrefetchHooks Function()
    >;
typedef $SyncInboxCreateCompanionBuilder = SyncInboxCompanion Function({
  required String serverEpoch,
  required int changeSeq,
  required String entity,
  required String entityId,
  required String action,
  Value<String?> data,
  Value<int?> appliedAt,
  Value<int> rowid,
});
typedef $SyncInboxUpdateCompanionBuilder = SyncInboxCompanion Function({
  Value<String> serverEpoch,
  Value<int> changeSeq,
  Value<String> entity,
  Value<String> entityId,
  Value<String> action,
  Value<String?> data,
  Value<int?> appliedAt,
  Value<int> rowid,
});

class $SyncInboxFilterComposer
    extends Composer<_$RepresentativeDatabase, SyncInbox> {
  $SyncInboxFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get serverEpoch => $composableBuilder(
    column: $table.serverEpoch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get changeSeq => $composableBuilder(
    column: $table.changeSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $SyncInboxOrderingComposer
    extends Composer<_$RepresentativeDatabase, SyncInbox> {
  $SyncInboxOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get serverEpoch => $composableBuilder(
    column: $table.serverEpoch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get changeSeq => $composableBuilder(
    column: $table.changeSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entity => $composableBuilder(
    column: $table.entity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get data => $composableBuilder(
    column: $table.data,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get appliedAt => $composableBuilder(
    column: $table.appliedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SyncInboxAnnotationComposer
    extends Composer<_$RepresentativeDatabase, SyncInbox> {
  $SyncInboxAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get serverEpoch => $composableBuilder(
    column: $table.serverEpoch,
    builder: (column) => column,
  );

  GeneratedColumn<int> get changeSeq =>
      $composableBuilder(column: $table.changeSeq, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<int> get appliedAt =>
      $composableBuilder(column: $table.appliedAt, builder: (column) => column);
}

class $SyncInboxTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          SyncInbox,
          SyncInboxData,
          $SyncInboxFilterComposer,
          $SyncInboxOrderingComposer,
          $SyncInboxAnnotationComposer,
          $SyncInboxCreateCompanionBuilder,
          $SyncInboxUpdateCompanionBuilder,
          (
            SyncInboxData,
            BaseReferences<_$RepresentativeDatabase, SyncInbox, SyncInboxData>,
          ),
          SyncInboxData,
          PrefetchHooks Function()
        > {
  $SyncInboxTableManager(_$RepresentativeDatabase db, SyncInbox table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncInboxFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncInboxOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncInboxAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> serverEpoch = const Value.absent(),
                Value<int> changeSeq = const Value.absent(),
                Value<String> entity = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String?> data = const Value.absent(),
                Value<int?> appliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncInboxCompanion(
                serverEpoch: serverEpoch,
                changeSeq: changeSeq,
                entity: entity,
                entityId: entityId,
                action: action,
                data: data,
                appliedAt: appliedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String serverEpoch,
                required int changeSeq,
                required String entity,
                required String entityId,
                required String action,
                Value<String?> data = const Value.absent(),
                Value<int?> appliedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncInboxCompanion.insert(
                serverEpoch: serverEpoch,
                changeSeq: changeSeq,
                entity: entity,
                entityId: entityId,
                action: action,
                data: data,
                appliedAt: appliedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SyncInbox, SyncInboxData>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    SyncInbox,
                    SyncInboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncInboxProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      SyncInbox,
      SyncInboxData,
      $SyncInboxFilterComposer,
      $SyncInboxOrderingComposer,
      $SyncInboxAnnotationComposer,
      $SyncInboxCreateCompanionBuilder,
      $SyncInboxUpdateCompanionBuilder,
      (
        SyncInboxData,
        BaseReferences<_$RepresentativeDatabase, SyncInbox, SyncInboxData>,
      ),
      SyncInboxData,
      PrefetchHooks Function()
    >;
typedef $SyncHistoryCreateCompanionBuilder = SyncHistoryCompanion Function({
  required String id,
  required int startedAt,
  Value<int?> finishedAt,
  Value<int> uploaded,
  Value<int> downloaded,
  Value<String?> error,
  Value<int> rowid,
});
typedef $SyncHistoryUpdateCompanionBuilder = SyncHistoryCompanion Function({
  Value<String> id,
  Value<int> startedAt,
  Value<int?> finishedAt,
  Value<int> uploaded,
  Value<int> downloaded,
  Value<String?> error,
  Value<int> rowid,
});

class $SyncHistoryFilterComposer
    extends Composer<_$RepresentativeDatabase, SyncHistory> {
  $SyncHistoryFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );
}

class $SyncHistoryOrderingComposer
    extends Composer<_$RepresentativeDatabase, SyncHistory> {
  $SyncHistoryOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uploaded => $composableBuilder(
    column: $table.uploaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );
}

class $SyncHistoryAnnotationComposer
    extends Composer<_$RepresentativeDatabase, SyncHistory> {
  $SyncHistoryAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get finishedAt => $composableBuilder(
    column: $table.finishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);

  GeneratedColumn<int> get downloaded => $composableBuilder(
    column: $table.downloaded,
    builder: (column) => column,
  );

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);
}

class $SyncHistoryTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          SyncHistory,
          SyncHistoryData,
          $SyncHistoryFilterComposer,
          $SyncHistoryOrderingComposer,
          $SyncHistoryAnnotationComposer,
          $SyncHistoryCreateCompanionBuilder,
          $SyncHistoryUpdateCompanionBuilder,
          (
            SyncHistoryData,
            BaseReferences<
              _$RepresentativeDatabase,
              SyncHistory,
              SyncHistoryData
            >,
          ),
          SyncHistoryData,
          PrefetchHooks Function()
        > {
  $SyncHistoryTableManager(_$RepresentativeDatabase db, SyncHistory table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $SyncHistoryFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $SyncHistoryOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $SyncHistoryAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<int> uploaded = const Value.absent(),
                Value<int> downloaded = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncHistoryCompanion(
                id: id,
                startedAt: startedAt,
                finishedAt: finishedAt,
                uploaded: uploaded,
                downloaded: downloaded,
                error: error,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required int startedAt,
                Value<int?> finishedAt = const Value.absent(),
                Value<int> uploaded = const Value.absent(),
                Value<int> downloaded = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncHistoryCompanion.insert(
                id: id,
                startedAt: startedAt,
                finishedAt: finishedAt,
                uploaded: uploaded,
                downloaded: downloaded,
                error: error,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<SyncHistory, SyncHistoryData>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    SyncHistory,
                    SyncHistoryData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $SyncHistoryProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      SyncHistory,
      SyncHistoryData,
      $SyncHistoryFilterComposer,
      $SyncHistoryOrderingComposer,
      $SyncHistoryAnnotationComposer,
      $SyncHistoryCreateCompanionBuilder,
      $SyncHistoryUpdateCompanionBuilder,
      (
        SyncHistoryData,
        BaseReferences<_$RepresentativeDatabase, SyncHistory, SyncHistoryData>,
      ),
      SyncHistoryData,
      PrefetchHooks Function()
    >;
typedef $LocalAttachmentsCreateCompanionBuilder =
    LocalAttachmentsCompanion Function({
      required String id,
      required String opId,
      required String kind,
      required String path,
      required String sha256,
      required int sizeBytes,
      Value<int> uploadedBytes,
      required String state,
      Value<int> rowid,
    });
typedef $LocalAttachmentsUpdateCompanionBuilder =
    LocalAttachmentsCompanion Function({
      Value<String> id,
      Value<String> opId,
      Value<String> kind,
      Value<String> path,
      Value<String> sha256,
      Value<int> sizeBytes,
      Value<int> uploadedBytes,
      Value<String> state,
      Value<int> rowid,
    });

class $LocalAttachmentsFilterComposer
    extends Composer<_$RepresentativeDatabase, LocalAttachments> {
  $LocalAttachmentsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uploadedBytes => $composableBuilder(
    column: $table.uploadedBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );
}

class $LocalAttachmentsOrderingComposer
    extends Composer<_$RepresentativeDatabase, LocalAttachments> {
  $LocalAttachmentsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opId => $composableBuilder(
    column: $table.opId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sha256 => $composableBuilder(
    column: $table.sha256,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sizeBytes => $composableBuilder(
    column: $table.sizeBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uploadedBytes => $composableBuilder(
    column: $table.uploadedBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );
}

class $LocalAttachmentsAnnotationComposer
    extends Composer<_$RepresentativeDatabase, LocalAttachments> {
  $LocalAttachmentsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get opId =>
      $composableBuilder(column: $table.opId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get sha256 =>
      $composableBuilder(column: $table.sha256, builder: (column) => column);

  GeneratedColumn<int> get sizeBytes =>
      $composableBuilder(column: $table.sizeBytes, builder: (column) => column);

  GeneratedColumn<int> get uploadedBytes => $composableBuilder(
    column: $table.uploadedBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);
}

class $LocalAttachmentsTableManager
    extends
        RootTableManager<
          _$RepresentativeDatabase,
          LocalAttachments,
          LocalAttachment,
          $LocalAttachmentsFilterComposer,
          $LocalAttachmentsOrderingComposer,
          $LocalAttachmentsAnnotationComposer,
          $LocalAttachmentsCreateCompanionBuilder,
          $LocalAttachmentsUpdateCompanionBuilder,
          (
            LocalAttachment,
            BaseReferences<
              _$RepresentativeDatabase,
              LocalAttachments,
              LocalAttachment
            >,
          ),
          LocalAttachment,
          PrefetchHooks Function()
        > {
  $LocalAttachmentsTableManager(
    _$RepresentativeDatabase db,
    LocalAttachments table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LocalAttachmentsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LocalAttachmentsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LocalAttachmentsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> opId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> sha256 = const Value.absent(),
                Value<int> sizeBytes = const Value.absent(),
                Value<int> uploadedBytes = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocalAttachmentsCompanion(
                id: id,
                opId: opId,
                kind: kind,
                path: path,
                sha256: sha256,
                sizeBytes: sizeBytes,
                uploadedBytes: uploadedBytes,
                state: state,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String opId,
                required String kind,
                required String path,
                required String sha256,
                required int sizeBytes,
                Value<int> uploadedBytes = const Value.absent(),
                required String state,
                Value<int> rowid = const Value.absent(),
              }) => LocalAttachmentsCompanion.insert(
                id: id,
                opId: opId,
                kind: kind,
                path: path,
                sha256: sha256,
                sizeBytes: sizeBytes,
                uploadedBytes: uploadedBytes,
                state: state,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<LocalAttachments, LocalAttachment>(table),
                  BaseReferences<
                    _$RepresentativeDatabase,
                    LocalAttachments,
                    LocalAttachment
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $LocalAttachmentsProcessedTableManager =
    ProcessedTableManager<
      _$RepresentativeDatabase,
      LocalAttachments,
      LocalAttachment,
      $LocalAttachmentsFilterComposer,
      $LocalAttachmentsOrderingComposer,
      $LocalAttachmentsAnnotationComposer,
      $LocalAttachmentsCreateCompanionBuilder,
      $LocalAttachmentsUpdateCompanionBuilder,
      (
        LocalAttachment,
        BaseReferences<
          _$RepresentativeDatabase,
          LocalAttachments,
          LocalAttachment
        >,
      ),
      LocalAttachment,
      PrefetchHooks Function()
    >;

class $RepresentativeDatabaseManager {
  final _$RepresentativeDatabase _db;
  $RepresentativeDatabaseManager(this._db);
  $LocalUserTableManager get localUser =>
      $LocalUserTableManager(_db, _db.localUser);
  $LocalSettingsTableManager get localSettings =>
      $LocalSettingsTableManager(_db, _db.localSettings);
  $LocalCategoriesTableManager get localCategories =>
      $LocalCategoriesTableManager(_db, _db.localCategories);
  $LocalUnitsTableManager get localUnits =>
      $LocalUnitsTableManager(_db, _db.localUnits);
  $LocalProductsTableManager get localProducts =>
      $LocalProductsTableManager(_db, _db.localProducts);
  $LocalProductUnitsTableManager get localProductUnits =>
      $LocalProductUnitsTableManager(_db, _db.localProductUnits);
  $LocalBatchesTableManager get localBatches =>
      $LocalBatchesTableManager(_db, _db.localBatches);
  $LocalPricesTableManager get localPrices =>
      $LocalPricesTableManager(_db, _db.localPrices);
  $LocalPromotionsTableManager get localPromotions =>
      $LocalPromotionsTableManager(_db, _db.localPromotions);
  $LocalCustomersTableManager get localCustomers =>
      $LocalCustomersTableManager(_db, _db.localCustomers);
  $LocalCustomerBalancesTableManager get localCustomerBalances =>
      $LocalCustomerBalancesTableManager(_db, _db.localCustomerBalances);
  $LocalCustomerHistoryTableManager get localCustomerHistory =>
      $LocalCustomerHistoryTableManager(_db, _db.localCustomerHistory);
  $LocalExpenseCategoriesTableManager get localExpenseCategories =>
      $LocalExpenseCategoriesTableManager(_db, _db.localExpenseCategories);
  $LocalRoutesTableManager get localRoutes =>
      $LocalRoutesTableManager(_db, _db.localRoutes);
  $LocalRouteCustomersTableManager get localRouteCustomers =>
      $LocalRouteCustomersTableManager(_db, _db.localRouteCustomers);
  $LocalTripsTableManager get localTrips =>
      $LocalTripsTableManager(_db, _db.localTrips);
  $LocalDispatchOrdersTableManager get localDispatchOrders =>
      $LocalDispatchOrdersTableManager(_db, _db.localDispatchOrders);
  $LocalInventoryMovementsTableManager get localInventoryMovements =>
      $LocalInventoryMovementsTableManager(_db, _db.localInventoryMovements);
  $LocalStockTableManager get localStock =>
      $LocalStockTableManager(_db, _db.localStock);
  $LocalInvoicesTableManager get localInvoices =>
      $LocalInvoicesTableManager(_db, _db.localInvoices);
  $LocalInvoiceItemsTableManager get localInvoiceItems =>
      $LocalInvoiceItemsTableManager(_db, _db.localInvoiceItems);
  $LocalCollectionsTableManager get localCollections =>
      $LocalCollectionsTableManager(_db, _db.localCollections);
  $LocalReturnsTableManager get localReturns =>
      $LocalReturnsTableManager(_db, _db.localReturns);
  $LocalReturnItemsTableManager get localReturnItems =>
      $LocalReturnItemsTableManager(_db, _db.localReturnItems);
  $LocalExpensesTableManager get localExpenses =>
      $LocalExpensesTableManager(_db, _db.localExpenses);
  $LocalVisitsTableManager get localVisits =>
      $LocalVisitsTableManager(_db, _db.localVisits);
  $LocalSettlementsTableManager get localSettlements =>
      $LocalSettlementsTableManager(_db, _db.localSettlements);
  $SyncOutboxTableManager get syncOutbox =>
      $SyncOutboxTableManager(_db, _db.syncOutbox);
  $SyncInboxTableManager get syncInbox =>
      $SyncInboxTableManager(_db, _db.syncInbox);
  $SyncHistoryTableManager get syncHistory =>
      $SyncHistoryTableManager(_db, _db.syncHistory);
  $LocalAttachmentsTableManager get localAttachments =>
      $LocalAttachmentsTableManager(_db, _db.localAttachments);
}
