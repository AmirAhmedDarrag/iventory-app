// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class AdminUsers extends Table with TableInfo<AdminUsers, AdminUser> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AdminUsers(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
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
  static const VerificationMeta _passwordHashMeta = const VerificationMeta(
    'passwordHash',
  );
  late final GeneratedColumn<String> passwordHash = GeneratedColumn<String>(
    'password_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _failedAttemptsMeta = const VerificationMeta(
    'failedAttempts',
  );
  late final GeneratedColumn<int> failedAttempts = GeneratedColumn<int>(
    'failed_attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 0',
    defaultValue: const CustomExpression('0'),
  );
  static const VerificationMeta _lockedUntilMeta = const VerificationMeta(
    'lockedUntil',
  );
  late final GeneratedColumn<int> lockedUntil = GeneratedColumn<int>(
    'locked_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    displayName,
    passwordHash,
    failedAttempts,
    lockedUntil,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'admin_users';
  @override
  VerificationContext validateIntegrity(
    Insertable<AdminUser> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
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
    if (data.containsKey('password_hash')) {
      context.handle(
        _passwordHashMeta,
        passwordHash.isAcceptableOrUnknown(
          data['password_hash']!,
          _passwordHashMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_passwordHashMeta);
    }
    if (data.containsKey('failed_attempts')) {
      context.handle(
        _failedAttemptsMeta,
        failedAttempts.isAcceptableOrUnknown(
          data['failed_attempts']!,
          _failedAttemptsMeta,
        ),
      );
    }
    if (data.containsKey('locked_until')) {
      context.handle(
        _lockedUntilMeta,
        lockedUntil.isAcceptableOrUnknown(
          data['locked_until']!,
          _lockedUntilMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AdminUser map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AdminUser(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      passwordHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}password_hash'],
      )!,
      failedAttempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_attempts'],
      )!,
      lockedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}locked_until'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  AdminUsers createAlias(String alias) {
    return AdminUsers(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class AdminUser extends DataClass implements Insertable<AdminUser> {
  final String id;
  final String displayName;
  final String passwordHash;
  final int failedAttempts;
  final int? lockedUntil;
  final int createdAt;
  const AdminUser({
    required this.id,
    required this.displayName,
    required this.passwordHash,
    required this.failedAttempts,
    this.lockedUntil,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['display_name'] = Variable<String>(displayName);
    map['password_hash'] = Variable<String>(passwordHash);
    map['failed_attempts'] = Variable<int>(failedAttempts);
    if (!nullToAbsent || lockedUntil != null) {
      map['locked_until'] = Variable<int>(lockedUntil);
    }
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }

  AdminUsersCompanion toCompanion(bool nullToAbsent) {
    return AdminUsersCompanion(
      id: Value(id),
      displayName: Value(displayName),
      passwordHash: Value(passwordHash),
      failedAttempts: Value(failedAttempts),
      lockedUntil: lockedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(lockedUntil),
      createdAt: Value(createdAt),
    );
  }

  factory AdminUser.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AdminUser(
      id: serializer.fromJson<String>(json['id']),
      displayName: serializer.fromJson<String>(json['display_name']),
      passwordHash: serializer.fromJson<String>(json['password_hash']),
      failedAttempts: serializer.fromJson<int>(json['failed_attempts']),
      lockedUntil: serializer.fromJson<int?>(json['locked_until']),
      createdAt: serializer.fromJson<int>(json['created_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'display_name': serializer.toJson<String>(displayName),
      'password_hash': serializer.toJson<String>(passwordHash),
      'failed_attempts': serializer.toJson<int>(failedAttempts),
      'locked_until': serializer.toJson<int?>(lockedUntil),
      'created_at': serializer.toJson<int>(createdAt),
    };
  }

  AdminUser copyWith({
    String? id,
    String? displayName,
    String? passwordHash,
    int? failedAttempts,
    Value<int?> lockedUntil = const Value.absent(),
    int? createdAt,
  }) => AdminUser(
    id: id ?? this.id,
    displayName: displayName ?? this.displayName,
    passwordHash: passwordHash ?? this.passwordHash,
    failedAttempts: failedAttempts ?? this.failedAttempts,
    lockedUntil: lockedUntil.present ? lockedUntil.value : this.lockedUntil,
    createdAt: createdAt ?? this.createdAt,
  );
  AdminUser copyWithCompanion(AdminUsersCompanion data) {
    return AdminUser(
      id: data.id.present ? data.id.value : this.id,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      passwordHash: data.passwordHash.present
          ? data.passwordHash.value
          : this.passwordHash,
      failedAttempts: data.failedAttempts.present
          ? data.failedAttempts.value
          : this.failedAttempts,
      lockedUntil: data.lockedUntil.present
          ? data.lockedUntil.value
          : this.lockedUntil,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AdminUser(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('passwordHash: $passwordHash, ')
          ..write('failedAttempts: $failedAttempts, ')
          ..write('lockedUntil: $lockedUntil, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    displayName,
    passwordHash,
    failedAttempts,
    lockedUntil,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AdminUser &&
          other.id == this.id &&
          other.displayName == this.displayName &&
          other.passwordHash == this.passwordHash &&
          other.failedAttempts == this.failedAttempts &&
          other.lockedUntil == this.lockedUntil &&
          other.createdAt == this.createdAt);
}

class AdminUsersCompanion extends UpdateCompanion<AdminUser> {
  final Value<String> id;
  final Value<String> displayName;
  final Value<String> passwordHash;
  final Value<int> failedAttempts;
  final Value<int?> lockedUntil;
  final Value<int> createdAt;
  final Value<int> rowid;
  const AdminUsersCompanion({
    this.id = const Value.absent(),
    this.displayName = const Value.absent(),
    this.passwordHash = const Value.absent(),
    this.failedAttempts = const Value.absent(),
    this.lockedUntil = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AdminUsersCompanion.insert({
    required String id,
    required String displayName,
    required String passwordHash,
    this.failedAttempts = const Value.absent(),
    this.lockedUntil = const Value.absent(),
    required int createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       displayName = Value(displayName),
       passwordHash = Value(passwordHash),
       createdAt = Value(createdAt);
  static Insertable<AdminUser> custom({
    Expression<String>? id,
    Expression<String>? displayName,
    Expression<String>? passwordHash,
    Expression<int>? failedAttempts,
    Expression<int>? lockedUntil,
    Expression<int>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (displayName != null) 'display_name': displayName,
      if (passwordHash != null) 'password_hash': passwordHash,
      if (failedAttempts != null) 'failed_attempts': failedAttempts,
      if (lockedUntil != null) 'locked_until': lockedUntil,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AdminUsersCompanion copyWith({
    Value<String>? id,
    Value<String>? displayName,
    Value<String>? passwordHash,
    Value<int>? failedAttempts,
    Value<int?>? lockedUntil,
    Value<int>? createdAt,
    Value<int>? rowid,
  }) {
    return AdminUsersCompanion(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      passwordHash: passwordHash ?? this.passwordHash,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (passwordHash.present) {
      map['password_hash'] = Variable<String>(passwordHash.value);
    }
    if (failedAttempts.present) {
      map['failed_attempts'] = Variable<int>(failedAttempts.value);
    }
    if (lockedUntil.present) {
      map['locked_until'] = Variable<int>(lockedUntil.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AdminUsersCompanion(')
          ..write('id: $id, ')
          ..write('displayName: $displayName, ')
          ..write('passwordHash: $passwordHash, ')
          ..write('failedAttempts: $failedAttempts, ')
          ..write('lockedUntil: $lockedUntil, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Customers extends Table with TableInfo<Customers, Customer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Customers(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _businessNameMeta = const VerificationMeta(
    'businessName',
  );
  late final GeneratedColumn<String> businessName = GeneratedColumn<String>(
    'business_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _contactPersonMeta = const VerificationMeta(
    'contactPerson',
  );
  late final GeneratedColumn<String> contactPerson = GeneratedColumn<String>(
    'contact_person',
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
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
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
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (status IN (\'prospect\', \'active\', \'suspended\', \'closed\'))',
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
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    businessName,
    contactPerson,
    phone,
    email,
    address,
    notes,
    status,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Customer> instance, {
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
    if (data.containsKey('business_name')) {
      context.handle(
        _businessNameMeta,
        businessName.isAcceptableOrUnknown(
          data['business_name']!,
          _businessNameMeta,
        ),
      );
    }
    if (data.containsKey('contact_person')) {
      context.handle(
        _contactPersonMeta,
        contactPerson.isAcceptableOrUnknown(
          data['contact_person']!,
          _contactPersonMeta,
        ),
      );
    }
    if (data.containsKey('phone')) {
      context.handle(
        _phoneMeta,
        phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Customer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Customer(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      businessName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}business_name'],
      ),
      contactPerson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}contact_person'],
      ),
      phone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}phone'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  Customers createAlias(String alias) {
    return Customers(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class Customer extends DataClass implements Insertable<Customer> {
  final String id;
  final String name;
  final String? businessName;
  final String? contactPerson;
  final String? phone;
  final String? email;
  final String? address;
  final String? notes;
  final String status;
  final int createdAt;
  final int updatedAt;
  const Customer({
    required this.id,
    required this.name,
    this.businessName,
    this.contactPerson,
    this.phone,
    this.email,
    this.address,
    this.notes,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || businessName != null) {
      map['business_name'] = Variable<String>(businessName);
    }
    if (!nullToAbsent || contactPerson != null) {
      map['contact_person'] = Variable<String>(contactPerson);
    }
    if (!nullToAbsent || phone != null) {
      map['phone'] = Variable<String>(phone);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['status'] = Variable<String>(status);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  CustomersCompanion toCompanion(bool nullToAbsent) {
    return CustomersCompanion(
      id: Value(id),
      name: Value(name),
      businessName: businessName == null && nullToAbsent
          ? const Value.absent()
          : Value(businessName),
      contactPerson: contactPerson == null && nullToAbsent
          ? const Value.absent()
          : Value(contactPerson),
      phone: phone == null && nullToAbsent
          ? const Value.absent()
          : Value(phone),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      status: Value(status),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory Customer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Customer(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      businessName: serializer.fromJson<String?>(json['business_name']),
      contactPerson: serializer.fromJson<String?>(json['contact_person']),
      phone: serializer.fromJson<String?>(json['phone']),
      email: serializer.fromJson<String?>(json['email']),
      address: serializer.fromJson<String?>(json['address']),
      notes: serializer.fromJson<String?>(json['notes']),
      status: serializer.fromJson<String>(json['status']),
      createdAt: serializer.fromJson<int>(json['created_at']),
      updatedAt: serializer.fromJson<int>(json['updated_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'business_name': serializer.toJson<String?>(businessName),
      'contact_person': serializer.toJson<String?>(contactPerson),
      'phone': serializer.toJson<String?>(phone),
      'email': serializer.toJson<String?>(email),
      'address': serializer.toJson<String?>(address),
      'notes': serializer.toJson<String?>(notes),
      'status': serializer.toJson<String>(status),
      'created_at': serializer.toJson<int>(createdAt),
      'updated_at': serializer.toJson<int>(updatedAt),
    };
  }

  Customer copyWith({
    String? id,
    String? name,
    Value<String?> businessName = const Value.absent(),
    Value<String?> contactPerson = const Value.absent(),
    Value<String?> phone = const Value.absent(),
    Value<String?> email = const Value.absent(),
    Value<String?> address = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    String? status,
    int? createdAt,
    int? updatedAt,
  }) => Customer(
    id: id ?? this.id,
    name: name ?? this.name,
    businessName: businessName.present ? businessName.value : this.businessName,
    contactPerson: contactPerson.present
        ? contactPerson.value
        : this.contactPerson,
    phone: phone.present ? phone.value : this.phone,
    email: email.present ? email.value : this.email,
    address: address.present ? address.value : this.address,
    notes: notes.present ? notes.value : this.notes,
    status: status ?? this.status,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Customer copyWithCompanion(CustomersCompanion data) {
    return Customer(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      businessName: data.businessName.present
          ? data.businessName.value
          : this.businessName,
      contactPerson: data.contactPerson.present
          ? data.contactPerson.value
          : this.contactPerson,
      phone: data.phone.present ? data.phone.value : this.phone,
      email: data.email.present ? data.email.value : this.email,
      address: data.address.present ? data.address.value : this.address,
      notes: data.notes.present ? data.notes.value : this.notes,
      status: data.status.present ? data.status.value : this.status,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Customer(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('businessName: $businessName, ')
          ..write('contactPerson: $contactPerson, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('address: $address, ')
          ..write('notes: $notes, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    businessName,
    contactPerson,
    phone,
    email,
    address,
    notes,
    status,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Customer &&
          other.id == this.id &&
          other.name == this.name &&
          other.businessName == this.businessName &&
          other.contactPerson == this.contactPerson &&
          other.phone == this.phone &&
          other.email == this.email &&
          other.address == this.address &&
          other.notes == this.notes &&
          other.status == this.status &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class CustomersCompanion extends UpdateCompanion<Customer> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> businessName;
  final Value<String?> contactPerson;
  final Value<String?> phone;
  final Value<String?> email;
  final Value<String?> address;
  final Value<String?> notes;
  final Value<String> status;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const CustomersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.businessName = const Value.absent(),
    this.contactPerson = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.address = const Value.absent(),
    this.notes = const Value.absent(),
    this.status = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomersCompanion.insert({
    required String id,
    required String name,
    this.businessName = const Value.absent(),
    this.contactPerson = const Value.absent(),
    this.phone = const Value.absent(),
    this.email = const Value.absent(),
    this.address = const Value.absent(),
    this.notes = const Value.absent(),
    required String status,
    required int createdAt,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       status = Value(status),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<Customer> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? businessName,
    Expression<String>? contactPerson,
    Expression<String>? phone,
    Expression<String>? email,
    Expression<String>? address,
    Expression<String>? notes,
    Expression<String>? status,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (businessName != null) 'business_name': businessName,
      if (contactPerson != null) 'contact_person': contactPerson,
      if (phone != null) 'phone': phone,
      if (email != null) 'email': email,
      if (address != null) 'address': address,
      if (notes != null) 'notes': notes,
      if (status != null) 'status': status,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? businessName,
    Value<String?>? contactPerson,
    Value<String?>? phone,
    Value<String?>? email,
    Value<String?>? address,
    Value<String?>? notes,
    Value<String>? status,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return CustomersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      businessName: businessName ?? this.businessName,
      contactPerson: contactPerson ?? this.contactPerson,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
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
    if (businessName.present) {
      map['business_name'] = Variable<String>(businessName.value);
    }
    if (contactPerson.present) {
      map['contact_person'] = Variable<String>(contactPerson.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('businessName: $businessName, ')
          ..write('contactPerson: $contactPerson, ')
          ..write('phone: $phone, ')
          ..write('email: $email, ')
          ..write('address: $address, ')
          ..write('notes: $notes, ')
          ..write('status: $status, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class ActivationRequests extends Table
    with TableInfo<ActivationRequests, RequestRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  ActivationRequests(this.attachedDatabase, [this._alias]);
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
    $customConstraints: 'NOT NULL REFERENCES customers(id)',
  );
  static const VerificationMeta _installIdMeta = const VerificationMeta(
    'installId',
  );
  late final GeneratedColumn<String> installId = GeneratedColumn<String>(
    'install_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _rawMeta = const VerificationMeta('raw');
  late final GeneratedColumn<String> raw = GeneratedColumn<String>(
    'raw',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _businessNameMeta = const VerificationMeta(
    'businessName',
  );
  late final GeneratedColumn<String> businessName = GeneratedColumn<String>(
    'business_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _appVersionMeta = const VerificationMeta(
    'appVersion',
  );
  late final GeneratedColumn<String> appVersion = GeneratedColumn<String>(
    'app_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _requestedAtMeta = const VerificationMeta(
    'requestedAt',
  );
  late final GeneratedColumn<int> requestedAt = GeneratedColumn<int>(
    'requested_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _importedAtMeta = const VerificationMeta(
    'importedAt',
  );
  late final GeneratedColumn<int> importedAt = GeneratedColumn<int>(
    'imported_at',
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
    $customConstraints: 'NOT NULL CHECK (status IN (\'new\', \'used\'))',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    customerId,
    installId,
    raw,
    businessName,
    appVersion,
    platform,
    requestedAt,
    importedAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'activation_requests';
  @override
  VerificationContext validateIntegrity(
    Insertable<RequestRow> instance, {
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
    if (data.containsKey('install_id')) {
      context.handle(
        _installIdMeta,
        installId.isAcceptableOrUnknown(data['install_id']!, _installIdMeta),
      );
    } else if (isInserting) {
      context.missing(_installIdMeta);
    }
    if (data.containsKey('raw')) {
      context.handle(
        _rawMeta,
        raw.isAcceptableOrUnknown(data['raw']!, _rawMeta),
      );
    } else if (isInserting) {
      context.missing(_rawMeta);
    }
    if (data.containsKey('business_name')) {
      context.handle(
        _businessNameMeta,
        businessName.isAcceptableOrUnknown(
          data['business_name']!,
          _businessNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_businessNameMeta);
    }
    if (data.containsKey('app_version')) {
      context.handle(
        _appVersionMeta,
        appVersion.isAcceptableOrUnknown(data['app_version']!, _appVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_appVersionMeta);
    }
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    } else if (isInserting) {
      context.missing(_platformMeta);
    }
    if (data.containsKey('requested_at')) {
      context.handle(
        _requestedAtMeta,
        requestedAt.isAcceptableOrUnknown(
          data['requested_at']!,
          _requestedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_requestedAtMeta);
    }
    if (data.containsKey('imported_at')) {
      context.handle(
        _importedAtMeta,
        importedAt.isAcceptableOrUnknown(data['imported_at']!, _importedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_importedAtMeta);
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
  RequestRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RequestRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      installId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}install_id'],
      )!,
      raw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw'],
      )!,
      businessName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}business_name'],
      )!,
      appVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_version'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      requestedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}requested_at'],
      )!,
      importedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}imported_at'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  ActivationRequests createAlias(String alias) {
    return ActivationRequests(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class RequestRow extends DataClass implements Insertable<RequestRow> {
  final String id;
  final String customerId;
  final String installId;
  final String raw;
  final String businessName;
  final String appVersion;
  final String platform;
  final int requestedAt;
  final int importedAt;
  final String status;
  const RequestRow({
    required this.id,
    required this.customerId,
    required this.installId,
    required this.raw,
    required this.businessName,
    required this.appVersion,
    required this.platform,
    required this.requestedAt,
    required this.importedAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['customer_id'] = Variable<String>(customerId);
    map['install_id'] = Variable<String>(installId);
    map['raw'] = Variable<String>(raw);
    map['business_name'] = Variable<String>(businessName);
    map['app_version'] = Variable<String>(appVersion);
    map['platform'] = Variable<String>(platform);
    map['requested_at'] = Variable<int>(requestedAt);
    map['imported_at'] = Variable<int>(importedAt);
    map['status'] = Variable<String>(status);
    return map;
  }

  ActivationRequestsCompanion toCompanion(bool nullToAbsent) {
    return ActivationRequestsCompanion(
      id: Value(id),
      customerId: Value(customerId),
      installId: Value(installId),
      raw: Value(raw),
      businessName: Value(businessName),
      appVersion: Value(appVersion),
      platform: Value(platform),
      requestedAt: Value(requestedAt),
      importedAt: Value(importedAt),
      status: Value(status),
    );
  }

  factory RequestRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RequestRow(
      id: serializer.fromJson<String>(json['id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      installId: serializer.fromJson<String>(json['install_id']),
      raw: serializer.fromJson<String>(json['raw']),
      businessName: serializer.fromJson<String>(json['business_name']),
      appVersion: serializer.fromJson<String>(json['app_version']),
      platform: serializer.fromJson<String>(json['platform']),
      requestedAt: serializer.fromJson<int>(json['requested_at']),
      importedAt: serializer.fromJson<int>(json['imported_at']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'customer_id': serializer.toJson<String>(customerId),
      'install_id': serializer.toJson<String>(installId),
      'raw': serializer.toJson<String>(raw),
      'business_name': serializer.toJson<String>(businessName),
      'app_version': serializer.toJson<String>(appVersion),
      'platform': serializer.toJson<String>(platform),
      'requested_at': serializer.toJson<int>(requestedAt),
      'imported_at': serializer.toJson<int>(importedAt),
      'status': serializer.toJson<String>(status),
    };
  }

  RequestRow copyWith({
    String? id,
    String? customerId,
    String? installId,
    String? raw,
    String? businessName,
    String? appVersion,
    String? platform,
    int? requestedAt,
    int? importedAt,
    String? status,
  }) => RequestRow(
    id: id ?? this.id,
    customerId: customerId ?? this.customerId,
    installId: installId ?? this.installId,
    raw: raw ?? this.raw,
    businessName: businessName ?? this.businessName,
    appVersion: appVersion ?? this.appVersion,
    platform: platform ?? this.platform,
    requestedAt: requestedAt ?? this.requestedAt,
    importedAt: importedAt ?? this.importedAt,
    status: status ?? this.status,
  );
  RequestRow copyWithCompanion(ActivationRequestsCompanion data) {
    return RequestRow(
      id: data.id.present ? data.id.value : this.id,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      installId: data.installId.present ? data.installId.value : this.installId,
      raw: data.raw.present ? data.raw.value : this.raw,
      businessName: data.businessName.present
          ? data.businessName.value
          : this.businessName,
      appVersion: data.appVersion.present
          ? data.appVersion.value
          : this.appVersion,
      platform: data.platform.present ? data.platform.value : this.platform,
      requestedAt: data.requestedAt.present
          ? data.requestedAt.value
          : this.requestedAt,
      importedAt: data.importedAt.present
          ? data.importedAt.value
          : this.importedAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RequestRow(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('installId: $installId, ')
          ..write('raw: $raw, ')
          ..write('businessName: $businessName, ')
          ..write('appVersion: $appVersion, ')
          ..write('platform: $platform, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('importedAt: $importedAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    customerId,
    installId,
    raw,
    businessName,
    appVersion,
    platform,
    requestedAt,
    importedAt,
    status,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RequestRow &&
          other.id == this.id &&
          other.customerId == this.customerId &&
          other.installId == this.installId &&
          other.raw == this.raw &&
          other.businessName == this.businessName &&
          other.appVersion == this.appVersion &&
          other.platform == this.platform &&
          other.requestedAt == this.requestedAt &&
          other.importedAt == this.importedAt &&
          other.status == this.status);
}

class ActivationRequestsCompanion extends UpdateCompanion<RequestRow> {
  final Value<String> id;
  final Value<String> customerId;
  final Value<String> installId;
  final Value<String> raw;
  final Value<String> businessName;
  final Value<String> appVersion;
  final Value<String> platform;
  final Value<int> requestedAt;
  final Value<int> importedAt;
  final Value<String> status;
  final Value<int> rowid;
  const ActivationRequestsCompanion({
    this.id = const Value.absent(),
    this.customerId = const Value.absent(),
    this.installId = const Value.absent(),
    this.raw = const Value.absent(),
    this.businessName = const Value.absent(),
    this.appVersion = const Value.absent(),
    this.platform = const Value.absent(),
    this.requestedAt = const Value.absent(),
    this.importedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActivationRequestsCompanion.insert({
    required String id,
    required String customerId,
    required String installId,
    required String raw,
    required String businessName,
    required String appVersion,
    required String platform,
    required int requestedAt,
    required int importedAt,
    required String status,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       customerId = Value(customerId),
       installId = Value(installId),
       raw = Value(raw),
       businessName = Value(businessName),
       appVersion = Value(appVersion),
       platform = Value(platform),
       requestedAt = Value(requestedAt),
       importedAt = Value(importedAt),
       status = Value(status);
  static Insertable<RequestRow> custom({
    Expression<String>? id,
    Expression<String>? customerId,
    Expression<String>? installId,
    Expression<String>? raw,
    Expression<String>? businessName,
    Expression<String>? appVersion,
    Expression<String>? platform,
    Expression<int>? requestedAt,
    Expression<int>? importedAt,
    Expression<String>? status,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (customerId != null) 'customer_id': customerId,
      if (installId != null) 'install_id': installId,
      if (raw != null) 'raw': raw,
      if (businessName != null) 'business_name': businessName,
      if (appVersion != null) 'app_version': appVersion,
      if (platform != null) 'platform': platform,
      if (requestedAt != null) 'requested_at': requestedAt,
      if (importedAt != null) 'imported_at': importedAt,
      if (status != null) 'status': status,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActivationRequestsCompanion copyWith({
    Value<String>? id,
    Value<String>? customerId,
    Value<String>? installId,
    Value<String>? raw,
    Value<String>? businessName,
    Value<String>? appVersion,
    Value<String>? platform,
    Value<int>? requestedAt,
    Value<int>? importedAt,
    Value<String>? status,
    Value<int>? rowid,
  }) {
    return ActivationRequestsCompanion(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      installId: installId ?? this.installId,
      raw: raw ?? this.raw,
      businessName: businessName ?? this.businessName,
      appVersion: appVersion ?? this.appVersion,
      platform: platform ?? this.platform,
      requestedAt: requestedAt ?? this.requestedAt,
      importedAt: importedAt ?? this.importedAt,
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
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (installId.present) {
      map['install_id'] = Variable<String>(installId.value);
    }
    if (raw.present) {
      map['raw'] = Variable<String>(raw.value);
    }
    if (businessName.present) {
      map['business_name'] = Variable<String>(businessName.value);
    }
    if (appVersion.present) {
      map['app_version'] = Variable<String>(appVersion.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (requestedAt.present) {
      map['requested_at'] = Variable<int>(requestedAt.value);
    }
    if (importedAt.present) {
      map['imported_at'] = Variable<int>(importedAt.value);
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
    return (StringBuffer('ActivationRequestsCompanion(')
          ..write('id: $id, ')
          ..write('customerId: $customerId, ')
          ..write('installId: $installId, ')
          ..write('raw: $raw, ')
          ..write('businessName: $businessName, ')
          ..write('appVersion: $appVersion, ')
          ..write('platform: $platform, ')
          ..write('requestedAt: $requestedAt, ')
          ..write('importedAt: $importedAt, ')
          ..write('status: $status, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Licenses extends Table with TableInfo<Licenses, LicenseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Licenses(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _licenseIdMeta = const VerificationMeta(
    'licenseId',
  );
  late final GeneratedColumn<String> licenseId = GeneratedColumn<String>(
    'license_id',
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
    $customConstraints: 'NOT NULL REFERENCES customers(id)',
  );
  static const VerificationMeta _installIdMeta = const VerificationMeta(
    'installId',
  );
  late final GeneratedColumn<String> installId = GeneratedColumn<String>(
    'install_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fingerprintJsonMeta = const VerificationMeta(
    'fingerprintJson',
  );
  late final GeneratedColumn<String> fingerprintJson = GeneratedColumn<String>(
    'fingerprint_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _platformMeta = const VerificationMeta(
    'platform',
  );
  late final GeneratedColumn<String> platform = GeneratedColumn<String>(
    'platform',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _licenseTypeMeta = const VerificationMeta(
    'licenseType',
  );
  late final GeneratedColumn<String> licenseType = GeneratedColumn<String>(
    'license_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (license_type IN (\'trial\', \'monthly\', \'quarterly\', \'annual\', \'custom\', \'lifetime\'))',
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
  static const VerificationMeta _expiresAtMeta = const VerificationMeta(
    'expiresAt',
  );
  late final GeneratedColumn<int> expiresAt = GeneratedColumn<int>(
    'expires_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _maxRepDevicesMeta = const VerificationMeta(
    'maxRepDevices',
  );
  late final GeneratedColumn<int> maxRepDevices = GeneratedColumn<int>(
    'max_rep_devices',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL CHECK (max_rep_devices >= 0)',
  );
  static const VerificationMeta _featuresJsonMeta = const VerificationMeta(
    'featuresJson',
  );
  late final GeneratedColumn<String> featuresJson = GeneratedColumn<String>(
    'features_json',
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
    $customConstraints: 'NOT NULL CHECK (status IN (\'active\', \'revoked\'))',
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  @override
  List<GeneratedColumn> get $columns => [
    licenseId,
    customerId,
    installId,
    fingerprintJson,
    platform,
    licenseType,
    startsAt,
    expiresAt,
    maxRepDevices,
    featuresJson,
    status,
    sequence,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'licenses';
  @override
  VerificationContext validateIntegrity(
    Insertable<LicenseRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('license_id')) {
      context.handle(
        _licenseIdMeta,
        licenseId.isAcceptableOrUnknown(data['license_id']!, _licenseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_licenseIdMeta);
    }
    if (data.containsKey('customer_id')) {
      context.handle(
        _customerIdMeta,
        customerId.isAcceptableOrUnknown(data['customer_id']!, _customerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_customerIdMeta);
    }
    if (data.containsKey('install_id')) {
      context.handle(
        _installIdMeta,
        installId.isAcceptableOrUnknown(data['install_id']!, _installIdMeta),
      );
    } else if (isInserting) {
      context.missing(_installIdMeta);
    }
    if (data.containsKey('fingerprint_json')) {
      context.handle(
        _fingerprintJsonMeta,
        fingerprintJson.isAcceptableOrUnknown(
          data['fingerprint_json']!,
          _fingerprintJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintJsonMeta);
    }
    if (data.containsKey('platform')) {
      context.handle(
        _platformMeta,
        platform.isAcceptableOrUnknown(data['platform']!, _platformMeta),
      );
    } else if (isInserting) {
      context.missing(_platformMeta);
    }
    if (data.containsKey('license_type')) {
      context.handle(
        _licenseTypeMeta,
        licenseType.isAcceptableOrUnknown(
          data['license_type']!,
          _licenseTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_licenseTypeMeta);
    }
    if (data.containsKey('starts_at')) {
      context.handle(
        _startsAtMeta,
        startsAt.isAcceptableOrUnknown(data['starts_at']!, _startsAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startsAtMeta);
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    }
    if (data.containsKey('max_rep_devices')) {
      context.handle(
        _maxRepDevicesMeta,
        maxRepDevices.isAcceptableOrUnknown(
          data['max_rep_devices']!,
          _maxRepDevicesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_maxRepDevicesMeta);
    }
    if (data.containsKey('features_json')) {
      context.handle(
        _featuresJsonMeta,
        featuresJson.isAcceptableOrUnknown(
          data['features_json']!,
          _featuresJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_featuresJsonMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {licenseId};
  @override
  LicenseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LicenseRow(
      licenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_id'],
      )!,
      customerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_id'],
      )!,
      installId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}install_id'],
      )!,
      fingerprintJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint_json'],
      )!,
      platform: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}platform'],
      )!,
      licenseType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_type'],
      )!,
      startsAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}starts_at'],
      )!,
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expires_at'],
      ),
      maxRepDevices: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_rep_devices'],
      )!,
      featuresJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}features_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
    );
  }

  @override
  Licenses createAlias(String alias) {
    return Licenses(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  List<String> get customConstraints => const [
    'CHECK ((license_type = \'lifetime\') = (expires_at IS NULL))',
  ];
  @override
  bool get dontWriteConstraints => true;
}

class LicenseRow extends DataClass implements Insertable<LicenseRow> {
  final String licenseId;
  final String customerId;
  final String installId;
  final String fingerprintJson;
  final String platform;
  final String licenseType;
  final int startsAt;
  final int? expiresAt;
  final int maxRepDevices;
  final String featuresJson;
  final String status;
  final int sequence;
  const LicenseRow({
    required this.licenseId,
    required this.customerId,
    required this.installId,
    required this.fingerprintJson,
    required this.platform,
    required this.licenseType,
    required this.startsAt,
    this.expiresAt,
    required this.maxRepDevices,
    required this.featuresJson,
    required this.status,
    required this.sequence,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['license_id'] = Variable<String>(licenseId);
    map['customer_id'] = Variable<String>(customerId);
    map['install_id'] = Variable<String>(installId);
    map['fingerprint_json'] = Variable<String>(fingerprintJson);
    map['platform'] = Variable<String>(platform);
    map['license_type'] = Variable<String>(licenseType);
    map['starts_at'] = Variable<int>(startsAt);
    if (!nullToAbsent || expiresAt != null) {
      map['expires_at'] = Variable<int>(expiresAt);
    }
    map['max_rep_devices'] = Variable<int>(maxRepDevices);
    map['features_json'] = Variable<String>(featuresJson);
    map['status'] = Variable<String>(status);
    map['sequence'] = Variable<int>(sequence);
    return map;
  }

  LicensesCompanion toCompanion(bool nullToAbsent) {
    return LicensesCompanion(
      licenseId: Value(licenseId),
      customerId: Value(customerId),
      installId: Value(installId),
      fingerprintJson: Value(fingerprintJson),
      platform: Value(platform),
      licenseType: Value(licenseType),
      startsAt: Value(startsAt),
      expiresAt: expiresAt == null && nullToAbsent
          ? const Value.absent()
          : Value(expiresAt),
      maxRepDevices: Value(maxRepDevices),
      featuresJson: Value(featuresJson),
      status: Value(status),
      sequence: Value(sequence),
    );
  }

  factory LicenseRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LicenseRow(
      licenseId: serializer.fromJson<String>(json['license_id']),
      customerId: serializer.fromJson<String>(json['customer_id']),
      installId: serializer.fromJson<String>(json['install_id']),
      fingerprintJson: serializer.fromJson<String>(json['fingerprint_json']),
      platform: serializer.fromJson<String>(json['platform']),
      licenseType: serializer.fromJson<String>(json['license_type']),
      startsAt: serializer.fromJson<int>(json['starts_at']),
      expiresAt: serializer.fromJson<int?>(json['expires_at']),
      maxRepDevices: serializer.fromJson<int>(json['max_rep_devices']),
      featuresJson: serializer.fromJson<String>(json['features_json']),
      status: serializer.fromJson<String>(json['status']),
      sequence: serializer.fromJson<int>(json['sequence']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'license_id': serializer.toJson<String>(licenseId),
      'customer_id': serializer.toJson<String>(customerId),
      'install_id': serializer.toJson<String>(installId),
      'fingerprint_json': serializer.toJson<String>(fingerprintJson),
      'platform': serializer.toJson<String>(platform),
      'license_type': serializer.toJson<String>(licenseType),
      'starts_at': serializer.toJson<int>(startsAt),
      'expires_at': serializer.toJson<int?>(expiresAt),
      'max_rep_devices': serializer.toJson<int>(maxRepDevices),
      'features_json': serializer.toJson<String>(featuresJson),
      'status': serializer.toJson<String>(status),
      'sequence': serializer.toJson<int>(sequence),
    };
  }

  LicenseRow copyWith({
    String? licenseId,
    String? customerId,
    String? installId,
    String? fingerprintJson,
    String? platform,
    String? licenseType,
    int? startsAt,
    Value<int?> expiresAt = const Value.absent(),
    int? maxRepDevices,
    String? featuresJson,
    String? status,
    int? sequence,
  }) => LicenseRow(
    licenseId: licenseId ?? this.licenseId,
    customerId: customerId ?? this.customerId,
    installId: installId ?? this.installId,
    fingerprintJson: fingerprintJson ?? this.fingerprintJson,
    platform: platform ?? this.platform,
    licenseType: licenseType ?? this.licenseType,
    startsAt: startsAt ?? this.startsAt,
    expiresAt: expiresAt.present ? expiresAt.value : this.expiresAt,
    maxRepDevices: maxRepDevices ?? this.maxRepDevices,
    featuresJson: featuresJson ?? this.featuresJson,
    status: status ?? this.status,
    sequence: sequence ?? this.sequence,
  );
  LicenseRow copyWithCompanion(LicensesCompanion data) {
    return LicenseRow(
      licenseId: data.licenseId.present ? data.licenseId.value : this.licenseId,
      customerId: data.customerId.present
          ? data.customerId.value
          : this.customerId,
      installId: data.installId.present ? data.installId.value : this.installId,
      fingerprintJson: data.fingerprintJson.present
          ? data.fingerprintJson.value
          : this.fingerprintJson,
      platform: data.platform.present ? data.platform.value : this.platform,
      licenseType: data.licenseType.present
          ? data.licenseType.value
          : this.licenseType,
      startsAt: data.startsAt.present ? data.startsAt.value : this.startsAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      maxRepDevices: data.maxRepDevices.present
          ? data.maxRepDevices.value
          : this.maxRepDevices,
      featuresJson: data.featuresJson.present
          ? data.featuresJson.value
          : this.featuresJson,
      status: data.status.present ? data.status.value : this.status,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LicenseRow(')
          ..write('licenseId: $licenseId, ')
          ..write('customerId: $customerId, ')
          ..write('installId: $installId, ')
          ..write('fingerprintJson: $fingerprintJson, ')
          ..write('platform: $platform, ')
          ..write('licenseType: $licenseType, ')
          ..write('startsAt: $startsAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('maxRepDevices: $maxRepDevices, ')
          ..write('featuresJson: $featuresJson, ')
          ..write('status: $status, ')
          ..write('sequence: $sequence')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    licenseId,
    customerId,
    installId,
    fingerprintJson,
    platform,
    licenseType,
    startsAt,
    expiresAt,
    maxRepDevices,
    featuresJson,
    status,
    sequence,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LicenseRow &&
          other.licenseId == this.licenseId &&
          other.customerId == this.customerId &&
          other.installId == this.installId &&
          other.fingerprintJson == this.fingerprintJson &&
          other.platform == this.platform &&
          other.licenseType == this.licenseType &&
          other.startsAt == this.startsAt &&
          other.expiresAt == this.expiresAt &&
          other.maxRepDevices == this.maxRepDevices &&
          other.featuresJson == this.featuresJson &&
          other.status == this.status &&
          other.sequence == this.sequence);
}

class LicensesCompanion extends UpdateCompanion<LicenseRow> {
  final Value<String> licenseId;
  final Value<String> customerId;
  final Value<String> installId;
  final Value<String> fingerprintJson;
  final Value<String> platform;
  final Value<String> licenseType;
  final Value<int> startsAt;
  final Value<int?> expiresAt;
  final Value<int> maxRepDevices;
  final Value<String> featuresJson;
  final Value<String> status;
  final Value<int> sequence;
  final Value<int> rowid;
  const LicensesCompanion({
    this.licenseId = const Value.absent(),
    this.customerId = const Value.absent(),
    this.installId = const Value.absent(),
    this.fingerprintJson = const Value.absent(),
    this.platform = const Value.absent(),
    this.licenseType = const Value.absent(),
    this.startsAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.maxRepDevices = const Value.absent(),
    this.featuresJson = const Value.absent(),
    this.status = const Value.absent(),
    this.sequence = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LicensesCompanion.insert({
    required String licenseId,
    required String customerId,
    required String installId,
    required String fingerprintJson,
    required String platform,
    required String licenseType,
    required int startsAt,
    this.expiresAt = const Value.absent(),
    required int maxRepDevices,
    required String featuresJson,
    required String status,
    required int sequence,
    this.rowid = const Value.absent(),
  }) : licenseId = Value(licenseId),
       customerId = Value(customerId),
       installId = Value(installId),
       fingerprintJson = Value(fingerprintJson),
       platform = Value(platform),
       licenseType = Value(licenseType),
       startsAt = Value(startsAt),
       maxRepDevices = Value(maxRepDevices),
       featuresJson = Value(featuresJson),
       status = Value(status),
       sequence = Value(sequence);
  static Insertable<LicenseRow> custom({
    Expression<String>? licenseId,
    Expression<String>? customerId,
    Expression<String>? installId,
    Expression<String>? fingerprintJson,
    Expression<String>? platform,
    Expression<String>? licenseType,
    Expression<int>? startsAt,
    Expression<int>? expiresAt,
    Expression<int>? maxRepDevices,
    Expression<String>? featuresJson,
    Expression<String>? status,
    Expression<int>? sequence,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (licenseId != null) 'license_id': licenseId,
      if (customerId != null) 'customer_id': customerId,
      if (installId != null) 'install_id': installId,
      if (fingerprintJson != null) 'fingerprint_json': fingerprintJson,
      if (platform != null) 'platform': platform,
      if (licenseType != null) 'license_type': licenseType,
      if (startsAt != null) 'starts_at': startsAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (maxRepDevices != null) 'max_rep_devices': maxRepDevices,
      if (featuresJson != null) 'features_json': featuresJson,
      if (status != null) 'status': status,
      if (sequence != null) 'sequence': sequence,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LicensesCompanion copyWith({
    Value<String>? licenseId,
    Value<String>? customerId,
    Value<String>? installId,
    Value<String>? fingerprintJson,
    Value<String>? platform,
    Value<String>? licenseType,
    Value<int>? startsAt,
    Value<int?>? expiresAt,
    Value<int>? maxRepDevices,
    Value<String>? featuresJson,
    Value<String>? status,
    Value<int>? sequence,
    Value<int>? rowid,
  }) {
    return LicensesCompanion(
      licenseId: licenseId ?? this.licenseId,
      customerId: customerId ?? this.customerId,
      installId: installId ?? this.installId,
      fingerprintJson: fingerprintJson ?? this.fingerprintJson,
      platform: platform ?? this.platform,
      licenseType: licenseType ?? this.licenseType,
      startsAt: startsAt ?? this.startsAt,
      expiresAt: expiresAt ?? this.expiresAt,
      maxRepDevices: maxRepDevices ?? this.maxRepDevices,
      featuresJson: featuresJson ?? this.featuresJson,
      status: status ?? this.status,
      sequence: sequence ?? this.sequence,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (licenseId.present) {
      map['license_id'] = Variable<String>(licenseId.value);
    }
    if (customerId.present) {
      map['customer_id'] = Variable<String>(customerId.value);
    }
    if (installId.present) {
      map['install_id'] = Variable<String>(installId.value);
    }
    if (fingerprintJson.present) {
      map['fingerprint_json'] = Variable<String>(fingerprintJson.value);
    }
    if (platform.present) {
      map['platform'] = Variable<String>(platform.value);
    }
    if (licenseType.present) {
      map['license_type'] = Variable<String>(licenseType.value);
    }
    if (startsAt.present) {
      map['starts_at'] = Variable<int>(startsAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<int>(expiresAt.value);
    }
    if (maxRepDevices.present) {
      map['max_rep_devices'] = Variable<int>(maxRepDevices.value);
    }
    if (featuresJson.present) {
      map['features_json'] = Variable<String>(featuresJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LicensesCompanion(')
          ..write('licenseId: $licenseId, ')
          ..write('customerId: $customerId, ')
          ..write('installId: $installId, ')
          ..write('fingerprintJson: $fingerprintJson, ')
          ..write('platform: $platform, ')
          ..write('licenseType: $licenseType, ')
          ..write('startsAt: $startsAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('maxRepDevices: $maxRepDevices, ')
          ..write('featuresJson: $featuresJson, ')
          ..write('status: $status, ')
          ..write('sequence: $sequence, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class Issuances extends Table with TableInfo<Issuances, Issuance> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  Issuances(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL PRIMARY KEY',
  );
  static const VerificationMeta _licenseIdMeta = const VerificationMeta(
    'licenseId',
  );
  late final GeneratedColumn<String> licenseId = GeneratedColumn<String>(
    'license_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES licenses(license_id)',
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _keyIdMeta = const VerificationMeta('keyId');
  late final GeneratedColumn<String> keyId = GeneratedColumn<String>(
    'key_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _fileMeta = const VerificationMeta('file');
  late final GeneratedColumn<String> file = GeneratedColumn<String>(
    'file',
    aliasedName,
    false,
    type: DriftSqlType.string,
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
    $customConstraints: 'NOT NULL CHECK (reason IN (\'new\', \'renewal\', \'modification\', \'device_transfer\', \'revocation\'))',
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
  static const VerificationMeta _issuedByMeta = const VerificationMeta(
    'issuedBy',
  );
  late final GeneratedColumn<String> issuedBy = GeneratedColumn<String>(
    'issued_by',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL REFERENCES admin_users(id)',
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
    licenseId,
    sequence,
    keyId,
    file,
    reason,
    note,
    issuedBy,
    issuedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'issuances';
  @override
  VerificationContext validateIntegrity(
    Insertable<Issuance> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('license_id')) {
      context.handle(
        _licenseIdMeta,
        licenseId.isAcceptableOrUnknown(data['license_id']!, _licenseIdMeta),
      );
    } else if (isInserting) {
      context.missing(_licenseIdMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    if (data.containsKey('key_id')) {
      context.handle(
        _keyIdMeta,
        keyId.isAcceptableOrUnknown(data['key_id']!, _keyIdMeta),
      );
    } else if (isInserting) {
      context.missing(_keyIdMeta);
    }
    if (data.containsKey('file')) {
      context.handle(
        _fileMeta,
        file.isAcceptableOrUnknown(data['file']!, _fileMeta),
      );
    } else if (isInserting) {
      context.missing(_fileMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    } else if (isInserting) {
      context.missing(_reasonMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('issued_by')) {
      context.handle(
        _issuedByMeta,
        issuedBy.isAcceptableOrUnknown(data['issued_by']!, _issuedByMeta),
      );
    } else if (isInserting) {
      context.missing(_issuedByMeta);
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {licenseId, sequence},
  ];
  @override
  Issuance map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Issuance(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      licenseId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}license_id'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      keyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_id'],
      )!,
      file: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file'],
      )!,
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      issuedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}issued_by'],
      )!,
      issuedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}issued_at'],
      )!,
    );
  }

  @override
  Issuances createAlias(String alias) {
    return Issuances(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  List<String> get customConstraints => const ['UNIQUE (license_id, sequence)'];
  @override
  bool get dontWriteConstraints => true;
}

class Issuance extends DataClass implements Insertable<Issuance> {
  final String id;
  final String licenseId;
  final int sequence;
  final String keyId;
  final String file;
  final String reason;
  final String? note;
  final String issuedBy;
  final int issuedAt;
  const Issuance({
    required this.id,
    required this.licenseId,
    required this.sequence,
    required this.keyId,
    required this.file,
    required this.reason,
    this.note,
    required this.issuedBy,
    required this.issuedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['license_id'] = Variable<String>(licenseId);
    map['sequence'] = Variable<int>(sequence);
    map['key_id'] = Variable<String>(keyId);
    map['file'] = Variable<String>(file);
    map['reason'] = Variable<String>(reason);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['issued_by'] = Variable<String>(issuedBy);
    map['issued_at'] = Variable<int>(issuedAt);
    return map;
  }

  IssuancesCompanion toCompanion(bool nullToAbsent) {
    return IssuancesCompanion(
      id: Value(id),
      licenseId: Value(licenseId),
      sequence: Value(sequence),
      keyId: Value(keyId),
      file: Value(file),
      reason: Value(reason),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      issuedBy: Value(issuedBy),
      issuedAt: Value(issuedAt),
    );
  }

  factory Issuance.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Issuance(
      id: serializer.fromJson<String>(json['id']),
      licenseId: serializer.fromJson<String>(json['license_id']),
      sequence: serializer.fromJson<int>(json['sequence']),
      keyId: serializer.fromJson<String>(json['key_id']),
      file: serializer.fromJson<String>(json['file']),
      reason: serializer.fromJson<String>(json['reason']),
      note: serializer.fromJson<String?>(json['note']),
      issuedBy: serializer.fromJson<String>(json['issued_by']),
      issuedAt: serializer.fromJson<int>(json['issued_at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'license_id': serializer.toJson<String>(licenseId),
      'sequence': serializer.toJson<int>(sequence),
      'key_id': serializer.toJson<String>(keyId),
      'file': serializer.toJson<String>(file),
      'reason': serializer.toJson<String>(reason),
      'note': serializer.toJson<String?>(note),
      'issued_by': serializer.toJson<String>(issuedBy),
      'issued_at': serializer.toJson<int>(issuedAt),
    };
  }

  Issuance copyWith({
    String? id,
    String? licenseId,
    int? sequence,
    String? keyId,
    String? file,
    String? reason,
    Value<String?> note = const Value.absent(),
    String? issuedBy,
    int? issuedAt,
  }) => Issuance(
    id: id ?? this.id,
    licenseId: licenseId ?? this.licenseId,
    sequence: sequence ?? this.sequence,
    keyId: keyId ?? this.keyId,
    file: file ?? this.file,
    reason: reason ?? this.reason,
    note: note.present ? note.value : this.note,
    issuedBy: issuedBy ?? this.issuedBy,
    issuedAt: issuedAt ?? this.issuedAt,
  );
  Issuance copyWithCompanion(IssuancesCompanion data) {
    return Issuance(
      id: data.id.present ? data.id.value : this.id,
      licenseId: data.licenseId.present ? data.licenseId.value : this.licenseId,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      keyId: data.keyId.present ? data.keyId.value : this.keyId,
      file: data.file.present ? data.file.value : this.file,
      reason: data.reason.present ? data.reason.value : this.reason,
      note: data.note.present ? data.note.value : this.note,
      issuedBy: data.issuedBy.present ? data.issuedBy.value : this.issuedBy,
      issuedAt: data.issuedAt.present ? data.issuedAt.value : this.issuedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Issuance(')
          ..write('id: $id, ')
          ..write('licenseId: $licenseId, ')
          ..write('sequence: $sequence, ')
          ..write('keyId: $keyId, ')
          ..write('file: $file, ')
          ..write('reason: $reason, ')
          ..write('note: $note, ')
          ..write('issuedBy: $issuedBy, ')
          ..write('issuedAt: $issuedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    licenseId,
    sequence,
    keyId,
    file,
    reason,
    note,
    issuedBy,
    issuedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Issuance &&
          other.id == this.id &&
          other.licenseId == this.licenseId &&
          other.sequence == this.sequence &&
          other.keyId == this.keyId &&
          other.file == this.file &&
          other.reason == this.reason &&
          other.note == this.note &&
          other.issuedBy == this.issuedBy &&
          other.issuedAt == this.issuedAt);
}

class IssuancesCompanion extends UpdateCompanion<Issuance> {
  final Value<String> id;
  final Value<String> licenseId;
  final Value<int> sequence;
  final Value<String> keyId;
  final Value<String> file;
  final Value<String> reason;
  final Value<String?> note;
  final Value<String> issuedBy;
  final Value<int> issuedAt;
  final Value<int> rowid;
  const IssuancesCompanion({
    this.id = const Value.absent(),
    this.licenseId = const Value.absent(),
    this.sequence = const Value.absent(),
    this.keyId = const Value.absent(),
    this.file = const Value.absent(),
    this.reason = const Value.absent(),
    this.note = const Value.absent(),
    this.issuedBy = const Value.absent(),
    this.issuedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IssuancesCompanion.insert({
    required String id,
    required String licenseId,
    required int sequence,
    required String keyId,
    required String file,
    required String reason,
    this.note = const Value.absent(),
    required String issuedBy,
    required int issuedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       licenseId = Value(licenseId),
       sequence = Value(sequence),
       keyId = Value(keyId),
       file = Value(file),
       reason = Value(reason),
       issuedBy = Value(issuedBy),
       issuedAt = Value(issuedAt);
  static Insertable<Issuance> custom({
    Expression<String>? id,
    Expression<String>? licenseId,
    Expression<int>? sequence,
    Expression<String>? keyId,
    Expression<String>? file,
    Expression<String>? reason,
    Expression<String>? note,
    Expression<String>? issuedBy,
    Expression<int>? issuedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (licenseId != null) 'license_id': licenseId,
      if (sequence != null) 'sequence': sequence,
      if (keyId != null) 'key_id': keyId,
      if (file != null) 'file': file,
      if (reason != null) 'reason': reason,
      if (note != null) 'note': note,
      if (issuedBy != null) 'issued_by': issuedBy,
      if (issuedAt != null) 'issued_at': issuedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IssuancesCompanion copyWith({
    Value<String>? id,
    Value<String>? licenseId,
    Value<int>? sequence,
    Value<String>? keyId,
    Value<String>? file,
    Value<String>? reason,
    Value<String?>? note,
    Value<String>? issuedBy,
    Value<int>? issuedAt,
    Value<int>? rowid,
  }) {
    return IssuancesCompanion(
      id: id ?? this.id,
      licenseId: licenseId ?? this.licenseId,
      sequence: sequence ?? this.sequence,
      keyId: keyId ?? this.keyId,
      file: file ?? this.file,
      reason: reason ?? this.reason,
      note: note ?? this.note,
      issuedBy: issuedBy ?? this.issuedBy,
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
    if (licenseId.present) {
      map['license_id'] = Variable<String>(licenseId.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (keyId.present) {
      map['key_id'] = Variable<String>(keyId.value);
    }
    if (file.present) {
      map['file'] = Variable<String>(file.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (issuedBy.present) {
      map['issued_by'] = Variable<String>(issuedBy.value);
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
    return (StringBuffer('IssuancesCompanion(')
          ..write('id: $id, ')
          ..write('licenseId: $licenseId, ')
          ..write('sequence: $sequence, ')
          ..write('keyId: $keyId, ')
          ..write('file: $file, ')
          ..write('reason: $reason, ')
          ..write('note: $note, ')
          ..write('issuedBy: $issuedBy, ')
          ..write('issuedAt: $issuedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class AuditLogs extends Table with TableInfo<AuditLogs, AuditLog> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  AuditLogs(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'PRIMARY KEY AUTOINCREMENT',
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  late final GeneratedColumn<int> at = GeneratedColumn<int>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _adminIdMeta = const VerificationMeta(
    'adminId',
  );
  late final GeneratedColumn<String> adminId = GeneratedColumn<String>(
    'admin_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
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
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _detailJsonMeta = const VerificationMeta(
    'detailJson',
  );
  late final GeneratedColumn<String> detailJson = GeneratedColumn<String>(
    'detail_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: '',
  );
  static const VerificationMeta _prevHashMeta = const VerificationMeta(
    'prevHash',
  );
  late final GeneratedColumn<String> prevHash = GeneratedColumn<String>(
    'prev_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL',
  );
  static const VerificationMeta _hashMeta = const VerificationMeta('hash');
  late final GeneratedColumn<String> hash = GeneratedColumn<String>(
    'hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    $customConstraints: 'NOT NULL UNIQUE',
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    at,
    adminId,
    action,
    entityId,
    detailJson,
    prevHash,
    hash,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditLog> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('admin_id')) {
      context.handle(
        _adminIdMeta,
        adminId.isAcceptableOrUnknown(data['admin_id']!, _adminIdMeta),
      );
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    }
    if (data.containsKey('detail_json')) {
      context.handle(
        _detailJsonMeta,
        detailJson.isAcceptableOrUnknown(data['detail_json']!, _detailJsonMeta),
      );
    }
    if (data.containsKey('prev_hash')) {
      context.handle(
        _prevHashMeta,
        prevHash.isAcceptableOrUnknown(data['prev_hash']!, _prevHashMeta),
      );
    } else if (isInserting) {
      context.missing(_prevHashMeta);
    }
    if (data.containsKey('hash')) {
      context.handle(
        _hashMeta,
        hash.isAcceptableOrUnknown(data['hash']!, _hashMeta),
      );
    } else if (isInserting) {
      context.missing(_hashMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  AuditLog map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditLog(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}at'],
      )!,
      adminId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}admin_id'],
      ),
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      ),
      detailJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_json'],
      ),
      prevHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prev_hash'],
      )!,
      hash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hash'],
      )!,
    );
  }

  @override
  AuditLogs createAlias(String alias) {
    return AuditLogs(attachedDatabase, alias);
  }

  @override
  bool get isStrict => true;
  @override
  bool get dontWriteConstraints => true;
}

class AuditLog extends DataClass implements Insertable<AuditLog> {
  final int seq;
  final int at;
  final String? adminId;
  final String action;
  final String? entityId;
  final String? detailJson;
  final String prevHash;
  final String hash;
  const AuditLog({
    required this.seq,
    required this.at,
    this.adminId,
    required this.action,
    this.entityId,
    this.detailJson,
    required this.prevHash,
    required this.hash,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['at'] = Variable<int>(at);
    if (!nullToAbsent || adminId != null) {
      map['admin_id'] = Variable<String>(adminId);
    }
    map['action'] = Variable<String>(action);
    if (!nullToAbsent || entityId != null) {
      map['entity_id'] = Variable<String>(entityId);
    }
    if (!nullToAbsent || detailJson != null) {
      map['detail_json'] = Variable<String>(detailJson);
    }
    map['prev_hash'] = Variable<String>(prevHash);
    map['hash'] = Variable<String>(hash);
    return map;
  }

  AuditLogsCompanion toCompanion(bool nullToAbsent) {
    return AuditLogsCompanion(
      seq: Value(seq),
      at: Value(at),
      adminId: adminId == null && nullToAbsent
          ? const Value.absent()
          : Value(adminId),
      action: Value(action),
      entityId: entityId == null && nullToAbsent
          ? const Value.absent()
          : Value(entityId),
      detailJson: detailJson == null && nullToAbsent
          ? const Value.absent()
          : Value(detailJson),
      prevHash: Value(prevHash),
      hash: Value(hash),
    );
  }

  factory AuditLog.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditLog(
      seq: serializer.fromJson<int>(json['seq']),
      at: serializer.fromJson<int>(json['at']),
      adminId: serializer.fromJson<String?>(json['admin_id']),
      action: serializer.fromJson<String>(json['action']),
      entityId: serializer.fromJson<String?>(json['entity_id']),
      detailJson: serializer.fromJson<String?>(json['detail_json']),
      prevHash: serializer.fromJson<String>(json['prev_hash']),
      hash: serializer.fromJson<String>(json['hash']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'at': serializer.toJson<int>(at),
      'admin_id': serializer.toJson<String?>(adminId),
      'action': serializer.toJson<String>(action),
      'entity_id': serializer.toJson<String?>(entityId),
      'detail_json': serializer.toJson<String?>(detailJson),
      'prev_hash': serializer.toJson<String>(prevHash),
      'hash': serializer.toJson<String>(hash),
    };
  }

  AuditLog copyWith({
    int? seq,
    int? at,
    Value<String?> adminId = const Value.absent(),
    String? action,
    Value<String?> entityId = const Value.absent(),
    Value<String?> detailJson = const Value.absent(),
    String? prevHash,
    String? hash,
  }) => AuditLog(
    seq: seq ?? this.seq,
    at: at ?? this.at,
    adminId: adminId.present ? adminId.value : this.adminId,
    action: action ?? this.action,
    entityId: entityId.present ? entityId.value : this.entityId,
    detailJson: detailJson.present ? detailJson.value : this.detailJson,
    prevHash: prevHash ?? this.prevHash,
    hash: hash ?? this.hash,
  );
  AuditLog copyWithCompanion(AuditLogsCompanion data) {
    return AuditLog(
      seq: data.seq.present ? data.seq.value : this.seq,
      at: data.at.present ? data.at.value : this.at,
      adminId: data.adminId.present ? data.adminId.value : this.adminId,
      action: data.action.present ? data.action.value : this.action,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      detailJson: data.detailJson.present
          ? data.detailJson.value
          : this.detailJson,
      prevHash: data.prevHash.present ? data.prevHash.value : this.prevHash,
      hash: data.hash.present ? data.hash.value : this.hash,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditLog(')
          ..write('seq: $seq, ')
          ..write('at: $at, ')
          ..write('adminId: $adminId, ')
          ..write('action: $action, ')
          ..write('entityId: $entityId, ')
          ..write('detailJson: $detailJson, ')
          ..write('prevHash: $prevHash, ')
          ..write('hash: $hash')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    at,
    adminId,
    action,
    entityId,
    detailJson,
    prevHash,
    hash,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditLog &&
          other.seq == this.seq &&
          other.at == this.at &&
          other.adminId == this.adminId &&
          other.action == this.action &&
          other.entityId == this.entityId &&
          other.detailJson == this.detailJson &&
          other.prevHash == this.prevHash &&
          other.hash == this.hash);
}

class AuditLogsCompanion extends UpdateCompanion<AuditLog> {
  final Value<int> seq;
  final Value<int> at;
  final Value<String?> adminId;
  final Value<String> action;
  final Value<String?> entityId;
  final Value<String?> detailJson;
  final Value<String> prevHash;
  final Value<String> hash;
  const AuditLogsCompanion({
    this.seq = const Value.absent(),
    this.at = const Value.absent(),
    this.adminId = const Value.absent(),
    this.action = const Value.absent(),
    this.entityId = const Value.absent(),
    this.detailJson = const Value.absent(),
    this.prevHash = const Value.absent(),
    this.hash = const Value.absent(),
  });
  AuditLogsCompanion.insert({
    this.seq = const Value.absent(),
    required int at,
    this.adminId = const Value.absent(),
    required String action,
    this.entityId = const Value.absent(),
    this.detailJson = const Value.absent(),
    required String prevHash,
    required String hash,
  }) : at = Value(at),
       action = Value(action),
       prevHash = Value(prevHash),
       hash = Value(hash);
  static Insertable<AuditLog> custom({
    Expression<int>? seq,
    Expression<int>? at,
    Expression<String>? adminId,
    Expression<String>? action,
    Expression<String>? entityId,
    Expression<String>? detailJson,
    Expression<String>? prevHash,
    Expression<String>? hash,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (at != null) 'at': at,
      if (adminId != null) 'admin_id': adminId,
      if (action != null) 'action': action,
      if (entityId != null) 'entity_id': entityId,
      if (detailJson != null) 'detail_json': detailJson,
      if (prevHash != null) 'prev_hash': prevHash,
      if (hash != null) 'hash': hash,
    });
  }

  AuditLogsCompanion copyWith({
    Value<int>? seq,
    Value<int>? at,
    Value<String?>? adminId,
    Value<String>? action,
    Value<String?>? entityId,
    Value<String?>? detailJson,
    Value<String>? prevHash,
    Value<String>? hash,
  }) {
    return AuditLogsCompanion(
      seq: seq ?? this.seq,
      at: at ?? this.at,
      adminId: adminId ?? this.adminId,
      action: action ?? this.action,
      entityId: entityId ?? this.entityId,
      detailJson: detailJson ?? this.detailJson,
      prevHash: prevHash ?? this.prevHash,
      hash: hash ?? this.hash,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (at.present) {
      map['at'] = Variable<int>(at.value);
    }
    if (adminId.present) {
      map['admin_id'] = Variable<String>(adminId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (detailJson.present) {
      map['detail_json'] = Variable<String>(detailJson.value);
    }
    if (prevHash.present) {
      map['prev_hash'] = Variable<String>(prevHash.value);
    }
    if (hash.present) {
      map['hash'] = Variable<String>(hash.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditLogsCompanion(')
          ..write('seq: $seq, ')
          ..write('at: $at, ')
          ..write('adminId: $adminId, ')
          ..write('action: $action, ')
          ..write('entityId: $entityId, ')
          ..write('detailJson: $detailJson, ')
          ..write('prevHash: $prevHash, ')
          ..write('hash: $hash')
          ..write(')'))
        .toString();
  }
}

abstract class _$AdminDatabase extends GeneratedDatabase {
  _$AdminDatabase(QueryExecutor e) : super(e);
  $AdminDatabaseManager get managers => $AdminDatabaseManager(this);
  late final AdminUsers adminUsers = AdminUsers(this);
  late final Customers customers = Customers(this);
  late final ActivationRequests activationRequests = ActivationRequests(this);
  late final Licenses licenses = Licenses(this);
  late final Issuances issuances = Issuances(this);
  late final AuditLogs auditLogs = AuditLogs(this);
  late final Trigger trgAuditNoUpdate = Trigger(
    'CREATE TRIGGER trg_audit_no_update BEFORE UPDATE ON audit_logs BEGIN SELECT RAISE (ABORT, \'audit_is_append_only\'); END',
    'trg_audit_no_update',
  );
  late final Trigger trgAuditNoDelete = Trigger(
    'CREATE TRIGGER trg_audit_no_delete BEFORE DELETE ON audit_logs BEGIN SELECT RAISE (ABORT, \'audit_is_append_only\'); END',
    'trg_audit_no_delete',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    adminUsers,
    customers,
    activationRequests,
    licenses,
    issuances,
    auditLogs,
    trgAuditNoUpdate,
    trgAuditNoDelete,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'audit_logs',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'audit_logs',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [],
    ),
  ]);
}

typedef $AdminUsersCreateCompanionBuilder = AdminUsersCompanion Function({
  required String id,
  required String displayName,
  required String passwordHash,
  Value<int> failedAttempts,
  Value<int?> lockedUntil,
  required int createdAt,
  Value<int> rowid,
});
typedef $AdminUsersUpdateCompanionBuilder = AdminUsersCompanion Function({
  Value<String> id,
  Value<String> displayName,
  Value<String> passwordHash,
  Value<int> failedAttempts,
  Value<int?> lockedUntil,
  Value<int> createdAt,
  Value<int> rowid,
});

final class $AdminUsersReferences
    extends BaseReferences<_$AdminDatabase, AdminUsers, AdminUser> {
  $AdminUsersReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<Issuances, List<Issuance>> _issuancesRefsTable(
    _$AdminDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.issuances,
    aliasName: 'admin_users__id__issuances__issued_by',
  );

  $IssuancesProcessedTableManager get issuancesRefs {
    final manager = $IssuancesTableManager(
      $_db,
      $_db.issuances,
    ).filter((f) => f.issuedBy.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_issuancesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $AdminUsersFilterComposer extends Composer<_$AdminDatabase, AdminUsers> {
  $AdminUsersFilterComposer({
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

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedAttempts => $composableBuilder(
    column: $table.failedAttempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lockedUntil => $composableBuilder(
    column: $table.lockedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> issuancesRefs(
    Expression<bool> Function($IssuancesFilterComposer f) f,
  ) {
    final $IssuancesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.issuances,
      getReferencedColumn: (t) => t.issuedBy,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $IssuancesFilterComposer(
            $db: $db,
            $table: $db.issuances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $AdminUsersOrderingComposer
    extends Composer<_$AdminDatabase, AdminUsers> {
  $AdminUsersOrderingComposer({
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

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedAttempts => $composableBuilder(
    column: $table.failedAttempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lockedUntil => $composableBuilder(
    column: $table.lockedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AdminUsersAnnotationComposer
    extends Composer<_$AdminDatabase, AdminUsers> {
  $AdminUsersAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get passwordHash => $composableBuilder(
    column: $table.passwordHash,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failedAttempts => $composableBuilder(
    column: $table.failedAttempts,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lockedUntil => $composableBuilder(
    column: $table.lockedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> issuancesRefs<T extends Object>(
    Expression<T> Function($IssuancesAnnotationComposer a) f,
  ) {
    final $IssuancesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.issuances,
      getReferencedColumn: (t) => t.issuedBy,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $IssuancesAnnotationComposer(
            $db: $db,
            $table: $db.issuances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $AdminUsersTableManager
    extends
        RootTableManager<
          _$AdminDatabase,
          AdminUsers,
          AdminUser,
          $AdminUsersFilterComposer,
          $AdminUsersOrderingComposer,
          $AdminUsersAnnotationComposer,
          $AdminUsersCreateCompanionBuilder,
          $AdminUsersUpdateCompanionBuilder,
          (AdminUser, $AdminUsersReferences),
          AdminUser,
          PrefetchHooks Function({bool issuancesRefs})
        > {
  $AdminUsersTableManager(_$AdminDatabase db, AdminUsers table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AdminUsersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AdminUsersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AdminUsersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> passwordHash = const Value.absent(),
                Value<int> failedAttempts = const Value.absent(),
                Value<int?> lockedUntil = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AdminUsersCompanion(
                id: id,
                displayName: displayName,
                passwordHash: passwordHash,
                failedAttempts: failedAttempts,
                lockedUntil: lockedUntil,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String displayName,
                required String passwordHash,
                Value<int> failedAttempts = const Value.absent(),
                Value<int?> lockedUntil = const Value.absent(),
                required int createdAt,
                Value<int> rowid = const Value.absent(),
              }) => AdminUsersCompanion.insert(
                id: id,
                displayName: displayName,
                passwordHash: passwordHash,
                failedAttempts: failedAttempts,
                lockedUntil: lockedUntil,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AdminUsers, AdminUser>(table),
                  $AdminUsersReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({issuancesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (issuancesRefs) db.issuances],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (issuancesRefs)
                    await $_getPrefetchedDataByColumns<
                      AdminUser,
                      AdminUsers,
                      Issuance,
                      Issuances
                    >(
                      currentTable: table,
                      referencedTable: $AdminUsersReferences
                          ._issuancesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $AdminUsersReferences(db, table, p0).issuancesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'issued_by',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $AdminUsersProcessedTableManager =
    ProcessedTableManager<
      _$AdminDatabase,
      AdminUsers,
      AdminUser,
      $AdminUsersFilterComposer,
      $AdminUsersOrderingComposer,
      $AdminUsersAnnotationComposer,
      $AdminUsersCreateCompanionBuilder,
      $AdminUsersUpdateCompanionBuilder,
      (AdminUser, $AdminUsersReferences),
      AdminUser,
      PrefetchHooks Function({bool issuancesRefs})
    >;
typedef $CustomersCreateCompanionBuilder = CustomersCompanion Function({
  required String id,
  required String name,
  Value<String?> businessName,
  Value<String?> contactPerson,
  Value<String?> phone,
  Value<String?> email,
  Value<String?> address,
  Value<String?> notes,
  required String status,
  required int createdAt,
  required int updatedAt,
  Value<int> rowid,
});
typedef $CustomersUpdateCompanionBuilder = CustomersCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String?> businessName,
  Value<String?> contactPerson,
  Value<String?> phone,
  Value<String?> email,
  Value<String?> address,
  Value<String?> notes,
  Value<String> status,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> rowid,
});

final class $CustomersReferences
    extends BaseReferences<_$AdminDatabase, Customers, Customer> {
  $CustomersReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<ActivationRequests, List<RequestRow>>
  _activationRequestsRefsTable(_$AdminDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.activationRequests,
        aliasName: 'customers__id__activation_requests__customer_id',
      );

  $ActivationRequestsProcessedTableManager get activationRequestsRefs {
    final manager = $ActivationRequestsTableManager(
      $_db,
      $_db.activationRequests,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _activationRequestsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<Licenses, List<LicenseRow>> _licensesRefsTable(
    _$AdminDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.licenses,
    aliasName: 'customers__id__licenses__customer_id',
  );

  $LicensesProcessedTableManager get licensesRefs {
    final manager = $LicensesTableManager(
      $_db,
      $_db.licenses,
    ).filter((f) => f.customerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_licensesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $CustomersFilterComposer extends Composer<_$AdminDatabase, Customers> {
  $CustomersFilterComposer({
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

  ColumnFilters<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get contactPerson => $composableBuilder(
    column: $table.contactPerson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> activationRequestsRefs(
    Expression<bool> Function($ActivationRequestsFilterComposer f) f,
  ) {
    final $ActivationRequestsFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activationRequests,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ActivationRequestsFilterComposer(
            $db: $db,
            $table: $db.activationRequests,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> licensesRefs(
    Expression<bool> Function($LicensesFilterComposer f) f,
  ) {
    final $LicensesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.licenses,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LicensesFilterComposer(
            $db: $db,
            $table: $db.licenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CustomersOrderingComposer extends Composer<_$AdminDatabase, Customers> {
  $CustomersOrderingComposer({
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

  ColumnOrderings<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get contactPerson => $composableBuilder(
    column: $table.contactPerson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get phone => $composableBuilder(
    column: $table.phone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $CustomersAnnotationComposer
    extends Composer<_$AdminDatabase, Customers> {
  $CustomersAnnotationComposer({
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

  GeneratedColumn<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get contactPerson => $composableBuilder(
    column: $table.contactPerson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> activationRequestsRefs<T extends Object>(
    Expression<T> Function($ActivationRequestsAnnotationComposer a) f,
  ) {
    final $ActivationRequestsAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activationRequests,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $ActivationRequestsAnnotationComposer(
            $db: $db,
            $table: $db.activationRequests,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> licensesRefs<T extends Object>(
    Expression<T> Function($LicensesAnnotationComposer a) f,
  ) {
    final $LicensesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.licenses,
      getReferencedColumn: (t) => t.customerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LicensesAnnotationComposer(
            $db: $db,
            $table: $db.licenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $CustomersTableManager
    extends
        RootTableManager<
          _$AdminDatabase,
          Customers,
          Customer,
          $CustomersFilterComposer,
          $CustomersOrderingComposer,
          $CustomersAnnotationComposer,
          $CustomersCreateCompanionBuilder,
          $CustomersUpdateCompanionBuilder,
          (Customer, $CustomersReferences),
          Customer,
          PrefetchHooks Function({
            bool activationRequestsRefs,
            bool licensesRefs,
          })
        > {
  $CustomersTableManager(_$AdminDatabase db, Customers table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $CustomersFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $CustomersOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $CustomersAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> businessName = const Value.absent(),
                Value<String?> contactPerson = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomersCompanion(
                id: id,
                name: name,
                businessName: businessName,
                contactPerson: contactPerson,
                phone: phone,
                email: email,
                address: address,
                notes: notes,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> businessName = const Value.absent(),
                Value<String?> contactPerson = const Value.absent(),
                Value<String?> phone = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> address = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                required String status,
                required int createdAt,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => CustomersCompanion.insert(
                id: id,
                name: name,
                businessName: businessName,
                contactPerson: contactPerson,
                phone: phone,
                email: email,
                address: address,
                notes: notes,
                status: status,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Customers, Customer>(table),
                  $CustomersReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({activationRequestsRefs = false, licensesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (activationRequestsRefs) db.activationRequests,
                    if (licensesRefs) db.licenses,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (activationRequestsRefs)
                        await $_getPrefetchedDataByColumns<
                          Customer,
                          Customers,
                          RequestRow,
                          ActivationRequests
                        >(
                          currentTable: table,
                          referencedTable: $CustomersReferences
                              ._activationRequestsRefsTable(db),
                          managerFromTypedResult: (p0) => $CustomersReferences(
                            db,
                            table,
                            p0,
                          ).activationRequestsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                      if (licensesRefs)
                        await $_getPrefetchedDataByColumns<
                          Customer,
                          Customers,
                          LicenseRow,
                          Licenses
                        >(
                          currentTable: table,
                          referencedTable: $CustomersReferences
                              ._licensesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $CustomersReferences(db, table, p0).licensesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'customer_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $CustomersProcessedTableManager =
    ProcessedTableManager<
      _$AdminDatabase,
      Customers,
      Customer,
      $CustomersFilterComposer,
      $CustomersOrderingComposer,
      $CustomersAnnotationComposer,
      $CustomersCreateCompanionBuilder,
      $CustomersUpdateCompanionBuilder,
      (Customer, $CustomersReferences),
      Customer,
      PrefetchHooks Function({bool activationRequestsRefs, bool licensesRefs})
    >;
typedef $ActivationRequestsCreateCompanionBuilder =
    ActivationRequestsCompanion Function({
      required String id,
      required String customerId,
      required String installId,
      required String raw,
      required String businessName,
      required String appVersion,
      required String platform,
      required int requestedAt,
      required int importedAt,
      required String status,
      Value<int> rowid,
    });
typedef $ActivationRequestsUpdateCompanionBuilder =
    ActivationRequestsCompanion Function({
      Value<String> id,
      Value<String> customerId,
      Value<String> installId,
      Value<String> raw,
      Value<String> businessName,
      Value<String> appVersion,
      Value<String> platform,
      Value<int> requestedAt,
      Value<int> importedAt,
      Value<String> status,
      Value<int> rowid,
    });

final class $ActivationRequestsReferences
    extends BaseReferences<_$AdminDatabase, ActivationRequests, RequestRow> {
  $ActivationRequestsReferences(super.$_db, super.$_table, super.$_typedResult);

  static Customers _customerIdTable(_$AdminDatabase db) => db.customers
      .createAlias('activation_requests__customer_id__customers__id');

  $CustomersProcessedTableManager get customerId {
    final $_column = $_itemColumn<String>('customer_id')!;

    final manager = $CustomersTableManager(
      $_db,
      $_db.customers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $ActivationRequestsFilterComposer
    extends Composer<_$AdminDatabase, ActivationRequests> {
  $ActivationRequestsFilterComposer({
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

  ColumnFilters<String> get installId => $composableBuilder(
    column: $table.installId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get raw => $composableBuilder(
    column: $table.raw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  $CustomersFilterComposer get customerId {
    final $CustomersFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomersFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ActivationRequestsOrderingComposer
    extends Composer<_$AdminDatabase, ActivationRequests> {
  $ActivationRequestsOrderingComposer({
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

  ColumnOrderings<String> get installId => $composableBuilder(
    column: $table.installId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get raw => $composableBuilder(
    column: $table.raw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  $CustomersOrderingComposer get customerId {
    final $CustomersOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomersOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ActivationRequestsAnnotationComposer
    extends Composer<_$AdminDatabase, ActivationRequests> {
  $ActivationRequestsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get installId =>
      $composableBuilder(column: $table.installId, builder: (column) => column);

  GeneratedColumn<String> get raw =>
      $composableBuilder(column: $table.raw, builder: (column) => column);

  GeneratedColumn<String> get businessName => $composableBuilder(
    column: $table.businessName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<int> get requestedAt => $composableBuilder(
    column: $table.requestedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get importedAt => $composableBuilder(
    column: $table.importedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  $CustomersAnnotationComposer get customerId {
    final $CustomersAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomersAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $ActivationRequestsTableManager
    extends
        RootTableManager<
          _$AdminDatabase,
          ActivationRequests,
          RequestRow,
          $ActivationRequestsFilterComposer,
          $ActivationRequestsOrderingComposer,
          $ActivationRequestsAnnotationComposer,
          $ActivationRequestsCreateCompanionBuilder,
          $ActivationRequestsUpdateCompanionBuilder,
          (RequestRow, $ActivationRequestsReferences),
          RequestRow,
          PrefetchHooks Function({bool customerId})
        > {
  $ActivationRequestsTableManager(_$AdminDatabase db, ActivationRequests table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $ActivationRequestsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $ActivationRequestsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $ActivationRequestsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String> installId = const Value.absent(),
                Value<String> raw = const Value.absent(),
                Value<String> businessName = const Value.absent(),
                Value<String> appVersion = const Value.absent(),
                Value<String> platform = const Value.absent(),
                Value<int> requestedAt = const Value.absent(),
                Value<int> importedAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActivationRequestsCompanion(
                id: id,
                customerId: customerId,
                installId: installId,
                raw: raw,
                businessName: businessName,
                appVersion: appVersion,
                platform: platform,
                requestedAt: requestedAt,
                importedAt: importedAt,
                status: status,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String customerId,
                required String installId,
                required String raw,
                required String businessName,
                required String appVersion,
                required String platform,
                required int requestedAt,
                required int importedAt,
                required String status,
                Value<int> rowid = const Value.absent(),
              }) => ActivationRequestsCompanion.insert(
                id: id,
                customerId: customerId,
                installId: installId,
                raw: raw,
                businessName: businessName,
                appVersion: appVersion,
                platform: platform,
                requestedAt: requestedAt,
                importedAt: importedAt,
                status: status,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<ActivationRequests, RequestRow>(table),
                  $ActivationRequestsReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({customerId = false}) {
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
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $ActivationRequestsReferences
                            ._customerIdTable(db),
                        referencedColumn: $ActivationRequestsReferences
                            ._customerIdTable(db)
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

typedef $ActivationRequestsProcessedTableManager =
    ProcessedTableManager<
      _$AdminDatabase,
      ActivationRequests,
      RequestRow,
      $ActivationRequestsFilterComposer,
      $ActivationRequestsOrderingComposer,
      $ActivationRequestsAnnotationComposer,
      $ActivationRequestsCreateCompanionBuilder,
      $ActivationRequestsUpdateCompanionBuilder,
      (RequestRow, $ActivationRequestsReferences),
      RequestRow,
      PrefetchHooks Function({bool customerId})
    >;
typedef $LicensesCreateCompanionBuilder = LicensesCompanion Function({
  required String licenseId,
  required String customerId,
  required String installId,
  required String fingerprintJson,
  required String platform,
  required String licenseType,
  required int startsAt,
  Value<int?> expiresAt,
  required int maxRepDevices,
  required String featuresJson,
  required String status,
  required int sequence,
  Value<int> rowid,
});
typedef $LicensesUpdateCompanionBuilder = LicensesCompanion Function({
  Value<String> licenseId,
  Value<String> customerId,
  Value<String> installId,
  Value<String> fingerprintJson,
  Value<String> platform,
  Value<String> licenseType,
  Value<int> startsAt,
  Value<int?> expiresAt,
  Value<int> maxRepDevices,
  Value<String> featuresJson,
  Value<String> status,
  Value<int> sequence,
  Value<int> rowid,
});

final class $LicensesReferences
    extends BaseReferences<_$AdminDatabase, Licenses, LicenseRow> {
  $LicensesReferences(super.$_db, super.$_table, super.$_typedResult);

  static Customers _customerIdTable(_$AdminDatabase db) =>
      db.customers.createAlias('licenses__customer_id__customers__id');

  $CustomersProcessedTableManager get customerId {
    final $_column = $_itemColumn<String>('customer_id')!;

    final manager = $CustomersTableManager(
      $_db,
      $_db.customers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_customerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<Issuances, List<Issuance>> _issuancesRefsTable(
    _$AdminDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.issuances,
    aliasName: 'licenses__license_id__issuances__license_id',
  );

  $IssuancesProcessedTableManager get issuancesRefs {
    final manager = $IssuancesTableManager($_db, $_db.issuances).filter(
      (f) =>
          f.licenseId.licenseId.sqlEquals($_itemColumn<String>('license_id')!),
    );

    final cache = $_typedResult.readTableOrNull(_issuancesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $LicensesFilterComposer extends Composer<_$AdminDatabase, Licenses> {
  $LicensesFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get licenseId => $composableBuilder(
    column: $table.licenseId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get installId => $composableBuilder(
    column: $table.installId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprintJson => $composableBuilder(
    column: $table.fingerprintJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get licenseType => $composableBuilder(
    column: $table.licenseType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxRepDevices => $composableBuilder(
    column: $table.maxRepDevices,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get featuresJson => $composableBuilder(
    column: $table.featuresJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  $CustomersFilterComposer get customerId {
    final $CustomersFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomersFilterComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> issuancesRefs(
    Expression<bool> Function($IssuancesFilterComposer f) f,
  ) {
    final $IssuancesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.licenseId,
      referencedTable: $db.issuances,
      getReferencedColumn: (t) => t.licenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $IssuancesFilterComposer(
            $db: $db,
            $table: $db.issuances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LicensesOrderingComposer extends Composer<_$AdminDatabase, Licenses> {
  $LicensesOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get licenseId => $composableBuilder(
    column: $table.licenseId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get installId => $composableBuilder(
    column: $table.installId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprintJson => $composableBuilder(
    column: $table.fingerprintJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get platform => $composableBuilder(
    column: $table.platform,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get licenseType => $composableBuilder(
    column: $table.licenseType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startsAt => $composableBuilder(
    column: $table.startsAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiresAt => $composableBuilder(
    column: $table.expiresAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxRepDevices => $composableBuilder(
    column: $table.maxRepDevices,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get featuresJson => $composableBuilder(
    column: $table.featuresJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  $CustomersOrderingComposer get customerId {
    final $CustomersOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomersOrderingComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $LicensesAnnotationComposer extends Composer<_$AdminDatabase, Licenses> {
  $LicensesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get licenseId =>
      $composableBuilder(column: $table.licenseId, builder: (column) => column);

  GeneratedColumn<String> get installId =>
      $composableBuilder(column: $table.installId, builder: (column) => column);

  GeneratedColumn<String> get fingerprintJson => $composableBuilder(
    column: $table.fingerprintJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get platform =>
      $composableBuilder(column: $table.platform, builder: (column) => column);

  GeneratedColumn<String> get licenseType => $composableBuilder(
    column: $table.licenseType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startsAt =>
      $composableBuilder(column: $table.startsAt, builder: (column) => column);

  GeneratedColumn<int> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<int> get maxRepDevices => $composableBuilder(
    column: $table.maxRepDevices,
    builder: (column) => column,
  );

  GeneratedColumn<String> get featuresJson => $composableBuilder(
    column: $table.featuresJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  $CustomersAnnotationComposer get customerId {
    final $CustomersAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.customerId,
      referencedTable: $db.customers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $CustomersAnnotationComposer(
            $db: $db,
            $table: $db.customers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> issuancesRefs<T extends Object>(
    Expression<T> Function($IssuancesAnnotationComposer a) f,
  ) {
    final $IssuancesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.licenseId,
      referencedTable: $db.issuances,
      getReferencedColumn: (t) => t.licenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $IssuancesAnnotationComposer(
            $db: $db,
            $table: $db.issuances,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $LicensesTableManager
    extends
        RootTableManager<
          _$AdminDatabase,
          Licenses,
          LicenseRow,
          $LicensesFilterComposer,
          $LicensesOrderingComposer,
          $LicensesAnnotationComposer,
          $LicensesCreateCompanionBuilder,
          $LicensesUpdateCompanionBuilder,
          (LicenseRow, $LicensesReferences),
          LicenseRow,
          PrefetchHooks Function({bool customerId, bool issuancesRefs})
        > {
  $LicensesTableManager(_$AdminDatabase db, Licenses table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $LicensesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $LicensesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $LicensesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> licenseId = const Value.absent(),
                Value<String> customerId = const Value.absent(),
                Value<String> installId = const Value.absent(),
                Value<String> fingerprintJson = const Value.absent(),
                Value<String> platform = const Value.absent(),
                Value<String> licenseType = const Value.absent(),
                Value<int> startsAt = const Value.absent(),
                Value<int?> expiresAt = const Value.absent(),
                Value<int> maxRepDevices = const Value.absent(),
                Value<String> featuresJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LicensesCompanion(
                licenseId: licenseId,
                customerId: customerId,
                installId: installId,
                fingerprintJson: fingerprintJson,
                platform: platform,
                licenseType: licenseType,
                startsAt: startsAt,
                expiresAt: expiresAt,
                maxRepDevices: maxRepDevices,
                featuresJson: featuresJson,
                status: status,
                sequence: sequence,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String licenseId,
                required String customerId,
                required String installId,
                required String fingerprintJson,
                required String platform,
                required String licenseType,
                required int startsAt,
                Value<int?> expiresAt = const Value.absent(),
                required int maxRepDevices,
                required String featuresJson,
                required String status,
                required int sequence,
                Value<int> rowid = const Value.absent(),
              }) => LicensesCompanion.insert(
                licenseId: licenseId,
                customerId: customerId,
                installId: installId,
                fingerprintJson: fingerprintJson,
                platform: platform,
                licenseType: licenseType,
                startsAt: startsAt,
                expiresAt: expiresAt,
                maxRepDevices: maxRepDevices,
                featuresJson: featuresJson,
                status: status,
                sequence: sequence,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Licenses, LicenseRow>(table),
                  $LicensesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({customerId = false, issuancesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (issuancesRefs) db.issuances],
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
                    if (customerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.customerId,
                        referencedTable: $LicensesReferences._customerIdTable(
                          db,
                        ),
                        referencedColumn: $LicensesReferences
                            ._customerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (issuancesRefs)
                    await $_getPrefetchedDataByColumns<
                      LicenseRow,
                      Licenses,
                      Issuance,
                      Issuances
                    >(
                      currentTable: table,
                      referencedTable: $LicensesReferences._issuancesRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $LicensesReferences(db, table, p0).issuancesRefs,
                      currentColumn: 'license_id',
                      referencedColumn: 'license_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $LicensesProcessedTableManager =
    ProcessedTableManager<
      _$AdminDatabase,
      Licenses,
      LicenseRow,
      $LicensesFilterComposer,
      $LicensesOrderingComposer,
      $LicensesAnnotationComposer,
      $LicensesCreateCompanionBuilder,
      $LicensesUpdateCompanionBuilder,
      (LicenseRow, $LicensesReferences),
      LicenseRow,
      PrefetchHooks Function({bool customerId, bool issuancesRefs})
    >;
typedef $IssuancesCreateCompanionBuilder = IssuancesCompanion Function({
  required String id,
  required String licenseId,
  required int sequence,
  required String keyId,
  required String file,
  required String reason,
  Value<String?> note,
  required String issuedBy,
  required int issuedAt,
  Value<int> rowid,
});
typedef $IssuancesUpdateCompanionBuilder = IssuancesCompanion Function({
  Value<String> id,
  Value<String> licenseId,
  Value<int> sequence,
  Value<String> keyId,
  Value<String> file,
  Value<String> reason,
  Value<String?> note,
  Value<String> issuedBy,
  Value<int> issuedAt,
  Value<int> rowid,
});

final class $IssuancesReferences
    extends BaseReferences<_$AdminDatabase, Issuances, Issuance> {
  $IssuancesReferences(super.$_db, super.$_table, super.$_typedResult);

  static Licenses _licenseIdTable(_$AdminDatabase db) =>
      db.licenses.createAlias('issuances__license_id__licenses__license_id');

  $LicensesProcessedTableManager get licenseId {
    final $_column = $_itemColumn<String>('license_id')!;

    final manager = $LicensesTableManager(
      $_db,
      $_db.licenses,
    ).filter((f) => f.licenseId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_licenseIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static AdminUsers _issuedByTable(_$AdminDatabase db) =>
      db.adminUsers.createAlias('issuances__issued_by__admin_users__id');

  $AdminUsersProcessedTableManager get issuedBy {
    final $_column = $_itemColumn<String>('issued_by')!;

    final manager = $AdminUsersTableManager(
      $_db,
      $_db.adminUsers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_issuedByTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $IssuancesFilterComposer extends Composer<_$AdminDatabase, Issuances> {
  $IssuancesFilterComposer({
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

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyId => $composableBuilder(
    column: $table.keyId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get file => $composableBuilder(
    column: $table.file,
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

  ColumnFilters<int> get issuedAt => $composableBuilder(
    column: $table.issuedAt,
    builder: (column) => ColumnFilters(column),
  );

  $LicensesFilterComposer get licenseId {
    final $LicensesFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.licenseId,
      referencedTable: $db.licenses,
      getReferencedColumn: (t) => t.licenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LicensesFilterComposer(
            $db: $db,
            $table: $db.licenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $AdminUsersFilterComposer get issuedBy {
    final $AdminUsersFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.issuedBy,
      referencedTable: $db.adminUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AdminUsersFilterComposer(
            $db: $db,
            $table: $db.adminUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $IssuancesOrderingComposer extends Composer<_$AdminDatabase, Issuances> {
  $IssuancesOrderingComposer({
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

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyId => $composableBuilder(
    column: $table.keyId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get file => $composableBuilder(
    column: $table.file,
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

  ColumnOrderings<int> get issuedAt => $composableBuilder(
    column: $table.issuedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $LicensesOrderingComposer get licenseId {
    final $LicensesOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.licenseId,
      referencedTable: $db.licenses,
      getReferencedColumn: (t) => t.licenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LicensesOrderingComposer(
            $db: $db,
            $table: $db.licenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $AdminUsersOrderingComposer get issuedBy {
    final $AdminUsersOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.issuedBy,
      referencedTable: $db.adminUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AdminUsersOrderingComposer(
            $db: $db,
            $table: $db.adminUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $IssuancesAnnotationComposer
    extends Composer<_$AdminDatabase, Issuances> {
  $IssuancesAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get keyId =>
      $composableBuilder(column: $table.keyId, builder: (column) => column);

  GeneratedColumn<String> get file =>
      $composableBuilder(column: $table.file, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get issuedAt =>
      $composableBuilder(column: $table.issuedAt, builder: (column) => column);

  $LicensesAnnotationComposer get licenseId {
    final $LicensesAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.licenseId,
      referencedTable: $db.licenses,
      getReferencedColumn: (t) => t.licenseId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $LicensesAnnotationComposer(
            $db: $db,
            $table: $db.licenses,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $AdminUsersAnnotationComposer get issuedBy {
    final $AdminUsersAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.issuedBy,
      referencedTable: $db.adminUsers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $AdminUsersAnnotationComposer(
            $db: $db,
            $table: $db.adminUsers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $IssuancesTableManager
    extends
        RootTableManager<
          _$AdminDatabase,
          Issuances,
          Issuance,
          $IssuancesFilterComposer,
          $IssuancesOrderingComposer,
          $IssuancesAnnotationComposer,
          $IssuancesCreateCompanionBuilder,
          $IssuancesUpdateCompanionBuilder,
          (Issuance, $IssuancesReferences),
          Issuance,
          PrefetchHooks Function({bool licenseId, bool issuedBy})
        > {
  $IssuancesTableManager(_$AdminDatabase db, Issuances table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $IssuancesFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $IssuancesOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $IssuancesAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> licenseId = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<String> keyId = const Value.absent(),
                Value<String> file = const Value.absent(),
                Value<String> reason = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> issuedBy = const Value.absent(),
                Value<int> issuedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IssuancesCompanion(
                id: id,
                licenseId: licenseId,
                sequence: sequence,
                keyId: keyId,
                file: file,
                reason: reason,
                note: note,
                issuedBy: issuedBy,
                issuedAt: issuedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String licenseId,
                required int sequence,
                required String keyId,
                required String file,
                required String reason,
                Value<String?> note = const Value.absent(),
                required String issuedBy,
                required int issuedAt,
                Value<int> rowid = const Value.absent(),
              }) => IssuancesCompanion.insert(
                id: id,
                licenseId: licenseId,
                sequence: sequence,
                keyId: keyId,
                file: file,
                reason: reason,
                note: note,
                issuedBy: issuedBy,
                issuedAt: issuedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<Issuances, Issuance>(table),
                  $IssuancesReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({licenseId = false, issuedBy = false}) {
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
                    if (licenseId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.licenseId,
                        referencedTable: $IssuancesReferences._licenseIdTable(
                          db,
                        ),
                        referencedColumn: $IssuancesReferences
                            ._licenseIdTable(db)
                            .licenseId,
                      ) as T;
                    }
                    if (issuedBy) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.issuedBy,
                        referencedTable: $IssuancesReferences._issuedByTable(
                          db,
                        ),
                        referencedColumn: $IssuancesReferences
                            ._issuedByTable(db)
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

typedef $IssuancesProcessedTableManager =
    ProcessedTableManager<
      _$AdminDatabase,
      Issuances,
      Issuance,
      $IssuancesFilterComposer,
      $IssuancesOrderingComposer,
      $IssuancesAnnotationComposer,
      $IssuancesCreateCompanionBuilder,
      $IssuancesUpdateCompanionBuilder,
      (Issuance, $IssuancesReferences),
      Issuance,
      PrefetchHooks Function({bool licenseId, bool issuedBy})
    >;
typedef $AuditLogsCreateCompanionBuilder = AuditLogsCompanion Function({
  Value<int> seq,
  required int at,
  Value<String?> adminId,
  required String action,
  Value<String?> entityId,
  Value<String?> detailJson,
  required String prevHash,
  required String hash,
});
typedef $AuditLogsUpdateCompanionBuilder = AuditLogsCompanion Function({
  Value<int> seq,
  Value<int> at,
  Value<String?> adminId,
  Value<String> action,
  Value<String?> entityId,
  Value<String?> detailJson,
  Value<String> prevHash,
  Value<String> hash,
});

class $AuditLogsFilterComposer extends Composer<_$AdminDatabase, AuditLogs> {
  $AuditLogsFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get adminId => $composableBuilder(
    column: $table.adminId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prevHash => $composableBuilder(
    column: $table.prevHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnFilters(column),
  );
}

class $AuditLogsOrderingComposer extends Composer<_$AdminDatabase, AuditLogs> {
  $AuditLogsOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get adminId => $composableBuilder(
    column: $table.adminId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prevHash => $composableBuilder(
    column: $table.prevHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hash => $composableBuilder(
    column: $table.hash,
    builder: (column) => ColumnOrderings(column),
  );
}

class $AuditLogsAnnotationComposer
    extends Composer<_$AdminDatabase, AuditLogs> {
  $AuditLogsAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<int> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get adminId =>
      $composableBuilder(column: $table.adminId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prevHash =>
      $composableBuilder(column: $table.prevHash, builder: (column) => column);

  GeneratedColumn<String> get hash =>
      $composableBuilder(column: $table.hash, builder: (column) => column);
}

class $AuditLogsTableManager
    extends
        RootTableManager<
          _$AdminDatabase,
          AuditLogs,
          AuditLog,
          $AuditLogsFilterComposer,
          $AuditLogsOrderingComposer,
          $AuditLogsAnnotationComposer,
          $AuditLogsCreateCompanionBuilder,
          $AuditLogsUpdateCompanionBuilder,
          (AuditLog, BaseReferences<_$AdminDatabase, AuditLogs, AuditLog>),
          AuditLog,
          PrefetchHooks Function()
        > {
  $AuditLogsTableManager(_$AdminDatabase db, AuditLogs table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $AuditLogsFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $AuditLogsOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $AuditLogsAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<int> at = const Value.absent(),
                Value<String?> adminId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String?> entityId = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                Value<String> prevHash = const Value.absent(),
                Value<String> hash = const Value.absent(),
              }) => AuditLogsCompanion(
                seq: seq,
                at: at,
                adminId: adminId,
                action: action,
                entityId: entityId,
                detailJson: detailJson,
                prevHash: prevHash,
                hash: hash,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required int at,
                Value<String?> adminId = const Value.absent(),
                required String action,
                Value<String?> entityId = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                required String prevHash,
                required String hash,
              }) => AuditLogsCompanion.insert(
                seq: seq,
                at: at,
                adminId: adminId,
                action: action,
                entityId: entityId,
                detailJson: detailJson,
                prevHash: prevHash,
                hash: hash,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<AuditLogs, AuditLog>(table),
                  BaseReferences<_$AdminDatabase, AuditLogs, AuditLog>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $AuditLogsProcessedTableManager =
    ProcessedTableManager<
      _$AdminDatabase,
      AuditLogs,
      AuditLog,
      $AuditLogsFilterComposer,
      $AuditLogsOrderingComposer,
      $AuditLogsAnnotationComposer,
      $AuditLogsCreateCompanionBuilder,
      $AuditLogsUpdateCompanionBuilder,
      (AuditLog, BaseReferences<_$AdminDatabase, AuditLogs, AuditLog>),
      AuditLog,
      PrefetchHooks Function()
    >;

class $AdminDatabaseManager {
  final _$AdminDatabase _db;
  $AdminDatabaseManager(this._db);
  $AdminUsersTableManager get adminUsers =>
      $AdminUsersTableManager(_db, _db.adminUsers);
  $CustomersTableManager get customers =>
      $CustomersTableManager(_db, _db.customers);
  $ActivationRequestsTableManager get activationRequests =>
      $ActivationRequestsTableManager(_db, _db.activationRequests);
  $LicensesTableManager get licenses =>
      $LicensesTableManager(_db, _db.licenses);
  $IssuancesTableManager get issuances =>
      $IssuancesTableManager(_db, _db.issuances);
  $AuditLogsTableManager get auditLogs =>
      $AuditLogsTableManager(_db, _db.auditLogs);
}
