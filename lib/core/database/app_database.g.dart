// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $UsersTableTable extends UsersTable
    with TableInfo<$UsersTableTable, UsersTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $UsersTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    email,
    role,
    status,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'users';
  @override
  VerificationContext validateIntegrity(
    Insertable<UsersTableData> instance, {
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
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    } else if (isInserting) {
      context.missing(_emailMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  UsersTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return UsersTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $UsersTableTable createAlias(String alias) {
    return $UsersTableTable(attachedDatabase, alias);
  }
}

class UsersTableData extends DataClass implements Insertable<UsersTableData> {
  final String id;
  final String name;
  final String email;
  final String role;
  final String status;
  final String? syncedAt;
  const UsersTableData({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['email'] = Variable<String>(email);
    map['role'] = Variable<String>(role);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  UsersTableCompanion toCompanion(bool nullToAbsent) {
    return UsersTableCompanion(
      id: Value(id),
      name: Value(name),
      email: Value(email),
      role: Value(role),
      status: Value(status),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory UsersTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return UsersTableData(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      email: serializer.fromJson<String>(json['email']),
      role: serializer.fromJson<String>(json['role']),
      status: serializer.fromJson<String>(json['status']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'email': serializer.toJson<String>(email),
      'role': serializer.toJson<String>(role),
      'status': serializer.toJson<String>(status),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  UsersTableData copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    String? status,
    Value<String?> syncedAt = const Value.absent(),
  }) => UsersTableData(
    id: id ?? this.id,
    name: name ?? this.name,
    email: email ?? this.email,
    role: role ?? this.role,
    status: status ?? this.status,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  UsersTableData copyWithCompanion(UsersTableCompanion data) {
    return UsersTableData(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      email: data.email.present ? data.email.value : this.email,
      role: data.role.present ? data.role.value : this.role,
      status: data.status.present ? data.status.value : this.status,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('UsersTableData(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('email: $email, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, email, role, status, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is UsersTableData &&
          other.id == this.id &&
          other.name == this.name &&
          other.email == this.email &&
          other.role == this.role &&
          other.status == this.status &&
          other.syncedAt == this.syncedAt);
}

class UsersTableCompanion extends UpdateCompanion<UsersTableData> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> email;
  final Value<String> role;
  final Value<String> status;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const UsersTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.email = const Value.absent(),
    this.role = const Value.absent(),
    this.status = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  UsersTableCompanion.insert({
    required String id,
    required String name,
    required String email,
    required String role,
    required String status,
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       email = Value(email),
       role = Value(role),
       status = Value(status);
  static Insertable<UsersTableData> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? email,
    Expression<String>? role,
    Expression<String>? status,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (email != null) 'email': email,
      if (role != null) 'role': role,
      if (status != null) 'status': status,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  UsersTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? email,
    Value<String>? role,
    Value<String>? status,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return UsersTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
      syncedAt: syncedAt ?? this.syncedAt,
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
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('UsersTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('email: $email, ')
          ..write('role: $role, ')
          ..write('status: $status, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShippingSessionsTableTable extends ShippingSessionsTable
    with TableInfo<$ShippingSessionsTableTable, ShippingSessionsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShippingSessionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _assignmentNoMeta = const VerificationMeta(
    'assignmentNo',
  );
  @override
  late final GeneratedColumn<String> assignmentNo = GeneratedColumn<String>(
    'assignment_no',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cargoNameMeta = const VerificationMeta(
    'cargoName',
  );
  @override
  late final GeneratedColumn<String> cargoName = GeneratedColumn<String>(
    'cargo_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalQuantityMeta = const VerificationMeta(
    'totalQuantity',
  );
  @override
  late final GeneratedColumn<double> totalQuantity = GeneratedColumn<double>(
    'total_quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    assignmentNo,
    cargoName,
    totalQuantity,
    unit,
    status,
    customerName,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shipping_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShippingSessionsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('assignment_no')) {
      context.handle(
        _assignmentNoMeta,
        assignmentNo.isAcceptableOrUnknown(
          data['assignment_no']!,
          _assignmentNoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_assignmentNoMeta);
    }
    if (data.containsKey('cargo_name')) {
      context.handle(
        _cargoNameMeta,
        cargoName.isAcceptableOrUnknown(data['cargo_name']!, _cargoNameMeta),
      );
    } else if (isInserting) {
      context.missing(_cargoNameMeta);
    }
    if (data.containsKey('total_quantity')) {
      context.handle(
        _totalQuantityMeta,
        totalQuantity.isAcceptableOrUnknown(
          data['total_quantity']!,
          _totalQuantityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalQuantityMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_customerNameMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShippingSessionsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShippingSessionsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      assignmentNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assignment_no'],
      )!,
      cargoName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cargo_name'],
      )!,
      totalQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_quantity'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $ShippingSessionsTableTable createAlias(String alias) {
    return $ShippingSessionsTableTable(attachedDatabase, alias);
  }
}

class ShippingSessionsTableData extends DataClass
    implements Insertable<ShippingSessionsTableData> {
  final String id;
  final String assignmentNo;
  final String cargoName;
  final double totalQuantity;
  final String unit;
  final String status;
  final String customerName;
  final String? syncedAt;
  const ShippingSessionsTableData({
    required this.id,
    required this.assignmentNo,
    required this.cargoName,
    required this.totalQuantity,
    required this.unit,
    required this.status,
    required this.customerName,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['assignment_no'] = Variable<String>(assignmentNo);
    map['cargo_name'] = Variable<String>(cargoName);
    map['total_quantity'] = Variable<double>(totalQuantity);
    map['unit'] = Variable<String>(unit);
    map['status'] = Variable<String>(status);
    map['customer_name'] = Variable<String>(customerName);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  ShippingSessionsTableCompanion toCompanion(bool nullToAbsent) {
    return ShippingSessionsTableCompanion(
      id: Value(id),
      assignmentNo: Value(assignmentNo),
      cargoName: Value(cargoName),
      totalQuantity: Value(totalQuantity),
      unit: Value(unit),
      status: Value(status),
      customerName: Value(customerName),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory ShippingSessionsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShippingSessionsTableData(
      id: serializer.fromJson<String>(json['id']),
      assignmentNo: serializer.fromJson<String>(json['assignmentNo']),
      cargoName: serializer.fromJson<String>(json['cargoName']),
      totalQuantity: serializer.fromJson<double>(json['totalQuantity']),
      unit: serializer.fromJson<String>(json['unit']),
      status: serializer.fromJson<String>(json['status']),
      customerName: serializer.fromJson<String>(json['customerName']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'assignmentNo': serializer.toJson<String>(assignmentNo),
      'cargoName': serializer.toJson<String>(cargoName),
      'totalQuantity': serializer.toJson<double>(totalQuantity),
      'unit': serializer.toJson<String>(unit),
      'status': serializer.toJson<String>(status),
      'customerName': serializer.toJson<String>(customerName),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  ShippingSessionsTableData copyWith({
    String? id,
    String? assignmentNo,
    String? cargoName,
    double? totalQuantity,
    String? unit,
    String? status,
    String? customerName,
    Value<String?> syncedAt = const Value.absent(),
  }) => ShippingSessionsTableData(
    id: id ?? this.id,
    assignmentNo: assignmentNo ?? this.assignmentNo,
    cargoName: cargoName ?? this.cargoName,
    totalQuantity: totalQuantity ?? this.totalQuantity,
    unit: unit ?? this.unit,
    status: status ?? this.status,
    customerName: customerName ?? this.customerName,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  ShippingSessionsTableData copyWithCompanion(
    ShippingSessionsTableCompanion data,
  ) {
    return ShippingSessionsTableData(
      id: data.id.present ? data.id.value : this.id,
      assignmentNo: data.assignmentNo.present
          ? data.assignmentNo.value
          : this.assignmentNo,
      cargoName: data.cargoName.present ? data.cargoName.value : this.cargoName,
      totalQuantity: data.totalQuantity.present
          ? data.totalQuantity.value
          : this.totalQuantity,
      unit: data.unit.present ? data.unit.value : this.unit,
      status: data.status.present ? data.status.value : this.status,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShippingSessionsTableData(')
          ..write('id: $id, ')
          ..write('assignmentNo: $assignmentNo, ')
          ..write('cargoName: $cargoName, ')
          ..write('totalQuantity: $totalQuantity, ')
          ..write('unit: $unit, ')
          ..write('status: $status, ')
          ..write('customerName: $customerName, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    assignmentNo,
    cargoName,
    totalQuantity,
    unit,
    status,
    customerName,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShippingSessionsTableData &&
          other.id == this.id &&
          other.assignmentNo == this.assignmentNo &&
          other.cargoName == this.cargoName &&
          other.totalQuantity == this.totalQuantity &&
          other.unit == this.unit &&
          other.status == this.status &&
          other.customerName == this.customerName &&
          other.syncedAt == this.syncedAt);
}

class ShippingSessionsTableCompanion
    extends UpdateCompanion<ShippingSessionsTableData> {
  final Value<String> id;
  final Value<String> assignmentNo;
  final Value<String> cargoName;
  final Value<double> totalQuantity;
  final Value<String> unit;
  final Value<String> status;
  final Value<String> customerName;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const ShippingSessionsTableCompanion({
    this.id = const Value.absent(),
    this.assignmentNo = const Value.absent(),
    this.cargoName = const Value.absent(),
    this.totalQuantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.status = const Value.absent(),
    this.customerName = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShippingSessionsTableCompanion.insert({
    required String id,
    required String assignmentNo,
    required String cargoName,
    required double totalQuantity,
    required String unit,
    required String status,
    required String customerName,
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       assignmentNo = Value(assignmentNo),
       cargoName = Value(cargoName),
       totalQuantity = Value(totalQuantity),
       unit = Value(unit),
       status = Value(status),
       customerName = Value(customerName);
  static Insertable<ShippingSessionsTableData> custom({
    Expression<String>? id,
    Expression<String>? assignmentNo,
    Expression<String>? cargoName,
    Expression<double>? totalQuantity,
    Expression<String>? unit,
    Expression<String>? status,
    Expression<String>? customerName,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (assignmentNo != null) 'assignment_no': assignmentNo,
      if (cargoName != null) 'cargo_name': cargoName,
      if (totalQuantity != null) 'total_quantity': totalQuantity,
      if (unit != null) 'unit': unit,
      if (status != null) 'status': status,
      if (customerName != null) 'customer_name': customerName,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShippingSessionsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? assignmentNo,
    Value<String>? cargoName,
    Value<double>? totalQuantity,
    Value<String>? unit,
    Value<String>? status,
    Value<String>? customerName,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return ShippingSessionsTableCompanion(
      id: id ?? this.id,
      assignmentNo: assignmentNo ?? this.assignmentNo,
      cargoName: cargoName ?? this.cargoName,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      unit: unit ?? this.unit,
      status: status ?? this.status,
      customerName: customerName ?? this.customerName,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (assignmentNo.present) {
      map['assignment_no'] = Variable<String>(assignmentNo.value);
    }
    if (cargoName.present) {
      map['cargo_name'] = Variable<String>(cargoName.value);
    }
    if (totalQuantity.present) {
      map['total_quantity'] = Variable<double>(totalQuantity.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShippingSessionsTableCompanion(')
          ..write('id: $id, ')
          ..write('assignmentNo: $assignmentNo, ')
          ..write('cargoName: $cargoName, ')
          ..write('totalQuantity: $totalQuantity, ')
          ..write('unit: $unit, ')
          ..write('status: $status, ')
          ..write('customerName: $customerName, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionCheckpointsTableTable extends SessionCheckpointsTable
    with TableInfo<$SessionCheckpointsTableTable, SessionCheckpointsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionCheckpointsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shippingSessionIdMeta = const VerificationMeta(
    'shippingSessionId',
  );
  @override
  late final GeneratedColumn<String>
  shippingSessionId = GeneratedColumn<String>(
    'shipping_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shipping_sessions (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _picUserIdMeta = const VerificationMeta(
    'picUserId',
  );
  @override
  late final GeneratedColumn<String> picUserId = GeneratedColumn<String>(
    'pic_user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id) ON UPDATE CASCADE ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _templateSnapshotMeta = const VerificationMeta(
    'templateSnapshot',
  );
  @override
  late final GeneratedColumn<String> templateSnapshot = GeneratedColumn<String>(
    'template_snapshot',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPendingCompletionMeta =
      const VerificationMeta('isPendingCompletion');
  @override
  late final GeneratedColumn<bool> isPendingCompletion = GeneratedColumn<bool>(
    'is_pending_completion',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pending_completion" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shippingSessionId,
    sequence,
    name,
    status,
    picUserId,
    templateSnapshot,
    isPendingCompletion,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_checkpoints';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionCheckpointsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shipping_session_id')) {
      context.handle(
        _shippingSessionIdMeta,
        shippingSessionId.isAcceptableOrUnknown(
          data['shipping_session_id']!,
          _shippingSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shippingSessionIdMeta);
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
      );
    } else if (isInserting) {
      context.missing(_sequenceMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('pic_user_id')) {
      context.handle(
        _picUserIdMeta,
        picUserId.isAcceptableOrUnknown(data['pic_user_id']!, _picUserIdMeta),
      );
    }
    if (data.containsKey('template_snapshot')) {
      context.handle(
        _templateSnapshotMeta,
        templateSnapshot.isAcceptableOrUnknown(
          data['template_snapshot']!,
          _templateSnapshotMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_templateSnapshotMeta);
    }
    if (data.containsKey('is_pending_completion')) {
      context.handle(
        _isPendingCompletionMeta,
        isPendingCompletion.isAcceptableOrUnknown(
          data['is_pending_completion']!,
          _isPendingCompletionMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {shippingSessionId, sequence},
  ];
  @override
  SessionCheckpointsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionCheckpointsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shippingSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shipping_session_id'],
      )!,
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      picUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pic_user_id'],
      ),
      templateSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_snapshot'],
      )!,
      isPendingCompletion: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pending_completion'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $SessionCheckpointsTableTable createAlias(String alias) {
    return $SessionCheckpointsTableTable(attachedDatabase, alias);
  }
}

class SessionCheckpointsTableData extends DataClass
    implements Insertable<SessionCheckpointsTableData> {
  final String id;
  final String shippingSessionId;
  final int sequence;
  final String name;
  final String status;
  final String? picUserId;
  final String templateSnapshot;
  final bool isPendingCompletion;
  final String? syncedAt;
  const SessionCheckpointsTableData({
    required this.id,
    required this.shippingSessionId,
    required this.sequence,
    required this.name,
    required this.status,
    this.picUserId,
    required this.templateSnapshot,
    required this.isPendingCompletion,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shipping_session_id'] = Variable<String>(shippingSessionId);
    map['sequence'] = Variable<int>(sequence);
    map['name'] = Variable<String>(name);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || picUserId != null) {
      map['pic_user_id'] = Variable<String>(picUserId);
    }
    map['template_snapshot'] = Variable<String>(templateSnapshot);
    map['is_pending_completion'] = Variable<bool>(isPendingCompletion);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  SessionCheckpointsTableCompanion toCompanion(bool nullToAbsent) {
    return SessionCheckpointsTableCompanion(
      id: Value(id),
      shippingSessionId: Value(shippingSessionId),
      sequence: Value(sequence),
      name: Value(name),
      status: Value(status),
      picUserId: picUserId == null && nullToAbsent
          ? const Value.absent()
          : Value(picUserId),
      templateSnapshot: Value(templateSnapshot),
      isPendingCompletion: Value(isPendingCompletion),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory SessionCheckpointsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionCheckpointsTableData(
      id: serializer.fromJson<String>(json['id']),
      shippingSessionId: serializer.fromJson<String>(json['shippingSessionId']),
      sequence: serializer.fromJson<int>(json['sequence']),
      name: serializer.fromJson<String>(json['name']),
      status: serializer.fromJson<String>(json['status']),
      picUserId: serializer.fromJson<String?>(json['picUserId']),
      templateSnapshot: serializer.fromJson<String>(json['templateSnapshot']),
      isPendingCompletion: serializer.fromJson<bool>(
        json['isPendingCompletion'],
      ),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shippingSessionId': serializer.toJson<String>(shippingSessionId),
      'sequence': serializer.toJson<int>(sequence),
      'name': serializer.toJson<String>(name),
      'status': serializer.toJson<String>(status),
      'picUserId': serializer.toJson<String?>(picUserId),
      'templateSnapshot': serializer.toJson<String>(templateSnapshot),
      'isPendingCompletion': serializer.toJson<bool>(isPendingCompletion),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  SessionCheckpointsTableData copyWith({
    String? id,
    String? shippingSessionId,
    int? sequence,
    String? name,
    String? status,
    Value<String?> picUserId = const Value.absent(),
    String? templateSnapshot,
    bool? isPendingCompletion,
    Value<String?> syncedAt = const Value.absent(),
  }) => SessionCheckpointsTableData(
    id: id ?? this.id,
    shippingSessionId: shippingSessionId ?? this.shippingSessionId,
    sequence: sequence ?? this.sequence,
    name: name ?? this.name,
    status: status ?? this.status,
    picUserId: picUserId.present ? picUserId.value : this.picUserId,
    templateSnapshot: templateSnapshot ?? this.templateSnapshot,
    isPendingCompletion: isPendingCompletion ?? this.isPendingCompletion,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  SessionCheckpointsTableData copyWithCompanion(
    SessionCheckpointsTableCompanion data,
  ) {
    return SessionCheckpointsTableData(
      id: data.id.present ? data.id.value : this.id,
      shippingSessionId: data.shippingSessionId.present
          ? data.shippingSessionId.value
          : this.shippingSessionId,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      name: data.name.present ? data.name.value : this.name,
      status: data.status.present ? data.status.value : this.status,
      picUserId: data.picUserId.present ? data.picUserId.value : this.picUserId,
      templateSnapshot: data.templateSnapshot.present
          ? data.templateSnapshot.value
          : this.templateSnapshot,
      isPendingCompletion: data.isPendingCompletion.present
          ? data.isPendingCompletion.value
          : this.isPendingCompletion,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionCheckpointsTableData(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('sequence: $sequence, ')
          ..write('name: $name, ')
          ..write('status: $status, ')
          ..write('picUserId: $picUserId, ')
          ..write('templateSnapshot: $templateSnapshot, ')
          ..write('isPendingCompletion: $isPendingCompletion, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shippingSessionId,
    sequence,
    name,
    status,
    picUserId,
    templateSnapshot,
    isPendingCompletion,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionCheckpointsTableData &&
          other.id == this.id &&
          other.shippingSessionId == this.shippingSessionId &&
          other.sequence == this.sequence &&
          other.name == this.name &&
          other.status == this.status &&
          other.picUserId == this.picUserId &&
          other.templateSnapshot == this.templateSnapshot &&
          other.isPendingCompletion == this.isPendingCompletion &&
          other.syncedAt == this.syncedAt);
}

class SessionCheckpointsTableCompanion
    extends UpdateCompanion<SessionCheckpointsTableData> {
  final Value<String> id;
  final Value<String> shippingSessionId;
  final Value<int> sequence;
  final Value<String> name;
  final Value<String> status;
  final Value<String?> picUserId;
  final Value<String> templateSnapshot;
  final Value<bool> isPendingCompletion;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const SessionCheckpointsTableCompanion({
    this.id = const Value.absent(),
    this.shippingSessionId = const Value.absent(),
    this.sequence = const Value.absent(),
    this.name = const Value.absent(),
    this.status = const Value.absent(),
    this.picUserId = const Value.absent(),
    this.templateSnapshot = const Value.absent(),
    this.isPendingCompletion = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionCheckpointsTableCompanion.insert({
    required String id,
    required String shippingSessionId,
    required int sequence,
    required String name,
    required String status,
    this.picUserId = const Value.absent(),
    required String templateSnapshot,
    this.isPendingCompletion = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shippingSessionId = Value(shippingSessionId),
       sequence = Value(sequence),
       name = Value(name),
       status = Value(status),
       templateSnapshot = Value(templateSnapshot);
  static Insertable<SessionCheckpointsTableData> custom({
    Expression<String>? id,
    Expression<String>? shippingSessionId,
    Expression<int>? sequence,
    Expression<String>? name,
    Expression<String>? status,
    Expression<String>? picUserId,
    Expression<String>? templateSnapshot,
    Expression<bool>? isPendingCompletion,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shippingSessionId != null) 'shipping_session_id': shippingSessionId,
      if (sequence != null) 'sequence': sequence,
      if (name != null) 'name': name,
      if (status != null) 'status': status,
      if (picUserId != null) 'pic_user_id': picUserId,
      if (templateSnapshot != null) 'template_snapshot': templateSnapshot,
      if (isPendingCompletion != null)
        'is_pending_completion': isPendingCompletion,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionCheckpointsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? shippingSessionId,
    Value<int>? sequence,
    Value<String>? name,
    Value<String>? status,
    Value<String?>? picUserId,
    Value<String>? templateSnapshot,
    Value<bool>? isPendingCompletion,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return SessionCheckpointsTableCompanion(
      id: id ?? this.id,
      shippingSessionId: shippingSessionId ?? this.shippingSessionId,
      sequence: sequence ?? this.sequence,
      name: name ?? this.name,
      status: status ?? this.status,
      picUserId: picUserId ?? this.picUserId,
      templateSnapshot: templateSnapshot ?? this.templateSnapshot,
      isPendingCompletion: isPendingCompletion ?? this.isPendingCompletion,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shippingSessionId.present) {
      map['shipping_session_id'] = Variable<String>(shippingSessionId.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (picUserId.present) {
      map['pic_user_id'] = Variable<String>(picUserId.value);
    }
    if (templateSnapshot.present) {
      map['template_snapshot'] = Variable<String>(templateSnapshot.value);
    }
    if (isPendingCompletion.present) {
      map['is_pending_completion'] = Variable<bool>(isPendingCompletion.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionCheckpointsTableCompanion(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('sequence: $sequence, ')
          ..write('name: $name, ')
          ..write('status: $status, ')
          ..write('picUserId: $picUserId, ')
          ..write('templateSnapshot: $templateSnapshot, ')
          ..write('isPendingCompletion: $isPendingCompletion, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionCheckpointPicsTableTable extends SessionCheckpointPicsTable
    with
        TableInfo<
          $SessionCheckpointPicsTableTable,
          SessionCheckpointPicsTableData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionCheckpointPicsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionCheckpointIdMeta =
      const VerificationMeta('sessionCheckpointId');
  @override
  late final GeneratedColumn<String>
  sessionCheckpointId = GeneratedColumn<String>(
    'session_checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES session_checkpoints (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES users (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _responsibilityScopeMeta =
      const VerificationMeta('responsibilityScope');
  @override
  late final GeneratedColumn<String> responsibilityScope =
      GeneratedColumn<String>(
        'responsibility_scope',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('all'),
      );
  static const VerificationMeta _isPrimaryMeta = const VerificationMeta(
    'isPrimary',
  );
  @override
  late final GeneratedColumn<bool> isPrimary = GeneratedColumn<bool>(
    'is_primary',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_primary" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionCheckpointId,
    userId,
    responsibilityScope,
    isPrimary,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_checkpoint_pics';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionCheckpointPicsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_checkpoint_id')) {
      context.handle(
        _sessionCheckpointIdMeta,
        sessionCheckpointId.isAcceptableOrUnknown(
          data['session_checkpoint_id']!,
          _sessionCheckpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionCheckpointIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('responsibility_scope')) {
      context.handle(
        _responsibilityScopeMeta,
        responsibilityScope.isAcceptableOrUnknown(
          data['responsibility_scope']!,
          _responsibilityScopeMeta,
        ),
      );
    }
    if (data.containsKey('is_primary')) {
      context.handle(
        _isPrimaryMeta,
        isPrimary.isAcceptableOrUnknown(data['is_primary']!, _isPrimaryMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionCheckpointPicsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionCheckpointPicsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionCheckpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_checkpoint_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      responsibilityScope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}responsibility_scope'],
      )!,
      isPrimary: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_primary'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $SessionCheckpointPicsTableTable createAlias(String alias) {
    return $SessionCheckpointPicsTableTable(attachedDatabase, alias);
  }
}

class SessionCheckpointPicsTableData extends DataClass
    implements Insertable<SessionCheckpointPicsTableData> {
  final String id;
  final String sessionCheckpointId;
  final String userId;
  final String responsibilityScope;
  final bool isPrimary;
  final String? syncedAt;
  const SessionCheckpointPicsTableData({
    required this.id,
    required this.sessionCheckpointId,
    required this.userId,
    required this.responsibilityScope,
    required this.isPrimary,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_checkpoint_id'] = Variable<String>(sessionCheckpointId);
    map['user_id'] = Variable<String>(userId);
    map['responsibility_scope'] = Variable<String>(responsibilityScope);
    map['is_primary'] = Variable<bool>(isPrimary);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  SessionCheckpointPicsTableCompanion toCompanion(bool nullToAbsent) {
    return SessionCheckpointPicsTableCompanion(
      id: Value(id),
      sessionCheckpointId: Value(sessionCheckpointId),
      userId: Value(userId),
      responsibilityScope: Value(responsibilityScope),
      isPrimary: Value(isPrimary),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory SessionCheckpointPicsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionCheckpointPicsTableData(
      id: serializer.fromJson<String>(json['id']),
      sessionCheckpointId: serializer.fromJson<String>(
        json['sessionCheckpointId'],
      ),
      userId: serializer.fromJson<String>(json['userId']),
      responsibilityScope: serializer.fromJson<String>(
        json['responsibilityScope'],
      ),
      isPrimary: serializer.fromJson<bool>(json['isPrimary']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionCheckpointId': serializer.toJson<String>(sessionCheckpointId),
      'userId': serializer.toJson<String>(userId),
      'responsibilityScope': serializer.toJson<String>(responsibilityScope),
      'isPrimary': serializer.toJson<bool>(isPrimary),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  SessionCheckpointPicsTableData copyWith({
    String? id,
    String? sessionCheckpointId,
    String? userId,
    String? responsibilityScope,
    bool? isPrimary,
    Value<String?> syncedAt = const Value.absent(),
  }) => SessionCheckpointPicsTableData(
    id: id ?? this.id,
    sessionCheckpointId: sessionCheckpointId ?? this.sessionCheckpointId,
    userId: userId ?? this.userId,
    responsibilityScope: responsibilityScope ?? this.responsibilityScope,
    isPrimary: isPrimary ?? this.isPrimary,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  SessionCheckpointPicsTableData copyWithCompanion(
    SessionCheckpointPicsTableCompanion data,
  ) {
    return SessionCheckpointPicsTableData(
      id: data.id.present ? data.id.value : this.id,
      sessionCheckpointId: data.sessionCheckpointId.present
          ? data.sessionCheckpointId.value
          : this.sessionCheckpointId,
      userId: data.userId.present ? data.userId.value : this.userId,
      responsibilityScope: data.responsibilityScope.present
          ? data.responsibilityScope.value
          : this.responsibilityScope,
      isPrimary: data.isPrimary.present ? data.isPrimary.value : this.isPrimary,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionCheckpointPicsTableData(')
          ..write('id: $id, ')
          ..write('sessionCheckpointId: $sessionCheckpointId, ')
          ..write('userId: $userId, ')
          ..write('responsibilityScope: $responsibilityScope, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionCheckpointId,
    userId,
    responsibilityScope,
    isPrimary,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionCheckpointPicsTableData &&
          other.id == this.id &&
          other.sessionCheckpointId == this.sessionCheckpointId &&
          other.userId == this.userId &&
          other.responsibilityScope == this.responsibilityScope &&
          other.isPrimary == this.isPrimary &&
          other.syncedAt == this.syncedAt);
}

class SessionCheckpointPicsTableCompanion
    extends UpdateCompanion<SessionCheckpointPicsTableData> {
  final Value<String> id;
  final Value<String> sessionCheckpointId;
  final Value<String> userId;
  final Value<String> responsibilityScope;
  final Value<bool> isPrimary;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const SessionCheckpointPicsTableCompanion({
    this.id = const Value.absent(),
    this.sessionCheckpointId = const Value.absent(),
    this.userId = const Value.absent(),
    this.responsibilityScope = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionCheckpointPicsTableCompanion.insert({
    required String id,
    required String sessionCheckpointId,
    required String userId,
    this.responsibilityScope = const Value.absent(),
    this.isPrimary = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionCheckpointId = Value(sessionCheckpointId),
       userId = Value(userId);
  static Insertable<SessionCheckpointPicsTableData> custom({
    Expression<String>? id,
    Expression<String>? sessionCheckpointId,
    Expression<String>? userId,
    Expression<String>? responsibilityScope,
    Expression<bool>? isPrimary,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionCheckpointId != null)
        'session_checkpoint_id': sessionCheckpointId,
      if (userId != null) 'user_id': userId,
      if (responsibilityScope != null)
        'responsibility_scope': responsibilityScope,
      if (isPrimary != null) 'is_primary': isPrimary,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionCheckpointPicsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionCheckpointId,
    Value<String>? userId,
    Value<String>? responsibilityScope,
    Value<bool>? isPrimary,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return SessionCheckpointPicsTableCompanion(
      id: id ?? this.id,
      sessionCheckpointId: sessionCheckpointId ?? this.sessionCheckpointId,
      userId: userId ?? this.userId,
      responsibilityScope: responsibilityScope ?? this.responsibilityScope,
      isPrimary: isPrimary ?? this.isPrimary,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionCheckpointId.present) {
      map['session_checkpoint_id'] = Variable<String>(
        sessionCheckpointId.value,
      );
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (responsibilityScope.present) {
      map['responsibility_scope'] = Variable<String>(responsibilityScope.value);
    }
    if (isPrimary.present) {
      map['is_primary'] = Variable<bool>(isPrimary.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionCheckpointPicsTableCompanion(')
          ..write('id: $id, ')
          ..write('sessionCheckpointId: $sessionCheckpointId, ')
          ..write('userId: $userId, ')
          ..write('responsibilityScope: $responsibilityScope, ')
          ..write('isPrimary: $isPrimary, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MovementsTableTable extends MovementsTable
    with TableInfo<$MovementsTableTable, MovementsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MovementsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originCheckpointIdMeta =
      const VerificationMeta('originCheckpointId');
  @override
  late final GeneratedColumn<String>
  originCheckpointId = GeneratedColumn<String>(
    'origin_checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES session_checkpoints (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _parentMovementIdMeta = const VerificationMeta(
    'parentMovementId',
  );
  @override
  late final GeneratedColumn<String> parentMovementId = GeneratedColumn<String>(
    'parent_movement_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES movements (id) ON UPDATE CASCADE ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _movementNameMeta = const VerificationMeta(
    'movementName',
  );
  @override
  late final GeneratedColumn<String> movementName = GeneratedColumn<String>(
    'movement_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _movementTypeMeta = const VerificationMeta(
    'movementType',
  );
  @override
  late final GeneratedColumn<String> movementType = GeneratedColumn<String>(
    'movement_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _allocatedQuantityMeta = const VerificationMeta(
    'allocatedQuantity',
  );
  @override
  late final GeneratedColumn<double> allocatedQuantity =
      GeneratedColumn<double>(
        'allocated_quantity',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _movedQuantityMeta = const VerificationMeta(
    'movedQuantity',
  );
  @override
  late final GeneratedColumn<double> movedQuantity = GeneratedColumn<double>(
    'moved_quantity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sequenceMeta = const VerificationMeta(
    'sequence',
  );
  @override
  late final GeneratedColumn<int> sequence = GeneratedColumn<int>(
    'sequence',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPendingSyncMeta = const VerificationMeta(
    'isPendingSync',
  );
  @override
  late final GeneratedColumn<bool> isPendingSync = GeneratedColumn<bool>(
    'is_pending_sync',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pending_sync" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    originCheckpointId,
    parentMovementId,
    movementName,
    movementType,
    allocatedQuantity,
    movedQuantity,
    sequence,
    status,
    isPendingSync,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'movements';
  @override
  VerificationContext validateIntegrity(
    Insertable<MovementsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('origin_checkpoint_id')) {
      context.handle(
        _originCheckpointIdMeta,
        originCheckpointId.isAcceptableOrUnknown(
          data['origin_checkpoint_id']!,
          _originCheckpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_originCheckpointIdMeta);
    }
    if (data.containsKey('parent_movement_id')) {
      context.handle(
        _parentMovementIdMeta,
        parentMovementId.isAcceptableOrUnknown(
          data['parent_movement_id']!,
          _parentMovementIdMeta,
        ),
      );
    }
    if (data.containsKey('movement_name')) {
      context.handle(
        _movementNameMeta,
        movementName.isAcceptableOrUnknown(
          data['movement_name']!,
          _movementNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_movementNameMeta);
    }
    if (data.containsKey('movement_type')) {
      context.handle(
        _movementTypeMeta,
        movementType.isAcceptableOrUnknown(
          data['movement_type']!,
          _movementTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_movementTypeMeta);
    }
    if (data.containsKey('allocated_quantity')) {
      context.handle(
        _allocatedQuantityMeta,
        allocatedQuantity.isAcceptableOrUnknown(
          data['allocated_quantity']!,
          _allocatedQuantityMeta,
        ),
      );
    }
    if (data.containsKey('moved_quantity')) {
      context.handle(
        _movedQuantityMeta,
        movedQuantity.isAcceptableOrUnknown(
          data['moved_quantity']!,
          _movedQuantityMeta,
        ),
      );
    }
    if (data.containsKey('sequence')) {
      context.handle(
        _sequenceMeta,
        sequence.isAcceptableOrUnknown(data['sequence']!, _sequenceMeta),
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
    if (data.containsKey('is_pending_sync')) {
      context.handle(
        _isPendingSyncMeta,
        isPendingSync.isAcceptableOrUnknown(
          data['is_pending_sync']!,
          _isPendingSyncMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MovementsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MovementsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      originCheckpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin_checkpoint_id'],
      )!,
      parentMovementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_movement_id'],
      ),
      movementName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}movement_name'],
      )!,
      movementType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}movement_type'],
      )!,
      allocatedQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}allocated_quantity'],
      ),
      movedQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}moved_quantity'],
      ),
      sequence: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sequence'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isPendingSync: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pending_sync'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $MovementsTableTable createAlias(String alias) {
    return $MovementsTableTable(attachedDatabase, alias);
  }
}

class MovementsTableData extends DataClass
    implements Insertable<MovementsTableData> {
  final String id;
  final String originCheckpointId;
  final String? parentMovementId;
  final String movementName;
  final String movementType;
  final double? allocatedQuantity;
  final double? movedQuantity;
  final int sequence;
  final String status;
  final bool isPendingSync;
  final String? syncedAt;
  const MovementsTableData({
    required this.id,
    required this.originCheckpointId,
    this.parentMovementId,
    required this.movementName,
    required this.movementType,
    this.allocatedQuantity,
    this.movedQuantity,
    required this.sequence,
    required this.status,
    required this.isPendingSync,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['origin_checkpoint_id'] = Variable<String>(originCheckpointId);
    if (!nullToAbsent || parentMovementId != null) {
      map['parent_movement_id'] = Variable<String>(parentMovementId);
    }
    map['movement_name'] = Variable<String>(movementName);
    map['movement_type'] = Variable<String>(movementType);
    if (!nullToAbsent || allocatedQuantity != null) {
      map['allocated_quantity'] = Variable<double>(allocatedQuantity);
    }
    if (!nullToAbsent || movedQuantity != null) {
      map['moved_quantity'] = Variable<double>(movedQuantity);
    }
    map['sequence'] = Variable<int>(sequence);
    map['status'] = Variable<String>(status);
    map['is_pending_sync'] = Variable<bool>(isPendingSync);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  MovementsTableCompanion toCompanion(bool nullToAbsent) {
    return MovementsTableCompanion(
      id: Value(id),
      originCheckpointId: Value(originCheckpointId),
      parentMovementId: parentMovementId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentMovementId),
      movementName: Value(movementName),
      movementType: Value(movementType),
      allocatedQuantity: allocatedQuantity == null && nullToAbsent
          ? const Value.absent()
          : Value(allocatedQuantity),
      movedQuantity: movedQuantity == null && nullToAbsent
          ? const Value.absent()
          : Value(movedQuantity),
      sequence: Value(sequence),
      status: Value(status),
      isPendingSync: Value(isPendingSync),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory MovementsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MovementsTableData(
      id: serializer.fromJson<String>(json['id']),
      originCheckpointId: serializer.fromJson<String>(
        json['originCheckpointId'],
      ),
      parentMovementId: serializer.fromJson<String?>(json['parentMovementId']),
      movementName: serializer.fromJson<String>(json['movementName']),
      movementType: serializer.fromJson<String>(json['movementType']),
      allocatedQuantity: serializer.fromJson<double?>(
        json['allocatedQuantity'],
      ),
      movedQuantity: serializer.fromJson<double?>(json['movedQuantity']),
      sequence: serializer.fromJson<int>(json['sequence']),
      status: serializer.fromJson<String>(json['status']),
      isPendingSync: serializer.fromJson<bool>(json['isPendingSync']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'originCheckpointId': serializer.toJson<String>(originCheckpointId),
      'parentMovementId': serializer.toJson<String?>(parentMovementId),
      'movementName': serializer.toJson<String>(movementName),
      'movementType': serializer.toJson<String>(movementType),
      'allocatedQuantity': serializer.toJson<double?>(allocatedQuantity),
      'movedQuantity': serializer.toJson<double?>(movedQuantity),
      'sequence': serializer.toJson<int>(sequence),
      'status': serializer.toJson<String>(status),
      'isPendingSync': serializer.toJson<bool>(isPendingSync),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  MovementsTableData copyWith({
    String? id,
    String? originCheckpointId,
    Value<String?> parentMovementId = const Value.absent(),
    String? movementName,
    String? movementType,
    Value<double?> allocatedQuantity = const Value.absent(),
    Value<double?> movedQuantity = const Value.absent(),
    int? sequence,
    String? status,
    bool? isPendingSync,
    Value<String?> syncedAt = const Value.absent(),
  }) => MovementsTableData(
    id: id ?? this.id,
    originCheckpointId: originCheckpointId ?? this.originCheckpointId,
    parentMovementId: parentMovementId.present
        ? parentMovementId.value
        : this.parentMovementId,
    movementName: movementName ?? this.movementName,
    movementType: movementType ?? this.movementType,
    allocatedQuantity: allocatedQuantity.present
        ? allocatedQuantity.value
        : this.allocatedQuantity,
    movedQuantity: movedQuantity.present
        ? movedQuantity.value
        : this.movedQuantity,
    sequence: sequence ?? this.sequence,
    status: status ?? this.status,
    isPendingSync: isPendingSync ?? this.isPendingSync,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  MovementsTableData copyWithCompanion(MovementsTableCompanion data) {
    return MovementsTableData(
      id: data.id.present ? data.id.value : this.id,
      originCheckpointId: data.originCheckpointId.present
          ? data.originCheckpointId.value
          : this.originCheckpointId,
      parentMovementId: data.parentMovementId.present
          ? data.parentMovementId.value
          : this.parentMovementId,
      movementName: data.movementName.present
          ? data.movementName.value
          : this.movementName,
      movementType: data.movementType.present
          ? data.movementType.value
          : this.movementType,
      allocatedQuantity: data.allocatedQuantity.present
          ? data.allocatedQuantity.value
          : this.allocatedQuantity,
      movedQuantity: data.movedQuantity.present
          ? data.movedQuantity.value
          : this.movedQuantity,
      sequence: data.sequence.present ? data.sequence.value : this.sequence,
      status: data.status.present ? data.status.value : this.status,
      isPendingSync: data.isPendingSync.present
          ? data.isPendingSync.value
          : this.isPendingSync,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MovementsTableData(')
          ..write('id: $id, ')
          ..write('originCheckpointId: $originCheckpointId, ')
          ..write('parentMovementId: $parentMovementId, ')
          ..write('movementName: $movementName, ')
          ..write('movementType: $movementType, ')
          ..write('allocatedQuantity: $allocatedQuantity, ')
          ..write('movedQuantity: $movedQuantity, ')
          ..write('sequence: $sequence, ')
          ..write('status: $status, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    originCheckpointId,
    parentMovementId,
    movementName,
    movementType,
    allocatedQuantity,
    movedQuantity,
    sequence,
    status,
    isPendingSync,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MovementsTableData &&
          other.id == this.id &&
          other.originCheckpointId == this.originCheckpointId &&
          other.parentMovementId == this.parentMovementId &&
          other.movementName == this.movementName &&
          other.movementType == this.movementType &&
          other.allocatedQuantity == this.allocatedQuantity &&
          other.movedQuantity == this.movedQuantity &&
          other.sequence == this.sequence &&
          other.status == this.status &&
          other.isPendingSync == this.isPendingSync &&
          other.syncedAt == this.syncedAt);
}

class MovementsTableCompanion extends UpdateCompanion<MovementsTableData> {
  final Value<String> id;
  final Value<String> originCheckpointId;
  final Value<String?> parentMovementId;
  final Value<String> movementName;
  final Value<String> movementType;
  final Value<double?> allocatedQuantity;
  final Value<double?> movedQuantity;
  final Value<int> sequence;
  final Value<String> status;
  final Value<bool> isPendingSync;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const MovementsTableCompanion({
    this.id = const Value.absent(),
    this.originCheckpointId = const Value.absent(),
    this.parentMovementId = const Value.absent(),
    this.movementName = const Value.absent(),
    this.movementType = const Value.absent(),
    this.allocatedQuantity = const Value.absent(),
    this.movedQuantity = const Value.absent(),
    this.sequence = const Value.absent(),
    this.status = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MovementsTableCompanion.insert({
    required String id,
    required String originCheckpointId,
    this.parentMovementId = const Value.absent(),
    required String movementName,
    required String movementType,
    this.allocatedQuantity = const Value.absent(),
    this.movedQuantity = const Value.absent(),
    this.sequence = const Value.absent(),
    required String status,
    this.isPendingSync = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       originCheckpointId = Value(originCheckpointId),
       movementName = Value(movementName),
       movementType = Value(movementType),
       status = Value(status);
  static Insertable<MovementsTableData> custom({
    Expression<String>? id,
    Expression<String>? originCheckpointId,
    Expression<String>? parentMovementId,
    Expression<String>? movementName,
    Expression<String>? movementType,
    Expression<double>? allocatedQuantity,
    Expression<double>? movedQuantity,
    Expression<int>? sequence,
    Expression<String>? status,
    Expression<bool>? isPendingSync,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (originCheckpointId != null)
        'origin_checkpoint_id': originCheckpointId,
      if (parentMovementId != null) 'parent_movement_id': parentMovementId,
      if (movementName != null) 'movement_name': movementName,
      if (movementType != null) 'movement_type': movementType,
      if (allocatedQuantity != null) 'allocated_quantity': allocatedQuantity,
      if (movedQuantity != null) 'moved_quantity': movedQuantity,
      if (sequence != null) 'sequence': sequence,
      if (status != null) 'status': status,
      if (isPendingSync != null) 'is_pending_sync': isPendingSync,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MovementsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? originCheckpointId,
    Value<String?>? parentMovementId,
    Value<String>? movementName,
    Value<String>? movementType,
    Value<double?>? allocatedQuantity,
    Value<double?>? movedQuantity,
    Value<int>? sequence,
    Value<String>? status,
    Value<bool>? isPendingSync,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return MovementsTableCompanion(
      id: id ?? this.id,
      originCheckpointId: originCheckpointId ?? this.originCheckpointId,
      parentMovementId: parentMovementId ?? this.parentMovementId,
      movementName: movementName ?? this.movementName,
      movementType: movementType ?? this.movementType,
      allocatedQuantity: allocatedQuantity ?? this.allocatedQuantity,
      movedQuantity: movedQuantity ?? this.movedQuantity,
      sequence: sequence ?? this.sequence,
      status: status ?? this.status,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (originCheckpointId.present) {
      map['origin_checkpoint_id'] = Variable<String>(originCheckpointId.value);
    }
    if (parentMovementId.present) {
      map['parent_movement_id'] = Variable<String>(parentMovementId.value);
    }
    if (movementName.present) {
      map['movement_name'] = Variable<String>(movementName.value);
    }
    if (movementType.present) {
      map['movement_type'] = Variable<String>(movementType.value);
    }
    if (allocatedQuantity.present) {
      map['allocated_quantity'] = Variable<double>(allocatedQuantity.value);
    }
    if (movedQuantity.present) {
      map['moved_quantity'] = Variable<double>(movedQuantity.value);
    }
    if (sequence.present) {
      map['sequence'] = Variable<int>(sequence.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isPendingSync.present) {
      map['is_pending_sync'] = Variable<bool>(isPendingSync.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MovementsTableCompanion(')
          ..write('id: $id, ')
          ..write('originCheckpointId: $originCheckpointId, ')
          ..write('parentMovementId: $parentMovementId, ')
          ..write('movementName: $movementName, ')
          ..write('movementType: $movementType, ')
          ..write('allocatedQuantity: $allocatedQuantity, ')
          ..write('movedQuantity: $movedQuantity, ')
          ..write('sequence: $sequence, ')
          ..write('status: $status, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReportsTableTable extends ReportsTable
    with TableInfo<$ReportsTableTable, ReportsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionCheckpointIdMeta =
      const VerificationMeta('sessionCheckpointId');
  @override
  late final GeneratedColumn<String>
  sessionCheckpointId = GeneratedColumn<String>(
    'session_checkpoint_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES session_checkpoints (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _movementIdMeta = const VerificationMeta(
    'movementId',
  );
  @override
  late final GeneratedColumn<String> movementId = GeneratedColumn<String>(
    'movement_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES movements (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('MOVEMENT'),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _movedQuantityMeta = const VerificationMeta(
    'movedQuantity',
  );
  @override
  late final GeneratedColumn<double> movedQuantity = GeneratedColumn<double>(
    'moved_quantity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventAtMeta = const VerificationMeta(
    'eventAt',
  );
  @override
  late final GeneratedColumn<String> eventAt = GeneratedColumn<String>(
    'event_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPendingSyncMeta = const VerificationMeta(
    'isPendingSync',
  );
  @override
  late final GeneratedColumn<bool> isPendingSync = GeneratedColumn<bool>(
    'is_pending_sync',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pending_sync" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isPendingCompletionMeta =
      const VerificationMeta('isPendingCompletion');
  @override
  late final GeneratedColumn<bool> isPendingCompletion = GeneratedColumn<bool>(
    'is_pending_completion',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pending_completion" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionCheckpointId,
    movementId,
    scope,
    status,
    latitude,
    longitude,
    movedQuantity,
    notes,
    eventAt,
    isPendingSync,
    isPendingCompletion,
    syncedAt,
    version,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReportsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_checkpoint_id')) {
      context.handle(
        _sessionCheckpointIdMeta,
        sessionCheckpointId.isAcceptableOrUnknown(
          data['session_checkpoint_id']!,
          _sessionCheckpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionCheckpointIdMeta);
    }
    if (data.containsKey('movement_id')) {
      context.handle(
        _movementIdMeta,
        movementId.isAcceptableOrUnknown(data['movement_id']!, _movementIdMeta),
      );
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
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
    if (data.containsKey('moved_quantity')) {
      context.handle(
        _movedQuantityMeta,
        movedQuantity.isAcceptableOrUnknown(
          data['moved_quantity']!,
          _movedQuantityMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('event_at')) {
      context.handle(
        _eventAtMeta,
        eventAt.isAcceptableOrUnknown(data['event_at']!, _eventAtMeta),
      );
    }
    if (data.containsKey('is_pending_sync')) {
      context.handle(
        _isPendingSyncMeta,
        isPendingSync.isAcceptableOrUnknown(
          data['is_pending_sync']!,
          _isPendingSyncMeta,
        ),
      );
    }
    if (data.containsKey('is_pending_completion')) {
      context.handle(
        _isPendingCompletionMeta,
        isPendingCompletion.isAcceptableOrUnknown(
          data['is_pending_completion']!,
          _isPendingCompletionMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sessionCheckpointId, movementId},
  ];
  @override
  ReportsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReportsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionCheckpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_checkpoint_id'],
      )!,
      movementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}movement_id'],
      ),
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      movedQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}moved_quantity'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      eventAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_at'],
      ),
      isPendingSync: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pending_sync'],
      )!,
      isPendingCompletion: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pending_completion'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
    );
  }

  @override
  $ReportsTableTable createAlias(String alias) {
    return $ReportsTableTable(attachedDatabase, alias);
  }
}

class ReportsTableData extends DataClass
    implements Insertable<ReportsTableData> {
  final String id;
  final String sessionCheckpointId;
  final String? movementId;
  final String scope;
  final String status;
  final double? latitude;
  final double? longitude;
  final double? movedQuantity;
  final String? notes;
  final String? eventAt;
  final bool isPendingSync;
  final bool isPendingCompletion;
  final String? syncedAt;
  final int version;
  const ReportsTableData({
    required this.id,
    required this.sessionCheckpointId,
    this.movementId,
    required this.scope,
    required this.status,
    this.latitude,
    this.longitude,
    this.movedQuantity,
    this.notes,
    this.eventAt,
    required this.isPendingSync,
    required this.isPendingCompletion,
    this.syncedAt,
    required this.version,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_checkpoint_id'] = Variable<String>(sessionCheckpointId);
    if (!nullToAbsent || movementId != null) {
      map['movement_id'] = Variable<String>(movementId);
    }
    map['scope'] = Variable<String>(scope);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || movedQuantity != null) {
      map['moved_quantity'] = Variable<double>(movedQuantity);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || eventAt != null) {
      map['event_at'] = Variable<String>(eventAt);
    }
    map['is_pending_sync'] = Variable<bool>(isPendingSync);
    map['is_pending_completion'] = Variable<bool>(isPendingCompletion);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    map['version'] = Variable<int>(version);
    return map;
  }

  ReportsTableCompanion toCompanion(bool nullToAbsent) {
    return ReportsTableCompanion(
      id: Value(id),
      sessionCheckpointId: Value(sessionCheckpointId),
      movementId: movementId == null && nullToAbsent
          ? const Value.absent()
          : Value(movementId),
      scope: Value(scope),
      status: Value(status),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      movedQuantity: movedQuantity == null && nullToAbsent
          ? const Value.absent()
          : Value(movedQuantity),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      eventAt: eventAt == null && nullToAbsent
          ? const Value.absent()
          : Value(eventAt),
      isPendingSync: Value(isPendingSync),
      isPendingCompletion: Value(isPendingCompletion),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      version: Value(version),
    );
  }

  factory ReportsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReportsTableData(
      id: serializer.fromJson<String>(json['id']),
      sessionCheckpointId: serializer.fromJson<String>(
        json['sessionCheckpointId'],
      ),
      movementId: serializer.fromJson<String?>(json['movementId']),
      scope: serializer.fromJson<String>(json['scope']),
      status: serializer.fromJson<String>(json['status']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      movedQuantity: serializer.fromJson<double?>(json['movedQuantity']),
      notes: serializer.fromJson<String?>(json['notes']),
      eventAt: serializer.fromJson<String?>(json['eventAt']),
      isPendingSync: serializer.fromJson<bool>(json['isPendingSync']),
      isPendingCompletion: serializer.fromJson<bool>(
        json['isPendingCompletion'],
      ),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
      version: serializer.fromJson<int>(json['version']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionCheckpointId': serializer.toJson<String>(sessionCheckpointId),
      'movementId': serializer.toJson<String?>(movementId),
      'scope': serializer.toJson<String>(scope),
      'status': serializer.toJson<String>(status),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'movedQuantity': serializer.toJson<double?>(movedQuantity),
      'notes': serializer.toJson<String?>(notes),
      'eventAt': serializer.toJson<String?>(eventAt),
      'isPendingSync': serializer.toJson<bool>(isPendingSync),
      'isPendingCompletion': serializer.toJson<bool>(isPendingCompletion),
      'syncedAt': serializer.toJson<String?>(syncedAt),
      'version': serializer.toJson<int>(version),
    };
  }

  ReportsTableData copyWith({
    String? id,
    String? sessionCheckpointId,
    Value<String?> movementId = const Value.absent(),
    String? scope,
    String? status,
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<double?> movedQuantity = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> eventAt = const Value.absent(),
    bool? isPendingSync,
    bool? isPendingCompletion,
    Value<String?> syncedAt = const Value.absent(),
    int? version,
  }) => ReportsTableData(
    id: id ?? this.id,
    sessionCheckpointId: sessionCheckpointId ?? this.sessionCheckpointId,
    movementId: movementId.present ? movementId.value : this.movementId,
    scope: scope ?? this.scope,
    status: status ?? this.status,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    movedQuantity: movedQuantity.present
        ? movedQuantity.value
        : this.movedQuantity,
    notes: notes.present ? notes.value : this.notes,
    eventAt: eventAt.present ? eventAt.value : this.eventAt,
    isPendingSync: isPendingSync ?? this.isPendingSync,
    isPendingCompletion: isPendingCompletion ?? this.isPendingCompletion,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
    version: version ?? this.version,
  );
  ReportsTableData copyWithCompanion(ReportsTableCompanion data) {
    return ReportsTableData(
      id: data.id.present ? data.id.value : this.id,
      sessionCheckpointId: data.sessionCheckpointId.present
          ? data.sessionCheckpointId.value
          : this.sessionCheckpointId,
      movementId: data.movementId.present
          ? data.movementId.value
          : this.movementId,
      scope: data.scope.present ? data.scope.value : this.scope,
      status: data.status.present ? data.status.value : this.status,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      movedQuantity: data.movedQuantity.present
          ? data.movedQuantity.value
          : this.movedQuantity,
      notes: data.notes.present ? data.notes.value : this.notes,
      eventAt: data.eventAt.present ? data.eventAt.value : this.eventAt,
      isPendingSync: data.isPendingSync.present
          ? data.isPendingSync.value
          : this.isPendingSync,
      isPendingCompletion: data.isPendingCompletion.present
          ? data.isPendingCompletion.value
          : this.isPendingCompletion,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      version: data.version.present ? data.version.value : this.version,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReportsTableData(')
          ..write('id: $id, ')
          ..write('sessionCheckpointId: $sessionCheckpointId, ')
          ..write('movementId: $movementId, ')
          ..write('scope: $scope, ')
          ..write('status: $status, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('movedQuantity: $movedQuantity, ')
          ..write('notes: $notes, ')
          ..write('eventAt: $eventAt, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('isPendingCompletion: $isPendingCompletion, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('version: $version')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionCheckpointId,
    movementId,
    scope,
    status,
    latitude,
    longitude,
    movedQuantity,
    notes,
    eventAt,
    isPendingSync,
    isPendingCompletion,
    syncedAt,
    version,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReportsTableData &&
          other.id == this.id &&
          other.sessionCheckpointId == this.sessionCheckpointId &&
          other.movementId == this.movementId &&
          other.scope == this.scope &&
          other.status == this.status &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.movedQuantity == this.movedQuantity &&
          other.notes == this.notes &&
          other.eventAt == this.eventAt &&
          other.isPendingSync == this.isPendingSync &&
          other.isPendingCompletion == this.isPendingCompletion &&
          other.syncedAt == this.syncedAt &&
          other.version == this.version);
}

class ReportsTableCompanion extends UpdateCompanion<ReportsTableData> {
  final Value<String> id;
  final Value<String> sessionCheckpointId;
  final Value<String?> movementId;
  final Value<String> scope;
  final Value<String> status;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<double?> movedQuantity;
  final Value<String?> notes;
  final Value<String?> eventAt;
  final Value<bool> isPendingSync;
  final Value<bool> isPendingCompletion;
  final Value<String?> syncedAt;
  final Value<int> version;
  final Value<int> rowid;
  const ReportsTableCompanion({
    this.id = const Value.absent(),
    this.sessionCheckpointId = const Value.absent(),
    this.movementId = const Value.absent(),
    this.scope = const Value.absent(),
    this.status = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.movedQuantity = const Value.absent(),
    this.notes = const Value.absent(),
    this.eventAt = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.isPendingCompletion = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReportsTableCompanion.insert({
    required String id,
    required String sessionCheckpointId,
    this.movementId = const Value.absent(),
    this.scope = const Value.absent(),
    required String status,
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.movedQuantity = const Value.absent(),
    this.notes = const Value.absent(),
    this.eventAt = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.isPendingCompletion = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.version = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionCheckpointId = Value(sessionCheckpointId),
       status = Value(status);
  static Insertable<ReportsTableData> custom({
    Expression<String>? id,
    Expression<String>? sessionCheckpointId,
    Expression<String>? movementId,
    Expression<String>? scope,
    Expression<String>? status,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<double>? movedQuantity,
    Expression<String>? notes,
    Expression<String>? eventAt,
    Expression<bool>? isPendingSync,
    Expression<bool>? isPendingCompletion,
    Expression<String>? syncedAt,
    Expression<int>? version,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionCheckpointId != null)
        'session_checkpoint_id': sessionCheckpointId,
      if (movementId != null) 'movement_id': movementId,
      if (scope != null) 'scope': scope,
      if (status != null) 'status': status,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (movedQuantity != null) 'moved_quantity': movedQuantity,
      if (notes != null) 'notes': notes,
      if (eventAt != null) 'event_at': eventAt,
      if (isPendingSync != null) 'is_pending_sync': isPendingSync,
      if (isPendingCompletion != null)
        'is_pending_completion': isPendingCompletion,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (version != null) 'version': version,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReportsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionCheckpointId,
    Value<String?>? movementId,
    Value<String>? scope,
    Value<String>? status,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<double?>? movedQuantity,
    Value<String?>? notes,
    Value<String?>? eventAt,
    Value<bool>? isPendingSync,
    Value<bool>? isPendingCompletion,
    Value<String?>? syncedAt,
    Value<int>? version,
    Value<int>? rowid,
  }) {
    return ReportsTableCompanion(
      id: id ?? this.id,
      sessionCheckpointId: sessionCheckpointId ?? this.sessionCheckpointId,
      movementId: movementId ?? this.movementId,
      scope: scope ?? this.scope,
      status: status ?? this.status,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      movedQuantity: movedQuantity ?? this.movedQuantity,
      notes: notes ?? this.notes,
      eventAt: eventAt ?? this.eventAt,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      isPendingCompletion: isPendingCompletion ?? this.isPendingCompletion,
      syncedAt: syncedAt ?? this.syncedAt,
      version: version ?? this.version,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionCheckpointId.present) {
      map['session_checkpoint_id'] = Variable<String>(
        sessionCheckpointId.value,
      );
    }
    if (movementId.present) {
      map['movement_id'] = Variable<String>(movementId.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (movedQuantity.present) {
      map['moved_quantity'] = Variable<double>(movedQuantity.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (eventAt.present) {
      map['event_at'] = Variable<String>(eventAt.value);
    }
    if (isPendingSync.present) {
      map['is_pending_sync'] = Variable<bool>(isPendingSync.value);
    }
    if (isPendingCompletion.present) {
      map['is_pending_completion'] = Variable<bool>(isPendingCompletion.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReportsTableCompanion(')
          ..write('id: $id, ')
          ..write('sessionCheckpointId: $sessionCheckpointId, ')
          ..write('movementId: $movementId, ')
          ..write('scope: $scope, ')
          ..write('status: $status, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('movedQuantity: $movedQuantity, ')
          ..write('notes: $notes, ')
          ..write('eventAt: $eventAt, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('isPendingCompletion: $isPendingCompletion, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('version: $version, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReportValuesTableTable extends ReportValuesTable
    with TableInfo<$ReportValuesTableTable, ReportValuesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportValuesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<String> reportId = GeneratedColumn<String>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fieldKeyMeta = const VerificationMeta(
    'fieldKey',
  );
  @override
  late final GeneratedColumn<String> fieldKey = GeneratedColumn<String>(
    'field_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionKeyMeta = const VerificationMeta(
    'actionKey',
  );
  @override
  late final GeneratedColumn<String> actionKey = GeneratedColumn<String>(
    'action_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fieldValueMeta = const VerificationMeta(
    'fieldValue',
  );
  @override
  late final GeneratedColumn<String> fieldValue = GeneratedColumn<String>(
    'field_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    fieldKey,
    actionKey,
    fieldValue,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'report_values';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReportValuesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('field_key')) {
      context.handle(
        _fieldKeyMeta,
        fieldKey.isAcceptableOrUnknown(data['field_key']!, _fieldKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldKeyMeta);
    }
    if (data.containsKey('action_key')) {
      context.handle(
        _actionKeyMeta,
        actionKey.isAcceptableOrUnknown(data['action_key']!, _actionKeyMeta),
      );
    }
    if (data.containsKey('field_value')) {
      context.handle(
        _fieldValueMeta,
        fieldValue.isAcceptableOrUnknown(data['field_value']!, _fieldValueMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {reportId, fieldKey},
  ];
  @override
  ReportValuesTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReportValuesTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_id'],
      )!,
      fieldKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_key'],
      )!,
      actionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_key'],
      ),
      fieldValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_value'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $ReportValuesTableTable createAlias(String alias) {
    return $ReportValuesTableTable(attachedDatabase, alias);
  }
}

class ReportValuesTableData extends DataClass
    implements Insertable<ReportValuesTableData> {
  final int id;
  final String reportId;
  final String fieldKey;
  final String? actionKey;
  final String? fieldValue;
  final String? syncedAt;
  const ReportValuesTableData({
    required this.id,
    required this.reportId,
    required this.fieldKey,
    this.actionKey,
    this.fieldValue,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['report_id'] = Variable<String>(reportId);
    map['field_key'] = Variable<String>(fieldKey);
    if (!nullToAbsent || actionKey != null) {
      map['action_key'] = Variable<String>(actionKey);
    }
    if (!nullToAbsent || fieldValue != null) {
      map['field_value'] = Variable<String>(fieldValue);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  ReportValuesTableCompanion toCompanion(bool nullToAbsent) {
    return ReportValuesTableCompanion(
      id: Value(id),
      reportId: Value(reportId),
      fieldKey: Value(fieldKey),
      actionKey: actionKey == null && nullToAbsent
          ? const Value.absent()
          : Value(actionKey),
      fieldValue: fieldValue == null && nullToAbsent
          ? const Value.absent()
          : Value(fieldValue),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory ReportValuesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReportValuesTableData(
      id: serializer.fromJson<int>(json['id']),
      reportId: serializer.fromJson<String>(json['reportId']),
      fieldKey: serializer.fromJson<String>(json['fieldKey']),
      actionKey: serializer.fromJson<String?>(json['actionKey']),
      fieldValue: serializer.fromJson<String?>(json['fieldValue']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reportId': serializer.toJson<String>(reportId),
      'fieldKey': serializer.toJson<String>(fieldKey),
      'actionKey': serializer.toJson<String?>(actionKey),
      'fieldValue': serializer.toJson<String?>(fieldValue),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  ReportValuesTableData copyWith({
    int? id,
    String? reportId,
    String? fieldKey,
    Value<String?> actionKey = const Value.absent(),
    Value<String?> fieldValue = const Value.absent(),
    Value<String?> syncedAt = const Value.absent(),
  }) => ReportValuesTableData(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    fieldKey: fieldKey ?? this.fieldKey,
    actionKey: actionKey.present ? actionKey.value : this.actionKey,
    fieldValue: fieldValue.present ? fieldValue.value : this.fieldValue,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  ReportValuesTableData copyWithCompanion(ReportValuesTableCompanion data) {
    return ReportValuesTableData(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      fieldKey: data.fieldKey.present ? data.fieldKey.value : this.fieldKey,
      actionKey: data.actionKey.present ? data.actionKey.value : this.actionKey,
      fieldValue: data.fieldValue.present
          ? data.fieldValue.value
          : this.fieldValue,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReportValuesTableData(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('actionKey: $actionKey, ')
          ..write('fieldValue: $fieldValue, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, reportId, fieldKey, actionKey, fieldValue, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReportValuesTableData &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.fieldKey == this.fieldKey &&
          other.actionKey == this.actionKey &&
          other.fieldValue == this.fieldValue &&
          other.syncedAt == this.syncedAt);
}

class ReportValuesTableCompanion
    extends UpdateCompanion<ReportValuesTableData> {
  final Value<int> id;
  final Value<String> reportId;
  final Value<String> fieldKey;
  final Value<String?> actionKey;
  final Value<String?> fieldValue;
  final Value<String?> syncedAt;
  const ReportValuesTableCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.fieldKey = const Value.absent(),
    this.actionKey = const Value.absent(),
    this.fieldValue = const Value.absent(),
    this.syncedAt = const Value.absent(),
  });
  ReportValuesTableCompanion.insert({
    this.id = const Value.absent(),
    required String reportId,
    required String fieldKey,
    this.actionKey = const Value.absent(),
    this.fieldValue = const Value.absent(),
    this.syncedAt = const Value.absent(),
  }) : reportId = Value(reportId),
       fieldKey = Value(fieldKey);
  static Insertable<ReportValuesTableData> custom({
    Expression<int>? id,
    Expression<String>? reportId,
    Expression<String>? fieldKey,
    Expression<String>? actionKey,
    Expression<String>? fieldValue,
    Expression<String>? syncedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (fieldKey != null) 'field_key': fieldKey,
      if (actionKey != null) 'action_key': actionKey,
      if (fieldValue != null) 'field_value': fieldValue,
      if (syncedAt != null) 'synced_at': syncedAt,
    });
  }

  ReportValuesTableCompanion copyWith({
    Value<int>? id,
    Value<String>? reportId,
    Value<String>? fieldKey,
    Value<String?>? actionKey,
    Value<String?>? fieldValue,
    Value<String?>? syncedAt,
  }) {
    return ReportValuesTableCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      fieldKey: fieldKey ?? this.fieldKey,
      actionKey: actionKey ?? this.actionKey,
      fieldValue: fieldValue ?? this.fieldValue,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<String>(reportId.value);
    }
    if (fieldKey.present) {
      map['field_key'] = Variable<String>(fieldKey.value);
    }
    if (actionKey.present) {
      map['action_key'] = Variable<String>(actionKey.value);
    }
    if (fieldValue.present) {
      map['field_value'] = Variable<String>(fieldValue.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReportValuesTableCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('actionKey: $actionKey, ')
          ..write('fieldValue: $fieldValue, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }
}

class $ReportPhotosTableTable extends ReportPhotosTable
    with TableInfo<$ReportPhotosTableTable, ReportPhotosTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReportPhotosTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<String> reportId = GeneratedColumn<String>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _fieldKeyMeta = const VerificationMeta(
    'fieldKey',
  );
  @override
  late final GeneratedColumn<String> fieldKey = GeneratedColumn<String>(
    'field_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionKeyMeta = const VerificationMeta(
    'actionKey',
  );
  @override
  late final GeneratedColumn<String> actionKey = GeneratedColumn<String>(
    'action_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _localFilePathMeta = const VerificationMeta(
    'localFilePath',
  );
  @override
  late final GeneratedColumn<String> localFilePath = GeneratedColumn<String>(
    'local_file_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _remoteUrlMeta = const VerificationMeta(
    'remoteUrl',
  );
  @override
  late final GeneratedColumn<String> remoteUrl = GeneratedColumn<String>(
    'remote_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadStatusMeta = const VerificationMeta(
    'uploadStatus',
  );
  @override
  late final GeneratedColumn<String> uploadStatus = GeneratedColumn<String>(
    'upload_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _captionMeta = const VerificationMeta(
    'caption',
  );
  @override
  late final GeneratedColumn<String> caption = GeneratedColumn<String>(
    'caption',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<String> capturedAt = GeneratedColumn<String>(
    'captured_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clientEventIdMeta = const VerificationMeta(
    'clientEventId',
  );
  @override
  late final GeneratedColumn<String> clientEventId = GeneratedColumn<String>(
    'client_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reportId,
    fieldKey,
    actionKey,
    localFilePath,
    remoteUrl,
    uploadStatus,
    caption,
    latitude,
    longitude,
    capturedAt,
    clientEventId,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'report_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReportPhotosTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('field_key')) {
      context.handle(
        _fieldKeyMeta,
        fieldKey.isAcceptableOrUnknown(data['field_key']!, _fieldKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_fieldKeyMeta);
    }
    if (data.containsKey('action_key')) {
      context.handle(
        _actionKeyMeta,
        actionKey.isAcceptableOrUnknown(data['action_key']!, _actionKeyMeta),
      );
    }
    if (data.containsKey('local_file_path')) {
      context.handle(
        _localFilePathMeta,
        localFilePath.isAcceptableOrUnknown(
          data['local_file_path']!,
          _localFilePathMeta,
        ),
      );
    }
    if (data.containsKey('remote_url')) {
      context.handle(
        _remoteUrlMeta,
        remoteUrl.isAcceptableOrUnknown(data['remote_url']!, _remoteUrlMeta),
      );
    }
    if (data.containsKey('upload_status')) {
      context.handle(
        _uploadStatusMeta,
        uploadStatus.isAcceptableOrUnknown(
          data['upload_status']!,
          _uploadStatusMeta,
        ),
      );
    }
    if (data.containsKey('caption')) {
      context.handle(
        _captionMeta,
        caption.isAcceptableOrUnknown(data['caption']!, _captionMeta),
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
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    }
    if (data.containsKey('client_event_id')) {
      context.handle(
        _clientEventIdMeta,
        clientEventId.isAcceptableOrUnknown(
          data['client_event_id']!,
          _clientEventIdMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReportPhotosTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReportPhotosTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_id'],
      )!,
      fieldKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field_key'],
      )!,
      actionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_key'],
      ),
      localFilePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_file_path'],
      ),
      remoteUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_url'],
      ),
      uploadStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}upload_status'],
      )!,
      caption: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}caption'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}captured_at'],
      ),
      clientEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_event_id'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $ReportPhotosTableTable createAlias(String alias) {
    return $ReportPhotosTableTable(attachedDatabase, alias);
  }
}

class ReportPhotosTableData extends DataClass
    implements Insertable<ReportPhotosTableData> {
  final String id;
  final String reportId;
  final String fieldKey;
  final String? actionKey;
  final String? localFilePath;
  final String? remoteUrl;
  final String uploadStatus;
  final String? caption;
  final double? latitude;
  final double? longitude;
  final String? capturedAt;
  final String? clientEventId;
  final String? syncedAt;
  const ReportPhotosTableData({
    required this.id,
    required this.reportId,
    required this.fieldKey,
    this.actionKey,
    this.localFilePath,
    this.remoteUrl,
    required this.uploadStatus,
    this.caption,
    this.latitude,
    this.longitude,
    this.capturedAt,
    this.clientEventId,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['report_id'] = Variable<String>(reportId);
    map['field_key'] = Variable<String>(fieldKey);
    if (!nullToAbsent || actionKey != null) {
      map['action_key'] = Variable<String>(actionKey);
    }
    if (!nullToAbsent || localFilePath != null) {
      map['local_file_path'] = Variable<String>(localFilePath);
    }
    if (!nullToAbsent || remoteUrl != null) {
      map['remote_url'] = Variable<String>(remoteUrl);
    }
    map['upload_status'] = Variable<String>(uploadStatus);
    if (!nullToAbsent || caption != null) {
      map['caption'] = Variable<String>(caption);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || capturedAt != null) {
      map['captured_at'] = Variable<String>(capturedAt);
    }
    if (!nullToAbsent || clientEventId != null) {
      map['client_event_id'] = Variable<String>(clientEventId);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  ReportPhotosTableCompanion toCompanion(bool nullToAbsent) {
    return ReportPhotosTableCompanion(
      id: Value(id),
      reportId: Value(reportId),
      fieldKey: Value(fieldKey),
      actionKey: actionKey == null && nullToAbsent
          ? const Value.absent()
          : Value(actionKey),
      localFilePath: localFilePath == null && nullToAbsent
          ? const Value.absent()
          : Value(localFilePath),
      remoteUrl: remoteUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteUrl),
      uploadStatus: Value(uploadStatus),
      caption: caption == null && nullToAbsent
          ? const Value.absent()
          : Value(caption),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      capturedAt: capturedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(capturedAt),
      clientEventId: clientEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(clientEventId),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory ReportPhotosTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReportPhotosTableData(
      id: serializer.fromJson<String>(json['id']),
      reportId: serializer.fromJson<String>(json['reportId']),
      fieldKey: serializer.fromJson<String>(json['fieldKey']),
      actionKey: serializer.fromJson<String?>(json['actionKey']),
      localFilePath: serializer.fromJson<String?>(json['localFilePath']),
      remoteUrl: serializer.fromJson<String?>(json['remoteUrl']),
      uploadStatus: serializer.fromJson<String>(json['uploadStatus']),
      caption: serializer.fromJson<String?>(json['caption']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      capturedAt: serializer.fromJson<String?>(json['capturedAt']),
      clientEventId: serializer.fromJson<String?>(json['clientEventId']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'reportId': serializer.toJson<String>(reportId),
      'fieldKey': serializer.toJson<String>(fieldKey),
      'actionKey': serializer.toJson<String?>(actionKey),
      'localFilePath': serializer.toJson<String?>(localFilePath),
      'remoteUrl': serializer.toJson<String?>(remoteUrl),
      'uploadStatus': serializer.toJson<String>(uploadStatus),
      'caption': serializer.toJson<String?>(caption),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'capturedAt': serializer.toJson<String?>(capturedAt),
      'clientEventId': serializer.toJson<String?>(clientEventId),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  ReportPhotosTableData copyWith({
    String? id,
    String? reportId,
    String? fieldKey,
    Value<String?> actionKey = const Value.absent(),
    Value<String?> localFilePath = const Value.absent(),
    Value<String?> remoteUrl = const Value.absent(),
    String? uploadStatus,
    Value<String?> caption = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> capturedAt = const Value.absent(),
    Value<String?> clientEventId = const Value.absent(),
    Value<String?> syncedAt = const Value.absent(),
  }) => ReportPhotosTableData(
    id: id ?? this.id,
    reportId: reportId ?? this.reportId,
    fieldKey: fieldKey ?? this.fieldKey,
    actionKey: actionKey.present ? actionKey.value : this.actionKey,
    localFilePath: localFilePath.present
        ? localFilePath.value
        : this.localFilePath,
    remoteUrl: remoteUrl.present ? remoteUrl.value : this.remoteUrl,
    uploadStatus: uploadStatus ?? this.uploadStatus,
    caption: caption.present ? caption.value : this.caption,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    capturedAt: capturedAt.present ? capturedAt.value : this.capturedAt,
    clientEventId: clientEventId.present
        ? clientEventId.value
        : this.clientEventId,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  ReportPhotosTableData copyWithCompanion(ReportPhotosTableCompanion data) {
    return ReportPhotosTableData(
      id: data.id.present ? data.id.value : this.id,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      fieldKey: data.fieldKey.present ? data.fieldKey.value : this.fieldKey,
      actionKey: data.actionKey.present ? data.actionKey.value : this.actionKey,
      localFilePath: data.localFilePath.present
          ? data.localFilePath.value
          : this.localFilePath,
      remoteUrl: data.remoteUrl.present ? data.remoteUrl.value : this.remoteUrl,
      uploadStatus: data.uploadStatus.present
          ? data.uploadStatus.value
          : this.uploadStatus,
      caption: data.caption.present ? data.caption.value : this.caption,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      clientEventId: data.clientEventId.present
          ? data.clientEventId.value
          : this.clientEventId,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReportPhotosTableData(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('actionKey: $actionKey, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('remoteUrl: $remoteUrl, ')
          ..write('uploadStatus: $uploadStatus, ')
          ..write('caption: $caption, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('clientEventId: $clientEventId, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reportId,
    fieldKey,
    actionKey,
    localFilePath,
    remoteUrl,
    uploadStatus,
    caption,
    latitude,
    longitude,
    capturedAt,
    clientEventId,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReportPhotosTableData &&
          other.id == this.id &&
          other.reportId == this.reportId &&
          other.fieldKey == this.fieldKey &&
          other.actionKey == this.actionKey &&
          other.localFilePath == this.localFilePath &&
          other.remoteUrl == this.remoteUrl &&
          other.uploadStatus == this.uploadStatus &&
          other.caption == this.caption &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.capturedAt == this.capturedAt &&
          other.clientEventId == this.clientEventId &&
          other.syncedAt == this.syncedAt);
}

class ReportPhotosTableCompanion
    extends UpdateCompanion<ReportPhotosTableData> {
  final Value<String> id;
  final Value<String> reportId;
  final Value<String> fieldKey;
  final Value<String?> actionKey;
  final Value<String?> localFilePath;
  final Value<String?> remoteUrl;
  final Value<String> uploadStatus;
  final Value<String?> caption;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> capturedAt;
  final Value<String?> clientEventId;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const ReportPhotosTableCompanion({
    this.id = const Value.absent(),
    this.reportId = const Value.absent(),
    this.fieldKey = const Value.absent(),
    this.actionKey = const Value.absent(),
    this.localFilePath = const Value.absent(),
    this.remoteUrl = const Value.absent(),
    this.uploadStatus = const Value.absent(),
    this.caption = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.clientEventId = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReportPhotosTableCompanion.insert({
    required String id,
    required String reportId,
    required String fieldKey,
    this.actionKey = const Value.absent(),
    this.localFilePath = const Value.absent(),
    this.remoteUrl = const Value.absent(),
    this.uploadStatus = const Value.absent(),
    this.caption = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.clientEventId = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       reportId = Value(reportId),
       fieldKey = Value(fieldKey);
  static Insertable<ReportPhotosTableData> custom({
    Expression<String>? id,
    Expression<String>? reportId,
    Expression<String>? fieldKey,
    Expression<String>? actionKey,
    Expression<String>? localFilePath,
    Expression<String>? remoteUrl,
    Expression<String>? uploadStatus,
    Expression<String>? caption,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? capturedAt,
    Expression<String>? clientEventId,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reportId != null) 'report_id': reportId,
      if (fieldKey != null) 'field_key': fieldKey,
      if (actionKey != null) 'action_key': actionKey,
      if (localFilePath != null) 'local_file_path': localFilePath,
      if (remoteUrl != null) 'remote_url': remoteUrl,
      if (uploadStatus != null) 'upload_status': uploadStatus,
      if (caption != null) 'caption': caption,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (clientEventId != null) 'client_event_id': clientEventId,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReportPhotosTableCompanion copyWith({
    Value<String>? id,
    Value<String>? reportId,
    Value<String>? fieldKey,
    Value<String?>? actionKey,
    Value<String?>? localFilePath,
    Value<String?>? remoteUrl,
    Value<String>? uploadStatus,
    Value<String?>? caption,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? capturedAt,
    Value<String?>? clientEventId,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return ReportPhotosTableCompanion(
      id: id ?? this.id,
      reportId: reportId ?? this.reportId,
      fieldKey: fieldKey ?? this.fieldKey,
      actionKey: actionKey ?? this.actionKey,
      localFilePath: localFilePath ?? this.localFilePath,
      remoteUrl: remoteUrl ?? this.remoteUrl,
      uploadStatus: uploadStatus ?? this.uploadStatus,
      caption: caption ?? this.caption,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      capturedAt: capturedAt ?? this.capturedAt,
      clientEventId: clientEventId ?? this.clientEventId,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<String>(reportId.value);
    }
    if (fieldKey.present) {
      map['field_key'] = Variable<String>(fieldKey.value);
    }
    if (actionKey.present) {
      map['action_key'] = Variable<String>(actionKey.value);
    }
    if (localFilePath.present) {
      map['local_file_path'] = Variable<String>(localFilePath.value);
    }
    if (remoteUrl.present) {
      map['remote_url'] = Variable<String>(remoteUrl.value);
    }
    if (uploadStatus.present) {
      map['upload_status'] = Variable<String>(uploadStatus.value);
    }
    if (caption.present) {
      map['caption'] = Variable<String>(caption.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<String>(capturedAt.value);
    }
    if (clientEventId.present) {
      map['client_event_id'] = Variable<String>(clientEventId.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReportPhotosTableCompanion(')
          ..write('id: $id, ')
          ..write('reportId: $reportId, ')
          ..write('fieldKey: $fieldKey, ')
          ..write('actionKey: $actionKey, ')
          ..write('localFilePath: $localFilePath, ')
          ..write('remoteUrl: $remoteUrl, ')
          ..write('uploadStatus: $uploadStatus, ')
          ..write('caption: $caption, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('clientEventId: $clientEventId, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DischargeProgressLogsTableTable extends DischargeProgressLogsTable
    with
        TableInfo<
          $DischargeProgressLogsTableTable,
          DischargeProgressLogsTableData
        > {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DischargeProgressLogsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shippingSessionIdMeta = const VerificationMeta(
    'shippingSessionId',
  );
  @override
  late final GeneratedColumn<String>
  shippingSessionId = GeneratedColumn<String>(
    'shipping_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES shipping_sessions (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _movementIdMeta = const VerificationMeta(
    'movementId',
  );
  @override
  late final GeneratedColumn<String> movementId = GeneratedColumn<String>(
    'movement_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES movements (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<String> reportId = GeneratedColumn<String>(
    'report_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES reports (id) ON UPDATE CASCADE ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventAtMeta = const VerificationMeta(
    'eventAt',
  );
  @override
  late final GeneratedColumn<String> eventAt = GeneratedColumn<String>(
    'event_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _clientEventIdMeta = const VerificationMeta(
    'clientEventId',
  );
  @override
  late final GeneratedColumn<String> clientEventId = GeneratedColumn<String>(
    'client_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdByMeta = const VerificationMeta(
    'createdBy',
  );
  @override
  late final GeneratedColumn<String> createdBy = GeneratedColumn<String>(
    'created_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPendingSyncMeta = const VerificationMeta(
    'isPendingSync',
  );
  @override
  late final GeneratedColumn<bool> isPendingSync = GeneratedColumn<bool>(
    'is_pending_sync',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pending_sync" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shippingSessionId,
    movementId,
    reportId,
    quantity,
    eventAt,
    notes,
    clientEventId,
    createdBy,
    isPendingSync,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'discharge_progress_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DischargeProgressLogsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shipping_session_id')) {
      context.handle(
        _shippingSessionIdMeta,
        shippingSessionId.isAcceptableOrUnknown(
          data['shipping_session_id']!,
          _shippingSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shippingSessionIdMeta);
    }
    if (data.containsKey('movement_id')) {
      context.handle(
        _movementIdMeta,
        movementId.isAcceptableOrUnknown(data['movement_id']!, _movementIdMeta),
      );
    } else if (isInserting) {
      context.missing(_movementIdMeta);
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    } else if (isInserting) {
      context.missing(_reportIdMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('event_at')) {
      context.handle(
        _eventAtMeta,
        eventAt.isAcceptableOrUnknown(data['event_at']!, _eventAtMeta),
      );
    } else if (isInserting) {
      context.missing(_eventAtMeta);
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('client_event_id')) {
      context.handle(
        _clientEventIdMeta,
        clientEventId.isAcceptableOrUnknown(
          data['client_event_id']!,
          _clientEventIdMeta,
        ),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    }
    if (data.containsKey('is_pending_sync')) {
      context.handle(
        _isPendingSyncMeta,
        isPendingSync.isAcceptableOrUnknown(
          data['is_pending_sync']!,
          _isPendingSyncMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DischargeProgressLogsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DischargeProgressLogsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shippingSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shipping_session_id'],
      )!,
      movementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}movement_id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_id'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      eventAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_at'],
      )!,
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      clientEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_event_id'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      ),
      isPendingSync: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pending_sync'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $DischargeProgressLogsTableTable createAlias(String alias) {
    return $DischargeProgressLogsTableTable(attachedDatabase, alias);
  }
}

class DischargeProgressLogsTableData extends DataClass
    implements Insertable<DischargeProgressLogsTableData> {
  final String id;
  final String shippingSessionId;
  final String movementId;
  final String reportId;
  final double quantity;
  final String eventAt;
  final String? notes;
  final String? clientEventId;
  final String? createdBy;
  final bool isPendingSync;
  final String? syncedAt;
  const DischargeProgressLogsTableData({
    required this.id,
    required this.shippingSessionId,
    required this.movementId,
    required this.reportId,
    required this.quantity,
    required this.eventAt,
    this.notes,
    this.clientEventId,
    this.createdBy,
    required this.isPendingSync,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shipping_session_id'] = Variable<String>(shippingSessionId);
    map['movement_id'] = Variable<String>(movementId);
    map['report_id'] = Variable<String>(reportId);
    map['quantity'] = Variable<double>(quantity);
    map['event_at'] = Variable<String>(eventAt);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || clientEventId != null) {
      map['client_event_id'] = Variable<String>(clientEventId);
    }
    if (!nullToAbsent || createdBy != null) {
      map['created_by'] = Variable<String>(createdBy);
    }
    map['is_pending_sync'] = Variable<bool>(isPendingSync);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  DischargeProgressLogsTableCompanion toCompanion(bool nullToAbsent) {
    return DischargeProgressLogsTableCompanion(
      id: Value(id),
      shippingSessionId: Value(shippingSessionId),
      movementId: Value(movementId),
      reportId: Value(reportId),
      quantity: Value(quantity),
      eventAt: Value(eventAt),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
      clientEventId: clientEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(clientEventId),
      createdBy: createdBy == null && nullToAbsent
          ? const Value.absent()
          : Value(createdBy),
      isPendingSync: Value(isPendingSync),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory DischargeProgressLogsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DischargeProgressLogsTableData(
      id: serializer.fromJson<String>(json['id']),
      shippingSessionId: serializer.fromJson<String>(json['shippingSessionId']),
      movementId: serializer.fromJson<String>(json['movementId']),
      reportId: serializer.fromJson<String>(json['reportId']),
      quantity: serializer.fromJson<double>(json['quantity']),
      eventAt: serializer.fromJson<String>(json['eventAt']),
      notes: serializer.fromJson<String?>(json['notes']),
      clientEventId: serializer.fromJson<String?>(json['clientEventId']),
      createdBy: serializer.fromJson<String?>(json['createdBy']),
      isPendingSync: serializer.fromJson<bool>(json['isPendingSync']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shippingSessionId': serializer.toJson<String>(shippingSessionId),
      'movementId': serializer.toJson<String>(movementId),
      'reportId': serializer.toJson<String>(reportId),
      'quantity': serializer.toJson<double>(quantity),
      'eventAt': serializer.toJson<String>(eventAt),
      'notes': serializer.toJson<String?>(notes),
      'clientEventId': serializer.toJson<String?>(clientEventId),
      'createdBy': serializer.toJson<String?>(createdBy),
      'isPendingSync': serializer.toJson<bool>(isPendingSync),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  DischargeProgressLogsTableData copyWith({
    String? id,
    String? shippingSessionId,
    String? movementId,
    String? reportId,
    double? quantity,
    String? eventAt,
    Value<String?> notes = const Value.absent(),
    Value<String?> clientEventId = const Value.absent(),
    Value<String?> createdBy = const Value.absent(),
    bool? isPendingSync,
    Value<String?> syncedAt = const Value.absent(),
  }) => DischargeProgressLogsTableData(
    id: id ?? this.id,
    shippingSessionId: shippingSessionId ?? this.shippingSessionId,
    movementId: movementId ?? this.movementId,
    reportId: reportId ?? this.reportId,
    quantity: quantity ?? this.quantity,
    eventAt: eventAt ?? this.eventAt,
    notes: notes.present ? notes.value : this.notes,
    clientEventId: clientEventId.present
        ? clientEventId.value
        : this.clientEventId,
    createdBy: createdBy.present ? createdBy.value : this.createdBy,
    isPendingSync: isPendingSync ?? this.isPendingSync,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  DischargeProgressLogsTableData copyWithCompanion(
    DischargeProgressLogsTableCompanion data,
  ) {
    return DischargeProgressLogsTableData(
      id: data.id.present ? data.id.value : this.id,
      shippingSessionId: data.shippingSessionId.present
          ? data.shippingSessionId.value
          : this.shippingSessionId,
      movementId: data.movementId.present
          ? data.movementId.value
          : this.movementId,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      eventAt: data.eventAt.present ? data.eventAt.value : this.eventAt,
      notes: data.notes.present ? data.notes.value : this.notes,
      clientEventId: data.clientEventId.present
          ? data.clientEventId.value
          : this.clientEventId,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      isPendingSync: data.isPendingSync.present
          ? data.isPendingSync.value
          : this.isPendingSync,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DischargeProgressLogsTableData(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('movementId: $movementId, ')
          ..write('reportId: $reportId, ')
          ..write('quantity: $quantity, ')
          ..write('eventAt: $eventAt, ')
          ..write('notes: $notes, ')
          ..write('clientEventId: $clientEventId, ')
          ..write('createdBy: $createdBy, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shippingSessionId,
    movementId,
    reportId,
    quantity,
    eventAt,
    notes,
    clientEventId,
    createdBy,
    isPendingSync,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DischargeProgressLogsTableData &&
          other.id == this.id &&
          other.shippingSessionId == this.shippingSessionId &&
          other.movementId == this.movementId &&
          other.reportId == this.reportId &&
          other.quantity == this.quantity &&
          other.eventAt == this.eventAt &&
          other.notes == this.notes &&
          other.clientEventId == this.clientEventId &&
          other.createdBy == this.createdBy &&
          other.isPendingSync == this.isPendingSync &&
          other.syncedAt == this.syncedAt);
}

class DischargeProgressLogsTableCompanion
    extends UpdateCompanion<DischargeProgressLogsTableData> {
  final Value<String> id;
  final Value<String> shippingSessionId;
  final Value<String> movementId;
  final Value<String> reportId;
  final Value<double> quantity;
  final Value<String> eventAt;
  final Value<String?> notes;
  final Value<String?> clientEventId;
  final Value<String?> createdBy;
  final Value<bool> isPendingSync;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const DischargeProgressLogsTableCompanion({
    this.id = const Value.absent(),
    this.shippingSessionId = const Value.absent(),
    this.movementId = const Value.absent(),
    this.reportId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.eventAt = const Value.absent(),
    this.notes = const Value.absent(),
    this.clientEventId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DischargeProgressLogsTableCompanion.insert({
    required String id,
    required String shippingSessionId,
    required String movementId,
    required String reportId,
    required double quantity,
    required String eventAt,
    this.notes = const Value.absent(),
    this.clientEventId = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shippingSessionId = Value(shippingSessionId),
       movementId = Value(movementId),
       reportId = Value(reportId),
       quantity = Value(quantity),
       eventAt = Value(eventAt);
  static Insertable<DischargeProgressLogsTableData> custom({
    Expression<String>? id,
    Expression<String>? shippingSessionId,
    Expression<String>? movementId,
    Expression<String>? reportId,
    Expression<double>? quantity,
    Expression<String>? eventAt,
    Expression<String>? notes,
    Expression<String>? clientEventId,
    Expression<String>? createdBy,
    Expression<bool>? isPendingSync,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shippingSessionId != null) 'shipping_session_id': shippingSessionId,
      if (movementId != null) 'movement_id': movementId,
      if (reportId != null) 'report_id': reportId,
      if (quantity != null) 'quantity': quantity,
      if (eventAt != null) 'event_at': eventAt,
      if (notes != null) 'notes': notes,
      if (clientEventId != null) 'client_event_id': clientEventId,
      if (createdBy != null) 'created_by': createdBy,
      if (isPendingSync != null) 'is_pending_sync': isPendingSync,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DischargeProgressLogsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? shippingSessionId,
    Value<String>? movementId,
    Value<String>? reportId,
    Value<double>? quantity,
    Value<String>? eventAt,
    Value<String?>? notes,
    Value<String?>? clientEventId,
    Value<String?>? createdBy,
    Value<bool>? isPendingSync,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return DischargeProgressLogsTableCompanion(
      id: id ?? this.id,
      shippingSessionId: shippingSessionId ?? this.shippingSessionId,
      movementId: movementId ?? this.movementId,
      reportId: reportId ?? this.reportId,
      quantity: quantity ?? this.quantity,
      eventAt: eventAt ?? this.eventAt,
      notes: notes ?? this.notes,
      clientEventId: clientEventId ?? this.clientEventId,
      createdBy: createdBy ?? this.createdBy,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shippingSessionId.present) {
      map['shipping_session_id'] = Variable<String>(shippingSessionId.value);
    }
    if (movementId.present) {
      map['movement_id'] = Variable<String>(movementId.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<String>(reportId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (eventAt.present) {
      map['event_at'] = Variable<String>(eventAt.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (clientEventId.present) {
      map['client_event_id'] = Variable<String>(clientEventId.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (isPendingSync.present) {
      map['is_pending_sync'] = Variable<bool>(isPendingSync.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DischargeProgressLogsTableCompanion(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('movementId: $movementId, ')
          ..write('reportId: $reportId, ')
          ..write('quantity: $quantity, ')
          ..write('eventAt: $eventAt, ')
          ..write('notes: $notes, ')
          ..write('clientEventId: $clientEventId, ')
          ..write('createdBy: $createdBy, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxOperationsTableTable extends OutboxOperationsTable
    with TableInfo<$OutboxOperationsTableTable, OutboxOperationsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxOperationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationTypeMeta = const VerificationMeta(
    'operationType',
  );
  @override
  late final GeneratedColumn<String> operationType = GeneratedColumn<String>(
    'operation_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityTypeMeta = const VerificationMeta(
    'entityType',
  );
  @override
  late final GeneratedColumn<String> entityType = GeneratedColumn<String>(
    'entity_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _entityIdMeta = const VerificationMeta(
    'entityId',
  );
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
    'entity_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endpointPathMeta = const VerificationMeta(
    'endpointPath',
  );
  @override
  late final GeneratedColumn<String> endpointPath = GeneratedColumn<String>(
    'endpoint_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _httpMethodMeta = const VerificationMeta(
    'httpMethod',
  );
  @override
  late final GeneratedColumn<String> httpMethod = GeneratedColumn<String>(
    'http_method',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _filePathMeta = const VerificationMeta(
    'filePath',
  );
  @override
  late final GeneratedColumn<String> filePath = GeneratedColumn<String>(
    'file_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dependencyIdMeta = const VerificationMeta(
    'dependencyId',
  );
  @override
  late final GeneratedColumn<String> dependencyId = GeneratedColumn<String>(
    'dependency_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES outbox_operations (id) ON UPDATE CASCADE ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('PENDING'),
  );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<String> nextRetryAt = GeneratedColumn<String>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorCodeMeta = const VerificationMeta(
    'lastErrorCode',
  );
  @override
  late final GeneratedColumn<String> lastErrorCode = GeneratedColumn<String>(
    'last_error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMessageMeta = const VerificationMeta(
    'lastErrorMessage',
  );
  @override
  late final GeneratedColumn<String> lastErrorMessage = GeneratedColumn<String>(
    'last_error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    operationType,
    entityType,
    entityId,
    endpointPath,
    httpMethod,
    payloadJson,
    filePath,
    idempotencyKey,
    dependencyId,
    status,
    retryCount,
    nextRetryAt,
    lastErrorCode,
    lastErrorMessage,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox_operations';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxOperationsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('operation_type')) {
      context.handle(
        _operationTypeMeta,
        operationType.isAcceptableOrUnknown(
          data['operation_type']!,
          _operationTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationTypeMeta);
    }
    if (data.containsKey('entity_type')) {
      context.handle(
        _entityTypeMeta,
        entityType.isAcceptableOrUnknown(data['entity_type']!, _entityTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_entityTypeMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(
        _entityIdMeta,
        entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('endpoint_path')) {
      context.handle(
        _endpointPathMeta,
        endpointPath.isAcceptableOrUnknown(
          data['endpoint_path']!,
          _endpointPathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_endpointPathMeta);
    }
    if (data.containsKey('http_method')) {
      context.handle(
        _httpMethodMeta,
        httpMethod.isAcceptableOrUnknown(data['http_method']!, _httpMethodMeta),
      );
    } else if (isInserting) {
      context.missing(_httpMethodMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    }
    if (data.containsKey('file_path')) {
      context.handle(
        _filePathMeta,
        filePath.isAcceptableOrUnknown(data['file_path']!, _filePathMeta),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('dependency_id')) {
      context.handle(
        _dependencyIdMeta,
        dependencyId.isAcceptableOrUnknown(
          data['dependency_id']!,
          _dependencyIdMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error_code')) {
      context.handle(
        _lastErrorCodeMeta,
        lastErrorCode.isAcceptableOrUnknown(
          data['last_error_code']!,
          _lastErrorCodeMeta,
        ),
      );
    }
    if (data.containsKey('last_error_message')) {
      context.handle(
        _lastErrorMessageMeta,
        lastErrorMessage.isAcceptableOrUnknown(
          data['last_error_message']!,
          _lastErrorMessageMeta,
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
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {idempotencyKey},
  ];
  @override
  OutboxOperationsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxOperationsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      operationType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_type'],
      )!,
      entityType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_type'],
      )!,
      entityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}entity_id'],
      )!,
      endpointPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}endpoint_path'],
      )!,
      httpMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}http_method'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      ),
      filePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_path'],
      ),
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      dependencyId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dependency_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_retry_at'],
      ),
      lastErrorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_code'],
      ),
      lastErrorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error_message'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $OutboxOperationsTableTable createAlias(String alias) {
    return $OutboxOperationsTableTable(attachedDatabase, alias);
  }
}

class OutboxOperationsTableData extends DataClass
    implements Insertable<OutboxOperationsTableData> {
  final String id;
  final String operationType;
  final String entityType;
  final String entityId;
  final String endpointPath;
  final String httpMethod;
  final String? payloadJson;
  final String? filePath;
  final String idempotencyKey;
  final String? dependencyId;
  final String status;
  final int retryCount;
  final String? nextRetryAt;
  final String? lastErrorCode;
  final String? lastErrorMessage;
  final String createdAt;
  final String updatedAt;
  const OutboxOperationsTableData({
    required this.id,
    required this.operationType,
    required this.entityType,
    required this.entityId,
    required this.endpointPath,
    required this.httpMethod,
    this.payloadJson,
    this.filePath,
    required this.idempotencyKey,
    this.dependencyId,
    required this.status,
    required this.retryCount,
    this.nextRetryAt,
    this.lastErrorCode,
    this.lastErrorMessage,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['operation_type'] = Variable<String>(operationType);
    map['entity_type'] = Variable<String>(entityType);
    map['entity_id'] = Variable<String>(entityId);
    map['endpoint_path'] = Variable<String>(endpointPath);
    map['http_method'] = Variable<String>(httpMethod);
    if (!nullToAbsent || payloadJson != null) {
      map['payload_json'] = Variable<String>(payloadJson);
    }
    if (!nullToAbsent || filePath != null) {
      map['file_path'] = Variable<String>(filePath);
    }
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    if (!nullToAbsent || dependencyId != null) {
      map['dependency_id'] = Variable<String>(dependencyId);
    }
    map['status'] = Variable<String>(status);
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<String>(nextRetryAt);
    }
    if (!nullToAbsent || lastErrorCode != null) {
      map['last_error_code'] = Variable<String>(lastErrorCode);
    }
    if (!nullToAbsent || lastErrorMessage != null) {
      map['last_error_message'] = Variable<String>(lastErrorMessage);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  OutboxOperationsTableCompanion toCompanion(bool nullToAbsent) {
    return OutboxOperationsTableCompanion(
      id: Value(id),
      operationType: Value(operationType),
      entityType: Value(entityType),
      entityId: Value(entityId),
      endpointPath: Value(endpointPath),
      httpMethod: Value(httpMethod),
      payloadJson: payloadJson == null && nullToAbsent
          ? const Value.absent()
          : Value(payloadJson),
      filePath: filePath == null && nullToAbsent
          ? const Value.absent()
          : Value(filePath),
      idempotencyKey: Value(idempotencyKey),
      dependencyId: dependencyId == null && nullToAbsent
          ? const Value.absent()
          : Value(dependencyId),
      status: Value(status),
      retryCount: Value(retryCount),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      lastErrorCode: lastErrorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorCode),
      lastErrorMessage: lastErrorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(lastErrorMessage),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory OutboxOperationsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxOperationsTableData(
      id: serializer.fromJson<String>(json['id']),
      operationType: serializer.fromJson<String>(json['operationType']),
      entityType: serializer.fromJson<String>(json['entityType']),
      entityId: serializer.fromJson<String>(json['entityId']),
      endpointPath: serializer.fromJson<String>(json['endpointPath']),
      httpMethod: serializer.fromJson<String>(json['httpMethod']),
      payloadJson: serializer.fromJson<String?>(json['payloadJson']),
      filePath: serializer.fromJson<String?>(json['filePath']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      dependencyId: serializer.fromJson<String?>(json['dependencyId']),
      status: serializer.fromJson<String>(json['status']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextRetryAt: serializer.fromJson<String?>(json['nextRetryAt']),
      lastErrorCode: serializer.fromJson<String?>(json['lastErrorCode']),
      lastErrorMessage: serializer.fromJson<String?>(json['lastErrorMessage']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'operationType': serializer.toJson<String>(operationType),
      'entityType': serializer.toJson<String>(entityType),
      'entityId': serializer.toJson<String>(entityId),
      'endpointPath': serializer.toJson<String>(endpointPath),
      'httpMethod': serializer.toJson<String>(httpMethod),
      'payloadJson': serializer.toJson<String?>(payloadJson),
      'filePath': serializer.toJson<String?>(filePath),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'dependencyId': serializer.toJson<String?>(dependencyId),
      'status': serializer.toJson<String>(status),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextRetryAt': serializer.toJson<String?>(nextRetryAt),
      'lastErrorCode': serializer.toJson<String?>(lastErrorCode),
      'lastErrorMessage': serializer.toJson<String?>(lastErrorMessage),
      'createdAt': serializer.toJson<String>(createdAt),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  OutboxOperationsTableData copyWith({
    String? id,
    String? operationType,
    String? entityType,
    String? entityId,
    String? endpointPath,
    String? httpMethod,
    Value<String?> payloadJson = const Value.absent(),
    Value<String?> filePath = const Value.absent(),
    String? idempotencyKey,
    Value<String?> dependencyId = const Value.absent(),
    String? status,
    int? retryCount,
    Value<String?> nextRetryAt = const Value.absent(),
    Value<String?> lastErrorCode = const Value.absent(),
    Value<String?> lastErrorMessage = const Value.absent(),
    String? createdAt,
    String? updatedAt,
  }) => OutboxOperationsTableData(
    id: id ?? this.id,
    operationType: operationType ?? this.operationType,
    entityType: entityType ?? this.entityType,
    entityId: entityId ?? this.entityId,
    endpointPath: endpointPath ?? this.endpointPath,
    httpMethod: httpMethod ?? this.httpMethod,
    payloadJson: payloadJson.present ? payloadJson.value : this.payloadJson,
    filePath: filePath.present ? filePath.value : this.filePath,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    dependencyId: dependencyId.present ? dependencyId.value : this.dependencyId,
    status: status ?? this.status,
    retryCount: retryCount ?? this.retryCount,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    lastErrorCode: lastErrorCode.present
        ? lastErrorCode.value
        : this.lastErrorCode,
    lastErrorMessage: lastErrorMessage.present
        ? lastErrorMessage.value
        : this.lastErrorMessage,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  OutboxOperationsTableData copyWithCompanion(
    OutboxOperationsTableCompanion data,
  ) {
    return OutboxOperationsTableData(
      id: data.id.present ? data.id.value : this.id,
      operationType: data.operationType.present
          ? data.operationType.value
          : this.operationType,
      entityType: data.entityType.present
          ? data.entityType.value
          : this.entityType,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      endpointPath: data.endpointPath.present
          ? data.endpointPath.value
          : this.endpointPath,
      httpMethod: data.httpMethod.present
          ? data.httpMethod.value
          : this.httpMethod,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      filePath: data.filePath.present ? data.filePath.value : this.filePath,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      dependencyId: data.dependencyId.present
          ? data.dependencyId.value
          : this.dependencyId,
      status: data.status.present ? data.status.value : this.status,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      lastErrorCode: data.lastErrorCode.present
          ? data.lastErrorCode.value
          : this.lastErrorCode,
      lastErrorMessage: data.lastErrorMessage.present
          ? data.lastErrorMessage.value
          : this.lastErrorMessage,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOperationsTableData(')
          ..write('id: $id, ')
          ..write('operationType: $operationType, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('endpointPath: $endpointPath, ')
          ..write('httpMethod: $httpMethod, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('filePath: $filePath, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('dependencyId: $dependencyId, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    operationType,
    entityType,
    entityId,
    endpointPath,
    httpMethod,
    payloadJson,
    filePath,
    idempotencyKey,
    dependencyId,
    status,
    retryCount,
    nextRetryAt,
    lastErrorCode,
    lastErrorMessage,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxOperationsTableData &&
          other.id == this.id &&
          other.operationType == this.operationType &&
          other.entityType == this.entityType &&
          other.entityId == this.entityId &&
          other.endpointPath == this.endpointPath &&
          other.httpMethod == this.httpMethod &&
          other.payloadJson == this.payloadJson &&
          other.filePath == this.filePath &&
          other.idempotencyKey == this.idempotencyKey &&
          other.dependencyId == this.dependencyId &&
          other.status == this.status &&
          other.retryCount == this.retryCount &&
          other.nextRetryAt == this.nextRetryAt &&
          other.lastErrorCode == this.lastErrorCode &&
          other.lastErrorMessage == this.lastErrorMessage &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class OutboxOperationsTableCompanion
    extends UpdateCompanion<OutboxOperationsTableData> {
  final Value<String> id;
  final Value<String> operationType;
  final Value<String> entityType;
  final Value<String> entityId;
  final Value<String> endpointPath;
  final Value<String> httpMethod;
  final Value<String?> payloadJson;
  final Value<String?> filePath;
  final Value<String> idempotencyKey;
  final Value<String?> dependencyId;
  final Value<String> status;
  final Value<int> retryCount;
  final Value<String?> nextRetryAt;
  final Value<String?> lastErrorCode;
  final Value<String?> lastErrorMessage;
  final Value<String> createdAt;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const OutboxOperationsTableCompanion({
    this.id = const Value.absent(),
    this.operationType = const Value.absent(),
    this.entityType = const Value.absent(),
    this.entityId = const Value.absent(),
    this.endpointPath = const Value.absent(),
    this.httpMethod = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.filePath = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.dependencyId = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxOperationsTableCompanion.insert({
    required String id,
    required String operationType,
    required String entityType,
    required String entityId,
    required String endpointPath,
    required String httpMethod,
    this.payloadJson = const Value.absent(),
    this.filePath = const Value.absent(),
    required String idempotencyKey,
    this.dependencyId = const Value.absent(),
    this.status = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.lastErrorCode = const Value.absent(),
    this.lastErrorMessage = const Value.absent(),
    required String createdAt,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       operationType = Value(operationType),
       entityType = Value(entityType),
       entityId = Value(entityId),
       endpointPath = Value(endpointPath),
       httpMethod = Value(httpMethod),
       idempotencyKey = Value(idempotencyKey),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<OutboxOperationsTableData> custom({
    Expression<String>? id,
    Expression<String>? operationType,
    Expression<String>? entityType,
    Expression<String>? entityId,
    Expression<String>? endpointPath,
    Expression<String>? httpMethod,
    Expression<String>? payloadJson,
    Expression<String>? filePath,
    Expression<String>? idempotencyKey,
    Expression<String>? dependencyId,
    Expression<String>? status,
    Expression<int>? retryCount,
    Expression<String>? nextRetryAt,
    Expression<String>? lastErrorCode,
    Expression<String>? lastErrorMessage,
    Expression<String>? createdAt,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (operationType != null) 'operation_type': operationType,
      if (entityType != null) 'entity_type': entityType,
      if (entityId != null) 'entity_id': entityId,
      if (endpointPath != null) 'endpoint_path': endpointPath,
      if (httpMethod != null) 'http_method': httpMethod,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (filePath != null) 'file_path': filePath,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (dependencyId != null) 'dependency_id': dependencyId,
      if (status != null) 'status': status,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (lastErrorCode != null) 'last_error_code': lastErrorCode,
      if (lastErrorMessage != null) 'last_error_message': lastErrorMessage,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxOperationsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? operationType,
    Value<String>? entityType,
    Value<String>? entityId,
    Value<String>? endpointPath,
    Value<String>? httpMethod,
    Value<String?>? payloadJson,
    Value<String?>? filePath,
    Value<String>? idempotencyKey,
    Value<String?>? dependencyId,
    Value<String>? status,
    Value<int>? retryCount,
    Value<String?>? nextRetryAt,
    Value<String?>? lastErrorCode,
    Value<String?>? lastErrorMessage,
    Value<String>? createdAt,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return OutboxOperationsTableCompanion(
      id: id ?? this.id,
      operationType: operationType ?? this.operationType,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      endpointPath: endpointPath ?? this.endpointPath,
      httpMethod: httpMethod ?? this.httpMethod,
      payloadJson: payloadJson ?? this.payloadJson,
      filePath: filePath ?? this.filePath,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      dependencyId: dependencyId ?? this.dependencyId,
      status: status ?? this.status,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      lastErrorCode: lastErrorCode ?? this.lastErrorCode,
      lastErrorMessage: lastErrorMessage ?? this.lastErrorMessage,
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
    if (operationType.present) {
      map['operation_type'] = Variable<String>(operationType.value);
    }
    if (entityType.present) {
      map['entity_type'] = Variable<String>(entityType.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (endpointPath.present) {
      map['endpoint_path'] = Variable<String>(endpointPath.value);
    }
    if (httpMethod.present) {
      map['http_method'] = Variable<String>(httpMethod.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (filePath.present) {
      map['file_path'] = Variable<String>(filePath.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (dependencyId.present) {
      map['dependency_id'] = Variable<String>(dependencyId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<String>(nextRetryAt.value);
    }
    if (lastErrorCode.present) {
      map['last_error_code'] = Variable<String>(lastErrorCode.value);
    }
    if (lastErrorMessage.present) {
      map['last_error_message'] = Variable<String>(lastErrorMessage.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxOperationsTableCompanion(')
          ..write('id: $id, ')
          ..write('operationType: $operationType, ')
          ..write('entityType: $entityType, ')
          ..write('entityId: $entityId, ')
          ..write('endpointPath: $endpointPath, ')
          ..write('httpMethod: $httpMethod, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('filePath: $filePath, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('dependencyId: $dependencyId, ')
          ..write('status: $status, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('lastErrorCode: $lastErrorCode, ')
          ..write('lastErrorMessage: $lastErrorMessage, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MasterEntitiesTableTable extends MasterEntitiesTable
    with TableInfo<$MasterEntitiesTableTable, MasterEntitiesTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MasterEntitiesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _metadataJsonMeta = const VerificationMeta(
    'metadataJson',
  );
  @override
  late final GeneratedColumn<String> metadataJson = GeneratedColumn<String>(
    'metadata_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('active'),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    type,
    id,
    name,
    code,
    metadataJson,
    status,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'master_entities';
  @override
  VerificationContext validateIntegrity(
    Insertable<MasterEntitiesTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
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
    if (data.containsKey('code')) {
      context.handle(
        _codeMeta,
        code.isAcceptableOrUnknown(data['code']!, _codeMeta),
      );
    }
    if (data.containsKey('metadata_json')) {
      context.handle(
        _metadataJsonMeta,
        metadataJson.isAcceptableOrUnknown(
          data['metadata_json']!,
          _metadataJsonMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {type, id};
  @override
  MasterEntitiesTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MasterEntitiesTableData(
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      code: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}code'],
      ),
      metadataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metadata_json'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $MasterEntitiesTableTable createAlias(String alias) {
    return $MasterEntitiesTableTable(attachedDatabase, alias);
  }
}

class MasterEntitiesTableData extends DataClass
    implements Insertable<MasterEntitiesTableData> {
  final String type;
  final String id;
  final String name;
  final String? code;
  final String? metadataJson;
  final String status;
  final String? syncedAt;
  const MasterEntitiesTableData({
    required this.type,
    required this.id,
    required this.name,
    this.code,
    this.metadataJson,
    required this.status,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['type'] = Variable<String>(type);
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || code != null) {
      map['code'] = Variable<String>(code);
    }
    if (!nullToAbsent || metadataJson != null) {
      map['metadata_json'] = Variable<String>(metadataJson);
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    return map;
  }

  MasterEntitiesTableCompanion toCompanion(bool nullToAbsent) {
    return MasterEntitiesTableCompanion(
      type: Value(type),
      id: Value(id),
      name: Value(name),
      code: code == null && nullToAbsent ? const Value.absent() : Value(code),
      metadataJson: metadataJson == null && nullToAbsent
          ? const Value.absent()
          : Value(metadataJson),
      status: Value(status),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
    );
  }

  factory MasterEntitiesTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MasterEntitiesTableData(
      type: serializer.fromJson<String>(json['type']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      code: serializer.fromJson<String?>(json['code']),
      metadataJson: serializer.fromJson<String?>(json['metadataJson']),
      status: serializer.fromJson<String>(json['status']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'type': serializer.toJson<String>(type),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'code': serializer.toJson<String?>(code),
      'metadataJson': serializer.toJson<String?>(metadataJson),
      'status': serializer.toJson<String>(status),
      'syncedAt': serializer.toJson<String?>(syncedAt),
    };
  }

  MasterEntitiesTableData copyWith({
    String? type,
    String? id,
    String? name,
    Value<String?> code = const Value.absent(),
    Value<String?> metadataJson = const Value.absent(),
    String? status,
    Value<String?> syncedAt = const Value.absent(),
  }) => MasterEntitiesTableData(
    type: type ?? this.type,
    id: id ?? this.id,
    name: name ?? this.name,
    code: code.present ? code.value : this.code,
    metadataJson: metadataJson.present ? metadataJson.value : this.metadataJson,
    status: status ?? this.status,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  MasterEntitiesTableData copyWithCompanion(MasterEntitiesTableCompanion data) {
    return MasterEntitiesTableData(
      type: data.type.present ? data.type.value : this.type,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      code: data.code.present ? data.code.value : this.code,
      metadataJson: data.metadataJson.present
          ? data.metadataJson.value
          : this.metadataJson,
      status: data.status.present ? data.status.value : this.status,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MasterEntitiesTableData(')
          ..write('type: $type, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('status: $status, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(type, id, name, code, metadataJson, status, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MasterEntitiesTableData &&
          other.type == this.type &&
          other.id == this.id &&
          other.name == this.name &&
          other.code == this.code &&
          other.metadataJson == this.metadataJson &&
          other.status == this.status &&
          other.syncedAt == this.syncedAt);
}

class MasterEntitiesTableCompanion
    extends UpdateCompanion<MasterEntitiesTableData> {
  final Value<String> type;
  final Value<String> id;
  final Value<String> name;
  final Value<String?> code;
  final Value<String?> metadataJson;
  final Value<String> status;
  final Value<String?> syncedAt;
  final Value<int> rowid;
  const MasterEntitiesTableCompanion({
    this.type = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.code = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.status = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MasterEntitiesTableCompanion.insert({
    required String type,
    required String id,
    required String name,
    this.code = const Value.absent(),
    this.metadataJson = const Value.absent(),
    this.status = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : type = Value(type),
       id = Value(id),
       name = Value(name);
  static Insertable<MasterEntitiesTableData> custom({
    Expression<String>? type,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? code,
    Expression<String>? metadataJson,
    Expression<String>? status,
    Expression<String>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (type != null) 'type': type,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (code != null) 'code': code,
      if (metadataJson != null) 'metadata_json': metadataJson,
      if (status != null) 'status': status,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MasterEntitiesTableCompanion copyWith({
    Value<String>? type,
    Value<String>? id,
    Value<String>? name,
    Value<String?>? code,
    Value<String?>? metadataJson,
    Value<String>? status,
    Value<String?>? syncedAt,
    Value<int>? rowid,
  }) {
    return MasterEntitiesTableCompanion(
      type: type ?? this.type,
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      metadataJson: metadataJson ?? this.metadataJson,
      status: status ?? this.status,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (metadataJson.present) {
      map['metadata_json'] = Variable<String>(metadataJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MasterEntitiesTableCompanion(')
          ..write('type: $type, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('code: $code, ')
          ..write('metadataJson: $metadataJson, ')
          ..write('status: $status, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PackingListItemsTableTable extends PackingListItemsTable
    with TableInfo<$PackingListItemsTableTable, PackingListItemsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PackingListItemsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shippingSessionIdMeta = const VerificationMeta(
    'shippingSessionId',
  );
  @override
  late final GeneratedColumn<String> shippingSessionId =
      GeneratedColumn<String>(
        'shipping_session_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _sourceDocumentIdMeta = const VerificationMeta(
    'sourceDocumentId',
  );
  @override
  late final GeneratedColumn<String> sourceDocumentId = GeneratedColumn<String>(
    'source_document_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lineNoMeta = const VerificationMeta('lineNo');
  @override
  late final GeneratedColumn<int> lineNo = GeneratedColumn<int>(
    'line_no',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalQuantityMeta = const VerificationMeta(
    'totalQuantity',
  );
  @override
  late final GeneratedColumn<double> totalQuantity = GeneratedColumn<double>(
    'total_quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('UNIT'),
  );
  static const VerificationMeta _measureTypeMeta = const VerificationMeta(
    'measureType',
  );
  @override
  late final GeneratedColumn<String> measureType = GeneratedColumn<String>(
    'measure_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('COUNT'),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shippingSessionId,
    sourceDocumentId,
    lineNo,
    itemName,
    totalQuantity,
    unit,
    measureType,
    isActive,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'packing_list_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<PackingListItemsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shipping_session_id')) {
      context.handle(
        _shippingSessionIdMeta,
        shippingSessionId.isAcceptableOrUnknown(
          data['shipping_session_id']!,
          _shippingSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shippingSessionIdMeta);
    }
    if (data.containsKey('source_document_id')) {
      context.handle(
        _sourceDocumentIdMeta,
        sourceDocumentId.isAcceptableOrUnknown(
          data['source_document_id']!,
          _sourceDocumentIdMeta,
        ),
      );
    }
    if (data.containsKey('line_no')) {
      context.handle(
        _lineNoMeta,
        lineNo.isAcceptableOrUnknown(data['line_no']!, _lineNoMeta),
      );
    } else if (isInserting) {
      context.missing(_lineNoMeta);
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('total_quantity')) {
      context.handle(
        _totalQuantityMeta,
        totalQuantity.isAcceptableOrUnknown(
          data['total_quantity']!,
          _totalQuantityMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_totalQuantityMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('measure_type')) {
      context.handle(
        _measureTypeMeta,
        measureType.isAcceptableOrUnknown(
          data['measure_type']!,
          _measureTypeMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {shippingSessionId, lineNo},
  ];
  @override
  PackingListItemsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PackingListItemsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shippingSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shipping_session_id'],
      )!,
      sourceDocumentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_document_id'],
      ),
      lineNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}line_no'],
      )!,
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      totalQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}total_quantity'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      measureType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}measure_type'],
      )!,
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      ),
    );
  }

  @override
  $PackingListItemsTableTable createAlias(String alias) {
    return $PackingListItemsTableTable(attachedDatabase, alias);
  }
}

class PackingListItemsTableData extends DataClass
    implements Insertable<PackingListItemsTableData> {
  final String id;
  final String shippingSessionId;
  final String? sourceDocumentId;
  final int lineNo;
  final String itemName;
  final double totalQuantity;
  final String unit;
  final String measureType;
  final bool isActive;
  final String? updatedAt;
  const PackingListItemsTableData({
    required this.id,
    required this.shippingSessionId,
    this.sourceDocumentId,
    required this.lineNo,
    required this.itemName,
    required this.totalQuantity,
    required this.unit,
    required this.measureType,
    required this.isActive,
    this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shipping_session_id'] = Variable<String>(shippingSessionId);
    if (!nullToAbsent || sourceDocumentId != null) {
      map['source_document_id'] = Variable<String>(sourceDocumentId);
    }
    map['line_no'] = Variable<int>(lineNo);
    map['item_name'] = Variable<String>(itemName);
    map['total_quantity'] = Variable<double>(totalQuantity);
    map['unit'] = Variable<String>(unit);
    map['measure_type'] = Variable<String>(measureType);
    map['is_active'] = Variable<bool>(isActive);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<String>(updatedAt);
    }
    return map;
  }

  PackingListItemsTableCompanion toCompanion(bool nullToAbsent) {
    return PackingListItemsTableCompanion(
      id: Value(id),
      shippingSessionId: Value(shippingSessionId),
      sourceDocumentId: sourceDocumentId == null && nullToAbsent
          ? const Value.absent()
          : Value(sourceDocumentId),
      lineNo: Value(lineNo),
      itemName: Value(itemName),
      totalQuantity: Value(totalQuantity),
      unit: Value(unit),
      measureType: Value(measureType),
      isActive: Value(isActive),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
    );
  }

  factory PackingListItemsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PackingListItemsTableData(
      id: serializer.fromJson<String>(json['id']),
      shippingSessionId: serializer.fromJson<String>(json['shippingSessionId']),
      sourceDocumentId: serializer.fromJson<String?>(json['sourceDocumentId']),
      lineNo: serializer.fromJson<int>(json['lineNo']),
      itemName: serializer.fromJson<String>(json['itemName']),
      totalQuantity: serializer.fromJson<double>(json['totalQuantity']),
      unit: serializer.fromJson<String>(json['unit']),
      measureType: serializer.fromJson<String>(json['measureType']),
      isActive: serializer.fromJson<bool>(json['isActive']),
      updatedAt: serializer.fromJson<String?>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shippingSessionId': serializer.toJson<String>(shippingSessionId),
      'sourceDocumentId': serializer.toJson<String?>(sourceDocumentId),
      'lineNo': serializer.toJson<int>(lineNo),
      'itemName': serializer.toJson<String>(itemName),
      'totalQuantity': serializer.toJson<double>(totalQuantity),
      'unit': serializer.toJson<String>(unit),
      'measureType': serializer.toJson<String>(measureType),
      'isActive': serializer.toJson<bool>(isActive),
      'updatedAt': serializer.toJson<String?>(updatedAt),
    };
  }

  PackingListItemsTableData copyWith({
    String? id,
    String? shippingSessionId,
    Value<String?> sourceDocumentId = const Value.absent(),
    int? lineNo,
    String? itemName,
    double? totalQuantity,
    String? unit,
    String? measureType,
    bool? isActive,
    Value<String?> updatedAt = const Value.absent(),
  }) => PackingListItemsTableData(
    id: id ?? this.id,
    shippingSessionId: shippingSessionId ?? this.shippingSessionId,
    sourceDocumentId: sourceDocumentId.present
        ? sourceDocumentId.value
        : this.sourceDocumentId,
    lineNo: lineNo ?? this.lineNo,
    itemName: itemName ?? this.itemName,
    totalQuantity: totalQuantity ?? this.totalQuantity,
    unit: unit ?? this.unit,
    measureType: measureType ?? this.measureType,
    isActive: isActive ?? this.isActive,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
  );
  PackingListItemsTableData copyWithCompanion(
    PackingListItemsTableCompanion data,
  ) {
    return PackingListItemsTableData(
      id: data.id.present ? data.id.value : this.id,
      shippingSessionId: data.shippingSessionId.present
          ? data.shippingSessionId.value
          : this.shippingSessionId,
      sourceDocumentId: data.sourceDocumentId.present
          ? data.sourceDocumentId.value
          : this.sourceDocumentId,
      lineNo: data.lineNo.present ? data.lineNo.value : this.lineNo,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      totalQuantity: data.totalQuantity.present
          ? data.totalQuantity.value
          : this.totalQuantity,
      unit: data.unit.present ? data.unit.value : this.unit,
      measureType: data.measureType.present
          ? data.measureType.value
          : this.measureType,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PackingListItemsTableData(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('lineNo: $lineNo, ')
          ..write('itemName: $itemName, ')
          ..write('totalQuantity: $totalQuantity, ')
          ..write('unit: $unit, ')
          ..write('measureType: $measureType, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shippingSessionId,
    sourceDocumentId,
    lineNo,
    itemName,
    totalQuantity,
    unit,
    measureType,
    isActive,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PackingListItemsTableData &&
          other.id == this.id &&
          other.shippingSessionId == this.shippingSessionId &&
          other.sourceDocumentId == this.sourceDocumentId &&
          other.lineNo == this.lineNo &&
          other.itemName == this.itemName &&
          other.totalQuantity == this.totalQuantity &&
          other.unit == this.unit &&
          other.measureType == this.measureType &&
          other.isActive == this.isActive &&
          other.updatedAt == this.updatedAt);
}

class PackingListItemsTableCompanion
    extends UpdateCompanion<PackingListItemsTableData> {
  final Value<String> id;
  final Value<String> shippingSessionId;
  final Value<String?> sourceDocumentId;
  final Value<int> lineNo;
  final Value<String> itemName;
  final Value<double> totalQuantity;
  final Value<String> unit;
  final Value<String> measureType;
  final Value<bool> isActive;
  final Value<String?> updatedAt;
  final Value<int> rowid;
  const PackingListItemsTableCompanion({
    this.id = const Value.absent(),
    this.shippingSessionId = const Value.absent(),
    this.sourceDocumentId = const Value.absent(),
    this.lineNo = const Value.absent(),
    this.itemName = const Value.absent(),
    this.totalQuantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.measureType = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PackingListItemsTableCompanion.insert({
    required String id,
    required String shippingSessionId,
    this.sourceDocumentId = const Value.absent(),
    required int lineNo,
    required String itemName,
    required double totalQuantity,
    this.unit = const Value.absent(),
    this.measureType = const Value.absent(),
    this.isActive = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shippingSessionId = Value(shippingSessionId),
       lineNo = Value(lineNo),
       itemName = Value(itemName),
       totalQuantity = Value(totalQuantity);
  static Insertable<PackingListItemsTableData> custom({
    Expression<String>? id,
    Expression<String>? shippingSessionId,
    Expression<String>? sourceDocumentId,
    Expression<int>? lineNo,
    Expression<String>? itemName,
    Expression<double>? totalQuantity,
    Expression<String>? unit,
    Expression<String>? measureType,
    Expression<bool>? isActive,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shippingSessionId != null) 'shipping_session_id': shippingSessionId,
      if (sourceDocumentId != null) 'source_document_id': sourceDocumentId,
      if (lineNo != null) 'line_no': lineNo,
      if (itemName != null) 'item_name': itemName,
      if (totalQuantity != null) 'total_quantity': totalQuantity,
      if (unit != null) 'unit': unit,
      if (measureType != null) 'measure_type': measureType,
      if (isActive != null) 'is_active': isActive,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PackingListItemsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? shippingSessionId,
    Value<String?>? sourceDocumentId,
    Value<int>? lineNo,
    Value<String>? itemName,
    Value<double>? totalQuantity,
    Value<String>? unit,
    Value<String>? measureType,
    Value<bool>? isActive,
    Value<String?>? updatedAt,
    Value<int>? rowid,
  }) {
    return PackingListItemsTableCompanion(
      id: id ?? this.id,
      shippingSessionId: shippingSessionId ?? this.shippingSessionId,
      sourceDocumentId: sourceDocumentId ?? this.sourceDocumentId,
      lineNo: lineNo ?? this.lineNo,
      itemName: itemName ?? this.itemName,
      totalQuantity: totalQuantity ?? this.totalQuantity,
      unit: unit ?? this.unit,
      measureType: measureType ?? this.measureType,
      isActive: isActive ?? this.isActive,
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
    if (shippingSessionId.present) {
      map['shipping_session_id'] = Variable<String>(shippingSessionId.value);
    }
    if (sourceDocumentId.present) {
      map['source_document_id'] = Variable<String>(sourceDocumentId.value);
    }
    if (lineNo.present) {
      map['line_no'] = Variable<int>(lineNo.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (totalQuantity.present) {
      map['total_quantity'] = Variable<double>(totalQuantity.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (measureType.present) {
      map['measure_type'] = Variable<String>(measureType.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PackingListItemsTableCompanion(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('sourceDocumentId: $sourceDocumentId, ')
          ..write('lineNo: $lineNo, ')
          ..write('itemName: $itemName, ')
          ..write('totalQuantity: $totalQuantity, ')
          ..write('unit: $unit, ')
          ..write('measureType: $measureType, ')
          ..write('isActive: $isActive, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $QuantityLogsTableTable extends QuantityLogsTable
    with TableInfo<$QuantityLogsTableTable, QuantityLogsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $QuantityLogsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shippingSessionIdMeta = const VerificationMeta(
    'shippingSessionId',
  );
  @override
  late final GeneratedColumn<String> shippingSessionId =
      GeneratedColumn<String>(
        'shipping_session_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _sessionCheckpointIdMeta =
      const VerificationMeta('sessionCheckpointId');
  @override
  late final GeneratedColumn<String> sessionCheckpointId =
      GeneratedColumn<String>(
        'session_checkpoint_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _movementIdMeta = const VerificationMeta(
    'movementId',
  );
  @override
  late final GeneratedColumn<String> movementId = GeneratedColumn<String>(
    'movement_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _packingListItemIdMeta = const VerificationMeta(
    'packingListItemId',
  );
  @override
  late final GeneratedColumn<String> packingListItemId =
      GeneratedColumn<String>(
        'packing_list_item_id',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _reportIdMeta = const VerificationMeta(
    'reportId',
  );
  @override
  late final GeneratedColumn<String> reportId = GeneratedColumn<String>(
    'report_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actionKeyMeta = const VerificationMeta(
    'actionKey',
  );
  @override
  late final GeneratedColumn<String> actionKey = GeneratedColumn<String>(
    'action_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clientEventIdMeta = const VerificationMeta(
    'clientEventId',
  );
  @override
  late final GeneratedColumn<String> clientEventId = GeneratedColumn<String>(
    'client_event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _reportedByMeta = const VerificationMeta(
    'reportedBy',
  );
  @override
  late final GeneratedColumn<String> reportedBy = GeneratedColumn<String>(
    'reported_by',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reportedAtMeta = const VerificationMeta(
    'reportedAt',
  );
  @override
  late final GeneratedColumn<String> reportedAt = GeneratedColumn<String>(
    'reported_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _voidedAtMeta = const VerificationMeta(
    'voidedAt',
  );
  @override
  late final GeneratedColumn<String> voidedAt = GeneratedColumn<String>(
    'voided_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _voidReasonMeta = const VerificationMeta(
    'voidReason',
  );
  @override
  late final GeneratedColumn<String> voidReason = GeneratedColumn<String>(
    'void_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPendingSyncMeta = const VerificationMeta(
    'isPendingSync',
  );
  @override
  late final GeneratedColumn<bool> isPendingSync = GeneratedColumn<bool>(
    'is_pending_sync',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pending_sync" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    shippingSessionId,
    sessionCheckpointId,
    movementId,
    packingListItemId,
    reportId,
    actionKey,
    quantity,
    unit,
    clientEventId,
    reportedBy,
    reportedAt,
    voidedAt,
    voidReason,
    isPendingSync,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'quantity_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<QuantityLogsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shipping_session_id')) {
      context.handle(
        _shippingSessionIdMeta,
        shippingSessionId.isAcceptableOrUnknown(
          data['shipping_session_id']!,
          _shippingSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_shippingSessionIdMeta);
    }
    if (data.containsKey('session_checkpoint_id')) {
      context.handle(
        _sessionCheckpointIdMeta,
        sessionCheckpointId.isAcceptableOrUnknown(
          data['session_checkpoint_id']!,
          _sessionCheckpointIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionCheckpointIdMeta);
    }
    if (data.containsKey('movement_id')) {
      context.handle(
        _movementIdMeta,
        movementId.isAcceptableOrUnknown(data['movement_id']!, _movementIdMeta),
      );
    }
    if (data.containsKey('packing_list_item_id')) {
      context.handle(
        _packingListItemIdMeta,
        packingListItemId.isAcceptableOrUnknown(
          data['packing_list_item_id']!,
          _packingListItemIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_packingListItemIdMeta);
    }
    if (data.containsKey('report_id')) {
      context.handle(
        _reportIdMeta,
        reportId.isAcceptableOrUnknown(data['report_id']!, _reportIdMeta),
      );
    }
    if (data.containsKey('action_key')) {
      context.handle(
        _actionKeyMeta,
        actionKey.isAcceptableOrUnknown(data['action_key']!, _actionKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_actionKeyMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('client_event_id')) {
      context.handle(
        _clientEventIdMeta,
        clientEventId.isAcceptableOrUnknown(
          data['client_event_id']!,
          _clientEventIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_clientEventIdMeta);
    }
    if (data.containsKey('reported_by')) {
      context.handle(
        _reportedByMeta,
        reportedBy.isAcceptableOrUnknown(data['reported_by']!, _reportedByMeta),
      );
    }
    if (data.containsKey('reported_at')) {
      context.handle(
        _reportedAtMeta,
        reportedAt.isAcceptableOrUnknown(data['reported_at']!, _reportedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_reportedAtMeta);
    }
    if (data.containsKey('voided_at')) {
      context.handle(
        _voidedAtMeta,
        voidedAt.isAcceptableOrUnknown(data['voided_at']!, _voidedAtMeta),
      );
    }
    if (data.containsKey('void_reason')) {
      context.handle(
        _voidReasonMeta,
        voidReason.isAcceptableOrUnknown(data['void_reason']!, _voidReasonMeta),
      );
    }
    if (data.containsKey('is_pending_sync')) {
      context.handle(
        _isPendingSyncMeta,
        isPendingSync.isAcceptableOrUnknown(
          data['is_pending_sync']!,
          _isPendingSyncMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  QuantityLogsTableData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return QuantityLogsTableData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      shippingSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shipping_session_id'],
      )!,
      sessionCheckpointId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_checkpoint_id'],
      )!,
      movementId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}movement_id'],
      ),
      packingListItemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}packing_list_item_id'],
      )!,
      reportId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}report_id'],
      ),
      actionKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_key'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      clientEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_event_id'],
      )!,
      reportedBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reported_by'],
      ),
      reportedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reported_at'],
      )!,
      voidedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}voided_at'],
      ),
      voidReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}void_reason'],
      ),
      isPendingSync: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pending_sync'],
      )!,
    );
  }

  @override
  $QuantityLogsTableTable createAlias(String alias) {
    return $QuantityLogsTableTable(attachedDatabase, alias);
  }
}

class QuantityLogsTableData extends DataClass
    implements Insertable<QuantityLogsTableData> {
  final String id;
  final String shippingSessionId;
  final String sessionCheckpointId;
  final String? movementId;
  final String packingListItemId;
  final String? reportId;
  final String actionKey;
  final double quantity;
  final String unit;
  final String clientEventId;
  final String? reportedBy;
  final String reportedAt;
  final String? voidedAt;
  final String? voidReason;
  final bool isPendingSync;
  const QuantityLogsTableData({
    required this.id,
    required this.shippingSessionId,
    required this.sessionCheckpointId,
    this.movementId,
    required this.packingListItemId,
    this.reportId,
    required this.actionKey,
    required this.quantity,
    required this.unit,
    required this.clientEventId,
    this.reportedBy,
    required this.reportedAt,
    this.voidedAt,
    this.voidReason,
    required this.isPendingSync,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shipping_session_id'] = Variable<String>(shippingSessionId);
    map['session_checkpoint_id'] = Variable<String>(sessionCheckpointId);
    if (!nullToAbsent || movementId != null) {
      map['movement_id'] = Variable<String>(movementId);
    }
    map['packing_list_item_id'] = Variable<String>(packingListItemId);
    if (!nullToAbsent || reportId != null) {
      map['report_id'] = Variable<String>(reportId);
    }
    map['action_key'] = Variable<String>(actionKey);
    map['quantity'] = Variable<double>(quantity);
    map['unit'] = Variable<String>(unit);
    map['client_event_id'] = Variable<String>(clientEventId);
    if (!nullToAbsent || reportedBy != null) {
      map['reported_by'] = Variable<String>(reportedBy);
    }
    map['reported_at'] = Variable<String>(reportedAt);
    if (!nullToAbsent || voidedAt != null) {
      map['voided_at'] = Variable<String>(voidedAt);
    }
    if (!nullToAbsent || voidReason != null) {
      map['void_reason'] = Variable<String>(voidReason);
    }
    map['is_pending_sync'] = Variable<bool>(isPendingSync);
    return map;
  }

  QuantityLogsTableCompanion toCompanion(bool nullToAbsent) {
    return QuantityLogsTableCompanion(
      id: Value(id),
      shippingSessionId: Value(shippingSessionId),
      sessionCheckpointId: Value(sessionCheckpointId),
      movementId: movementId == null && nullToAbsent
          ? const Value.absent()
          : Value(movementId),
      packingListItemId: Value(packingListItemId),
      reportId: reportId == null && nullToAbsent
          ? const Value.absent()
          : Value(reportId),
      actionKey: Value(actionKey),
      quantity: Value(quantity),
      unit: Value(unit),
      clientEventId: Value(clientEventId),
      reportedBy: reportedBy == null && nullToAbsent
          ? const Value.absent()
          : Value(reportedBy),
      reportedAt: Value(reportedAt),
      voidedAt: voidedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(voidedAt),
      voidReason: voidReason == null && nullToAbsent
          ? const Value.absent()
          : Value(voidReason),
      isPendingSync: Value(isPendingSync),
    );
  }

  factory QuantityLogsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return QuantityLogsTableData(
      id: serializer.fromJson<String>(json['id']),
      shippingSessionId: serializer.fromJson<String>(json['shippingSessionId']),
      sessionCheckpointId: serializer.fromJson<String>(
        json['sessionCheckpointId'],
      ),
      movementId: serializer.fromJson<String?>(json['movementId']),
      packingListItemId: serializer.fromJson<String>(json['packingListItemId']),
      reportId: serializer.fromJson<String?>(json['reportId']),
      actionKey: serializer.fromJson<String>(json['actionKey']),
      quantity: serializer.fromJson<double>(json['quantity']),
      unit: serializer.fromJson<String>(json['unit']),
      clientEventId: serializer.fromJson<String>(json['clientEventId']),
      reportedBy: serializer.fromJson<String?>(json['reportedBy']),
      reportedAt: serializer.fromJson<String>(json['reportedAt']),
      voidedAt: serializer.fromJson<String?>(json['voidedAt']),
      voidReason: serializer.fromJson<String?>(json['voidReason']),
      isPendingSync: serializer.fromJson<bool>(json['isPendingSync']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shippingSessionId': serializer.toJson<String>(shippingSessionId),
      'sessionCheckpointId': serializer.toJson<String>(sessionCheckpointId),
      'movementId': serializer.toJson<String?>(movementId),
      'packingListItemId': serializer.toJson<String>(packingListItemId),
      'reportId': serializer.toJson<String?>(reportId),
      'actionKey': serializer.toJson<String>(actionKey),
      'quantity': serializer.toJson<double>(quantity),
      'unit': serializer.toJson<String>(unit),
      'clientEventId': serializer.toJson<String>(clientEventId),
      'reportedBy': serializer.toJson<String?>(reportedBy),
      'reportedAt': serializer.toJson<String>(reportedAt),
      'voidedAt': serializer.toJson<String?>(voidedAt),
      'voidReason': serializer.toJson<String?>(voidReason),
      'isPendingSync': serializer.toJson<bool>(isPendingSync),
    };
  }

  QuantityLogsTableData copyWith({
    String? id,
    String? shippingSessionId,
    String? sessionCheckpointId,
    Value<String?> movementId = const Value.absent(),
    String? packingListItemId,
    Value<String?> reportId = const Value.absent(),
    String? actionKey,
    double? quantity,
    String? unit,
    String? clientEventId,
    Value<String?> reportedBy = const Value.absent(),
    String? reportedAt,
    Value<String?> voidedAt = const Value.absent(),
    Value<String?> voidReason = const Value.absent(),
    bool? isPendingSync,
  }) => QuantityLogsTableData(
    id: id ?? this.id,
    shippingSessionId: shippingSessionId ?? this.shippingSessionId,
    sessionCheckpointId: sessionCheckpointId ?? this.sessionCheckpointId,
    movementId: movementId.present ? movementId.value : this.movementId,
    packingListItemId: packingListItemId ?? this.packingListItemId,
    reportId: reportId.present ? reportId.value : this.reportId,
    actionKey: actionKey ?? this.actionKey,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    clientEventId: clientEventId ?? this.clientEventId,
    reportedBy: reportedBy.present ? reportedBy.value : this.reportedBy,
    reportedAt: reportedAt ?? this.reportedAt,
    voidedAt: voidedAt.present ? voidedAt.value : this.voidedAt,
    voidReason: voidReason.present ? voidReason.value : this.voidReason,
    isPendingSync: isPendingSync ?? this.isPendingSync,
  );
  QuantityLogsTableData copyWithCompanion(QuantityLogsTableCompanion data) {
    return QuantityLogsTableData(
      id: data.id.present ? data.id.value : this.id,
      shippingSessionId: data.shippingSessionId.present
          ? data.shippingSessionId.value
          : this.shippingSessionId,
      sessionCheckpointId: data.sessionCheckpointId.present
          ? data.sessionCheckpointId.value
          : this.sessionCheckpointId,
      movementId: data.movementId.present
          ? data.movementId.value
          : this.movementId,
      packingListItemId: data.packingListItemId.present
          ? data.packingListItemId.value
          : this.packingListItemId,
      reportId: data.reportId.present ? data.reportId.value : this.reportId,
      actionKey: data.actionKey.present ? data.actionKey.value : this.actionKey,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      unit: data.unit.present ? data.unit.value : this.unit,
      clientEventId: data.clientEventId.present
          ? data.clientEventId.value
          : this.clientEventId,
      reportedBy: data.reportedBy.present
          ? data.reportedBy.value
          : this.reportedBy,
      reportedAt: data.reportedAt.present
          ? data.reportedAt.value
          : this.reportedAt,
      voidedAt: data.voidedAt.present ? data.voidedAt.value : this.voidedAt,
      voidReason: data.voidReason.present
          ? data.voidReason.value
          : this.voidReason,
      isPendingSync: data.isPendingSync.present
          ? data.isPendingSync.value
          : this.isPendingSync,
    );
  }

  @override
  String toString() {
    return (StringBuffer('QuantityLogsTableData(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('sessionCheckpointId: $sessionCheckpointId, ')
          ..write('movementId: $movementId, ')
          ..write('packingListItemId: $packingListItemId, ')
          ..write('reportId: $reportId, ')
          ..write('actionKey: $actionKey, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('clientEventId: $clientEventId, ')
          ..write('reportedBy: $reportedBy, ')
          ..write('reportedAt: $reportedAt, ')
          ..write('voidedAt: $voidedAt, ')
          ..write('voidReason: $voidReason, ')
          ..write('isPendingSync: $isPendingSync')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    shippingSessionId,
    sessionCheckpointId,
    movementId,
    packingListItemId,
    reportId,
    actionKey,
    quantity,
    unit,
    clientEventId,
    reportedBy,
    reportedAt,
    voidedAt,
    voidReason,
    isPendingSync,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is QuantityLogsTableData &&
          other.id == this.id &&
          other.shippingSessionId == this.shippingSessionId &&
          other.sessionCheckpointId == this.sessionCheckpointId &&
          other.movementId == this.movementId &&
          other.packingListItemId == this.packingListItemId &&
          other.reportId == this.reportId &&
          other.actionKey == this.actionKey &&
          other.quantity == this.quantity &&
          other.unit == this.unit &&
          other.clientEventId == this.clientEventId &&
          other.reportedBy == this.reportedBy &&
          other.reportedAt == this.reportedAt &&
          other.voidedAt == this.voidedAt &&
          other.voidReason == this.voidReason &&
          other.isPendingSync == this.isPendingSync);
}

class QuantityLogsTableCompanion
    extends UpdateCompanion<QuantityLogsTableData> {
  final Value<String> id;
  final Value<String> shippingSessionId;
  final Value<String> sessionCheckpointId;
  final Value<String?> movementId;
  final Value<String> packingListItemId;
  final Value<String?> reportId;
  final Value<String> actionKey;
  final Value<double> quantity;
  final Value<String> unit;
  final Value<String> clientEventId;
  final Value<String?> reportedBy;
  final Value<String> reportedAt;
  final Value<String?> voidedAt;
  final Value<String?> voidReason;
  final Value<bool> isPendingSync;
  final Value<int> rowid;
  const QuantityLogsTableCompanion({
    this.id = const Value.absent(),
    this.shippingSessionId = const Value.absent(),
    this.sessionCheckpointId = const Value.absent(),
    this.movementId = const Value.absent(),
    this.packingListItemId = const Value.absent(),
    this.reportId = const Value.absent(),
    this.actionKey = const Value.absent(),
    this.quantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.clientEventId = const Value.absent(),
    this.reportedBy = const Value.absent(),
    this.reportedAt = const Value.absent(),
    this.voidedAt = const Value.absent(),
    this.voidReason = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  QuantityLogsTableCompanion.insert({
    required String id,
    required String shippingSessionId,
    required String sessionCheckpointId,
    this.movementId = const Value.absent(),
    required String packingListItemId,
    this.reportId = const Value.absent(),
    required String actionKey,
    required double quantity,
    required String unit,
    required String clientEventId,
    this.reportedBy = const Value.absent(),
    required String reportedAt,
    this.voidedAt = const Value.absent(),
    this.voidReason = const Value.absent(),
    this.isPendingSync = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       shippingSessionId = Value(shippingSessionId),
       sessionCheckpointId = Value(sessionCheckpointId),
       packingListItemId = Value(packingListItemId),
       actionKey = Value(actionKey),
       quantity = Value(quantity),
       unit = Value(unit),
       clientEventId = Value(clientEventId),
       reportedAt = Value(reportedAt);
  static Insertable<QuantityLogsTableData> custom({
    Expression<String>? id,
    Expression<String>? shippingSessionId,
    Expression<String>? sessionCheckpointId,
    Expression<String>? movementId,
    Expression<String>? packingListItemId,
    Expression<String>? reportId,
    Expression<String>? actionKey,
    Expression<double>? quantity,
    Expression<String>? unit,
    Expression<String>? clientEventId,
    Expression<String>? reportedBy,
    Expression<String>? reportedAt,
    Expression<String>? voidedAt,
    Expression<String>? voidReason,
    Expression<bool>? isPendingSync,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shippingSessionId != null) 'shipping_session_id': shippingSessionId,
      if (sessionCheckpointId != null)
        'session_checkpoint_id': sessionCheckpointId,
      if (movementId != null) 'movement_id': movementId,
      if (packingListItemId != null) 'packing_list_item_id': packingListItemId,
      if (reportId != null) 'report_id': reportId,
      if (actionKey != null) 'action_key': actionKey,
      if (quantity != null) 'quantity': quantity,
      if (unit != null) 'unit': unit,
      if (clientEventId != null) 'client_event_id': clientEventId,
      if (reportedBy != null) 'reported_by': reportedBy,
      if (reportedAt != null) 'reported_at': reportedAt,
      if (voidedAt != null) 'voided_at': voidedAt,
      if (voidReason != null) 'void_reason': voidReason,
      if (isPendingSync != null) 'is_pending_sync': isPendingSync,
      if (rowid != null) 'rowid': rowid,
    });
  }

  QuantityLogsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? shippingSessionId,
    Value<String>? sessionCheckpointId,
    Value<String?>? movementId,
    Value<String>? packingListItemId,
    Value<String?>? reportId,
    Value<String>? actionKey,
    Value<double>? quantity,
    Value<String>? unit,
    Value<String>? clientEventId,
    Value<String?>? reportedBy,
    Value<String>? reportedAt,
    Value<String?>? voidedAt,
    Value<String?>? voidReason,
    Value<bool>? isPendingSync,
    Value<int>? rowid,
  }) {
    return QuantityLogsTableCompanion(
      id: id ?? this.id,
      shippingSessionId: shippingSessionId ?? this.shippingSessionId,
      sessionCheckpointId: sessionCheckpointId ?? this.sessionCheckpointId,
      movementId: movementId ?? this.movementId,
      packingListItemId: packingListItemId ?? this.packingListItemId,
      reportId: reportId ?? this.reportId,
      actionKey: actionKey ?? this.actionKey,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      clientEventId: clientEventId ?? this.clientEventId,
      reportedBy: reportedBy ?? this.reportedBy,
      reportedAt: reportedAt ?? this.reportedAt,
      voidedAt: voidedAt ?? this.voidedAt,
      voidReason: voidReason ?? this.voidReason,
      isPendingSync: isPendingSync ?? this.isPendingSync,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shippingSessionId.present) {
      map['shipping_session_id'] = Variable<String>(shippingSessionId.value);
    }
    if (sessionCheckpointId.present) {
      map['session_checkpoint_id'] = Variable<String>(
        sessionCheckpointId.value,
      );
    }
    if (movementId.present) {
      map['movement_id'] = Variable<String>(movementId.value);
    }
    if (packingListItemId.present) {
      map['packing_list_item_id'] = Variable<String>(packingListItemId.value);
    }
    if (reportId.present) {
      map['report_id'] = Variable<String>(reportId.value);
    }
    if (actionKey.present) {
      map['action_key'] = Variable<String>(actionKey.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (clientEventId.present) {
      map['client_event_id'] = Variable<String>(clientEventId.value);
    }
    if (reportedBy.present) {
      map['reported_by'] = Variable<String>(reportedBy.value);
    }
    if (reportedAt.present) {
      map['reported_at'] = Variable<String>(reportedAt.value);
    }
    if (voidedAt.present) {
      map['voided_at'] = Variable<String>(voidedAt.value);
    }
    if (voidReason.present) {
      map['void_reason'] = Variable<String>(voidReason.value);
    }
    if (isPendingSync.present) {
      map['is_pending_sync'] = Variable<bool>(isPendingSync.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('QuantityLogsTableCompanion(')
          ..write('id: $id, ')
          ..write('shippingSessionId: $shippingSessionId, ')
          ..write('sessionCheckpointId: $sessionCheckpointId, ')
          ..write('movementId: $movementId, ')
          ..write('packingListItemId: $packingListItemId, ')
          ..write('reportId: $reportId, ')
          ..write('actionKey: $actionKey, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('clientEventId: $clientEventId, ')
          ..write('reportedBy: $reportedBy, ')
          ..write('reportedAt: $reportedAt, ')
          ..write('voidedAt: $voidedAt, ')
          ..write('voidReason: $voidReason, ')
          ..write('isPendingSync: $isPendingSync, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $UsersTableTable usersTable = $UsersTableTable(this);
  late final $ShippingSessionsTableTable shippingSessionsTable =
      $ShippingSessionsTableTable(this);
  late final $SessionCheckpointsTableTable sessionCheckpointsTable =
      $SessionCheckpointsTableTable(this);
  late final $SessionCheckpointPicsTableTable sessionCheckpointPicsTable =
      $SessionCheckpointPicsTableTable(this);
  late final $MovementsTableTable movementsTable = $MovementsTableTable(this);
  late final $ReportsTableTable reportsTable = $ReportsTableTable(this);
  late final $ReportValuesTableTable reportValuesTable =
      $ReportValuesTableTable(this);
  late final $ReportPhotosTableTable reportPhotosTable =
      $ReportPhotosTableTable(this);
  late final $DischargeProgressLogsTableTable dischargeProgressLogsTable =
      $DischargeProgressLogsTableTable(this);
  late final $OutboxOperationsTableTable outboxOperationsTable =
      $OutboxOperationsTableTable(this);
  late final $MasterEntitiesTableTable masterEntitiesTable =
      $MasterEntitiesTableTable(this);
  late final $PackingListItemsTableTable packingListItemsTable =
      $PackingListItemsTableTable(this);
  late final $QuantityLogsTableTable quantityLogsTable =
      $QuantityLogsTableTable(this);
  late final Index sessionCheckpointsSessionSeqIdx = Index(
    'session_checkpoints_session_seq_idx',
    'CREATE INDEX session_checkpoints_session_seq_idx ON session_checkpoints (shipping_session_id, sequence)',
  );
  late final Index checkpointPicsChkUserIdx = Index(
    'checkpoint_pics_chk_user_idx',
    'CREATE INDEX checkpoint_pics_chk_user_idx ON session_checkpoint_pics (session_checkpoint_id, user_id)',
  );
  late final Index movementsOriginCheckpointIdx = Index(
    'movements_origin_checkpoint_idx',
    'CREATE INDEX movements_origin_checkpoint_idx ON movements (origin_checkpoint_id)',
  );
  late final Index movementsParentMovementIdx = Index(
    'movements_parent_movement_idx',
    'CREATE INDEX movements_parent_movement_idx ON movements (parent_movement_id)',
  );
  late final Index reportsCheckpointMovementIdx = Index(
    'reports_checkpoint_movement_idx',
    'CREATE INDEX reports_checkpoint_movement_idx ON reports (session_checkpoint_id, movement_id)',
  );
  late final Index reportValuesReportFieldIdx = Index(
    'report_values_report_field_idx',
    'CREATE INDEX report_values_report_field_idx ON report_values (report_id, field_key)',
  );
  late final Index reportPhotosReportFieldIdx = Index(
    'report_photos_report_field_idx',
    'CREATE INDEX report_photos_report_field_idx ON report_photos (report_id, field_key)',
  );
  late final Index dischargeProgressLogsMovementIdx = Index(
    'discharge_progress_logs_movement_idx',
    'CREATE INDEX discharge_progress_logs_movement_idx ON discharge_progress_logs (movement_id)',
  );
  late final Index dischargeProgressLogsReportIdx = Index(
    'discharge_progress_logs_report_idx',
    'CREATE INDEX discharge_progress_logs_report_idx ON discharge_progress_logs (report_id)',
  );
  late final Index outboxStatusNextRetryIdx = Index(
    'outbox_status_next_retry_idx',
    'CREATE INDEX outbox_status_next_retry_idx ON outbox_operations (status, next_retry_at)',
  );
  late final Index outboxDependencyIdIdx = Index(
    'outbox_dependency_id_idx',
    'CREATE INDEX outbox_dependency_id_idx ON outbox_operations (dependency_id)',
  );
  late final ShippingSessionsDao shippingSessionsDao = ShippingSessionsDao(
    this as AppDatabase,
  );
  late final SessionCheckpointsDao sessionCheckpointsDao =
      SessionCheckpointsDao(this as AppDatabase);
  late final SessionCheckpointPicsDao sessionCheckpointPicsDao =
      SessionCheckpointPicsDao(this as AppDatabase);
  late final MovementsDao movementsDao = MovementsDao(this as AppDatabase);
  late final ReportsDao reportsDao = ReportsDao(this as AppDatabase);
  late final ReportValuesDao reportValuesDao = ReportValuesDao(
    this as AppDatabase,
  );
  late final ReportPhotosDao reportPhotosDao = ReportPhotosDao(
    this as AppDatabase,
  );
  late final DischargeProgressLogsDao dischargeProgressLogsDao =
      DischargeProgressLogsDao(this as AppDatabase);
  late final OutboxOperationsDao outboxOperationsDao = OutboxOperationsDao(
    this as AppDatabase,
  );
  late final MasterEntitiesDao masterEntitiesDao = MasterEntitiesDao(
    this as AppDatabase,
  );
  late final PackingListDao packingListDao = PackingListDao(
    this as AppDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    usersTable,
    shippingSessionsTable,
    sessionCheckpointsTable,
    sessionCheckpointPicsTable,
    movementsTable,
    reportsTable,
    reportValuesTable,
    reportPhotosTable,
    dischargeProgressLogsTable,
    outboxOperationsTable,
    masterEntitiesTable,
    packingListItemsTable,
    quantityLogsTable,
    sessionCheckpointsSessionSeqIdx,
    checkpointPicsChkUserIdx,
    movementsOriginCheckpointIdx,
    movementsParentMovementIdx,
    reportsCheckpointMovementIdx,
    reportValuesReportFieldIdx,
    reportPhotosReportFieldIdx,
    dischargeProgressLogsMovementIdx,
    dischargeProgressLogsReportIdx,
    outboxStatusNextRetryIdx,
    outboxDependencyIdIdx,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shipping_sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_checkpoints', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shipping_sessions',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('session_checkpoints', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_checkpoints', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('session_checkpoints', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'session_checkpoints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_checkpoint_pics', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'session_checkpoints',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('session_checkpoint_pics', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_checkpoint_pics', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'users',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('session_checkpoint_pics', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'session_checkpoints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('movements', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'session_checkpoints',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('movements', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'movements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('movements', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'movements',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('movements', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'session_checkpoints',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reports', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'session_checkpoints',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('reports', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'movements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('reports', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'movements',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('reports', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('report_values', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('report_values', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('report_photos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('report_photos', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shipping_sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('discharge_progress_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'shipping_sessions',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('discharge_progress_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'movements',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('discharge_progress_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'movements',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('discharge_progress_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('discharge_progress_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'reports',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('discharge_progress_logs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'outbox_operations',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('outbox_operations', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'outbox_operations',
        limitUpdateKind: UpdateKind.update,
      ),
      result: [TableUpdate('outbox_operations', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$UsersTableTableCreateCompanionBuilder =
    UsersTableCompanion Function({
      required String id,
      required String name,
      required String email,
      required String role,
      required String status,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$UsersTableTableUpdateCompanionBuilder =
    UsersTableCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> email,
      Value<String> role,
      Value<String> status,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$UsersTableTableReferences
    extends BaseReferences<_$AppDatabase, $UsersTableTable, UsersTableData> {
  $$UsersTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<
    $SessionCheckpointsTableTable,
    List<SessionCheckpointsTableData>
  >
  _sessionCheckpointsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionCheckpointsTable,
        aliasName: $_aliasNameGenerator(
          db.usersTable.id,
          db.sessionCheckpointsTable.picUserId,
        ),
      );

  $$SessionCheckpointsTableTableProcessedTableManager
  get sessionCheckpointsTableRefs {
    final manager = $$SessionCheckpointsTableTableTableManager(
      $_db,
      $_db.sessionCheckpointsTable,
    ).filter((f) => f.picUserId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sessionCheckpointsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $SessionCheckpointPicsTableTable,
    List<SessionCheckpointPicsTableData>
  >
  _sessionCheckpointPicsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionCheckpointPicsTable,
        aliasName: $_aliasNameGenerator(
          db.usersTable.id,
          db.sessionCheckpointPicsTable.userId,
        ),
      );

  $$SessionCheckpointPicsTableTableProcessedTableManager
  get sessionCheckpointPicsTableRefs {
    final manager = $$SessionCheckpointPicsTableTableTableManager(
      $_db,
      $_db.sessionCheckpointPicsTable,
    ).filter((f) => f.userId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sessionCheckpointPicsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$UsersTableTableFilterComposer
    extends Composer<_$AppDatabase, $UsersTableTable> {
  $$UsersTableTableFilterComposer({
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

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionCheckpointsTableRefs(
    Expression<bool> Function($$SessionCheckpointsTableTableFilterComposer f) f,
  ) {
    final $$SessionCheckpointsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.picUserId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> sessionCheckpointPicsTableRefs(
    Expression<bool> Function($$SessionCheckpointPicsTableTableFilterComposer f)
    f,
  ) {
    final $$SessionCheckpointPicsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointPicsTable,
          getReferencedColumn: (t) => t.userId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointPicsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointPicsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$UsersTableTableOrderingComposer
    extends Composer<_$AppDatabase, $UsersTableTable> {
  $$UsersTableTableOrderingComposer({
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

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$UsersTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $UsersTableTable> {
  $$UsersTableTableAnnotationComposer({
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

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  Expression<T> sessionCheckpointsTableRefs<T extends Object>(
    Expression<T> Function($$SessionCheckpointsTableTableAnnotationComposer a)
    f,
  ) {
    final $$SessionCheckpointsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.picUserId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> sessionCheckpointPicsTableRefs<T extends Object>(
    Expression<T> Function(
      $$SessionCheckpointPicsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$SessionCheckpointPicsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointPicsTable,
          getReferencedColumn: (t) => t.userId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointPicsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointPicsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$UsersTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $UsersTableTable,
          UsersTableData,
          $$UsersTableTableFilterComposer,
          $$UsersTableTableOrderingComposer,
          $$UsersTableTableAnnotationComposer,
          $$UsersTableTableCreateCompanionBuilder,
          $$UsersTableTableUpdateCompanionBuilder,
          (UsersTableData, $$UsersTableTableReferences),
          UsersTableData,
          PrefetchHooks Function({
            bool sessionCheckpointsTableRefs,
            bool sessionCheckpointPicsTableRefs,
          })
        > {
  $$UsersTableTableTableManager(_$AppDatabase db, $UsersTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$UsersTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$UsersTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$UsersTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> email = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsersTableCompanion(
                id: id,
                name: name,
                email: email,
                role: role,
                status: status,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String email,
                required String role,
                required String status,
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => UsersTableCompanion.insert(
                id: id,
                name: name,
                email: email,
                role: role,
                status: status,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$UsersTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionCheckpointsTableRefs = false,
                sessionCheckpointPicsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionCheckpointsTableRefs) db.sessionCheckpointsTable,
                    if (sessionCheckpointPicsTableRefs)
                      db.sessionCheckpointPicsTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionCheckpointsTableRefs)
                        await $_getPrefetchedData<
                          UsersTableData,
                          $UsersTableTable,
                          SessionCheckpointsTableData
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableTableReferences
                              ._sessionCheckpointsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionCheckpointsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.picUserId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (sessionCheckpointPicsTableRefs)
                        await $_getPrefetchedData<
                          UsersTableData,
                          $UsersTableTable,
                          SessionCheckpointPicsTableData
                        >(
                          currentTable: table,
                          referencedTable: $$UsersTableTableReferences
                              ._sessionCheckpointPicsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$UsersTableTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionCheckpointPicsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.userId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$UsersTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $UsersTableTable,
      UsersTableData,
      $$UsersTableTableFilterComposer,
      $$UsersTableTableOrderingComposer,
      $$UsersTableTableAnnotationComposer,
      $$UsersTableTableCreateCompanionBuilder,
      $$UsersTableTableUpdateCompanionBuilder,
      (UsersTableData, $$UsersTableTableReferences),
      UsersTableData,
      PrefetchHooks Function({
        bool sessionCheckpointsTableRefs,
        bool sessionCheckpointPicsTableRefs,
      })
    >;
typedef $$ShippingSessionsTableTableCreateCompanionBuilder =
    ShippingSessionsTableCompanion Function({
      required String id,
      required String assignmentNo,
      required String cargoName,
      required double totalQuantity,
      required String unit,
      required String status,
      required String customerName,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$ShippingSessionsTableTableUpdateCompanionBuilder =
    ShippingSessionsTableCompanion Function({
      Value<String> id,
      Value<String> assignmentNo,
      Value<String> cargoName,
      Value<double> totalQuantity,
      Value<String> unit,
      Value<String> status,
      Value<String> customerName,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$ShippingSessionsTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ShippingSessionsTableTable,
          ShippingSessionsTableData
        > {
  $$ShippingSessionsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<
    $SessionCheckpointsTableTable,
    List<SessionCheckpointsTableData>
  >
  _sessionCheckpointsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionCheckpointsTable,
        aliasName: $_aliasNameGenerator(
          db.shippingSessionsTable.id,
          db.sessionCheckpointsTable.shippingSessionId,
        ),
      );

  $$SessionCheckpointsTableTableProcessedTableManager
  get sessionCheckpointsTableRefs {
    final manager =
        $$SessionCheckpointsTableTableTableManager(
          $_db,
          $_db.sessionCheckpointsTable,
        ).filter(
          (f) => f.shippingSessionId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _sessionCheckpointsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $DischargeProgressLogsTableTable,
    List<DischargeProgressLogsTableData>
  >
  _dischargeProgressLogsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.dischargeProgressLogsTable,
        aliasName: $_aliasNameGenerator(
          db.shippingSessionsTable.id,
          db.dischargeProgressLogsTable.shippingSessionId,
        ),
      );

  $$DischargeProgressLogsTableTableProcessedTableManager
  get dischargeProgressLogsTableRefs {
    final manager =
        $$DischargeProgressLogsTableTableTableManager(
          $_db,
          $_db.dischargeProgressLogsTable,
        ).filter(
          (f) => f.shippingSessionId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _dischargeProgressLogsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ShippingSessionsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ShippingSessionsTableTable> {
  $$ShippingSessionsTableTableFilterComposer({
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

  ColumnFilters<String> get assignmentNo => $composableBuilder(
    column: $table.assignmentNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cargoName => $composableBuilder(
    column: $table.cargoName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionCheckpointsTableRefs(
    Expression<bool> Function($$SessionCheckpointsTableTableFilterComposer f) f,
  ) {
    final $$SessionCheckpointsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.shippingSessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> dischargeProgressLogsTableRefs(
    Expression<bool> Function($$DischargeProgressLogsTableTableFilterComposer f)
    f,
  ) {
    final $$DischargeProgressLogsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.dischargeProgressLogsTable,
          getReferencedColumn: (t) => t.shippingSessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DischargeProgressLogsTableTableFilterComposer(
                $db: $db,
                $table: $db.dischargeProgressLogsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ShippingSessionsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ShippingSessionsTableTable> {
  $$ShippingSessionsTableTableOrderingComposer({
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

  ColumnOrderings<String> get assignmentNo => $composableBuilder(
    column: $table.assignmentNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cargoName => $composableBuilder(
    column: $table.cargoName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ShippingSessionsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShippingSessionsTableTable> {
  $$ShippingSessionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get assignmentNo => $composableBuilder(
    column: $table.assignmentNo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cargoName =>
      $composableBuilder(column: $table.cargoName, builder: (column) => column);

  GeneratedColumn<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  Expression<T> sessionCheckpointsTableRefs<T extends Object>(
    Expression<T> Function($$SessionCheckpointsTableTableAnnotationComposer a)
    f,
  ) {
    final $$SessionCheckpointsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.shippingSessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> dischargeProgressLogsTableRefs<T extends Object>(
    Expression<T> Function(
      $$DischargeProgressLogsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$DischargeProgressLogsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.dischargeProgressLogsTable,
          getReferencedColumn: (t) => t.shippingSessionId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DischargeProgressLogsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.dischargeProgressLogsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ShippingSessionsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShippingSessionsTableTable,
          ShippingSessionsTableData,
          $$ShippingSessionsTableTableFilterComposer,
          $$ShippingSessionsTableTableOrderingComposer,
          $$ShippingSessionsTableTableAnnotationComposer,
          $$ShippingSessionsTableTableCreateCompanionBuilder,
          $$ShippingSessionsTableTableUpdateCompanionBuilder,
          (ShippingSessionsTableData, $$ShippingSessionsTableTableReferences),
          ShippingSessionsTableData,
          PrefetchHooks Function({
            bool sessionCheckpointsTableRefs,
            bool dischargeProgressLogsTableRefs,
          })
        > {
  $$ShippingSessionsTableTableTableManager(
    _$AppDatabase db,
    $ShippingSessionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShippingSessionsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$ShippingSessionsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ShippingSessionsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> assignmentNo = const Value.absent(),
                Value<String> cargoName = const Value.absent(),
                Value<double> totalQuantity = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> customerName = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShippingSessionsTableCompanion(
                id: id,
                assignmentNo: assignmentNo,
                cargoName: cargoName,
                totalQuantity: totalQuantity,
                unit: unit,
                status: status,
                customerName: customerName,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String assignmentNo,
                required String cargoName,
                required double totalQuantity,
                required String unit,
                required String status,
                required String customerName,
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShippingSessionsTableCompanion.insert(
                id: id,
                assignmentNo: assignmentNo,
                cargoName: cargoName,
                totalQuantity: totalQuantity,
                unit: unit,
                status: status,
                customerName: customerName,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ShippingSessionsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionCheckpointsTableRefs = false,
                dischargeProgressLogsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionCheckpointsTableRefs) db.sessionCheckpointsTable,
                    if (dischargeProgressLogsTableRefs)
                      db.dischargeProgressLogsTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionCheckpointsTableRefs)
                        await $_getPrefetchedData<
                          ShippingSessionsTableData,
                          $ShippingSessionsTableTable,
                          SessionCheckpointsTableData
                        >(
                          currentTable: table,
                          referencedTable:
                              $$ShippingSessionsTableTableReferences
                                  ._sessionCheckpointsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShippingSessionsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionCheckpointsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.shippingSessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dischargeProgressLogsTableRefs)
                        await $_getPrefetchedData<
                          ShippingSessionsTableData,
                          $ShippingSessionsTableTable,
                          DischargeProgressLogsTableData
                        >(
                          currentTable: table,
                          referencedTable:
                              $$ShippingSessionsTableTableReferences
                                  ._dischargeProgressLogsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ShippingSessionsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).dischargeProgressLogsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.shippingSessionId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ShippingSessionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShippingSessionsTableTable,
      ShippingSessionsTableData,
      $$ShippingSessionsTableTableFilterComposer,
      $$ShippingSessionsTableTableOrderingComposer,
      $$ShippingSessionsTableTableAnnotationComposer,
      $$ShippingSessionsTableTableCreateCompanionBuilder,
      $$ShippingSessionsTableTableUpdateCompanionBuilder,
      (ShippingSessionsTableData, $$ShippingSessionsTableTableReferences),
      ShippingSessionsTableData,
      PrefetchHooks Function({
        bool sessionCheckpointsTableRefs,
        bool dischargeProgressLogsTableRefs,
      })
    >;
typedef $$SessionCheckpointsTableTableCreateCompanionBuilder =
    SessionCheckpointsTableCompanion Function({
      required String id,
      required String shippingSessionId,
      required int sequence,
      required String name,
      required String status,
      Value<String?> picUserId,
      required String templateSnapshot,
      Value<bool> isPendingCompletion,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$SessionCheckpointsTableTableUpdateCompanionBuilder =
    SessionCheckpointsTableCompanion Function({
      Value<String> id,
      Value<String> shippingSessionId,
      Value<int> sequence,
      Value<String> name,
      Value<String> status,
      Value<String?> picUserId,
      Value<String> templateSnapshot,
      Value<bool> isPendingCompletion,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$SessionCheckpointsTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SessionCheckpointsTableTable,
          SessionCheckpointsTableData
        > {
  $$SessionCheckpointsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ShippingSessionsTableTable _shippingSessionIdTable(
    _$AppDatabase db,
  ) => db.shippingSessionsTable.createAlias(
    $_aliasNameGenerator(
      db.sessionCheckpointsTable.shippingSessionId,
      db.shippingSessionsTable.id,
    ),
  );

  $$ShippingSessionsTableTableProcessedTableManager get shippingSessionId {
    final $_column = $_itemColumn<String>('shipping_session_id')!;

    final manager = $$ShippingSessionsTableTableTableManager(
      $_db,
      $_db.shippingSessionsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shippingSessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $UsersTableTable _picUserIdTable(_$AppDatabase db) =>
      db.usersTable.createAlias(
        $_aliasNameGenerator(
          db.sessionCheckpointsTable.picUserId,
          db.usersTable.id,
        ),
      );

  $$UsersTableTableProcessedTableManager? get picUserId {
    final $_column = $_itemColumn<String>('pic_user_id');
    if ($_column == null) return null;
    final manager = $$UsersTableTableTableManager(
      $_db,
      $_db.usersTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_picUserIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $SessionCheckpointPicsTableTable,
    List<SessionCheckpointPicsTableData>
  >
  _sessionCheckpointPicsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionCheckpointPicsTable,
        aliasName: $_aliasNameGenerator(
          db.sessionCheckpointsTable.id,
          db.sessionCheckpointPicsTable.sessionCheckpointId,
        ),
      );

  $$SessionCheckpointPicsTableTableProcessedTableManager
  get sessionCheckpointPicsTableRefs {
    final manager =
        $$SessionCheckpointPicsTableTableTableManager(
          $_db,
          $_db.sessionCheckpointPicsTable,
        ).filter(
          (f) =>
              f.sessionCheckpointId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _sessionCheckpointPicsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MovementsTableTable, List<MovementsTableData>>
  _movementsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.movementsTable,
    aliasName: $_aliasNameGenerator(
      db.sessionCheckpointsTable.id,
      db.movementsTable.originCheckpointId,
    ),
  );

  $$MovementsTableTableProcessedTableManager get movementsTableRefs {
    final manager = $$MovementsTableTableTableManager($_db, $_db.movementsTable)
        .filter(
          (f) => f.originCheckpointId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(_movementsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReportsTableTable, List<ReportsTableData>>
  _reportsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reportsTable,
    aliasName: $_aliasNameGenerator(
      db.sessionCheckpointsTable.id,
      db.reportsTable.sessionCheckpointId,
    ),
  );

  $$ReportsTableTableProcessedTableManager get reportsTableRefs {
    final manager = $$ReportsTableTableTableManager($_db, $_db.reportsTable)
        .filter(
          (f) =>
              f.sessionCheckpointId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(_reportsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionCheckpointsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SessionCheckpointsTableTable> {
  $$SessionCheckpointsTableTableFilterComposer({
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

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateSnapshot => $composableBuilder(
    column: $table.templateSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPendingCompletion => $composableBuilder(
    column: $table.isPendingCompletion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ShippingSessionsTableTableFilterComposer get shippingSessionId {
    final $$ShippingSessionsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.shippingSessionId,
          referencedTable: $db.shippingSessionsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ShippingSessionsTableTableFilterComposer(
                $db: $db,
                $table: $db.shippingSessionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UsersTableTableFilterComposer get picUserId {
    final $$UsersTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.picUserId,
      referencedTable: $db.usersTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableTableFilterComposer(
            $db: $db,
            $table: $db.usersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sessionCheckpointPicsTableRefs(
    Expression<bool> Function($$SessionCheckpointPicsTableTableFilterComposer f)
    f,
  ) {
    final $$SessionCheckpointPicsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointPicsTable,
          getReferencedColumn: (t) => t.sessionCheckpointId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointPicsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointPicsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<bool> movementsTableRefs(
    Expression<bool> Function($$MovementsTableTableFilterComposer f) f,
  ) {
    final $$MovementsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.originCheckpointId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableFilterComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> reportsTableRefs(
    Expression<bool> Function($$ReportsTableTableFilterComposer f) f,
  ) {
    final $$ReportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.sessionCheckpointId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableFilterComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionCheckpointsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionCheckpointsTableTable> {
  $$SessionCheckpointsTableTableOrderingComposer({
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

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateSnapshot => $composableBuilder(
    column: $table.templateSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPendingCompletion => $composableBuilder(
    column: $table.isPendingCompletion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShippingSessionsTableTableOrderingComposer get shippingSessionId {
    final $$ShippingSessionsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.shippingSessionId,
          referencedTable: $db.shippingSessionsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ShippingSessionsTableTableOrderingComposer(
                $db: $db,
                $table: $db.shippingSessionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UsersTableTableOrderingComposer get picUserId {
    final $$UsersTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.picUserId,
      referencedTable: $db.usersTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableTableOrderingComposer(
            $db: $db,
            $table: $db.usersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionCheckpointsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionCheckpointsTableTable> {
  $$SessionCheckpointsTableTableAnnotationComposer({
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

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get templateSnapshot => $composableBuilder(
    column: $table.templateSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPendingCompletion => $composableBuilder(
    column: $table.isPendingCompletion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$ShippingSessionsTableTableAnnotationComposer get shippingSessionId {
    final $$ShippingSessionsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.shippingSessionId,
          referencedTable: $db.shippingSessionsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ShippingSessionsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.shippingSessionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UsersTableTableAnnotationComposer get picUserId {
    final $$UsersTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.picUserId,
      referencedTable: $db.usersTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableTableAnnotationComposer(
            $db: $db,
            $table: $db.usersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sessionCheckpointPicsTableRefs<T extends Object>(
    Expression<T> Function(
      $$SessionCheckpointPicsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$SessionCheckpointPicsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.sessionCheckpointPicsTable,
          getReferencedColumn: (t) => t.sessionCheckpointId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointPicsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointPicsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> movementsTableRefs<T extends Object>(
    Expression<T> Function($$MovementsTableTableAnnotationComposer a) f,
  ) {
    final $$MovementsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.originCheckpointId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> reportsTableRefs<T extends Object>(
    Expression<T> Function($$ReportsTableTableAnnotationComposer a) f,
  ) {
    final $$ReportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.sessionCheckpointId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionCheckpointsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionCheckpointsTableTable,
          SessionCheckpointsTableData,
          $$SessionCheckpointsTableTableFilterComposer,
          $$SessionCheckpointsTableTableOrderingComposer,
          $$SessionCheckpointsTableTableAnnotationComposer,
          $$SessionCheckpointsTableTableCreateCompanionBuilder,
          $$SessionCheckpointsTableTableUpdateCompanionBuilder,
          (
            SessionCheckpointsTableData,
            $$SessionCheckpointsTableTableReferences,
          ),
          SessionCheckpointsTableData,
          PrefetchHooks Function({
            bool shippingSessionId,
            bool picUserId,
            bool sessionCheckpointPicsTableRefs,
            bool movementsTableRefs,
            bool reportsTableRefs,
          })
        > {
  $$SessionCheckpointsTableTableTableManager(
    _$AppDatabase db,
    $SessionCheckpointsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionCheckpointsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$SessionCheckpointsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SessionCheckpointsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shippingSessionId = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> picUserId = const Value.absent(),
                Value<String> templateSnapshot = const Value.absent(),
                Value<bool> isPendingCompletion = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionCheckpointsTableCompanion(
                id: id,
                shippingSessionId: shippingSessionId,
                sequence: sequence,
                name: name,
                status: status,
                picUserId: picUserId,
                templateSnapshot: templateSnapshot,
                isPendingCompletion: isPendingCompletion,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shippingSessionId,
                required int sequence,
                required String name,
                required String status,
                Value<String?> picUserId = const Value.absent(),
                required String templateSnapshot,
                Value<bool> isPendingCompletion = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionCheckpointsTableCompanion.insert(
                id: id,
                shippingSessionId: shippingSessionId,
                sequence: sequence,
                name: name,
                status: status,
                picUserId: picUserId,
                templateSnapshot: templateSnapshot,
                isPendingCompletion: isPendingCompletion,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SessionCheckpointsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                shippingSessionId = false,
                picUserId = false,
                sessionCheckpointPicsTableRefs = false,
                movementsTableRefs = false,
                reportsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionCheckpointPicsTableRefs)
                      db.sessionCheckpointPicsTable,
                    if (movementsTableRefs) db.movementsTable,
                    if (reportsTableRefs) db.reportsTable,
                  ],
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
                        if (shippingSessionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.shippingSessionId,
                                    referencedTable:
                                        $$SessionCheckpointsTableTableReferences
                                            ._shippingSessionIdTable(db),
                                    referencedColumn:
                                        $$SessionCheckpointsTableTableReferences
                                            ._shippingSessionIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (picUserId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.picUserId,
                                    referencedTable:
                                        $$SessionCheckpointsTableTableReferences
                                            ._picUserIdTable(db),
                                    referencedColumn:
                                        $$SessionCheckpointsTableTableReferences
                                            ._picUserIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionCheckpointPicsTableRefs)
                        await $_getPrefetchedData<
                          SessionCheckpointsTableData,
                          $SessionCheckpointsTableTable,
                          SessionCheckpointPicsTableData
                        >(
                          currentTable: table,
                          referencedTable:
                              $$SessionCheckpointsTableTableReferences
                                  ._sessionCheckpointPicsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionCheckpointsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionCheckpointPicsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionCheckpointId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (movementsTableRefs)
                        await $_getPrefetchedData<
                          SessionCheckpointsTableData,
                          $SessionCheckpointsTableTable,
                          MovementsTableData
                        >(
                          currentTable: table,
                          referencedTable:
                              $$SessionCheckpointsTableTableReferences
                                  ._movementsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionCheckpointsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).movementsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.originCheckpointId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (reportsTableRefs)
                        await $_getPrefetchedData<
                          SessionCheckpointsTableData,
                          $SessionCheckpointsTableTable,
                          ReportsTableData
                        >(
                          currentTable: table,
                          referencedTable:
                              $$SessionCheckpointsTableTableReferences
                                  ._reportsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionCheckpointsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).reportsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.sessionCheckpointId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionCheckpointsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionCheckpointsTableTable,
      SessionCheckpointsTableData,
      $$SessionCheckpointsTableTableFilterComposer,
      $$SessionCheckpointsTableTableOrderingComposer,
      $$SessionCheckpointsTableTableAnnotationComposer,
      $$SessionCheckpointsTableTableCreateCompanionBuilder,
      $$SessionCheckpointsTableTableUpdateCompanionBuilder,
      (SessionCheckpointsTableData, $$SessionCheckpointsTableTableReferences),
      SessionCheckpointsTableData,
      PrefetchHooks Function({
        bool shippingSessionId,
        bool picUserId,
        bool sessionCheckpointPicsTableRefs,
        bool movementsTableRefs,
        bool reportsTableRefs,
      })
    >;
typedef $$SessionCheckpointPicsTableTableCreateCompanionBuilder =
    SessionCheckpointPicsTableCompanion Function({
      required String id,
      required String sessionCheckpointId,
      required String userId,
      Value<String> responsibilityScope,
      Value<bool> isPrimary,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$SessionCheckpointPicsTableTableUpdateCompanionBuilder =
    SessionCheckpointPicsTableCompanion Function({
      Value<String> id,
      Value<String> sessionCheckpointId,
      Value<String> userId,
      Value<String> responsibilityScope,
      Value<bool> isPrimary,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$SessionCheckpointPicsTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SessionCheckpointPicsTableTable,
          SessionCheckpointPicsTableData
        > {
  $$SessionCheckpointPicsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionCheckpointsTableTable _sessionCheckpointIdTable(
    _$AppDatabase db,
  ) => db.sessionCheckpointsTable.createAlias(
    $_aliasNameGenerator(
      db.sessionCheckpointPicsTable.sessionCheckpointId,
      db.sessionCheckpointsTable.id,
    ),
  );

  $$SessionCheckpointsTableTableProcessedTableManager get sessionCheckpointId {
    final $_column = $_itemColumn<String>('session_checkpoint_id')!;

    final manager = $$SessionCheckpointsTableTableTableManager(
      $_db,
      $_db.sessionCheckpointsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionCheckpointIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $UsersTableTable _userIdTable(_$AppDatabase db) =>
      db.usersTable.createAlias(
        $_aliasNameGenerator(
          db.sessionCheckpointPicsTable.userId,
          db.usersTable.id,
        ),
      );

  $$UsersTableTableProcessedTableManager get userId {
    final $_column = $_itemColumn<String>('user_id')!;

    final manager = $$UsersTableTableTableManager(
      $_db,
      $_db.usersTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_userIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionCheckpointPicsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SessionCheckpointPicsTableTable> {
  $$SessionCheckpointPicsTableTableFilterComposer({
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

  ColumnFilters<String> get responsibilityScope => $composableBuilder(
    column: $table.responsibilityScope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionCheckpointsTableTableFilterComposer get sessionCheckpointId {
    final $$SessionCheckpointsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.sessionCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UsersTableTableFilterComposer get userId {
    final $$UsersTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.usersTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableTableFilterComposer(
            $db: $db,
            $table: $db.usersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionCheckpointPicsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionCheckpointPicsTableTable> {
  $$SessionCheckpointPicsTableTableOrderingComposer({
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

  ColumnOrderings<String> get responsibilityScope => $composableBuilder(
    column: $table.responsibilityScope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPrimary => $composableBuilder(
    column: $table.isPrimary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionCheckpointsTableTableOrderingComposer get sessionCheckpointId {
    final $$SessionCheckpointsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.sessionCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableOrderingComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UsersTableTableOrderingComposer get userId {
    final $$UsersTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.usersTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableTableOrderingComposer(
            $db: $db,
            $table: $db.usersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionCheckpointPicsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionCheckpointPicsTableTable> {
  $$SessionCheckpointPicsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get responsibilityScope => $composableBuilder(
    column: $table.responsibilityScope,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPrimary =>
      $composableBuilder(column: $table.isPrimary, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$SessionCheckpointsTableTableAnnotationComposer get sessionCheckpointId {
    final $$SessionCheckpointsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.sessionCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$UsersTableTableAnnotationComposer get userId {
    final $$UsersTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.userId,
      referencedTable: $db.usersTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$UsersTableTableAnnotationComposer(
            $db: $db,
            $table: $db.usersTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionCheckpointPicsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionCheckpointPicsTableTable,
          SessionCheckpointPicsTableData,
          $$SessionCheckpointPicsTableTableFilterComposer,
          $$SessionCheckpointPicsTableTableOrderingComposer,
          $$SessionCheckpointPicsTableTableAnnotationComposer,
          $$SessionCheckpointPicsTableTableCreateCompanionBuilder,
          $$SessionCheckpointPicsTableTableUpdateCompanionBuilder,
          (
            SessionCheckpointPicsTableData,
            $$SessionCheckpointPicsTableTableReferences,
          ),
          SessionCheckpointPicsTableData,
          PrefetchHooks Function({bool sessionCheckpointId, bool userId})
        > {
  $$SessionCheckpointPicsTableTableTableManager(
    _$AppDatabase db,
    $SessionCheckpointPicsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionCheckpointPicsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$SessionCheckpointPicsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$SessionCheckpointPicsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionCheckpointId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> responsibilityScope = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionCheckpointPicsTableCompanion(
                id: id,
                sessionCheckpointId: sessionCheckpointId,
                userId: userId,
                responsibilityScope: responsibilityScope,
                isPrimary: isPrimary,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionCheckpointId,
                required String userId,
                Value<String> responsibilityScope = const Value.absent(),
                Value<bool> isPrimary = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionCheckpointPicsTableCompanion.insert(
                id: id,
                sessionCheckpointId: sessionCheckpointId,
                userId: userId,
                responsibilityScope: responsibilityScope,
                isPrimary: isPrimary,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$SessionCheckpointPicsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionCheckpointId = false, userId = false}) {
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
                    if (sessionCheckpointId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionCheckpointId,
                                referencedTable:
                                    $$SessionCheckpointPicsTableTableReferences
                                        ._sessionCheckpointIdTable(db),
                                referencedColumn:
                                    $$SessionCheckpointPicsTableTableReferences
                                        ._sessionCheckpointIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (userId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.userId,
                                referencedTable:
                                    $$SessionCheckpointPicsTableTableReferences
                                        ._userIdTable(db),
                                referencedColumn:
                                    $$SessionCheckpointPicsTableTableReferences
                                        ._userIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$SessionCheckpointPicsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionCheckpointPicsTableTable,
      SessionCheckpointPicsTableData,
      $$SessionCheckpointPicsTableTableFilterComposer,
      $$SessionCheckpointPicsTableTableOrderingComposer,
      $$SessionCheckpointPicsTableTableAnnotationComposer,
      $$SessionCheckpointPicsTableTableCreateCompanionBuilder,
      $$SessionCheckpointPicsTableTableUpdateCompanionBuilder,
      (
        SessionCheckpointPicsTableData,
        $$SessionCheckpointPicsTableTableReferences,
      ),
      SessionCheckpointPicsTableData,
      PrefetchHooks Function({bool sessionCheckpointId, bool userId})
    >;
typedef $$MovementsTableTableCreateCompanionBuilder =
    MovementsTableCompanion Function({
      required String id,
      required String originCheckpointId,
      Value<String?> parentMovementId,
      required String movementName,
      required String movementType,
      Value<double?> allocatedQuantity,
      Value<double?> movedQuantity,
      Value<int> sequence,
      required String status,
      Value<bool> isPendingSync,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$MovementsTableTableUpdateCompanionBuilder =
    MovementsTableCompanion Function({
      Value<String> id,
      Value<String> originCheckpointId,
      Value<String?> parentMovementId,
      Value<String> movementName,
      Value<String> movementType,
      Value<double?> allocatedQuantity,
      Value<double?> movedQuantity,
      Value<int> sequence,
      Value<String> status,
      Value<bool> isPendingSync,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$MovementsTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $MovementsTableTable,
          MovementsTableData
        > {
  $$MovementsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionCheckpointsTableTable _originCheckpointIdTable(
    _$AppDatabase db,
  ) => db.sessionCheckpointsTable.createAlias(
    $_aliasNameGenerator(
      db.movementsTable.originCheckpointId,
      db.sessionCheckpointsTable.id,
    ),
  );

  $$SessionCheckpointsTableTableProcessedTableManager get originCheckpointId {
    final $_column = $_itemColumn<String>('origin_checkpoint_id')!;

    final manager = $$SessionCheckpointsTableTableTableManager(
      $_db,
      $_db.sessionCheckpointsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_originCheckpointIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MovementsTableTable _parentMovementIdTable(_$AppDatabase db) =>
      db.movementsTable.createAlias(
        $_aliasNameGenerator(
          db.movementsTable.parentMovementId,
          db.movementsTable.id,
        ),
      );

  $$MovementsTableTableProcessedTableManager? get parentMovementId {
    final $_column = $_itemColumn<String>('parent_movement_id');
    if ($_column == null) return null;
    final manager = $$MovementsTableTableTableManager(
      $_db,
      $_db.movementsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentMovementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ReportsTableTable, List<ReportsTableData>>
  _reportsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reportsTable,
    aliasName: $_aliasNameGenerator(
      db.movementsTable.id,
      db.reportsTable.movementId,
    ),
  );

  $$ReportsTableTableProcessedTableManager get reportsTableRefs {
    final manager = $$ReportsTableTableTableManager(
      $_db,
      $_db.reportsTable,
    ).filter((f) => f.movementId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_reportsTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $DischargeProgressLogsTableTable,
    List<DischargeProgressLogsTableData>
  >
  _dischargeProgressLogsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.dischargeProgressLogsTable,
        aliasName: $_aliasNameGenerator(
          db.movementsTable.id,
          db.dischargeProgressLogsTable.movementId,
        ),
      );

  $$DischargeProgressLogsTableTableProcessedTableManager
  get dischargeProgressLogsTableRefs {
    final manager = $$DischargeProgressLogsTableTableTableManager(
      $_db,
      $_db.dischargeProgressLogsTable,
    ).filter((f) => f.movementId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _dischargeProgressLogsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MovementsTableTableFilterComposer
    extends Composer<_$AppDatabase, $MovementsTableTable> {
  $$MovementsTableTableFilterComposer({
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

  ColumnFilters<String> get movementName => $composableBuilder(
    column: $table.movementName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get movementType => $composableBuilder(
    column: $table.movementType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get allocatedQuantity => $composableBuilder(
    column: $table.allocatedQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get movedQuantity => $composableBuilder(
    column: $table.movedQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionCheckpointsTableTableFilterComposer get originCheckpointId {
    final $$SessionCheckpointsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.originCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableFilterComposer get parentMovementId {
    final $$MovementsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentMovementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableFilterComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> reportsTableRefs(
    Expression<bool> Function($$ReportsTableTableFilterComposer f) f,
  ) {
    final $$ReportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.movementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableFilterComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dischargeProgressLogsTableRefs(
    Expression<bool> Function($$DischargeProgressLogsTableTableFilterComposer f)
    f,
  ) {
    final $$DischargeProgressLogsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.dischargeProgressLogsTable,
          getReferencedColumn: (t) => t.movementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DischargeProgressLogsTableTableFilterComposer(
                $db: $db,
                $table: $db.dischargeProgressLogsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$MovementsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MovementsTableTable> {
  $$MovementsTableTableOrderingComposer({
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

  ColumnOrderings<String> get movementName => $composableBuilder(
    column: $table.movementName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get movementType => $composableBuilder(
    column: $table.movementType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get allocatedQuantity => $composableBuilder(
    column: $table.allocatedQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get movedQuantity => $composableBuilder(
    column: $table.movedQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sequence => $composableBuilder(
    column: $table.sequence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionCheckpointsTableTableOrderingComposer get originCheckpointId {
    final $$SessionCheckpointsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.originCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableOrderingComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableOrderingComposer get parentMovementId {
    final $$MovementsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentMovementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableOrderingComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MovementsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MovementsTableTable> {
  $$MovementsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get movementName => $composableBuilder(
    column: $table.movementName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get movementType => $composableBuilder(
    column: $table.movementType,
    builder: (column) => column,
  );

  GeneratedColumn<double> get allocatedQuantity => $composableBuilder(
    column: $table.allocatedQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<double> get movedQuantity => $composableBuilder(
    column: $table.movedQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sequence =>
      $composableBuilder(column: $table.sequence, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$SessionCheckpointsTableTableAnnotationComposer get originCheckpointId {
    final $$SessionCheckpointsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.originCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableAnnotationComposer get parentMovementId {
    final $$MovementsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentMovementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> reportsTableRefs<T extends Object>(
    Expression<T> Function($$ReportsTableTableAnnotationComposer a) f,
  ) {
    final $$ReportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.movementId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> dischargeProgressLogsTableRefs<T extends Object>(
    Expression<T> Function(
      $$DischargeProgressLogsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$DischargeProgressLogsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.dischargeProgressLogsTable,
          getReferencedColumn: (t) => t.movementId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DischargeProgressLogsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.dischargeProgressLogsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$MovementsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MovementsTableTable,
          MovementsTableData,
          $$MovementsTableTableFilterComposer,
          $$MovementsTableTableOrderingComposer,
          $$MovementsTableTableAnnotationComposer,
          $$MovementsTableTableCreateCompanionBuilder,
          $$MovementsTableTableUpdateCompanionBuilder,
          (MovementsTableData, $$MovementsTableTableReferences),
          MovementsTableData,
          PrefetchHooks Function({
            bool originCheckpointId,
            bool parentMovementId,
            bool reportsTableRefs,
            bool dischargeProgressLogsTableRefs,
          })
        > {
  $$MovementsTableTableTableManager(
    _$AppDatabase db,
    $MovementsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MovementsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MovementsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MovementsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> originCheckpointId = const Value.absent(),
                Value<String?> parentMovementId = const Value.absent(),
                Value<String> movementName = const Value.absent(),
                Value<String> movementType = const Value.absent(),
                Value<double?> allocatedQuantity = const Value.absent(),
                Value<double?> movedQuantity = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MovementsTableCompanion(
                id: id,
                originCheckpointId: originCheckpointId,
                parentMovementId: parentMovementId,
                movementName: movementName,
                movementType: movementType,
                allocatedQuantity: allocatedQuantity,
                movedQuantity: movedQuantity,
                sequence: sequence,
                status: status,
                isPendingSync: isPendingSync,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String originCheckpointId,
                Value<String?> parentMovementId = const Value.absent(),
                required String movementName,
                required String movementType,
                Value<double?> allocatedQuantity = const Value.absent(),
                Value<double?> movedQuantity = const Value.absent(),
                Value<int> sequence = const Value.absent(),
                required String status,
                Value<bool> isPendingSync = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MovementsTableCompanion.insert(
                id: id,
                originCheckpointId: originCheckpointId,
                parentMovementId: parentMovementId,
                movementName: movementName,
                movementType: movementType,
                allocatedQuantity: allocatedQuantity,
                movedQuantity: movedQuantity,
                sequence: sequence,
                status: status,
                isPendingSync: isPendingSync,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$MovementsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                originCheckpointId = false,
                parentMovementId = false,
                reportsTableRefs = false,
                dischargeProgressLogsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (reportsTableRefs) db.reportsTable,
                    if (dischargeProgressLogsTableRefs)
                      db.dischargeProgressLogsTable,
                  ],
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
                        if (originCheckpointId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.originCheckpointId,
                                    referencedTable:
                                        $$MovementsTableTableReferences
                                            ._originCheckpointIdTable(db),
                                    referencedColumn:
                                        $$MovementsTableTableReferences
                                            ._originCheckpointIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (parentMovementId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.parentMovementId,
                                    referencedTable:
                                        $$MovementsTableTableReferences
                                            ._parentMovementIdTable(db),
                                    referencedColumn:
                                        $$MovementsTableTableReferences
                                            ._parentMovementIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (reportsTableRefs)
                        await $_getPrefetchedData<
                          MovementsTableData,
                          $MovementsTableTable,
                          ReportsTableData
                        >(
                          currentTable: table,
                          referencedTable: $$MovementsTableTableReferences
                              ._reportsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MovementsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).reportsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.movementId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dischargeProgressLogsTableRefs)
                        await $_getPrefetchedData<
                          MovementsTableData,
                          $MovementsTableTable,
                          DischargeProgressLogsTableData
                        >(
                          currentTable: table,
                          referencedTable: $$MovementsTableTableReferences
                              ._dischargeProgressLogsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MovementsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).dischargeProgressLogsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.movementId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MovementsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MovementsTableTable,
      MovementsTableData,
      $$MovementsTableTableFilterComposer,
      $$MovementsTableTableOrderingComposer,
      $$MovementsTableTableAnnotationComposer,
      $$MovementsTableTableCreateCompanionBuilder,
      $$MovementsTableTableUpdateCompanionBuilder,
      (MovementsTableData, $$MovementsTableTableReferences),
      MovementsTableData,
      PrefetchHooks Function({
        bool originCheckpointId,
        bool parentMovementId,
        bool reportsTableRefs,
        bool dischargeProgressLogsTableRefs,
      })
    >;
typedef $$ReportsTableTableCreateCompanionBuilder =
    ReportsTableCompanion Function({
      required String id,
      required String sessionCheckpointId,
      Value<String?> movementId,
      Value<String> scope,
      required String status,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> movedQuantity,
      Value<String?> notes,
      Value<String?> eventAt,
      Value<bool> isPendingSync,
      Value<bool> isPendingCompletion,
      Value<String?> syncedAt,
      Value<int> version,
      Value<int> rowid,
    });
typedef $$ReportsTableTableUpdateCompanionBuilder =
    ReportsTableCompanion Function({
      Value<String> id,
      Value<String> sessionCheckpointId,
      Value<String?> movementId,
      Value<String> scope,
      Value<String> status,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<double?> movedQuantity,
      Value<String?> notes,
      Value<String?> eventAt,
      Value<bool> isPendingSync,
      Value<bool> isPendingCompletion,
      Value<String?> syncedAt,
      Value<int> version,
      Value<int> rowid,
    });

final class $$ReportsTableTableReferences
    extends
        BaseReferences<_$AppDatabase, $ReportsTableTable, ReportsTableData> {
  $$ReportsTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionCheckpointsTableTable _sessionCheckpointIdTable(
    _$AppDatabase db,
  ) => db.sessionCheckpointsTable.createAlias(
    $_aliasNameGenerator(
      db.reportsTable.sessionCheckpointId,
      db.sessionCheckpointsTable.id,
    ),
  );

  $$SessionCheckpointsTableTableProcessedTableManager get sessionCheckpointId {
    final $_column = $_itemColumn<String>('session_checkpoint_id')!;

    final manager = $$SessionCheckpointsTableTableTableManager(
      $_db,
      $_db.sessionCheckpointsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionCheckpointIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MovementsTableTable _movementIdTable(_$AppDatabase db) =>
      db.movementsTable.createAlias(
        $_aliasNameGenerator(db.reportsTable.movementId, db.movementsTable.id),
      );

  $$MovementsTableTableProcessedTableManager? get movementId {
    final $_column = $_itemColumn<String>('movement_id');
    if ($_column == null) return null;
    final manager = $$MovementsTableTableTableManager(
      $_db,
      $_db.movementsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_movementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<
    $ReportValuesTableTable,
    List<ReportValuesTableData>
  >
  _reportValuesTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.reportValuesTable,
        aliasName: $_aliasNameGenerator(
          db.reportsTable.id,
          db.reportValuesTable.reportId,
        ),
      );

  $$ReportValuesTableTableProcessedTableManager get reportValuesTableRefs {
    final manager = $$ReportValuesTableTableTableManager(
      $_db,
      $_db.reportValuesTable,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _reportValuesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $ReportPhotosTableTable,
    List<ReportPhotosTableData>
  >
  _reportPhotosTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.reportPhotosTable,
        aliasName: $_aliasNameGenerator(
          db.reportsTable.id,
          db.reportPhotosTable.reportId,
        ),
      );

  $$ReportPhotosTableTableProcessedTableManager get reportPhotosTableRefs {
    final manager = $$ReportPhotosTableTableTableManager(
      $_db,
      $_db.reportPhotosTable,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _reportPhotosTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<
    $DischargeProgressLogsTableTable,
    List<DischargeProgressLogsTableData>
  >
  _dischargeProgressLogsTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.dischargeProgressLogsTable,
        aliasName: $_aliasNameGenerator(
          db.reportsTable.id,
          db.dischargeProgressLogsTable.reportId,
        ),
      );

  $$DischargeProgressLogsTableTableProcessedTableManager
  get dischargeProgressLogsTableRefs {
    final manager = $$DischargeProgressLogsTableTableTableManager(
      $_db,
      $_db.dischargeProgressLogsTable,
    ).filter((f) => f.reportId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _dischargeProgressLogsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ReportsTableTableFilterComposer
    extends Composer<_$AppDatabase, $ReportsTableTable> {
  $$ReportsTableTableFilterComposer({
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

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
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

  ColumnFilters<double> get movedQuantity => $composableBuilder(
    column: $table.movedQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventAt => $composableBuilder(
    column: $table.eventAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPendingCompletion => $composableBuilder(
    column: $table.isPendingCompletion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionCheckpointsTableTableFilterComposer get sessionCheckpointId {
    final $$SessionCheckpointsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.sessionCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableFilterComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableFilterComposer get movementId {
    final $$MovementsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.movementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableFilterComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> reportValuesTableRefs(
    Expression<bool> Function($$ReportValuesTableTableFilterComposer f) f,
  ) {
    final $$ReportValuesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reportValuesTable,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportValuesTableTableFilterComposer(
            $db: $db,
            $table: $db.reportValuesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> reportPhotosTableRefs(
    Expression<bool> Function($$ReportPhotosTableTableFilterComposer f) f,
  ) {
    final $$ReportPhotosTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reportPhotosTable,
      getReferencedColumn: (t) => t.reportId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportPhotosTableTableFilterComposer(
            $db: $db,
            $table: $db.reportPhotosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> dischargeProgressLogsTableRefs(
    Expression<bool> Function($$DischargeProgressLogsTableTableFilterComposer f)
    f,
  ) {
    final $$DischargeProgressLogsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.dischargeProgressLogsTable,
          getReferencedColumn: (t) => t.reportId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DischargeProgressLogsTableTableFilterComposer(
                $db: $db,
                $table: $db.dischargeProgressLogsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ReportsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ReportsTableTable> {
  $$ReportsTableTableOrderingComposer({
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

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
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

  ColumnOrderings<double> get movedQuantity => $composableBuilder(
    column: $table.movedQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventAt => $composableBuilder(
    column: $table.eventAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPendingCompletion => $composableBuilder(
    column: $table.isPendingCompletion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionCheckpointsTableTableOrderingComposer get sessionCheckpointId {
    final $$SessionCheckpointsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.sessionCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableOrderingComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableOrderingComposer get movementId {
    final $$MovementsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.movementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableOrderingComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReportsTableTable> {
  $$ReportsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<double> get movedQuantity => $composableBuilder(
    column: $table.movedQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get eventAt =>
      $composableBuilder(column: $table.eventAt, builder: (column) => column);

  GeneratedColumn<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPendingCompletion => $composableBuilder(
    column: $table.isPendingCompletion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  $$SessionCheckpointsTableTableAnnotationComposer get sessionCheckpointId {
    final $$SessionCheckpointsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.sessionCheckpointId,
          referencedTable: $db.sessionCheckpointsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$SessionCheckpointsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.sessionCheckpointsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableAnnotationComposer get movementId {
    final $$MovementsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.movementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> reportValuesTableRefs<T extends Object>(
    Expression<T> Function($$ReportValuesTableTableAnnotationComposer a) f,
  ) {
    final $$ReportValuesTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.reportValuesTable,
          getReferencedColumn: (t) => t.reportId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ReportValuesTableTableAnnotationComposer(
                $db: $db,
                $table: $db.reportValuesTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> reportPhotosTableRefs<T extends Object>(
    Expression<T> Function($$ReportPhotosTableTableAnnotationComposer a) f,
  ) {
    final $$ReportPhotosTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.reportPhotosTable,
          getReferencedColumn: (t) => t.reportId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ReportPhotosTableTableAnnotationComposer(
                $db: $db,
                $table: $db.reportPhotosTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> dischargeProgressLogsTableRefs<T extends Object>(
    Expression<T> Function(
      $$DischargeProgressLogsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$DischargeProgressLogsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.dischargeProgressLogsTable,
          getReferencedColumn: (t) => t.reportId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DischargeProgressLogsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.dischargeProgressLogsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }
}

class $$ReportsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReportsTableTable,
          ReportsTableData,
          $$ReportsTableTableFilterComposer,
          $$ReportsTableTableOrderingComposer,
          $$ReportsTableTableAnnotationComposer,
          $$ReportsTableTableCreateCompanionBuilder,
          $$ReportsTableTableUpdateCompanionBuilder,
          (ReportsTableData, $$ReportsTableTableReferences),
          ReportsTableData,
          PrefetchHooks Function({
            bool sessionCheckpointId,
            bool movementId,
            bool reportValuesTableRefs,
            bool reportPhotosTableRefs,
            bool dischargeProgressLogsTableRefs,
          })
        > {
  $$ReportsTableTableTableManager(_$AppDatabase db, $ReportsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReportsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReportsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReportsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionCheckpointId = const Value.absent(),
                Value<String?> movementId = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> movedQuantity = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> eventAt = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<bool> isPendingCompletion = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReportsTableCompanion(
                id: id,
                sessionCheckpointId: sessionCheckpointId,
                movementId: movementId,
                scope: scope,
                status: status,
                latitude: latitude,
                longitude: longitude,
                movedQuantity: movedQuantity,
                notes: notes,
                eventAt: eventAt,
                isPendingSync: isPendingSync,
                isPendingCompletion: isPendingCompletion,
                syncedAt: syncedAt,
                version: version,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionCheckpointId,
                Value<String?> movementId = const Value.absent(),
                Value<String> scope = const Value.absent(),
                required String status,
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<double?> movedQuantity = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> eventAt = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<bool> isPendingCompletion = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReportsTableCompanion.insert(
                id: id,
                sessionCheckpointId: sessionCheckpointId,
                movementId: movementId,
                scope: scope,
                status: status,
                latitude: latitude,
                longitude: longitude,
                movedQuantity: movedQuantity,
                notes: notes,
                eventAt: eventAt,
                isPendingSync: isPendingSync,
                isPendingCompletion: isPendingCompletion,
                syncedAt: syncedAt,
                version: version,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReportsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionCheckpointId = false,
                movementId = false,
                reportValuesTableRefs = false,
                reportPhotosTableRefs = false,
                dischargeProgressLogsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (reportValuesTableRefs) db.reportValuesTable,
                    if (reportPhotosTableRefs) db.reportPhotosTable,
                    if (dischargeProgressLogsTableRefs)
                      db.dischargeProgressLogsTable,
                  ],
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
                        if (sessionCheckpointId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.sessionCheckpointId,
                                    referencedTable:
                                        $$ReportsTableTableReferences
                                            ._sessionCheckpointIdTable(db),
                                    referencedColumn:
                                        $$ReportsTableTableReferences
                                            ._sessionCheckpointIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (movementId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.movementId,
                                    referencedTable:
                                        $$ReportsTableTableReferences
                                            ._movementIdTable(db),
                                    referencedColumn:
                                        $$ReportsTableTableReferences
                                            ._movementIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (reportValuesTableRefs)
                        await $_getPrefetchedData<
                          ReportsTableData,
                          $ReportsTableTable,
                          ReportValuesTableData
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableTableReferences
                              ._reportValuesTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).reportValuesTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (reportPhotosTableRefs)
                        await $_getPrefetchedData<
                          ReportsTableData,
                          $ReportsTableTable,
                          ReportPhotosTableData
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableTableReferences
                              ._reportPhotosTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).reportPhotosTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (dischargeProgressLogsTableRefs)
                        await $_getPrefetchedData<
                          ReportsTableData,
                          $ReportsTableTable,
                          DischargeProgressLogsTableData
                        >(
                          currentTable: table,
                          referencedTable: $$ReportsTableTableReferences
                              ._dischargeProgressLogsTableRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ReportsTableTableReferences(
                                db,
                                table,
                                p0,
                              ).dischargeProgressLogsTableRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.reportId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ReportsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReportsTableTable,
      ReportsTableData,
      $$ReportsTableTableFilterComposer,
      $$ReportsTableTableOrderingComposer,
      $$ReportsTableTableAnnotationComposer,
      $$ReportsTableTableCreateCompanionBuilder,
      $$ReportsTableTableUpdateCompanionBuilder,
      (ReportsTableData, $$ReportsTableTableReferences),
      ReportsTableData,
      PrefetchHooks Function({
        bool sessionCheckpointId,
        bool movementId,
        bool reportValuesTableRefs,
        bool reportPhotosTableRefs,
        bool dischargeProgressLogsTableRefs,
      })
    >;
typedef $$ReportValuesTableTableCreateCompanionBuilder =
    ReportValuesTableCompanion Function({
      Value<int> id,
      required String reportId,
      required String fieldKey,
      Value<String?> actionKey,
      Value<String?> fieldValue,
      Value<String?> syncedAt,
    });
typedef $$ReportValuesTableTableUpdateCompanionBuilder =
    ReportValuesTableCompanion Function({
      Value<int> id,
      Value<String> reportId,
      Value<String> fieldKey,
      Value<String?> actionKey,
      Value<String?> fieldValue,
      Value<String?> syncedAt,
    });

final class $$ReportValuesTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ReportValuesTableTable,
          ReportValuesTableData
        > {
  $$ReportValuesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReportsTableTable _reportIdTable(_$AppDatabase db) =>
      db.reportsTable.createAlias(
        $_aliasNameGenerator(db.reportValuesTable.reportId, db.reportsTable.id),
      );

  $$ReportsTableTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<String>('report_id')!;

    final manager = $$ReportsTableTableTableManager(
      $_db,
      $_db.reportsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReportValuesTableTableFilterComposer
    extends Composer<_$AppDatabase, $ReportValuesTableTable> {
  $$ReportValuesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fieldKey => $composableBuilder(
    column: $table.fieldKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fieldValue => $composableBuilder(
    column: $table.fieldValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableTableFilterComposer get reportId {
    final $$ReportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableFilterComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportValuesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ReportValuesTableTable> {
  $$ReportValuesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fieldKey => $composableBuilder(
    column: $table.fieldKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fieldValue => $composableBuilder(
    column: $table.fieldValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableTableOrderingComposer get reportId {
    final $$ReportsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableOrderingComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportValuesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReportValuesTableTable> {
  $$ReportValuesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fieldKey =>
      $composableBuilder(column: $table.fieldKey, builder: (column) => column);

  GeneratedColumn<String> get actionKey =>
      $composableBuilder(column: $table.actionKey, builder: (column) => column);

  GeneratedColumn<String> get fieldValue => $composableBuilder(
    column: $table.fieldValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$ReportsTableTableAnnotationComposer get reportId {
    final $$ReportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportValuesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReportValuesTableTable,
          ReportValuesTableData,
          $$ReportValuesTableTableFilterComposer,
          $$ReportValuesTableTableOrderingComposer,
          $$ReportValuesTableTableAnnotationComposer,
          $$ReportValuesTableTableCreateCompanionBuilder,
          $$ReportValuesTableTableUpdateCompanionBuilder,
          (ReportValuesTableData, $$ReportValuesTableTableReferences),
          ReportValuesTableData,
          PrefetchHooks Function({bool reportId})
        > {
  $$ReportValuesTableTableTableManager(
    _$AppDatabase db,
    $ReportValuesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReportValuesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReportValuesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReportValuesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> reportId = const Value.absent(),
                Value<String> fieldKey = const Value.absent(),
                Value<String?> actionKey = const Value.absent(),
                Value<String?> fieldValue = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
              }) => ReportValuesTableCompanion(
                id: id,
                reportId: reportId,
                fieldKey: fieldKey,
                actionKey: actionKey,
                fieldValue: fieldValue,
                syncedAt: syncedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String reportId,
                required String fieldKey,
                Value<String?> actionKey = const Value.absent(),
                Value<String?> fieldValue = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
              }) => ReportValuesTableCompanion.insert(
                id: id,
                reportId: reportId,
                fieldKey: fieldKey,
                actionKey: actionKey,
                fieldValue: fieldValue,
                syncedAt: syncedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReportValuesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reportId = false}) {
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
                    if (reportId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reportId,
                                referencedTable:
                                    $$ReportValuesTableTableReferences
                                        ._reportIdTable(db),
                                referencedColumn:
                                    $$ReportValuesTableTableReferences
                                        ._reportIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$ReportValuesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReportValuesTableTable,
      ReportValuesTableData,
      $$ReportValuesTableTableFilterComposer,
      $$ReportValuesTableTableOrderingComposer,
      $$ReportValuesTableTableAnnotationComposer,
      $$ReportValuesTableTableCreateCompanionBuilder,
      $$ReportValuesTableTableUpdateCompanionBuilder,
      (ReportValuesTableData, $$ReportValuesTableTableReferences),
      ReportValuesTableData,
      PrefetchHooks Function({bool reportId})
    >;
typedef $$ReportPhotosTableTableCreateCompanionBuilder =
    ReportPhotosTableCompanion Function({
      required String id,
      required String reportId,
      required String fieldKey,
      Value<String?> actionKey,
      Value<String?> localFilePath,
      Value<String?> remoteUrl,
      Value<String> uploadStatus,
      Value<String?> caption,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> capturedAt,
      Value<String?> clientEventId,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$ReportPhotosTableTableUpdateCompanionBuilder =
    ReportPhotosTableCompanion Function({
      Value<String> id,
      Value<String> reportId,
      Value<String> fieldKey,
      Value<String?> actionKey,
      Value<String?> localFilePath,
      Value<String?> remoteUrl,
      Value<String> uploadStatus,
      Value<String?> caption,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> capturedAt,
      Value<String?> clientEventId,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$ReportPhotosTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $ReportPhotosTableTable,
          ReportPhotosTableData
        > {
  $$ReportPhotosTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ReportsTableTable _reportIdTable(_$AppDatabase db) =>
      db.reportsTable.createAlias(
        $_aliasNameGenerator(db.reportPhotosTable.reportId, db.reportsTable.id),
      );

  $$ReportsTableTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<String>('report_id')!;

    final manager = $$ReportsTableTableTableManager(
      $_db,
      $_db.reportsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReportPhotosTableTableFilterComposer
    extends Composer<_$AppDatabase, $ReportPhotosTableTable> {
  $$ReportPhotosTableTableFilterComposer({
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

  ColumnFilters<String> get fieldKey => $composableBuilder(
    column: $table.fieldKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localFilePath => $composableBuilder(
    column: $table.localFilePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteUrl => $composableBuilder(
    column: $table.remoteUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uploadStatus => $composableBuilder(
    column: $table.uploadStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get caption => $composableBuilder(
    column: $table.caption,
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

  ColumnFilters<String> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ReportsTableTableFilterComposer get reportId {
    final $$ReportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableFilterComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportPhotosTableTableOrderingComposer
    extends Composer<_$AppDatabase, $ReportPhotosTableTable> {
  $$ReportPhotosTableTableOrderingComposer({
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

  ColumnOrderings<String> get fieldKey => $composableBuilder(
    column: $table.fieldKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localFilePath => $composableBuilder(
    column: $table.localFilePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteUrl => $composableBuilder(
    column: $table.remoteUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadStatus => $composableBuilder(
    column: $table.uploadStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get caption => $composableBuilder(
    column: $table.caption,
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

  ColumnOrderings<String> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ReportsTableTableOrderingComposer get reportId {
    final $$ReportsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableOrderingComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportPhotosTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReportPhotosTableTable> {
  $$ReportPhotosTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get fieldKey =>
      $composableBuilder(column: $table.fieldKey, builder: (column) => column);

  GeneratedColumn<String> get actionKey =>
      $composableBuilder(column: $table.actionKey, builder: (column) => column);

  GeneratedColumn<String> get localFilePath => $composableBuilder(
    column: $table.localFilePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get remoteUrl =>
      $composableBuilder(column: $table.remoteUrl, builder: (column) => column);

  GeneratedColumn<String> get uploadStatus => $composableBuilder(
    column: $table.uploadStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get caption =>
      $composableBuilder(column: $table.caption, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$ReportsTableTableAnnotationComposer get reportId {
    final $$ReportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReportPhotosTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReportPhotosTableTable,
          ReportPhotosTableData,
          $$ReportPhotosTableTableFilterComposer,
          $$ReportPhotosTableTableOrderingComposer,
          $$ReportPhotosTableTableAnnotationComposer,
          $$ReportPhotosTableTableCreateCompanionBuilder,
          $$ReportPhotosTableTableUpdateCompanionBuilder,
          (ReportPhotosTableData, $$ReportPhotosTableTableReferences),
          ReportPhotosTableData,
          PrefetchHooks Function({bool reportId})
        > {
  $$ReportPhotosTableTableTableManager(
    _$AppDatabase db,
    $ReportPhotosTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReportPhotosTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReportPhotosTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReportPhotosTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> reportId = const Value.absent(),
                Value<String> fieldKey = const Value.absent(),
                Value<String?> actionKey = const Value.absent(),
                Value<String?> localFilePath = const Value.absent(),
                Value<String?> remoteUrl = const Value.absent(),
                Value<String> uploadStatus = const Value.absent(),
                Value<String?> caption = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> capturedAt = const Value.absent(),
                Value<String?> clientEventId = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReportPhotosTableCompanion(
                id: id,
                reportId: reportId,
                fieldKey: fieldKey,
                actionKey: actionKey,
                localFilePath: localFilePath,
                remoteUrl: remoteUrl,
                uploadStatus: uploadStatus,
                caption: caption,
                latitude: latitude,
                longitude: longitude,
                capturedAt: capturedAt,
                clientEventId: clientEventId,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String reportId,
                required String fieldKey,
                Value<String?> actionKey = const Value.absent(),
                Value<String?> localFilePath = const Value.absent(),
                Value<String?> remoteUrl = const Value.absent(),
                Value<String> uploadStatus = const Value.absent(),
                Value<String?> caption = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> capturedAt = const Value.absent(),
                Value<String?> clientEventId = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReportPhotosTableCompanion.insert(
                id: id,
                reportId: reportId,
                fieldKey: fieldKey,
                actionKey: actionKey,
                localFilePath: localFilePath,
                remoteUrl: remoteUrl,
                uploadStatus: uploadStatus,
                caption: caption,
                latitude: latitude,
                longitude: longitude,
                capturedAt: capturedAt,
                clientEventId: clientEventId,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ReportPhotosTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reportId = false}) {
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
                    if (reportId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.reportId,
                                referencedTable:
                                    $$ReportPhotosTableTableReferences
                                        ._reportIdTable(db),
                                referencedColumn:
                                    $$ReportPhotosTableTableReferences
                                        ._reportIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$ReportPhotosTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReportPhotosTableTable,
      ReportPhotosTableData,
      $$ReportPhotosTableTableFilterComposer,
      $$ReportPhotosTableTableOrderingComposer,
      $$ReportPhotosTableTableAnnotationComposer,
      $$ReportPhotosTableTableCreateCompanionBuilder,
      $$ReportPhotosTableTableUpdateCompanionBuilder,
      (ReportPhotosTableData, $$ReportPhotosTableTableReferences),
      ReportPhotosTableData,
      PrefetchHooks Function({bool reportId})
    >;
typedef $$DischargeProgressLogsTableTableCreateCompanionBuilder =
    DischargeProgressLogsTableCompanion Function({
      required String id,
      required String shippingSessionId,
      required String movementId,
      required String reportId,
      required double quantity,
      required String eventAt,
      Value<String?> notes,
      Value<String?> clientEventId,
      Value<String?> createdBy,
      Value<bool> isPendingSync,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$DischargeProgressLogsTableTableUpdateCompanionBuilder =
    DischargeProgressLogsTableCompanion Function({
      Value<String> id,
      Value<String> shippingSessionId,
      Value<String> movementId,
      Value<String> reportId,
      Value<double> quantity,
      Value<String> eventAt,
      Value<String?> notes,
      Value<String?> clientEventId,
      Value<String?> createdBy,
      Value<bool> isPendingSync,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

final class $$DischargeProgressLogsTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $DischargeProgressLogsTableTable,
          DischargeProgressLogsTableData
        > {
  $$DischargeProgressLogsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ShippingSessionsTableTable _shippingSessionIdTable(
    _$AppDatabase db,
  ) => db.shippingSessionsTable.createAlias(
    $_aliasNameGenerator(
      db.dischargeProgressLogsTable.shippingSessionId,
      db.shippingSessionsTable.id,
    ),
  );

  $$ShippingSessionsTableTableProcessedTableManager get shippingSessionId {
    final $_column = $_itemColumn<String>('shipping_session_id')!;

    final manager = $$ShippingSessionsTableTableTableManager(
      $_db,
      $_db.shippingSessionsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_shippingSessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MovementsTableTable _movementIdTable(_$AppDatabase db) =>
      db.movementsTable.createAlias(
        $_aliasNameGenerator(
          db.dischargeProgressLogsTable.movementId,
          db.movementsTable.id,
        ),
      );

  $$MovementsTableTableProcessedTableManager get movementId {
    final $_column = $_itemColumn<String>('movement_id')!;

    final manager = $$MovementsTableTableTableManager(
      $_db,
      $_db.movementsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_movementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ReportsTableTable _reportIdTable(_$AppDatabase db) =>
      db.reportsTable.createAlias(
        $_aliasNameGenerator(
          db.dischargeProgressLogsTable.reportId,
          db.reportsTable.id,
        ),
      );

  $$ReportsTableTableProcessedTableManager get reportId {
    final $_column = $_itemColumn<String>('report_id')!;

    final manager = $$ReportsTableTableTableManager(
      $_db,
      $_db.reportsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_reportIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DischargeProgressLogsTableTableFilterComposer
    extends Composer<_$AppDatabase, $DischargeProgressLogsTableTable> {
  $$DischargeProgressLogsTableTableFilterComposer({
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

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventAt => $composableBuilder(
    column: $table.eventAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ShippingSessionsTableTableFilterComposer get shippingSessionId {
    final $$ShippingSessionsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.shippingSessionId,
          referencedTable: $db.shippingSessionsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ShippingSessionsTableTableFilterComposer(
                $db: $db,
                $table: $db.shippingSessionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableFilterComposer get movementId {
    final $$MovementsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.movementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableFilterComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ReportsTableTableFilterComposer get reportId {
    final $$ReportsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableFilterComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeProgressLogsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $DischargeProgressLogsTableTable> {
  $$DischargeProgressLogsTableTableOrderingComposer({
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

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventAt => $composableBuilder(
    column: $table.eventAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ShippingSessionsTableTableOrderingComposer get shippingSessionId {
    final $$ShippingSessionsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.shippingSessionId,
          referencedTable: $db.shippingSessionsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ShippingSessionsTableTableOrderingComposer(
                $db: $db,
                $table: $db.shippingSessionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableOrderingComposer get movementId {
    final $$MovementsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.movementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableOrderingComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ReportsTableTableOrderingComposer get reportId {
    final $$ReportsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableOrderingComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeProgressLogsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $DischargeProgressLogsTableTable> {
  $$DischargeProgressLogsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get eventAt =>
      $composableBuilder(column: $table.eventAt, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  $$ShippingSessionsTableTableAnnotationComposer get shippingSessionId {
    final $$ShippingSessionsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.shippingSessionId,
          referencedTable: $db.shippingSessionsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$ShippingSessionsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.shippingSessionsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }

  $$MovementsTableTableAnnotationComposer get movementId {
    final $$MovementsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.movementId,
      referencedTable: $db.movementsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MovementsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.movementsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ReportsTableTableAnnotationComposer get reportId {
    final $$ReportsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.reportId,
      referencedTable: $db.reportsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReportsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.reportsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DischargeProgressLogsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DischargeProgressLogsTableTable,
          DischargeProgressLogsTableData,
          $$DischargeProgressLogsTableTableFilterComposer,
          $$DischargeProgressLogsTableTableOrderingComposer,
          $$DischargeProgressLogsTableTableAnnotationComposer,
          $$DischargeProgressLogsTableTableCreateCompanionBuilder,
          $$DischargeProgressLogsTableTableUpdateCompanionBuilder,
          (
            DischargeProgressLogsTableData,
            $$DischargeProgressLogsTableTableReferences,
          ),
          DischargeProgressLogsTableData,
          PrefetchHooks Function({
            bool shippingSessionId,
            bool movementId,
            bool reportId,
          })
        > {
  $$DischargeProgressLogsTableTableTableManager(
    _$AppDatabase db,
    $DischargeProgressLogsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DischargeProgressLogsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$DischargeProgressLogsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$DischargeProgressLogsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shippingSessionId = const Value.absent(),
                Value<String> movementId = const Value.absent(),
                Value<String> reportId = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<String> eventAt = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> clientEventId = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DischargeProgressLogsTableCompanion(
                id: id,
                shippingSessionId: shippingSessionId,
                movementId: movementId,
                reportId: reportId,
                quantity: quantity,
                eventAt: eventAt,
                notes: notes,
                clientEventId: clientEventId,
                createdBy: createdBy,
                isPendingSync: isPendingSync,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shippingSessionId,
                required String movementId,
                required String reportId,
                required double quantity,
                required String eventAt,
                Value<String?> notes = const Value.absent(),
                Value<String?> clientEventId = const Value.absent(),
                Value<String?> createdBy = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DischargeProgressLogsTableCompanion.insert(
                id: id,
                shippingSessionId: shippingSessionId,
                movementId: movementId,
                reportId: reportId,
                quantity: quantity,
                eventAt: eventAt,
                notes: notes,
                clientEventId: clientEventId,
                createdBy: createdBy,
                isPendingSync: isPendingSync,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$DischargeProgressLogsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                shippingSessionId = false,
                movementId = false,
                reportId = false,
              }) {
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
                        if (shippingSessionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.shippingSessionId,
                                    referencedTable:
                                        $$DischargeProgressLogsTableTableReferences
                                            ._shippingSessionIdTable(db),
                                    referencedColumn:
                                        $$DischargeProgressLogsTableTableReferences
                                            ._shippingSessionIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (movementId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.movementId,
                                    referencedTable:
                                        $$DischargeProgressLogsTableTableReferences
                                            ._movementIdTable(db),
                                    referencedColumn:
                                        $$DischargeProgressLogsTableTableReferences
                                            ._movementIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (reportId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.reportId,
                                    referencedTable:
                                        $$DischargeProgressLogsTableTableReferences
                                            ._reportIdTable(db),
                                    referencedColumn:
                                        $$DischargeProgressLogsTableTableReferences
                                            ._reportIdTable(db)
                                            .id,
                                  )
                                  as T;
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

typedef $$DischargeProgressLogsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DischargeProgressLogsTableTable,
      DischargeProgressLogsTableData,
      $$DischargeProgressLogsTableTableFilterComposer,
      $$DischargeProgressLogsTableTableOrderingComposer,
      $$DischargeProgressLogsTableTableAnnotationComposer,
      $$DischargeProgressLogsTableTableCreateCompanionBuilder,
      $$DischargeProgressLogsTableTableUpdateCompanionBuilder,
      (
        DischargeProgressLogsTableData,
        $$DischargeProgressLogsTableTableReferences,
      ),
      DischargeProgressLogsTableData,
      PrefetchHooks Function({
        bool shippingSessionId,
        bool movementId,
        bool reportId,
      })
    >;
typedef $$OutboxOperationsTableTableCreateCompanionBuilder =
    OutboxOperationsTableCompanion Function({
      required String id,
      required String operationType,
      required String entityType,
      required String entityId,
      required String endpointPath,
      required String httpMethod,
      Value<String?> payloadJson,
      Value<String?> filePath,
      required String idempotencyKey,
      Value<String?> dependencyId,
      Value<String> status,
      Value<int> retryCount,
      Value<String?> nextRetryAt,
      Value<String?> lastErrorCode,
      Value<String?> lastErrorMessage,
      required String createdAt,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$OutboxOperationsTableTableUpdateCompanionBuilder =
    OutboxOperationsTableCompanion Function({
      Value<String> id,
      Value<String> operationType,
      Value<String> entityType,
      Value<String> entityId,
      Value<String> endpointPath,
      Value<String> httpMethod,
      Value<String?> payloadJson,
      Value<String?> filePath,
      Value<String> idempotencyKey,
      Value<String?> dependencyId,
      Value<String> status,
      Value<int> retryCount,
      Value<String?> nextRetryAt,
      Value<String?> lastErrorCode,
      Value<String?> lastErrorMessage,
      Value<String> createdAt,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$OutboxOperationsTableTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $OutboxOperationsTableTable,
          OutboxOperationsTableData
        > {
  $$OutboxOperationsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $OutboxOperationsTableTable _dependencyIdTable(_$AppDatabase db) =>
      db.outboxOperationsTable.createAlias(
        $_aliasNameGenerator(
          db.outboxOperationsTable.dependencyId,
          db.outboxOperationsTable.id,
        ),
      );

  $$OutboxOperationsTableTableProcessedTableManager? get dependencyId {
    final $_column = $_itemColumn<String>('dependency_id');
    if ($_column == null) return null;
    final manager = $$OutboxOperationsTableTableTableManager(
      $_db,
      $_db.outboxOperationsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_dependencyIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OutboxOperationsTableTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTableTable> {
  $$OutboxOperationsTableTableFilterComposer({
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

  ColumnFilters<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endpointPath => $composableBuilder(
    column: $table.endpointPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$OutboxOperationsTableTableFilterComposer get dependencyId {
    final $$OutboxOperationsTableTableFilterComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.dependencyId,
          referencedTable: $db.outboxOperationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$OutboxOperationsTableTableFilterComposer(
                $db: $db,
                $table: $db.outboxOperationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$OutboxOperationsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTableTable> {
  $$OutboxOperationsTableTableOrderingComposer({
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

  ColumnOrderings<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get entityId => $composableBuilder(
    column: $table.entityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endpointPath => $composableBuilder(
    column: $table.endpointPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get filePath => $composableBuilder(
    column: $table.filePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$OutboxOperationsTableTableOrderingComposer get dependencyId {
    final $$OutboxOperationsTableTableOrderingComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.dependencyId,
          referencedTable: $db.outboxOperationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$OutboxOperationsTableTableOrderingComposer(
                $db: $db,
                $table: $db.outboxOperationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$OutboxOperationsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxOperationsTableTable> {
  $$OutboxOperationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get operationType => $composableBuilder(
    column: $table.operationType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityType => $composableBuilder(
    column: $table.entityType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get endpointPath => $composableBuilder(
    column: $table.endpointPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get httpMethod => $composableBuilder(
    column: $table.httpMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get filePath =>
      $composableBuilder(column: $table.filePath, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorCode => $composableBuilder(
    column: $table.lastErrorCode,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastErrorMessage => $composableBuilder(
    column: $table.lastErrorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$OutboxOperationsTableTableAnnotationComposer get dependencyId {
    final $$OutboxOperationsTableTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.dependencyId,
          referencedTable: $db.outboxOperationsTable,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$OutboxOperationsTableTableAnnotationComposer(
                $db: $db,
                $table: $db.outboxOperationsTable,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$OutboxOperationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxOperationsTableTable,
          OutboxOperationsTableData,
          $$OutboxOperationsTableTableFilterComposer,
          $$OutboxOperationsTableTableOrderingComposer,
          $$OutboxOperationsTableTableAnnotationComposer,
          $$OutboxOperationsTableTableCreateCompanionBuilder,
          $$OutboxOperationsTableTableUpdateCompanionBuilder,
          (OutboxOperationsTableData, $$OutboxOperationsTableTableReferences),
          OutboxOperationsTableData,
          PrefetchHooks Function({bool dependencyId})
        > {
  $$OutboxOperationsTableTableTableManager(
    _$AppDatabase db,
    $OutboxOperationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxOperationsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$OutboxOperationsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OutboxOperationsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> operationType = const Value.absent(),
                Value<String> entityType = const Value.absent(),
                Value<String> entityId = const Value.absent(),
                Value<String> endpointPath = const Value.absent(),
                Value<String> httpMethod = const Value.absent(),
                Value<String?> payloadJson = const Value.absent(),
                Value<String?> filePath = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String?> dependencyId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<String?> nextRetryAt = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OutboxOperationsTableCompanion(
                id: id,
                operationType: operationType,
                entityType: entityType,
                entityId: entityId,
                endpointPath: endpointPath,
                httpMethod: httpMethod,
                payloadJson: payloadJson,
                filePath: filePath,
                idempotencyKey: idempotencyKey,
                dependencyId: dependencyId,
                status: status,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                lastErrorCode: lastErrorCode,
                lastErrorMessage: lastErrorMessage,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String operationType,
                required String entityType,
                required String entityId,
                required String endpointPath,
                required String httpMethod,
                Value<String?> payloadJson = const Value.absent(),
                Value<String?> filePath = const Value.absent(),
                required String idempotencyKey,
                Value<String?> dependencyId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<String?> nextRetryAt = const Value.absent(),
                Value<String?> lastErrorCode = const Value.absent(),
                Value<String?> lastErrorMessage = const Value.absent(),
                required String createdAt,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => OutboxOperationsTableCompanion.insert(
                id: id,
                operationType: operationType,
                entityType: entityType,
                entityId: entityId,
                endpointPath: endpointPath,
                httpMethod: httpMethod,
                payloadJson: payloadJson,
                filePath: filePath,
                idempotencyKey: idempotencyKey,
                dependencyId: dependencyId,
                status: status,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                lastErrorCode: lastErrorCode,
                lastErrorMessage: lastErrorMessage,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$OutboxOperationsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({dependencyId = false}) {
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
                    if (dependencyId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.dependencyId,
                                referencedTable:
                                    $$OutboxOperationsTableTableReferences
                                        ._dependencyIdTable(db),
                                referencedColumn:
                                    $$OutboxOperationsTableTableReferences
                                        ._dependencyIdTable(db)
                                        .id,
                              )
                              as T;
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

typedef $$OutboxOperationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxOperationsTableTable,
      OutboxOperationsTableData,
      $$OutboxOperationsTableTableFilterComposer,
      $$OutboxOperationsTableTableOrderingComposer,
      $$OutboxOperationsTableTableAnnotationComposer,
      $$OutboxOperationsTableTableCreateCompanionBuilder,
      $$OutboxOperationsTableTableUpdateCompanionBuilder,
      (OutboxOperationsTableData, $$OutboxOperationsTableTableReferences),
      OutboxOperationsTableData,
      PrefetchHooks Function({bool dependencyId})
    >;
typedef $$MasterEntitiesTableTableCreateCompanionBuilder =
    MasterEntitiesTableCompanion Function({
      required String type,
      required String id,
      required String name,
      Value<String?> code,
      Value<String?> metadataJson,
      Value<String> status,
      Value<String?> syncedAt,
      Value<int> rowid,
    });
typedef $$MasterEntitiesTableTableUpdateCompanionBuilder =
    MasterEntitiesTableCompanion Function({
      Value<String> type,
      Value<String> id,
      Value<String> name,
      Value<String?> code,
      Value<String?> metadataJson,
      Value<String> status,
      Value<String?> syncedAt,
      Value<int> rowid,
    });

class $$MasterEntitiesTableTableFilterComposer
    extends Composer<_$AppDatabase, $MasterEntitiesTableTable> {
  $$MasterEntitiesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$MasterEntitiesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $MasterEntitiesTableTable> {
  $$MasterEntitiesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get code => $composableBuilder(
    column: $table.code,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MasterEntitiesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $MasterEntitiesTableTable> {
  $$MasterEntitiesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get metadataJson => $composableBuilder(
    column: $table.metadataJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$MasterEntitiesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MasterEntitiesTableTable,
          MasterEntitiesTableData,
          $$MasterEntitiesTableTableFilterComposer,
          $$MasterEntitiesTableTableOrderingComposer,
          $$MasterEntitiesTableTableAnnotationComposer,
          $$MasterEntitiesTableTableCreateCompanionBuilder,
          $$MasterEntitiesTableTableUpdateCompanionBuilder,
          (
            MasterEntitiesTableData,
            BaseReferences<
              _$AppDatabase,
              $MasterEntitiesTableTable,
              MasterEntitiesTableData
            >,
          ),
          MasterEntitiesTableData,
          PrefetchHooks Function()
        > {
  $$MasterEntitiesTableTableTableManager(
    _$AppDatabase db,
    $MasterEntitiesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MasterEntitiesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MasterEntitiesTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$MasterEntitiesTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> type = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> code = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MasterEntitiesTableCompanion(
                type: type,
                id: id,
                name: name,
                code: code,
                metadataJson: metadataJson,
                status: status,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String type,
                required String id,
                required String name,
                Value<String?> code = const Value.absent(),
                Value<String?> metadataJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MasterEntitiesTableCompanion.insert(
                type: type,
                id: id,
                name: name,
                code: code,
                metadataJson: metadataJson,
                status: status,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MasterEntitiesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MasterEntitiesTableTable,
      MasterEntitiesTableData,
      $$MasterEntitiesTableTableFilterComposer,
      $$MasterEntitiesTableTableOrderingComposer,
      $$MasterEntitiesTableTableAnnotationComposer,
      $$MasterEntitiesTableTableCreateCompanionBuilder,
      $$MasterEntitiesTableTableUpdateCompanionBuilder,
      (
        MasterEntitiesTableData,
        BaseReferences<
          _$AppDatabase,
          $MasterEntitiesTableTable,
          MasterEntitiesTableData
        >,
      ),
      MasterEntitiesTableData,
      PrefetchHooks Function()
    >;
typedef $$PackingListItemsTableTableCreateCompanionBuilder =
    PackingListItemsTableCompanion Function({
      required String id,
      required String shippingSessionId,
      Value<String?> sourceDocumentId,
      required int lineNo,
      required String itemName,
      required double totalQuantity,
      Value<String> unit,
      Value<String> measureType,
      Value<bool> isActive,
      Value<String?> updatedAt,
      Value<int> rowid,
    });
typedef $$PackingListItemsTableTableUpdateCompanionBuilder =
    PackingListItemsTableCompanion Function({
      Value<String> id,
      Value<String> shippingSessionId,
      Value<String?> sourceDocumentId,
      Value<int> lineNo,
      Value<String> itemName,
      Value<double> totalQuantity,
      Value<String> unit,
      Value<String> measureType,
      Value<bool> isActive,
      Value<String?> updatedAt,
      Value<int> rowid,
    });

class $$PackingListItemsTableTableFilterComposer
    extends Composer<_$AppDatabase, $PackingListItemsTableTable> {
  $$PackingListItemsTableTableFilterComposer({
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

  ColumnFilters<String> get shippingSessionId => $composableBuilder(
    column: $table.shippingSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDocumentId => $composableBuilder(
    column: $table.sourceDocumentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lineNo => $composableBuilder(
    column: $table.lineNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get measureType => $composableBuilder(
    column: $table.measureType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PackingListItemsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $PackingListItemsTableTable> {
  $$PackingListItemsTableTableOrderingComposer({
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

  ColumnOrderings<String> get shippingSessionId => $composableBuilder(
    column: $table.shippingSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDocumentId => $composableBuilder(
    column: $table.sourceDocumentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lineNo => $composableBuilder(
    column: $table.lineNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get measureType => $composableBuilder(
    column: $table.measureType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PackingListItemsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $PackingListItemsTableTable> {
  $$PackingListItemsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get shippingSessionId => $composableBuilder(
    column: $table.shippingSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDocumentId => $composableBuilder(
    column: $table.sourceDocumentId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lineNo =>
      $composableBuilder(column: $table.lineNo, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<double> get totalQuantity => $composableBuilder(
    column: $table.totalQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get measureType => $composableBuilder(
    column: $table.measureType,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$PackingListItemsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PackingListItemsTableTable,
          PackingListItemsTableData,
          $$PackingListItemsTableTableFilterComposer,
          $$PackingListItemsTableTableOrderingComposer,
          $$PackingListItemsTableTableAnnotationComposer,
          $$PackingListItemsTableTableCreateCompanionBuilder,
          $$PackingListItemsTableTableUpdateCompanionBuilder,
          (
            PackingListItemsTableData,
            BaseReferences<
              _$AppDatabase,
              $PackingListItemsTableTable,
              PackingListItemsTableData
            >,
          ),
          PackingListItemsTableData,
          PrefetchHooks Function()
        > {
  $$PackingListItemsTableTableTableManager(
    _$AppDatabase db,
    $PackingListItemsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PackingListItemsTableTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$PackingListItemsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PackingListItemsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shippingSessionId = const Value.absent(),
                Value<String?> sourceDocumentId = const Value.absent(),
                Value<int> lineNo = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<double> totalQuantity = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String> measureType = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PackingListItemsTableCompanion(
                id: id,
                shippingSessionId: shippingSessionId,
                sourceDocumentId: sourceDocumentId,
                lineNo: lineNo,
                itemName: itemName,
                totalQuantity: totalQuantity,
                unit: unit,
                measureType: measureType,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shippingSessionId,
                Value<String?> sourceDocumentId = const Value.absent(),
                required int lineNo,
                required String itemName,
                required double totalQuantity,
                Value<String> unit = const Value.absent(),
                Value<String> measureType = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<String?> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PackingListItemsTableCompanion.insert(
                id: id,
                shippingSessionId: shippingSessionId,
                sourceDocumentId: sourceDocumentId,
                lineNo: lineNo,
                itemName: itemName,
                totalQuantity: totalQuantity,
                unit: unit,
                measureType: measureType,
                isActive: isActive,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PackingListItemsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PackingListItemsTableTable,
      PackingListItemsTableData,
      $$PackingListItemsTableTableFilterComposer,
      $$PackingListItemsTableTableOrderingComposer,
      $$PackingListItemsTableTableAnnotationComposer,
      $$PackingListItemsTableTableCreateCompanionBuilder,
      $$PackingListItemsTableTableUpdateCompanionBuilder,
      (
        PackingListItemsTableData,
        BaseReferences<
          _$AppDatabase,
          $PackingListItemsTableTable,
          PackingListItemsTableData
        >,
      ),
      PackingListItemsTableData,
      PrefetchHooks Function()
    >;
typedef $$QuantityLogsTableTableCreateCompanionBuilder =
    QuantityLogsTableCompanion Function({
      required String id,
      required String shippingSessionId,
      required String sessionCheckpointId,
      Value<String?> movementId,
      required String packingListItemId,
      Value<String?> reportId,
      required String actionKey,
      required double quantity,
      required String unit,
      required String clientEventId,
      Value<String?> reportedBy,
      required String reportedAt,
      Value<String?> voidedAt,
      Value<String?> voidReason,
      Value<bool> isPendingSync,
      Value<int> rowid,
    });
typedef $$QuantityLogsTableTableUpdateCompanionBuilder =
    QuantityLogsTableCompanion Function({
      Value<String> id,
      Value<String> shippingSessionId,
      Value<String> sessionCheckpointId,
      Value<String?> movementId,
      Value<String> packingListItemId,
      Value<String?> reportId,
      Value<String> actionKey,
      Value<double> quantity,
      Value<String> unit,
      Value<String> clientEventId,
      Value<String?> reportedBy,
      Value<String> reportedAt,
      Value<String?> voidedAt,
      Value<String?> voidReason,
      Value<bool> isPendingSync,
      Value<int> rowid,
    });

class $$QuantityLogsTableTableFilterComposer
    extends Composer<_$AppDatabase, $QuantityLogsTableTable> {
  $$QuantityLogsTableTableFilterComposer({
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

  ColumnFilters<String> get shippingSessionId => $composableBuilder(
    column: $table.shippingSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionCheckpointId => $composableBuilder(
    column: $table.sessionCheckpointId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get movementId => $composableBuilder(
    column: $table.movementId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get packingListItemId => $composableBuilder(
    column: $table.packingListItemId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportId => $composableBuilder(
    column: $table.reportId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportedBy => $composableBuilder(
    column: $table.reportedBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reportedAt => $composableBuilder(
    column: $table.reportedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voidedAt => $composableBuilder(
    column: $table.voidedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voidReason => $composableBuilder(
    column: $table.voidReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnFilters(column),
  );
}

class $$QuantityLogsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $QuantityLogsTableTable> {
  $$QuantityLogsTableTableOrderingComposer({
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

  ColumnOrderings<String> get shippingSessionId => $composableBuilder(
    column: $table.shippingSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionCheckpointId => $composableBuilder(
    column: $table.sessionCheckpointId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get movementId => $composableBuilder(
    column: $table.movementId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get packingListItemId => $composableBuilder(
    column: $table.packingListItemId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportId => $composableBuilder(
    column: $table.reportId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionKey => $composableBuilder(
    column: $table.actionKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportedBy => $composableBuilder(
    column: $table.reportedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reportedAt => $composableBuilder(
    column: $table.reportedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voidedAt => $composableBuilder(
    column: $table.voidedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voidReason => $composableBuilder(
    column: $table.voidReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$QuantityLogsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $QuantityLogsTableTable> {
  $$QuantityLogsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get shippingSessionId => $composableBuilder(
    column: $table.shippingSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sessionCheckpointId => $composableBuilder(
    column: $table.sessionCheckpointId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get movementId => $composableBuilder(
    column: $table.movementId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get packingListItemId => $composableBuilder(
    column: $table.packingListItemId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportId =>
      $composableBuilder(column: $table.reportId, builder: (column) => column);

  GeneratedColumn<String> get actionKey =>
      $composableBuilder(column: $table.actionKey, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get clientEventId => $composableBuilder(
    column: $table.clientEventId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportedBy => $composableBuilder(
    column: $table.reportedBy,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reportedAt => $composableBuilder(
    column: $table.reportedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get voidedAt =>
      $composableBuilder(column: $table.voidedAt, builder: (column) => column);

  GeneratedColumn<String> get voidReason => $composableBuilder(
    column: $table.voidReason,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isPendingSync => $composableBuilder(
    column: $table.isPendingSync,
    builder: (column) => column,
  );
}

class $$QuantityLogsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $QuantityLogsTableTable,
          QuantityLogsTableData,
          $$QuantityLogsTableTableFilterComposer,
          $$QuantityLogsTableTableOrderingComposer,
          $$QuantityLogsTableTableAnnotationComposer,
          $$QuantityLogsTableTableCreateCompanionBuilder,
          $$QuantityLogsTableTableUpdateCompanionBuilder,
          (
            QuantityLogsTableData,
            BaseReferences<
              _$AppDatabase,
              $QuantityLogsTableTable,
              QuantityLogsTableData
            >,
          ),
          QuantityLogsTableData,
          PrefetchHooks Function()
        > {
  $$QuantityLogsTableTableTableManager(
    _$AppDatabase db,
    $QuantityLogsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$QuantityLogsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$QuantityLogsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$QuantityLogsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> shippingSessionId = const Value.absent(),
                Value<String> sessionCheckpointId = const Value.absent(),
                Value<String?> movementId = const Value.absent(),
                Value<String> packingListItemId = const Value.absent(),
                Value<String?> reportId = const Value.absent(),
                Value<String> actionKey = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String> clientEventId = const Value.absent(),
                Value<String?> reportedBy = const Value.absent(),
                Value<String> reportedAt = const Value.absent(),
                Value<String?> voidedAt = const Value.absent(),
                Value<String?> voidReason = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QuantityLogsTableCompanion(
                id: id,
                shippingSessionId: shippingSessionId,
                sessionCheckpointId: sessionCheckpointId,
                movementId: movementId,
                packingListItemId: packingListItemId,
                reportId: reportId,
                actionKey: actionKey,
                quantity: quantity,
                unit: unit,
                clientEventId: clientEventId,
                reportedBy: reportedBy,
                reportedAt: reportedAt,
                voidedAt: voidedAt,
                voidReason: voidReason,
                isPendingSync: isPendingSync,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String shippingSessionId,
                required String sessionCheckpointId,
                Value<String?> movementId = const Value.absent(),
                required String packingListItemId,
                Value<String?> reportId = const Value.absent(),
                required String actionKey,
                required double quantity,
                required String unit,
                required String clientEventId,
                Value<String?> reportedBy = const Value.absent(),
                required String reportedAt,
                Value<String?> voidedAt = const Value.absent(),
                Value<String?> voidReason = const Value.absent(),
                Value<bool> isPendingSync = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => QuantityLogsTableCompanion.insert(
                id: id,
                shippingSessionId: shippingSessionId,
                sessionCheckpointId: sessionCheckpointId,
                movementId: movementId,
                packingListItemId: packingListItemId,
                reportId: reportId,
                actionKey: actionKey,
                quantity: quantity,
                unit: unit,
                clientEventId: clientEventId,
                reportedBy: reportedBy,
                reportedAt: reportedAt,
                voidedAt: voidedAt,
                voidReason: voidReason,
                isPendingSync: isPendingSync,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$QuantityLogsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $QuantityLogsTableTable,
      QuantityLogsTableData,
      $$QuantityLogsTableTableFilterComposer,
      $$QuantityLogsTableTableOrderingComposer,
      $$QuantityLogsTableTableAnnotationComposer,
      $$QuantityLogsTableTableCreateCompanionBuilder,
      $$QuantityLogsTableTableUpdateCompanionBuilder,
      (
        QuantityLogsTableData,
        BaseReferences<
          _$AppDatabase,
          $QuantityLogsTableTable,
          QuantityLogsTableData
        >,
      ),
      QuantityLogsTableData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$UsersTableTableTableManager get usersTable =>
      $$UsersTableTableTableManager(_db, _db.usersTable);
  $$ShippingSessionsTableTableTableManager get shippingSessionsTable =>
      $$ShippingSessionsTableTableTableManager(_db, _db.shippingSessionsTable);
  $$SessionCheckpointsTableTableTableManager get sessionCheckpointsTable =>
      $$SessionCheckpointsTableTableTableManager(
        _db,
        _db.sessionCheckpointsTable,
      );
  $$SessionCheckpointPicsTableTableTableManager
  get sessionCheckpointPicsTable =>
      $$SessionCheckpointPicsTableTableTableManager(
        _db,
        _db.sessionCheckpointPicsTable,
      );
  $$MovementsTableTableTableManager get movementsTable =>
      $$MovementsTableTableTableManager(_db, _db.movementsTable);
  $$ReportsTableTableTableManager get reportsTable =>
      $$ReportsTableTableTableManager(_db, _db.reportsTable);
  $$ReportValuesTableTableTableManager get reportValuesTable =>
      $$ReportValuesTableTableTableManager(_db, _db.reportValuesTable);
  $$ReportPhotosTableTableTableManager get reportPhotosTable =>
      $$ReportPhotosTableTableTableManager(_db, _db.reportPhotosTable);
  $$DischargeProgressLogsTableTableTableManager
  get dischargeProgressLogsTable =>
      $$DischargeProgressLogsTableTableTableManager(
        _db,
        _db.dischargeProgressLogsTable,
      );
  $$OutboxOperationsTableTableTableManager get outboxOperationsTable =>
      $$OutboxOperationsTableTableTableManager(_db, _db.outboxOperationsTable);
  $$MasterEntitiesTableTableTableManager get masterEntitiesTable =>
      $$MasterEntitiesTableTableTableManager(_db, _db.masterEntitiesTable);
  $$PackingListItemsTableTableTableManager get packingListItemsTable =>
      $$PackingListItemsTableTableTableManager(_db, _db.packingListItemsTable);
  $$QuantityLogsTableTableTableManager get quantityLogsTable =>
      $$QuantityLogsTableTableTableManager(_db, _db.quantityLogsTable);
}
