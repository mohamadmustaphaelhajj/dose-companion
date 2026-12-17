// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $PersonsTable extends Persons with TableInfo<$PersonsTable, PersonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _circleIdMeta = const VerificationMeta(
    'circleId',
  );
  @override
  late final GeneratedColumn<String> circleId = GeneratedColumn<String>(
    'circle_id',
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
    check: () => role.isIn(const ['patient', 'caregiver']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 80,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _languageMeta = const VerificationMeta(
    'language',
  );
  @override
  late final GeneratedColumn<String> language = GeneratedColumn<String>(
    'language',
    aliasedName,
    false,
    check: () => language.isIn(const ['en', 'fr', 'ar']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneMeta = const VerificationMeta(
    'timeZone',
  );
  @override
  late final GeneratedColumn<String> timeZone = GeneratedColumn<String>(
    'time_zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authUserIdMeta = const VerificationMeta(
    'authUserId',
  );
  @override
  late final GeneratedColumn<String> authUserId = GeneratedColumn<String>(
    'auth_user_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _breakfastTimeMeta = const VerificationMeta(
    'breakfastTime',
  );
  @override
  late final GeneratedColumn<String> breakfastTime = GeneratedColumn<String>(
    'breakfast_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lunchTimeMeta = const VerificationMeta(
    'lunchTime',
  );
  @override
  late final GeneratedColumn<String> lunchTime = GeneratedColumn<String>(
    'lunch_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dinnerTimeMeta = const VerificationMeta(
    'dinnerTime',
  );
  @override
  late final GeneratedColumn<String> dinnerTime = GeneratedColumn<String>(
    'dinner_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bedtimeMeta = const VerificationMeta(
    'bedtime',
  );
  @override
  late final GeneratedColumn<String> bedtime = GeneratedColumn<String>(
    'bedtime',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    circleId,
    role,
    displayName,
    language,
    timeZone,
    authUserId,
    breakfastTime,
    lunchTime,
    dinnerTime,
    bedtime,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'persons';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('circle_id')) {
      context.handle(
        _circleIdMeta,
        circleId.isAcceptableOrUnknown(data['circle_id']!, _circleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_circleIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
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
    if (data.containsKey('language')) {
      context.handle(
        _languageMeta,
        language.isAcceptableOrUnknown(data['language']!, _languageMeta),
      );
    } else if (isInserting) {
      context.missing(_languageMeta);
    }
    if (data.containsKey('time_zone')) {
      context.handle(
        _timeZoneMeta,
        timeZone.isAcceptableOrUnknown(data['time_zone']!, _timeZoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timeZoneMeta);
    }
    if (data.containsKey('auth_user_id')) {
      context.handle(
        _authUserIdMeta,
        authUserId.isAcceptableOrUnknown(
          data['auth_user_id']!,
          _authUserIdMeta,
        ),
      );
    }
    if (data.containsKey('breakfast_time')) {
      context.handle(
        _breakfastTimeMeta,
        breakfastTime.isAcceptableOrUnknown(
          data['breakfast_time']!,
          _breakfastTimeMeta,
        ),
      );
    }
    if (data.containsKey('lunch_time')) {
      context.handle(
        _lunchTimeMeta,
        lunchTime.isAcceptableOrUnknown(data['lunch_time']!, _lunchTimeMeta),
      );
    }
    if (data.containsKey('dinner_time')) {
      context.handle(
        _dinnerTimeMeta,
        dinnerTime.isAcceptableOrUnknown(data['dinner_time']!, _dinnerTimeMeta),
      );
    }
    if (data.containsKey('bedtime')) {
      context.handle(
        _bedtimeMeta,
        bedtime.isAcceptableOrUnknown(data['bedtime']!, _bedtimeMeta),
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
  PersonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      circleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}circle_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      language: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}language'],
      )!,
      timeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone'],
      )!,
      authUserId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}auth_user_id'],
      ),
      breakfastTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}breakfast_time'],
      ),
      lunchTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lunch_time'],
      ),
      dinnerTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}dinner_time'],
      ),
      bedtime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bedtime'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PersonsTable createAlias(String alias) {
    return $PersonsTable(attachedDatabase, alias);
  }
}

class PersonRow extends DataClass implements Insertable<PersonRow> {
  final String id;
  final String circleId;
  final String role;
  final String displayName;
  final String language;
  final String timeZone;
  final String? authUserId;
  final String? breakfastTime;
  final String? lunchTime;
  final String? dinnerTime;
  final String? bedtime;
  final DateTime createdAt;
  const PersonRow({
    required this.id,
    required this.circleId,
    required this.role,
    required this.displayName,
    required this.language,
    required this.timeZone,
    this.authUserId,
    this.breakfastTime,
    this.lunchTime,
    this.dinnerTime,
    this.bedtime,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['circle_id'] = Variable<String>(circleId);
    map['role'] = Variable<String>(role);
    map['display_name'] = Variable<String>(displayName);
    map['language'] = Variable<String>(language);
    map['time_zone'] = Variable<String>(timeZone);
    if (!nullToAbsent || authUserId != null) {
      map['auth_user_id'] = Variable<String>(authUserId);
    }
    if (!nullToAbsent || breakfastTime != null) {
      map['breakfast_time'] = Variable<String>(breakfastTime);
    }
    if (!nullToAbsent || lunchTime != null) {
      map['lunch_time'] = Variable<String>(lunchTime);
    }
    if (!nullToAbsent || dinnerTime != null) {
      map['dinner_time'] = Variable<String>(dinnerTime);
    }
    if (!nullToAbsent || bedtime != null) {
      map['bedtime'] = Variable<String>(bedtime);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  PersonsCompanion toCompanion(bool nullToAbsent) {
    return PersonsCompanion(
      id: Value(id),
      circleId: Value(circleId),
      role: Value(role),
      displayName: Value(displayName),
      language: Value(language),
      timeZone: Value(timeZone),
      authUserId: authUserId == null && nullToAbsent
          ? const Value.absent()
          : Value(authUserId),
      breakfastTime: breakfastTime == null && nullToAbsent
          ? const Value.absent()
          : Value(breakfastTime),
      lunchTime: lunchTime == null && nullToAbsent
          ? const Value.absent()
          : Value(lunchTime),
      dinnerTime: dinnerTime == null && nullToAbsent
          ? const Value.absent()
          : Value(dinnerTime),
      bedtime: bedtime == null && nullToAbsent
          ? const Value.absent()
          : Value(bedtime),
      createdAt: Value(createdAt),
    );
  }

  factory PersonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersonRow(
      id: serializer.fromJson<String>(json['id']),
      circleId: serializer.fromJson<String>(json['circleId']),
      role: serializer.fromJson<String>(json['role']),
      displayName: serializer.fromJson<String>(json['displayName']),
      language: serializer.fromJson<String>(json['language']),
      timeZone: serializer.fromJson<String>(json['timeZone']),
      authUserId: serializer.fromJson<String?>(json['authUserId']),
      breakfastTime: serializer.fromJson<String?>(json['breakfastTime']),
      lunchTime: serializer.fromJson<String?>(json['lunchTime']),
      dinnerTime: serializer.fromJson<String?>(json['dinnerTime']),
      bedtime: serializer.fromJson<String?>(json['bedtime']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'circleId': serializer.toJson<String>(circleId),
      'role': serializer.toJson<String>(role),
      'displayName': serializer.toJson<String>(displayName),
      'language': serializer.toJson<String>(language),
      'timeZone': serializer.toJson<String>(timeZone),
      'authUserId': serializer.toJson<String?>(authUserId),
      'breakfastTime': serializer.toJson<String?>(breakfastTime),
      'lunchTime': serializer.toJson<String?>(lunchTime),
      'dinnerTime': serializer.toJson<String?>(dinnerTime),
      'bedtime': serializer.toJson<String?>(bedtime),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  PersonRow copyWith({
    String? id,
    String? circleId,
    String? role,
    String? displayName,
    String? language,
    String? timeZone,
    Value<String?> authUserId = const Value.absent(),
    Value<String?> breakfastTime = const Value.absent(),
    Value<String?> lunchTime = const Value.absent(),
    Value<String?> dinnerTime = const Value.absent(),
    Value<String?> bedtime = const Value.absent(),
    DateTime? createdAt,
  }) => PersonRow(
    id: id ?? this.id,
    circleId: circleId ?? this.circleId,
    role: role ?? this.role,
    displayName: displayName ?? this.displayName,
    language: language ?? this.language,
    timeZone: timeZone ?? this.timeZone,
    authUserId: authUserId.present ? authUserId.value : this.authUserId,
    breakfastTime: breakfastTime.present
        ? breakfastTime.value
        : this.breakfastTime,
    lunchTime: lunchTime.present ? lunchTime.value : this.lunchTime,
    dinnerTime: dinnerTime.present ? dinnerTime.value : this.dinnerTime,
    bedtime: bedtime.present ? bedtime.value : this.bedtime,
    createdAt: createdAt ?? this.createdAt,
  );
  PersonRow copyWithCompanion(PersonsCompanion data) {
    return PersonRow(
      id: data.id.present ? data.id.value : this.id,
      circleId: data.circleId.present ? data.circleId.value : this.circleId,
      role: data.role.present ? data.role.value : this.role,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      language: data.language.present ? data.language.value : this.language,
      timeZone: data.timeZone.present ? data.timeZone.value : this.timeZone,
      authUserId: data.authUserId.present
          ? data.authUserId.value
          : this.authUserId,
      breakfastTime: data.breakfastTime.present
          ? data.breakfastTime.value
          : this.breakfastTime,
      lunchTime: data.lunchTime.present ? data.lunchTime.value : this.lunchTime,
      dinnerTime: data.dinnerTime.present
          ? data.dinnerTime.value
          : this.dinnerTime,
      bedtime: data.bedtime.present ? data.bedtime.value : this.bedtime,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersonRow(')
          ..write('id: $id, ')
          ..write('circleId: $circleId, ')
          ..write('role: $role, ')
          ..write('displayName: $displayName, ')
          ..write('language: $language, ')
          ..write('timeZone: $timeZone, ')
          ..write('authUserId: $authUserId, ')
          ..write('breakfastTime: $breakfastTime, ')
          ..write('lunchTime: $lunchTime, ')
          ..write('dinnerTime: $dinnerTime, ')
          ..write('bedtime: $bedtime, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    circleId,
    role,
    displayName,
    language,
    timeZone,
    authUserId,
    breakfastTime,
    lunchTime,
    dinnerTime,
    bedtime,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersonRow &&
          other.id == this.id &&
          other.circleId == this.circleId &&
          other.role == this.role &&
          other.displayName == this.displayName &&
          other.language == this.language &&
          other.timeZone == this.timeZone &&
          other.authUserId == this.authUserId &&
          other.breakfastTime == this.breakfastTime &&
          other.lunchTime == this.lunchTime &&
          other.dinnerTime == this.dinnerTime &&
          other.bedtime == this.bedtime &&
          other.createdAt == this.createdAt);
}

class PersonsCompanion extends UpdateCompanion<PersonRow> {
  final Value<String> id;
  final Value<String> circleId;
  final Value<String> role;
  final Value<String> displayName;
  final Value<String> language;
  final Value<String> timeZone;
  final Value<String?> authUserId;
  final Value<String?> breakfastTime;
  final Value<String?> lunchTime;
  final Value<String?> dinnerTime;
  final Value<String?> bedtime;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const PersonsCompanion({
    this.id = const Value.absent(),
    this.circleId = const Value.absent(),
    this.role = const Value.absent(),
    this.displayName = const Value.absent(),
    this.language = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.authUserId = const Value.absent(),
    this.breakfastTime = const Value.absent(),
    this.lunchTime = const Value.absent(),
    this.dinnerTime = const Value.absent(),
    this.bedtime = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PersonsCompanion.insert({
    required String id,
    required String circleId,
    required String role,
    required String displayName,
    required String language,
    required String timeZone,
    this.authUserId = const Value.absent(),
    this.breakfastTime = const Value.absent(),
    this.lunchTime = const Value.absent(),
    this.dinnerTime = const Value.absent(),
    this.bedtime = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       circleId = Value(circleId),
       role = Value(role),
       displayName = Value(displayName),
       language = Value(language),
       timeZone = Value(timeZone),
       createdAt = Value(createdAt);
  static Insertable<PersonRow> custom({
    Expression<String>? id,
    Expression<String>? circleId,
    Expression<String>? role,
    Expression<String>? displayName,
    Expression<String>? language,
    Expression<String>? timeZone,
    Expression<String>? authUserId,
    Expression<String>? breakfastTime,
    Expression<String>? lunchTime,
    Expression<String>? dinnerTime,
    Expression<String>? bedtime,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (circleId != null) 'circle_id': circleId,
      if (role != null) 'role': role,
      if (displayName != null) 'display_name': displayName,
      if (language != null) 'language': language,
      if (timeZone != null) 'time_zone': timeZone,
      if (authUserId != null) 'auth_user_id': authUserId,
      if (breakfastTime != null) 'breakfast_time': breakfastTime,
      if (lunchTime != null) 'lunch_time': lunchTime,
      if (dinnerTime != null) 'dinner_time': dinnerTime,
      if (bedtime != null) 'bedtime': bedtime,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PersonsCompanion copyWith({
    Value<String>? id,
    Value<String>? circleId,
    Value<String>? role,
    Value<String>? displayName,
    Value<String>? language,
    Value<String>? timeZone,
    Value<String?>? authUserId,
    Value<String?>? breakfastTime,
    Value<String?>? lunchTime,
    Value<String?>? dinnerTime,
    Value<String?>? bedtime,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return PersonsCompanion(
      id: id ?? this.id,
      circleId: circleId ?? this.circleId,
      role: role ?? this.role,
      displayName: displayName ?? this.displayName,
      language: language ?? this.language,
      timeZone: timeZone ?? this.timeZone,
      authUserId: authUserId ?? this.authUserId,
      breakfastTime: breakfastTime ?? this.breakfastTime,
      lunchTime: lunchTime ?? this.lunchTime,
      dinnerTime: dinnerTime ?? this.dinnerTime,
      bedtime: bedtime ?? this.bedtime,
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
    if (circleId.present) {
      map['circle_id'] = Variable<String>(circleId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (language.present) {
      map['language'] = Variable<String>(language.value);
    }
    if (timeZone.present) {
      map['time_zone'] = Variable<String>(timeZone.value);
    }
    if (authUserId.present) {
      map['auth_user_id'] = Variable<String>(authUserId.value);
    }
    if (breakfastTime.present) {
      map['breakfast_time'] = Variable<String>(breakfastTime.value);
    }
    if (lunchTime.present) {
      map['lunch_time'] = Variable<String>(lunchTime.value);
    }
    if (dinnerTime.present) {
      map['dinner_time'] = Variable<String>(dinnerTime.value);
    }
    if (bedtime.present) {
      map['bedtime'] = Variable<String>(bedtime.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersonsCompanion(')
          ..write('id: $id, ')
          ..write('circleId: $circleId, ')
          ..write('role: $role, ')
          ..write('displayName: $displayName, ')
          ..write('language: $language, ')
          ..write('timeZone: $timeZone, ')
          ..write('authUserId: $authUserId, ')
          ..write('breakfastTime: $breakfastTime, ')
          ..write('lunchTime: $lunchTime, ')
          ..write('dinnerTime: $dinnerTime, ')
          ..write('bedtime: $bedtime, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ItemsTable extends Items with TableInfo<$ItemsTable, ItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _circleIdMeta = const VerificationMeta(
    'circleId',
  );
  @override
  late final GeneratedColumn<String> circleId = GeneratedColumn<String>(
    'circle_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES persons (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    check: () =>
        kind.isIn(const ['prescription', 'vitamin', 'supplement', 'other']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _strengthTextMeta = const VerificationMeta(
    'strengthText',
  );
  @override
  late final GeneratedColumn<String> strengthText = GeneratedColumn<String>(
    'strength_text',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 80),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _strengthValueMeta = const VerificationMeta(
    'strengthValue',
  );
  @override
  late final GeneratedColumn<String> strengthValue = GeneratedColumn<String>(
    'strength_value',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _strengthUnitMeta = const VerificationMeta(
    'strengthUnit',
  );
  @override
  late final GeneratedColumn<String> strengthUnit = GeneratedColumn<String>(
    'strength_unit',
    aliasedName,
    true,
    check: () =>
        strengthUnit.isIn(const ['mg', 'mcg', 'g', 'iu', 'ml', '%', 'other']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _formMeta = const VerificationMeta('form');
  @override
  late final GeneratedColumn<String> form = GeneratedColumn<String>(
    'form',
    aliasedName,
    true,
    check: () => form.isIn(const ['tablet', 'capsule', 'liquid', 'other']),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityPerDoseTextMeta =
      const VerificationMeta('quantityPerDoseText');
  @override
  late final GeneratedColumn<String> quantityPerDoseText =
      GeneratedColumn<String>(
        'quantity_per_dose_text',
        aliasedName,
        true,
        additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 80),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _directionsTextMeta = const VerificationMeta(
    'directionsText',
  );
  @override
  late final GeneratedColumn<String> directionsText = GeneratedColumn<String>(
    'directions_text',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 2000),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dinMeta = const VerificationMeta('din');
  @override
  late final GeneratedColumn<String> din = GeneratedColumn<String>(
    'din',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aliasesMeta = const VerificationMeta(
    'aliases',
  );
  @override
  late final GeneratedColumn<String> aliases = GeneratedColumn<String>(
    'aliases',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _verificationMethodMeta =
      const VerificationMeta('verificationMethod');
  @override
  late final GeneratedColumn<String> verificationMethod =
      GeneratedColumn<String>(
        'verification_method',
        aliasedName,
        false,
        check: () => verificationMethod.isIn(const [
          'label_exact',
          'tapped_words',
          'appearance',
          'barcode',
          'custom_label',
          'none',
        ]),
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _verificationParamsMeta =
      const VerificationMeta('verificationParams');
  @override
  late final GeneratedColumn<String> verificationParams =
      GeneratedColumn<String>(
        'verification_params',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('{}'),
      );
  static const VerificationMeta _verificationUpdatedAtMeta =
      const VerificationMeta('verificationUpdatedAt');
  @override
  late final GeneratedColumn<DateTime> verificationUpdatedAt =
      GeneratedColumn<DateTime>(
        'verification_updated_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    check: () => source.isIn(const ['bottle', 'blister_pack', 'other']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<String> priority = GeneratedColumn<String>(
    'priority',
    aliasedName,
    false,
    check: () => priority.isIn(const ['normal', 'important', 'high']),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<DateTime> archivedAt = GeneratedColumn<DateTime>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdZoneMeta = const VerificationMeta(
    'createdZone',
  );
  @override
  late final GeneratedColumn<String> createdZone = GeneratedColumn<String>(
    'created_zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    circleId,
    patientId,
    kind,
    displayName,
    strengthText,
    strengthValue,
    strengthUnit,
    form,
    quantityPerDoseText,
    directionsText,
    din,
    aliases,
    verificationMethod,
    verificationParams,
    verificationUpdatedAt,
    source,
    priority,
    archivedAt,
    createdAt,
    createdZone,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('circle_id')) {
      context.handle(
        _circleIdMeta,
        circleId.isAcceptableOrUnknown(data['circle_id']!, _circleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_circleIdMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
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
    if (data.containsKey('strength_text')) {
      context.handle(
        _strengthTextMeta,
        strengthText.isAcceptableOrUnknown(
          data['strength_text']!,
          _strengthTextMeta,
        ),
      );
    }
    if (data.containsKey('strength_value')) {
      context.handle(
        _strengthValueMeta,
        strengthValue.isAcceptableOrUnknown(
          data['strength_value']!,
          _strengthValueMeta,
        ),
      );
    }
    if (data.containsKey('strength_unit')) {
      context.handle(
        _strengthUnitMeta,
        strengthUnit.isAcceptableOrUnknown(
          data['strength_unit']!,
          _strengthUnitMeta,
        ),
      );
    }
    if (data.containsKey('form')) {
      context.handle(
        _formMeta,
        form.isAcceptableOrUnknown(data['form']!, _formMeta),
      );
    }
    if (data.containsKey('quantity_per_dose_text')) {
      context.handle(
        _quantityPerDoseTextMeta,
        quantityPerDoseText.isAcceptableOrUnknown(
          data['quantity_per_dose_text']!,
          _quantityPerDoseTextMeta,
        ),
      );
    }
    if (data.containsKey('directions_text')) {
      context.handle(
        _directionsTextMeta,
        directionsText.isAcceptableOrUnknown(
          data['directions_text']!,
          _directionsTextMeta,
        ),
      );
    }
    if (data.containsKey('din')) {
      context.handle(
        _dinMeta,
        din.isAcceptableOrUnknown(data['din']!, _dinMeta),
      );
    }
    if (data.containsKey('aliases')) {
      context.handle(
        _aliasesMeta,
        aliases.isAcceptableOrUnknown(data['aliases']!, _aliasesMeta),
      );
    }
    if (data.containsKey('verification_method')) {
      context.handle(
        _verificationMethodMeta,
        verificationMethod.isAcceptableOrUnknown(
          data['verification_method']!,
          _verificationMethodMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_verificationMethodMeta);
    }
    if (data.containsKey('verification_params')) {
      context.handle(
        _verificationParamsMeta,
        verificationParams.isAcceptableOrUnknown(
          data['verification_params']!,
          _verificationParamsMeta,
        ),
      );
    }
    if (data.containsKey('verification_updated_at')) {
      context.handle(
        _verificationUpdatedAtMeta,
        verificationUpdatedAt.isAcceptableOrUnknown(
          data['verification_updated_at']!,
          _verificationUpdatedAtMeta,
        ),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    } else if (isInserting) {
      context.missing(_priorityMeta);
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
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
    if (data.containsKey('created_zone')) {
      context.handle(
        _createdZoneMeta,
        createdZone.isAcceptableOrUnknown(
          data['created_zone']!,
          _createdZoneMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdZoneMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      circleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}circle_id'],
      )!,
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      )!,
      strengthText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strength_text'],
      ),
      strengthValue: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strength_value'],
      ),
      strengthUnit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}strength_unit'],
      ),
      form: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form'],
      ),
      quantityPerDoseText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quantity_per_dose_text'],
      ),
      directionsText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}directions_text'],
      ),
      din: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}din'],
      ),
      aliases: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}aliases'],
      )!,
      verificationMethod: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verification_method'],
      )!,
      verificationParams: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verification_params'],
      )!,
      verificationUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}verification_updated_at'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}priority'],
      )!,
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}archived_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      createdZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_zone'],
      )!,
    );
  }

  @override
  $ItemsTable createAlias(String alias) {
    return $ItemsTable(attachedDatabase, alias);
  }
}

class ItemRow extends DataClass implements Insertable<ItemRow> {
  final String id;
  final String circleId;
  final String patientId;
  final String kind;
  final String displayName;
  final String? strengthText;
  final String? strengthValue;
  final String? strengthUnit;
  final String? form;
  final String? quantityPerDoseText;
  final String? directionsText;
  final String? din;
  final String aliases;
  final String verificationMethod;
  final String verificationParams;

  /// When the bottle check was last turned on or off; the later change wins
  /// between phones (spec 8: changeable by patient or caregiver).
  final DateTime? verificationUpdatedAt;
  final String source;
  final String priority;
  final DateTime? archivedAt;
  final DateTime createdAt;
  final String createdZone;
  const ItemRow({
    required this.id,
    required this.circleId,
    required this.patientId,
    required this.kind,
    required this.displayName,
    this.strengthText,
    this.strengthValue,
    this.strengthUnit,
    this.form,
    this.quantityPerDoseText,
    this.directionsText,
    this.din,
    required this.aliases,
    required this.verificationMethod,
    required this.verificationParams,
    this.verificationUpdatedAt,
    required this.source,
    required this.priority,
    this.archivedAt,
    required this.createdAt,
    required this.createdZone,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['circle_id'] = Variable<String>(circleId);
    map['patient_id'] = Variable<String>(patientId);
    map['kind'] = Variable<String>(kind);
    map['display_name'] = Variable<String>(displayName);
    if (!nullToAbsent || strengthText != null) {
      map['strength_text'] = Variable<String>(strengthText);
    }
    if (!nullToAbsent || strengthValue != null) {
      map['strength_value'] = Variable<String>(strengthValue);
    }
    if (!nullToAbsent || strengthUnit != null) {
      map['strength_unit'] = Variable<String>(strengthUnit);
    }
    if (!nullToAbsent || form != null) {
      map['form'] = Variable<String>(form);
    }
    if (!nullToAbsent || quantityPerDoseText != null) {
      map['quantity_per_dose_text'] = Variable<String>(quantityPerDoseText);
    }
    if (!nullToAbsent || directionsText != null) {
      map['directions_text'] = Variable<String>(directionsText);
    }
    if (!nullToAbsent || din != null) {
      map['din'] = Variable<String>(din);
    }
    map['aliases'] = Variable<String>(aliases);
    map['verification_method'] = Variable<String>(verificationMethod);
    map['verification_params'] = Variable<String>(verificationParams);
    if (!nullToAbsent || verificationUpdatedAt != null) {
      map['verification_updated_at'] = Variable<DateTime>(
        verificationUpdatedAt,
      );
    }
    map['source'] = Variable<String>(source);
    map['priority'] = Variable<String>(priority);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<DateTime>(archivedAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['created_zone'] = Variable<String>(createdZone);
    return map;
  }

  ItemsCompanion toCompanion(bool nullToAbsent) {
    return ItemsCompanion(
      id: Value(id),
      circleId: Value(circleId),
      patientId: Value(patientId),
      kind: Value(kind),
      displayName: Value(displayName),
      strengthText: strengthText == null && nullToAbsent
          ? const Value.absent()
          : Value(strengthText),
      strengthValue: strengthValue == null && nullToAbsent
          ? const Value.absent()
          : Value(strengthValue),
      strengthUnit: strengthUnit == null && nullToAbsent
          ? const Value.absent()
          : Value(strengthUnit),
      form: form == null && nullToAbsent ? const Value.absent() : Value(form),
      quantityPerDoseText: quantityPerDoseText == null && nullToAbsent
          ? const Value.absent()
          : Value(quantityPerDoseText),
      directionsText: directionsText == null && nullToAbsent
          ? const Value.absent()
          : Value(directionsText),
      din: din == null && nullToAbsent ? const Value.absent() : Value(din),
      aliases: Value(aliases),
      verificationMethod: Value(verificationMethod),
      verificationParams: Value(verificationParams),
      verificationUpdatedAt: verificationUpdatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(verificationUpdatedAt),
      source: Value(source),
      priority: Value(priority),
      archivedAt: archivedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(archivedAt),
      createdAt: Value(createdAt),
      createdZone: Value(createdZone),
    );
  }

  factory ItemRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemRow(
      id: serializer.fromJson<String>(json['id']),
      circleId: serializer.fromJson<String>(json['circleId']),
      patientId: serializer.fromJson<String>(json['patientId']),
      kind: serializer.fromJson<String>(json['kind']),
      displayName: serializer.fromJson<String>(json['displayName']),
      strengthText: serializer.fromJson<String?>(json['strengthText']),
      strengthValue: serializer.fromJson<String?>(json['strengthValue']),
      strengthUnit: serializer.fromJson<String?>(json['strengthUnit']),
      form: serializer.fromJson<String?>(json['form']),
      quantityPerDoseText: serializer.fromJson<String?>(
        json['quantityPerDoseText'],
      ),
      directionsText: serializer.fromJson<String?>(json['directionsText']),
      din: serializer.fromJson<String?>(json['din']),
      aliases: serializer.fromJson<String>(json['aliases']),
      verificationMethod: serializer.fromJson<String>(
        json['verificationMethod'],
      ),
      verificationParams: serializer.fromJson<String>(
        json['verificationParams'],
      ),
      verificationUpdatedAt: serializer.fromJson<DateTime?>(
        json['verificationUpdatedAt'],
      ),
      source: serializer.fromJson<String>(json['source']),
      priority: serializer.fromJson<String>(json['priority']),
      archivedAt: serializer.fromJson<DateTime?>(json['archivedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      createdZone: serializer.fromJson<String>(json['createdZone']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'circleId': serializer.toJson<String>(circleId),
      'patientId': serializer.toJson<String>(patientId),
      'kind': serializer.toJson<String>(kind),
      'displayName': serializer.toJson<String>(displayName),
      'strengthText': serializer.toJson<String?>(strengthText),
      'strengthValue': serializer.toJson<String?>(strengthValue),
      'strengthUnit': serializer.toJson<String?>(strengthUnit),
      'form': serializer.toJson<String?>(form),
      'quantityPerDoseText': serializer.toJson<String?>(quantityPerDoseText),
      'directionsText': serializer.toJson<String?>(directionsText),
      'din': serializer.toJson<String?>(din),
      'aliases': serializer.toJson<String>(aliases),
      'verificationMethod': serializer.toJson<String>(verificationMethod),
      'verificationParams': serializer.toJson<String>(verificationParams),
      'verificationUpdatedAt': serializer.toJson<DateTime?>(
        verificationUpdatedAt,
      ),
      'source': serializer.toJson<String>(source),
      'priority': serializer.toJson<String>(priority),
      'archivedAt': serializer.toJson<DateTime?>(archivedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'createdZone': serializer.toJson<String>(createdZone),
    };
  }

  ItemRow copyWith({
    String? id,
    String? circleId,
    String? patientId,
    String? kind,
    String? displayName,
    Value<String?> strengthText = const Value.absent(),
    Value<String?> strengthValue = const Value.absent(),
    Value<String?> strengthUnit = const Value.absent(),
    Value<String?> form = const Value.absent(),
    Value<String?> quantityPerDoseText = const Value.absent(),
    Value<String?> directionsText = const Value.absent(),
    Value<String?> din = const Value.absent(),
    String? aliases,
    String? verificationMethod,
    String? verificationParams,
    Value<DateTime?> verificationUpdatedAt = const Value.absent(),
    String? source,
    String? priority,
    Value<DateTime?> archivedAt = const Value.absent(),
    DateTime? createdAt,
    String? createdZone,
  }) => ItemRow(
    id: id ?? this.id,
    circleId: circleId ?? this.circleId,
    patientId: patientId ?? this.patientId,
    kind: kind ?? this.kind,
    displayName: displayName ?? this.displayName,
    strengthText: strengthText.present ? strengthText.value : this.strengthText,
    strengthValue: strengthValue.present
        ? strengthValue.value
        : this.strengthValue,
    strengthUnit: strengthUnit.present ? strengthUnit.value : this.strengthUnit,
    form: form.present ? form.value : this.form,
    quantityPerDoseText: quantityPerDoseText.present
        ? quantityPerDoseText.value
        : this.quantityPerDoseText,
    directionsText: directionsText.present
        ? directionsText.value
        : this.directionsText,
    din: din.present ? din.value : this.din,
    aliases: aliases ?? this.aliases,
    verificationMethod: verificationMethod ?? this.verificationMethod,
    verificationParams: verificationParams ?? this.verificationParams,
    verificationUpdatedAt: verificationUpdatedAt.present
        ? verificationUpdatedAt.value
        : this.verificationUpdatedAt,
    source: source ?? this.source,
    priority: priority ?? this.priority,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
    createdAt: createdAt ?? this.createdAt,
    createdZone: createdZone ?? this.createdZone,
  );
  ItemRow copyWithCompanion(ItemsCompanion data) {
    return ItemRow(
      id: data.id.present ? data.id.value : this.id,
      circleId: data.circleId.present ? data.circleId.value : this.circleId,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      kind: data.kind.present ? data.kind.value : this.kind,
      displayName: data.displayName.present
          ? data.displayName.value
          : this.displayName,
      strengthText: data.strengthText.present
          ? data.strengthText.value
          : this.strengthText,
      strengthValue: data.strengthValue.present
          ? data.strengthValue.value
          : this.strengthValue,
      strengthUnit: data.strengthUnit.present
          ? data.strengthUnit.value
          : this.strengthUnit,
      form: data.form.present ? data.form.value : this.form,
      quantityPerDoseText: data.quantityPerDoseText.present
          ? data.quantityPerDoseText.value
          : this.quantityPerDoseText,
      directionsText: data.directionsText.present
          ? data.directionsText.value
          : this.directionsText,
      din: data.din.present ? data.din.value : this.din,
      aliases: data.aliases.present ? data.aliases.value : this.aliases,
      verificationMethod: data.verificationMethod.present
          ? data.verificationMethod.value
          : this.verificationMethod,
      verificationParams: data.verificationParams.present
          ? data.verificationParams.value
          : this.verificationParams,
      verificationUpdatedAt: data.verificationUpdatedAt.present
          ? data.verificationUpdatedAt.value
          : this.verificationUpdatedAt,
      source: data.source.present ? data.source.value : this.source,
      priority: data.priority.present ? data.priority.value : this.priority,
      archivedAt: data.archivedAt.present
          ? data.archivedAt.value
          : this.archivedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      createdZone: data.createdZone.present
          ? data.createdZone.value
          : this.createdZone,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemRow(')
          ..write('id: $id, ')
          ..write('circleId: $circleId, ')
          ..write('patientId: $patientId, ')
          ..write('kind: $kind, ')
          ..write('displayName: $displayName, ')
          ..write('strengthText: $strengthText, ')
          ..write('strengthValue: $strengthValue, ')
          ..write('strengthUnit: $strengthUnit, ')
          ..write('form: $form, ')
          ..write('quantityPerDoseText: $quantityPerDoseText, ')
          ..write('directionsText: $directionsText, ')
          ..write('din: $din, ')
          ..write('aliases: $aliases, ')
          ..write('verificationMethod: $verificationMethod, ')
          ..write('verificationParams: $verificationParams, ')
          ..write('verificationUpdatedAt: $verificationUpdatedAt, ')
          ..write('source: $source, ')
          ..write('priority: $priority, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdZone: $createdZone')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    circleId,
    patientId,
    kind,
    displayName,
    strengthText,
    strengthValue,
    strengthUnit,
    form,
    quantityPerDoseText,
    directionsText,
    din,
    aliases,
    verificationMethod,
    verificationParams,
    verificationUpdatedAt,
    source,
    priority,
    archivedAt,
    createdAt,
    createdZone,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemRow &&
          other.id == this.id &&
          other.circleId == this.circleId &&
          other.patientId == this.patientId &&
          other.kind == this.kind &&
          other.displayName == this.displayName &&
          other.strengthText == this.strengthText &&
          other.strengthValue == this.strengthValue &&
          other.strengthUnit == this.strengthUnit &&
          other.form == this.form &&
          other.quantityPerDoseText == this.quantityPerDoseText &&
          other.directionsText == this.directionsText &&
          other.din == this.din &&
          other.aliases == this.aliases &&
          other.verificationMethod == this.verificationMethod &&
          other.verificationParams == this.verificationParams &&
          other.verificationUpdatedAt == this.verificationUpdatedAt &&
          other.source == this.source &&
          other.priority == this.priority &&
          other.archivedAt == this.archivedAt &&
          other.createdAt == this.createdAt &&
          other.createdZone == this.createdZone);
}

class ItemsCompanion extends UpdateCompanion<ItemRow> {
  final Value<String> id;
  final Value<String> circleId;
  final Value<String> patientId;
  final Value<String> kind;
  final Value<String> displayName;
  final Value<String?> strengthText;
  final Value<String?> strengthValue;
  final Value<String?> strengthUnit;
  final Value<String?> form;
  final Value<String?> quantityPerDoseText;
  final Value<String?> directionsText;
  final Value<String?> din;
  final Value<String> aliases;
  final Value<String> verificationMethod;
  final Value<String> verificationParams;
  final Value<DateTime?> verificationUpdatedAt;
  final Value<String> source;
  final Value<String> priority;
  final Value<DateTime?> archivedAt;
  final Value<DateTime> createdAt;
  final Value<String> createdZone;
  final Value<int> rowid;
  const ItemsCompanion({
    this.id = const Value.absent(),
    this.circleId = const Value.absent(),
    this.patientId = const Value.absent(),
    this.kind = const Value.absent(),
    this.displayName = const Value.absent(),
    this.strengthText = const Value.absent(),
    this.strengthValue = const Value.absent(),
    this.strengthUnit = const Value.absent(),
    this.form = const Value.absent(),
    this.quantityPerDoseText = const Value.absent(),
    this.directionsText = const Value.absent(),
    this.din = const Value.absent(),
    this.aliases = const Value.absent(),
    this.verificationMethod = const Value.absent(),
    this.verificationParams = const Value.absent(),
    this.verificationUpdatedAt = const Value.absent(),
    this.source = const Value.absent(),
    this.priority = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.createdZone = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ItemsCompanion.insert({
    required String id,
    required String circleId,
    required String patientId,
    required String kind,
    required String displayName,
    this.strengthText = const Value.absent(),
    this.strengthValue = const Value.absent(),
    this.strengthUnit = const Value.absent(),
    this.form = const Value.absent(),
    this.quantityPerDoseText = const Value.absent(),
    this.directionsText = const Value.absent(),
    this.din = const Value.absent(),
    this.aliases = const Value.absent(),
    required String verificationMethod,
    this.verificationParams = const Value.absent(),
    this.verificationUpdatedAt = const Value.absent(),
    required String source,
    required String priority,
    this.archivedAt = const Value.absent(),
    required DateTime createdAt,
    required String createdZone,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       circleId = Value(circleId),
       patientId = Value(patientId),
       kind = Value(kind),
       displayName = Value(displayName),
       verificationMethod = Value(verificationMethod),
       source = Value(source),
       priority = Value(priority),
       createdAt = Value(createdAt),
       createdZone = Value(createdZone);
  static Insertable<ItemRow> custom({
    Expression<String>? id,
    Expression<String>? circleId,
    Expression<String>? patientId,
    Expression<String>? kind,
    Expression<String>? displayName,
    Expression<String>? strengthText,
    Expression<String>? strengthValue,
    Expression<String>? strengthUnit,
    Expression<String>? form,
    Expression<String>? quantityPerDoseText,
    Expression<String>? directionsText,
    Expression<String>? din,
    Expression<String>? aliases,
    Expression<String>? verificationMethod,
    Expression<String>? verificationParams,
    Expression<DateTime>? verificationUpdatedAt,
    Expression<String>? source,
    Expression<String>? priority,
    Expression<DateTime>? archivedAt,
    Expression<DateTime>? createdAt,
    Expression<String>? createdZone,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (circleId != null) 'circle_id': circleId,
      if (patientId != null) 'patient_id': patientId,
      if (kind != null) 'kind': kind,
      if (displayName != null) 'display_name': displayName,
      if (strengthText != null) 'strength_text': strengthText,
      if (strengthValue != null) 'strength_value': strengthValue,
      if (strengthUnit != null) 'strength_unit': strengthUnit,
      if (form != null) 'form': form,
      if (quantityPerDoseText != null)
        'quantity_per_dose_text': quantityPerDoseText,
      if (directionsText != null) 'directions_text': directionsText,
      if (din != null) 'din': din,
      if (aliases != null) 'aliases': aliases,
      if (verificationMethod != null) 'verification_method': verificationMethod,
      if (verificationParams != null) 'verification_params': verificationParams,
      if (verificationUpdatedAt != null)
        'verification_updated_at': verificationUpdatedAt,
      if (source != null) 'source': source,
      if (priority != null) 'priority': priority,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (createdZone != null) 'created_zone': createdZone,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? circleId,
    Value<String>? patientId,
    Value<String>? kind,
    Value<String>? displayName,
    Value<String?>? strengthText,
    Value<String?>? strengthValue,
    Value<String?>? strengthUnit,
    Value<String?>? form,
    Value<String?>? quantityPerDoseText,
    Value<String?>? directionsText,
    Value<String?>? din,
    Value<String>? aliases,
    Value<String>? verificationMethod,
    Value<String>? verificationParams,
    Value<DateTime?>? verificationUpdatedAt,
    Value<String>? source,
    Value<String>? priority,
    Value<DateTime?>? archivedAt,
    Value<DateTime>? createdAt,
    Value<String>? createdZone,
    Value<int>? rowid,
  }) {
    return ItemsCompanion(
      id: id ?? this.id,
      circleId: circleId ?? this.circleId,
      patientId: patientId ?? this.patientId,
      kind: kind ?? this.kind,
      displayName: displayName ?? this.displayName,
      strengthText: strengthText ?? this.strengthText,
      strengthValue: strengthValue ?? this.strengthValue,
      strengthUnit: strengthUnit ?? this.strengthUnit,
      form: form ?? this.form,
      quantityPerDoseText: quantityPerDoseText ?? this.quantityPerDoseText,
      directionsText: directionsText ?? this.directionsText,
      din: din ?? this.din,
      aliases: aliases ?? this.aliases,
      verificationMethod: verificationMethod ?? this.verificationMethod,
      verificationParams: verificationParams ?? this.verificationParams,
      verificationUpdatedAt:
          verificationUpdatedAt ?? this.verificationUpdatedAt,
      source: source ?? this.source,
      priority: priority ?? this.priority,
      archivedAt: archivedAt ?? this.archivedAt,
      createdAt: createdAt ?? this.createdAt,
      createdZone: createdZone ?? this.createdZone,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (circleId.present) {
      map['circle_id'] = Variable<String>(circleId.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (strengthText.present) {
      map['strength_text'] = Variable<String>(strengthText.value);
    }
    if (strengthValue.present) {
      map['strength_value'] = Variable<String>(strengthValue.value);
    }
    if (strengthUnit.present) {
      map['strength_unit'] = Variable<String>(strengthUnit.value);
    }
    if (form.present) {
      map['form'] = Variable<String>(form.value);
    }
    if (quantityPerDoseText.present) {
      map['quantity_per_dose_text'] = Variable<String>(
        quantityPerDoseText.value,
      );
    }
    if (directionsText.present) {
      map['directions_text'] = Variable<String>(directionsText.value);
    }
    if (din.present) {
      map['din'] = Variable<String>(din.value);
    }
    if (aliases.present) {
      map['aliases'] = Variable<String>(aliases.value);
    }
    if (verificationMethod.present) {
      map['verification_method'] = Variable<String>(verificationMethod.value);
    }
    if (verificationParams.present) {
      map['verification_params'] = Variable<String>(verificationParams.value);
    }
    if (verificationUpdatedAt.present) {
      map['verification_updated_at'] = Variable<DateTime>(
        verificationUpdatedAt.value,
      );
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(priority.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<DateTime>(archivedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (createdZone.present) {
      map['created_zone'] = Variable<String>(createdZone.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemsCompanion(')
          ..write('id: $id, ')
          ..write('circleId: $circleId, ')
          ..write('patientId: $patientId, ')
          ..write('kind: $kind, ')
          ..write('displayName: $displayName, ')
          ..write('strengthText: $strengthText, ')
          ..write('strengthValue: $strengthValue, ')
          ..write('strengthUnit: $strengthUnit, ')
          ..write('form: $form, ')
          ..write('quantityPerDoseText: $quantityPerDoseText, ')
          ..write('directionsText: $directionsText, ')
          ..write('din: $din, ')
          ..write('aliases: $aliases, ')
          ..write('verificationMethod: $verificationMethod, ')
          ..write('verificationParams: $verificationParams, ')
          ..write('verificationUpdatedAt: $verificationUpdatedAt, ')
          ..write('source: $source, ')
          ..write('priority: $priority, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('createdZone: $createdZone, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SchedulesTable extends Schedules
    with TableInfo<$SchedulesTable, ScheduleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SchedulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES items (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    check: () => ComparableExpr(version).isBiggerOrEqualValue(1),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _patternMeta = const VerificationMeta(
    'pattern',
  );
  @override
  late final GeneratedColumn<String> pattern = GeneratedColumn<String>(
    'pattern',
    aliasedName,
    false,
    check: () => pattern.isIn(const [
      'daily_times',
      'every_n_hours',
      'weekly',
      'every_n_days',
      'as_needed',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lockedPatternMeta = const VerificationMeta(
    'lockedPattern',
  );
  @override
  late final GeneratedColumn<bool> lockedPattern = GeneratedColumn<bool>(
    'locked_pattern',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("locked_pattern" IN (0, 1))',
    ),
  );
  static const VerificationMeta _timesMeta = const VerificationMeta('times');
  @override
  late final GeneratedColumn<String> times = GeneratedColumn<String>(
    'times',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalHoursMeta = const VerificationMeta(
    'intervalHours',
  );
  @override
  late final GeneratedColumn<int> intervalHours = GeneratedColumn<int>(
    'interval_hours',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _daysOfWeekMeta = const VerificationMeta(
    'daysOfWeek',
  );
  @override
  late final GeneratedColumn<String> daysOfWeek = GeneratedColumn<String>(
    'days_of_week',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _everyNDaysMeta = const VerificationMeta(
    'everyNDays',
  );
  @override
  late final GeneratedColumn<int> everyNDays = GeneratedColumn<int>(
    'every_n_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _anchorDateMeta = const VerificationMeta(
    'anchorDate',
  );
  @override
  late final GeneratedColumn<String> anchorDate = GeneratedColumn<String>(
    'anchor_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _asNeededMinIntervalHoursMeta =
      const VerificationMeta('asNeededMinIntervalHours');
  @override
  late final GeneratedColumn<double> asNeededMinIntervalHours =
      GeneratedColumn<double>(
        'as_needed_min_interval_hours',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _asNeededMaxPerDayMeta = const VerificationMeta(
    'asNeededMaxPerDay',
  );
  @override
  late final GeneratedColumn<int> asNeededMaxPerDay = GeneratedColumn<int>(
    'as_needed_max_per_day',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _timeZoneMeta = const VerificationMeta(
    'timeZone',
  );
  @override
  late final GeneratedColumn<String> timeZone = GeneratedColumn<String>(
    'time_zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _effectiveFromMeta = const VerificationMeta(
    'effectiveFrom',
  );
  @override
  late final GeneratedColumn<DateTime> effectiveFrom =
      GeneratedColumn<DateTime>(
        'effective_from',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    itemId,
    version,
    pattern,
    lockedPattern,
    times,
    intervalHours,
    daysOfWeek,
    everyNDays,
    anchorDate,
    asNeededMinIntervalHours,
    asNeededMaxPerDay,
    timeZone,
    effectiveFrom,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduleRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('pattern')) {
      context.handle(
        _patternMeta,
        pattern.isAcceptableOrUnknown(data['pattern']!, _patternMeta),
      );
    } else if (isInserting) {
      context.missing(_patternMeta);
    }
    if (data.containsKey('locked_pattern')) {
      context.handle(
        _lockedPatternMeta,
        lockedPattern.isAcceptableOrUnknown(
          data['locked_pattern']!,
          _lockedPatternMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lockedPatternMeta);
    }
    if (data.containsKey('times')) {
      context.handle(
        _timesMeta,
        times.isAcceptableOrUnknown(data['times']!, _timesMeta),
      );
    } else if (isInserting) {
      context.missing(_timesMeta);
    }
    if (data.containsKey('interval_hours')) {
      context.handle(
        _intervalHoursMeta,
        intervalHours.isAcceptableOrUnknown(
          data['interval_hours']!,
          _intervalHoursMeta,
        ),
      );
    }
    if (data.containsKey('days_of_week')) {
      context.handle(
        _daysOfWeekMeta,
        daysOfWeek.isAcceptableOrUnknown(
          data['days_of_week']!,
          _daysOfWeekMeta,
        ),
      );
    }
    if (data.containsKey('every_n_days')) {
      context.handle(
        _everyNDaysMeta,
        everyNDays.isAcceptableOrUnknown(
          data['every_n_days']!,
          _everyNDaysMeta,
        ),
      );
    }
    if (data.containsKey('anchor_date')) {
      context.handle(
        _anchorDateMeta,
        anchorDate.isAcceptableOrUnknown(data['anchor_date']!, _anchorDateMeta),
      );
    }
    if (data.containsKey('as_needed_min_interval_hours')) {
      context.handle(
        _asNeededMinIntervalHoursMeta,
        asNeededMinIntervalHours.isAcceptableOrUnknown(
          data['as_needed_min_interval_hours']!,
          _asNeededMinIntervalHoursMeta,
        ),
      );
    }
    if (data.containsKey('as_needed_max_per_day')) {
      context.handle(
        _asNeededMaxPerDayMeta,
        asNeededMaxPerDay.isAcceptableOrUnknown(
          data['as_needed_max_per_day']!,
          _asNeededMaxPerDayMeta,
        ),
      );
    }
    if (data.containsKey('time_zone')) {
      context.handle(
        _timeZoneMeta,
        timeZone.isAcceptableOrUnknown(data['time_zone']!, _timeZoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timeZoneMeta);
    }
    if (data.containsKey('effective_from')) {
      context.handle(
        _effectiveFromMeta,
        effectiveFrom.isAcceptableOrUnknown(
          data['effective_from']!,
          _effectiveFromMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_effectiveFromMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {itemId, version},
  ];
  @override
  ScheduleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduleRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      pattern: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pattern'],
      )!,
      lockedPattern: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}locked_pattern'],
      )!,
      times: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}times'],
      )!,
      intervalHours: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_hours'],
      ),
      daysOfWeek: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}days_of_week'],
      )!,
      everyNDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}every_n_days'],
      ),
      anchorDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}anchor_date'],
      ),
      asNeededMinIntervalHours: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}as_needed_min_interval_hours'],
      ),
      asNeededMaxPerDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}as_needed_max_per_day'],
      ),
      timeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone'],
      )!,
      effectiveFrom: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}effective_from'],
      )!,
    );
  }

  @override
  $SchedulesTable createAlias(String alias) {
    return $SchedulesTable(attachedDatabase, alias);
  }
}

class ScheduleRow extends DataClass implements Insertable<ScheduleRow> {
  final String id;
  final String itemId;
  final int version;
  final String pattern;
  final bool lockedPattern;
  final String times;
  final int? intervalHours;
  final String daysOfWeek;
  final int? everyNDays;
  final String? anchorDate;
  final double? asNeededMinIntervalHours;
  final int? asNeededMaxPerDay;
  final String timeZone;
  final DateTime effectiveFrom;
  const ScheduleRow({
    required this.id,
    required this.itemId,
    required this.version,
    required this.pattern,
    required this.lockedPattern,
    required this.times,
    this.intervalHours,
    required this.daysOfWeek,
    this.everyNDays,
    this.anchorDate,
    this.asNeededMinIntervalHours,
    this.asNeededMaxPerDay,
    required this.timeZone,
    required this.effectiveFrom,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<String>(itemId);
    map['version'] = Variable<int>(version);
    map['pattern'] = Variable<String>(pattern);
    map['locked_pattern'] = Variable<bool>(lockedPattern);
    map['times'] = Variable<String>(times);
    if (!nullToAbsent || intervalHours != null) {
      map['interval_hours'] = Variable<int>(intervalHours);
    }
    map['days_of_week'] = Variable<String>(daysOfWeek);
    if (!nullToAbsent || everyNDays != null) {
      map['every_n_days'] = Variable<int>(everyNDays);
    }
    if (!nullToAbsent || anchorDate != null) {
      map['anchor_date'] = Variable<String>(anchorDate);
    }
    if (!nullToAbsent || asNeededMinIntervalHours != null) {
      map['as_needed_min_interval_hours'] = Variable<double>(
        asNeededMinIntervalHours,
      );
    }
    if (!nullToAbsent || asNeededMaxPerDay != null) {
      map['as_needed_max_per_day'] = Variable<int>(asNeededMaxPerDay);
    }
    map['time_zone'] = Variable<String>(timeZone);
    map['effective_from'] = Variable<DateTime>(effectiveFrom);
    return map;
  }

  SchedulesCompanion toCompanion(bool nullToAbsent) {
    return SchedulesCompanion(
      id: Value(id),
      itemId: Value(itemId),
      version: Value(version),
      pattern: Value(pattern),
      lockedPattern: Value(lockedPattern),
      times: Value(times),
      intervalHours: intervalHours == null && nullToAbsent
          ? const Value.absent()
          : Value(intervalHours),
      daysOfWeek: Value(daysOfWeek),
      everyNDays: everyNDays == null && nullToAbsent
          ? const Value.absent()
          : Value(everyNDays),
      anchorDate: anchorDate == null && nullToAbsent
          ? const Value.absent()
          : Value(anchorDate),
      asNeededMinIntervalHours: asNeededMinIntervalHours == null && nullToAbsent
          ? const Value.absent()
          : Value(asNeededMinIntervalHours),
      asNeededMaxPerDay: asNeededMaxPerDay == null && nullToAbsent
          ? const Value.absent()
          : Value(asNeededMaxPerDay),
      timeZone: Value(timeZone),
      effectiveFrom: Value(effectiveFrom),
    );
  }

  factory ScheduleRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduleRow(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<String>(json['itemId']),
      version: serializer.fromJson<int>(json['version']),
      pattern: serializer.fromJson<String>(json['pattern']),
      lockedPattern: serializer.fromJson<bool>(json['lockedPattern']),
      times: serializer.fromJson<String>(json['times']),
      intervalHours: serializer.fromJson<int?>(json['intervalHours']),
      daysOfWeek: serializer.fromJson<String>(json['daysOfWeek']),
      everyNDays: serializer.fromJson<int?>(json['everyNDays']),
      anchorDate: serializer.fromJson<String?>(json['anchorDate']),
      asNeededMinIntervalHours: serializer.fromJson<double?>(
        json['asNeededMinIntervalHours'],
      ),
      asNeededMaxPerDay: serializer.fromJson<int?>(json['asNeededMaxPerDay']),
      timeZone: serializer.fromJson<String>(json['timeZone']),
      effectiveFrom: serializer.fromJson<DateTime>(json['effectiveFrom']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<String>(itemId),
      'version': serializer.toJson<int>(version),
      'pattern': serializer.toJson<String>(pattern),
      'lockedPattern': serializer.toJson<bool>(lockedPattern),
      'times': serializer.toJson<String>(times),
      'intervalHours': serializer.toJson<int?>(intervalHours),
      'daysOfWeek': serializer.toJson<String>(daysOfWeek),
      'everyNDays': serializer.toJson<int?>(everyNDays),
      'anchorDate': serializer.toJson<String?>(anchorDate),
      'asNeededMinIntervalHours': serializer.toJson<double?>(
        asNeededMinIntervalHours,
      ),
      'asNeededMaxPerDay': serializer.toJson<int?>(asNeededMaxPerDay),
      'timeZone': serializer.toJson<String>(timeZone),
      'effectiveFrom': serializer.toJson<DateTime>(effectiveFrom),
    };
  }

  ScheduleRow copyWith({
    String? id,
    String? itemId,
    int? version,
    String? pattern,
    bool? lockedPattern,
    String? times,
    Value<int?> intervalHours = const Value.absent(),
    String? daysOfWeek,
    Value<int?> everyNDays = const Value.absent(),
    Value<String?> anchorDate = const Value.absent(),
    Value<double?> asNeededMinIntervalHours = const Value.absent(),
    Value<int?> asNeededMaxPerDay = const Value.absent(),
    String? timeZone,
    DateTime? effectiveFrom,
  }) => ScheduleRow(
    id: id ?? this.id,
    itemId: itemId ?? this.itemId,
    version: version ?? this.version,
    pattern: pattern ?? this.pattern,
    lockedPattern: lockedPattern ?? this.lockedPattern,
    times: times ?? this.times,
    intervalHours: intervalHours.present
        ? intervalHours.value
        : this.intervalHours,
    daysOfWeek: daysOfWeek ?? this.daysOfWeek,
    everyNDays: everyNDays.present ? everyNDays.value : this.everyNDays,
    anchorDate: anchorDate.present ? anchorDate.value : this.anchorDate,
    asNeededMinIntervalHours: asNeededMinIntervalHours.present
        ? asNeededMinIntervalHours.value
        : this.asNeededMinIntervalHours,
    asNeededMaxPerDay: asNeededMaxPerDay.present
        ? asNeededMaxPerDay.value
        : this.asNeededMaxPerDay,
    timeZone: timeZone ?? this.timeZone,
    effectiveFrom: effectiveFrom ?? this.effectiveFrom,
  );
  ScheduleRow copyWithCompanion(SchedulesCompanion data) {
    return ScheduleRow(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      version: data.version.present ? data.version.value : this.version,
      pattern: data.pattern.present ? data.pattern.value : this.pattern,
      lockedPattern: data.lockedPattern.present
          ? data.lockedPattern.value
          : this.lockedPattern,
      times: data.times.present ? data.times.value : this.times,
      intervalHours: data.intervalHours.present
          ? data.intervalHours.value
          : this.intervalHours,
      daysOfWeek: data.daysOfWeek.present
          ? data.daysOfWeek.value
          : this.daysOfWeek,
      everyNDays: data.everyNDays.present
          ? data.everyNDays.value
          : this.everyNDays,
      anchorDate: data.anchorDate.present
          ? data.anchorDate.value
          : this.anchorDate,
      asNeededMinIntervalHours: data.asNeededMinIntervalHours.present
          ? data.asNeededMinIntervalHours.value
          : this.asNeededMinIntervalHours,
      asNeededMaxPerDay: data.asNeededMaxPerDay.present
          ? data.asNeededMaxPerDay.value
          : this.asNeededMaxPerDay,
      timeZone: data.timeZone.present ? data.timeZone.value : this.timeZone,
      effectiveFrom: data.effectiveFrom.present
          ? data.effectiveFrom.value
          : this.effectiveFrom,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduleRow(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('version: $version, ')
          ..write('pattern: $pattern, ')
          ..write('lockedPattern: $lockedPattern, ')
          ..write('times: $times, ')
          ..write('intervalHours: $intervalHours, ')
          ..write('daysOfWeek: $daysOfWeek, ')
          ..write('everyNDays: $everyNDays, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('asNeededMinIntervalHours: $asNeededMinIntervalHours, ')
          ..write('asNeededMaxPerDay: $asNeededMaxPerDay, ')
          ..write('timeZone: $timeZone, ')
          ..write('effectiveFrom: $effectiveFrom')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    itemId,
    version,
    pattern,
    lockedPattern,
    times,
    intervalHours,
    daysOfWeek,
    everyNDays,
    anchorDate,
    asNeededMinIntervalHours,
    asNeededMaxPerDay,
    timeZone,
    effectiveFrom,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduleRow &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.version == this.version &&
          other.pattern == this.pattern &&
          other.lockedPattern == this.lockedPattern &&
          other.times == this.times &&
          other.intervalHours == this.intervalHours &&
          other.daysOfWeek == this.daysOfWeek &&
          other.everyNDays == this.everyNDays &&
          other.anchorDate == this.anchorDate &&
          other.asNeededMinIntervalHours == this.asNeededMinIntervalHours &&
          other.asNeededMaxPerDay == this.asNeededMaxPerDay &&
          other.timeZone == this.timeZone &&
          other.effectiveFrom == this.effectiveFrom);
}

class SchedulesCompanion extends UpdateCompanion<ScheduleRow> {
  final Value<String> id;
  final Value<String> itemId;
  final Value<int> version;
  final Value<String> pattern;
  final Value<bool> lockedPattern;
  final Value<String> times;
  final Value<int?> intervalHours;
  final Value<String> daysOfWeek;
  final Value<int?> everyNDays;
  final Value<String?> anchorDate;
  final Value<double?> asNeededMinIntervalHours;
  final Value<int?> asNeededMaxPerDay;
  final Value<String> timeZone;
  final Value<DateTime> effectiveFrom;
  final Value<int> rowid;
  const SchedulesCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.version = const Value.absent(),
    this.pattern = const Value.absent(),
    this.lockedPattern = const Value.absent(),
    this.times = const Value.absent(),
    this.intervalHours = const Value.absent(),
    this.daysOfWeek = const Value.absent(),
    this.everyNDays = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.asNeededMinIntervalHours = const Value.absent(),
    this.asNeededMaxPerDay = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.effectiveFrom = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SchedulesCompanion.insert({
    required String id,
    required String itemId,
    required int version,
    required String pattern,
    required bool lockedPattern,
    required String times,
    this.intervalHours = const Value.absent(),
    this.daysOfWeek = const Value.absent(),
    this.everyNDays = const Value.absent(),
    this.anchorDate = const Value.absent(),
    this.asNeededMinIntervalHours = const Value.absent(),
    this.asNeededMaxPerDay = const Value.absent(),
    required String timeZone,
    required DateTime effectiveFrom,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       itemId = Value(itemId),
       version = Value(version),
       pattern = Value(pattern),
       lockedPattern = Value(lockedPattern),
       times = Value(times),
       timeZone = Value(timeZone),
       effectiveFrom = Value(effectiveFrom);
  static Insertable<ScheduleRow> custom({
    Expression<String>? id,
    Expression<String>? itemId,
    Expression<int>? version,
    Expression<String>? pattern,
    Expression<bool>? lockedPattern,
    Expression<String>? times,
    Expression<int>? intervalHours,
    Expression<String>? daysOfWeek,
    Expression<int>? everyNDays,
    Expression<String>? anchorDate,
    Expression<double>? asNeededMinIntervalHours,
    Expression<int>? asNeededMaxPerDay,
    Expression<String>? timeZone,
    Expression<DateTime>? effectiveFrom,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (version != null) 'version': version,
      if (pattern != null) 'pattern': pattern,
      if (lockedPattern != null) 'locked_pattern': lockedPattern,
      if (times != null) 'times': times,
      if (intervalHours != null) 'interval_hours': intervalHours,
      if (daysOfWeek != null) 'days_of_week': daysOfWeek,
      if (everyNDays != null) 'every_n_days': everyNDays,
      if (anchorDate != null) 'anchor_date': anchorDate,
      if (asNeededMinIntervalHours != null)
        'as_needed_min_interval_hours': asNeededMinIntervalHours,
      if (asNeededMaxPerDay != null) 'as_needed_max_per_day': asNeededMaxPerDay,
      if (timeZone != null) 'time_zone': timeZone,
      if (effectiveFrom != null) 'effective_from': effectiveFrom,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SchedulesCompanion copyWith({
    Value<String>? id,
    Value<String>? itemId,
    Value<int>? version,
    Value<String>? pattern,
    Value<bool>? lockedPattern,
    Value<String>? times,
    Value<int?>? intervalHours,
    Value<String>? daysOfWeek,
    Value<int?>? everyNDays,
    Value<String?>? anchorDate,
    Value<double?>? asNeededMinIntervalHours,
    Value<int?>? asNeededMaxPerDay,
    Value<String>? timeZone,
    Value<DateTime>? effectiveFrom,
    Value<int>? rowid,
  }) {
    return SchedulesCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      version: version ?? this.version,
      pattern: pattern ?? this.pattern,
      lockedPattern: lockedPattern ?? this.lockedPattern,
      times: times ?? this.times,
      intervalHours: intervalHours ?? this.intervalHours,
      daysOfWeek: daysOfWeek ?? this.daysOfWeek,
      everyNDays: everyNDays ?? this.everyNDays,
      anchorDate: anchorDate ?? this.anchorDate,
      asNeededMinIntervalHours:
          asNeededMinIntervalHours ?? this.asNeededMinIntervalHours,
      asNeededMaxPerDay: asNeededMaxPerDay ?? this.asNeededMaxPerDay,
      timeZone: timeZone ?? this.timeZone,
      effectiveFrom: effectiveFrom ?? this.effectiveFrom,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (pattern.present) {
      map['pattern'] = Variable<String>(pattern.value);
    }
    if (lockedPattern.present) {
      map['locked_pattern'] = Variable<bool>(lockedPattern.value);
    }
    if (times.present) {
      map['times'] = Variable<String>(times.value);
    }
    if (intervalHours.present) {
      map['interval_hours'] = Variable<int>(intervalHours.value);
    }
    if (daysOfWeek.present) {
      map['days_of_week'] = Variable<String>(daysOfWeek.value);
    }
    if (everyNDays.present) {
      map['every_n_days'] = Variable<int>(everyNDays.value);
    }
    if (anchorDate.present) {
      map['anchor_date'] = Variable<String>(anchorDate.value);
    }
    if (asNeededMinIntervalHours.present) {
      map['as_needed_min_interval_hours'] = Variable<double>(
        asNeededMinIntervalHours.value,
      );
    }
    if (asNeededMaxPerDay.present) {
      map['as_needed_max_per_day'] = Variable<int>(asNeededMaxPerDay.value);
    }
    if (timeZone.present) {
      map['time_zone'] = Variable<String>(timeZone.value);
    }
    if (effectiveFrom.present) {
      map['effective_from'] = Variable<DateTime>(effectiveFrom.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SchedulesCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('version: $version, ')
          ..write('pattern: $pattern, ')
          ..write('lockedPattern: $lockedPattern, ')
          ..write('times: $times, ')
          ..write('intervalHours: $intervalHours, ')
          ..write('daysOfWeek: $daysOfWeek, ')
          ..write('everyNDays: $everyNDays, ')
          ..write('anchorDate: $anchorDate, ')
          ..write('asNeededMinIntervalHours: $asNeededMinIntervalHours, ')
          ..write('asNeededMaxPerDay: $asNeededMaxPerDay, ')
          ..write('timeZone: $timeZone, ')
          ..write('effectiveFrom: $effectiveFrom, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DoseEventsTable extends DoseEvents
    with TableInfo<$DoseEventsTable, DoseEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DoseEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _slotKeyMeta = const VerificationMeta(
    'slotKey',
  );
  @override
  late final GeneratedColumn<String> slotKey = GeneratedColumn<String>(
    'slot_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES items (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _patientIdMeta = const VerificationMeta(
    'patientId',
  );
  @override
  late final GeneratedColumn<String> patientId = GeneratedColumn<String>(
    'patient_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    check: () => type.isIn(const [
      'taken',
      'unsure',
      'undone',
      'skipped_intentionally',
      'caregiver_recorded',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurredAtMeta = const VerificationMeta(
    'occurredAt',
  );
  @override
  late final GeneratedColumn<DateTime> occurredAt = GeneratedColumn<DateTime>(
    'occurred_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<DateTime> recordedAt = GeneratedColumn<DateTime>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _evidenceLevelMeta = const VerificationMeta(
    'evidenceLevel',
  );
  @override
  late final GeneratedColumn<String> evidenceLevel = GeneratedColumn<String>(
    'evidence_level',
    aliasedName,
    true,
    check: () => evidenceLevel.isIn(const [
      'observed',
      'manually_matched',
      'self_reported',
      'caregiver_recorded',
    ]),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verificationMeta = const VerificationMeta(
    'verification',
  );
  @override
  late final GeneratedColumn<String> verification = GeneratedColumn<String>(
    'verification',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 500),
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
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _undoesEventIdMeta = const VerificationMeta(
    'undoesEventId',
  );
  @override
  late final GeneratedColumn<String> undoesEventId = GeneratedColumn<String>(
    'undoes_event_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dose_events (id)',
    ),
  );
  static const VerificationMeta _confirmedEarlyMeta = const VerificationMeta(
    'confirmedEarly',
  );
  @override
  late final GeneratedColumn<bool> confirmedEarly = GeneratedColumn<bool>(
    'confirmed_early',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("confirmed_early" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    slotKey,
    itemId,
    patientId,
    type,
    occurredAt,
    recordedAt,
    deviceId,
    evidenceLevel,
    verification,
    note,
    createdBy,
    undoesEventId,
    confirmedEarly,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dose_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<DoseEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('slot_key')) {
      context.handle(
        _slotKeyMeta,
        slotKey.isAcceptableOrUnknown(data['slot_key']!, _slotKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_slotKeyMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(
        _itemIdMeta,
        itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta),
      );
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('patient_id')) {
      context.handle(
        _patientIdMeta,
        patientId.isAcceptableOrUnknown(data['patient_id']!, _patientIdMeta),
      );
    } else if (isInserting) {
      context.missing(_patientIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('occurred_at')) {
      context.handle(
        _occurredAtMeta,
        occurredAt.isAcceptableOrUnknown(data['occurred_at']!, _occurredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_occurredAtMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('evidence_level')) {
      context.handle(
        _evidenceLevelMeta,
        evidenceLevel.isAcceptableOrUnknown(
          data['evidence_level']!,
          _evidenceLevelMeta,
        ),
      );
    }
    if (data.containsKey('verification')) {
      context.handle(
        _verificationMeta,
        verification.isAcceptableOrUnknown(
          data['verification']!,
          _verificationMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('created_by')) {
      context.handle(
        _createdByMeta,
        createdBy.isAcceptableOrUnknown(data['created_by']!, _createdByMeta),
      );
    } else if (isInserting) {
      context.missing(_createdByMeta);
    }
    if (data.containsKey('undoes_event_id')) {
      context.handle(
        _undoesEventIdMeta,
        undoesEventId.isAcceptableOrUnknown(
          data['undoes_event_id']!,
          _undoesEventIdMeta,
        ),
      );
    }
    if (data.containsKey('confirmed_early')) {
      context.handle(
        _confirmedEarlyMeta,
        confirmedEarly.isAcceptableOrUnknown(
          data['confirmed_early']!,
          _confirmedEarlyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DoseEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DoseEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      slotKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}slot_key'],
      )!,
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      patientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}patient_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      occurredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}occurred_at'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}recorded_at'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      evidenceLevel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_level'],
      ),
      verification: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verification'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdBy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_by'],
      )!,
      undoesEventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}undoes_event_id'],
      ),
      confirmedEarly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}confirmed_early'],
      )!,
    );
  }

  @override
  $DoseEventsTable createAlias(String alias) {
    return $DoseEventsTable(attachedDatabase, alias);
  }
}

class DoseEventRow extends DataClass implements Insertable<DoseEventRow> {
  final String id;
  final String slotKey;
  final String itemId;
  final String patientId;
  final String type;
  final DateTime occurredAt;
  final DateTime recordedAt;
  final String deviceId;
  final String? evidenceLevel;
  final String verification;
  final String? note;
  final String createdBy;
  final String? undoesEventId;
  final bool confirmedEarly;
  const DoseEventRow({
    required this.id,
    required this.slotKey,
    required this.itemId,
    required this.patientId,
    required this.type,
    required this.occurredAt,
    required this.recordedAt,
    required this.deviceId,
    this.evidenceLevel,
    required this.verification,
    this.note,
    required this.createdBy,
    this.undoesEventId,
    required this.confirmedEarly,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['slot_key'] = Variable<String>(slotKey);
    map['item_id'] = Variable<String>(itemId);
    map['patient_id'] = Variable<String>(patientId);
    map['type'] = Variable<String>(type);
    map['occurred_at'] = Variable<DateTime>(occurredAt);
    map['recorded_at'] = Variable<DateTime>(recordedAt);
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || evidenceLevel != null) {
      map['evidence_level'] = Variable<String>(evidenceLevel);
    }
    map['verification'] = Variable<String>(verification);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_by'] = Variable<String>(createdBy);
    if (!nullToAbsent || undoesEventId != null) {
      map['undoes_event_id'] = Variable<String>(undoesEventId);
    }
    map['confirmed_early'] = Variable<bool>(confirmedEarly);
    return map;
  }

  DoseEventsCompanion toCompanion(bool nullToAbsent) {
    return DoseEventsCompanion(
      id: Value(id),
      slotKey: Value(slotKey),
      itemId: Value(itemId),
      patientId: Value(patientId),
      type: Value(type),
      occurredAt: Value(occurredAt),
      recordedAt: Value(recordedAt),
      deviceId: Value(deviceId),
      evidenceLevel: evidenceLevel == null && nullToAbsent
          ? const Value.absent()
          : Value(evidenceLevel),
      verification: Value(verification),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdBy: Value(createdBy),
      undoesEventId: undoesEventId == null && nullToAbsent
          ? const Value.absent()
          : Value(undoesEventId),
      confirmedEarly: Value(confirmedEarly),
    );
  }

  factory DoseEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DoseEventRow(
      id: serializer.fromJson<String>(json['id']),
      slotKey: serializer.fromJson<String>(json['slotKey']),
      itemId: serializer.fromJson<String>(json['itemId']),
      patientId: serializer.fromJson<String>(json['patientId']),
      type: serializer.fromJson<String>(json['type']),
      occurredAt: serializer.fromJson<DateTime>(json['occurredAt']),
      recordedAt: serializer.fromJson<DateTime>(json['recordedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      evidenceLevel: serializer.fromJson<String?>(json['evidenceLevel']),
      verification: serializer.fromJson<String>(json['verification']),
      note: serializer.fromJson<String?>(json['note']),
      createdBy: serializer.fromJson<String>(json['createdBy']),
      undoesEventId: serializer.fromJson<String?>(json['undoesEventId']),
      confirmedEarly: serializer.fromJson<bool>(json['confirmedEarly']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'slotKey': serializer.toJson<String>(slotKey),
      'itemId': serializer.toJson<String>(itemId),
      'patientId': serializer.toJson<String>(patientId),
      'type': serializer.toJson<String>(type),
      'occurredAt': serializer.toJson<DateTime>(occurredAt),
      'recordedAt': serializer.toJson<DateTime>(recordedAt),
      'deviceId': serializer.toJson<String>(deviceId),
      'evidenceLevel': serializer.toJson<String?>(evidenceLevel),
      'verification': serializer.toJson<String>(verification),
      'note': serializer.toJson<String?>(note),
      'createdBy': serializer.toJson<String>(createdBy),
      'undoesEventId': serializer.toJson<String?>(undoesEventId),
      'confirmedEarly': serializer.toJson<bool>(confirmedEarly),
    };
  }

  DoseEventRow copyWith({
    String? id,
    String? slotKey,
    String? itemId,
    String? patientId,
    String? type,
    DateTime? occurredAt,
    DateTime? recordedAt,
    String? deviceId,
    Value<String?> evidenceLevel = const Value.absent(),
    String? verification,
    Value<String?> note = const Value.absent(),
    String? createdBy,
    Value<String?> undoesEventId = const Value.absent(),
    bool? confirmedEarly,
  }) => DoseEventRow(
    id: id ?? this.id,
    slotKey: slotKey ?? this.slotKey,
    itemId: itemId ?? this.itemId,
    patientId: patientId ?? this.patientId,
    type: type ?? this.type,
    occurredAt: occurredAt ?? this.occurredAt,
    recordedAt: recordedAt ?? this.recordedAt,
    deviceId: deviceId ?? this.deviceId,
    evidenceLevel: evidenceLevel.present
        ? evidenceLevel.value
        : this.evidenceLevel,
    verification: verification ?? this.verification,
    note: note.present ? note.value : this.note,
    createdBy: createdBy ?? this.createdBy,
    undoesEventId: undoesEventId.present
        ? undoesEventId.value
        : this.undoesEventId,
    confirmedEarly: confirmedEarly ?? this.confirmedEarly,
  );
  DoseEventRow copyWithCompanion(DoseEventsCompanion data) {
    return DoseEventRow(
      id: data.id.present ? data.id.value : this.id,
      slotKey: data.slotKey.present ? data.slotKey.value : this.slotKey,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      patientId: data.patientId.present ? data.patientId.value : this.patientId,
      type: data.type.present ? data.type.value : this.type,
      occurredAt: data.occurredAt.present
          ? data.occurredAt.value
          : this.occurredAt,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      evidenceLevel: data.evidenceLevel.present
          ? data.evidenceLevel.value
          : this.evidenceLevel,
      verification: data.verification.present
          ? data.verification.value
          : this.verification,
      note: data.note.present ? data.note.value : this.note,
      createdBy: data.createdBy.present ? data.createdBy.value : this.createdBy,
      undoesEventId: data.undoesEventId.present
          ? data.undoesEventId.value
          : this.undoesEventId,
      confirmedEarly: data.confirmedEarly.present
          ? data.confirmedEarly.value
          : this.confirmedEarly,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DoseEventRow(')
          ..write('id: $id, ')
          ..write('slotKey: $slotKey, ')
          ..write('itemId: $itemId, ')
          ..write('patientId: $patientId, ')
          ..write('type: $type, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('evidenceLevel: $evidenceLevel, ')
          ..write('verification: $verification, ')
          ..write('note: $note, ')
          ..write('createdBy: $createdBy, ')
          ..write('undoesEventId: $undoesEventId, ')
          ..write('confirmedEarly: $confirmedEarly')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    slotKey,
    itemId,
    patientId,
    type,
    occurredAt,
    recordedAt,
    deviceId,
    evidenceLevel,
    verification,
    note,
    createdBy,
    undoesEventId,
    confirmedEarly,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DoseEventRow &&
          other.id == this.id &&
          other.slotKey == this.slotKey &&
          other.itemId == this.itemId &&
          other.patientId == this.patientId &&
          other.type == this.type &&
          other.occurredAt == this.occurredAt &&
          other.recordedAt == this.recordedAt &&
          other.deviceId == this.deviceId &&
          other.evidenceLevel == this.evidenceLevel &&
          other.verification == this.verification &&
          other.note == this.note &&
          other.createdBy == this.createdBy &&
          other.undoesEventId == this.undoesEventId &&
          other.confirmedEarly == this.confirmedEarly);
}

class DoseEventsCompanion extends UpdateCompanion<DoseEventRow> {
  final Value<String> id;
  final Value<String> slotKey;
  final Value<String> itemId;
  final Value<String> patientId;
  final Value<String> type;
  final Value<DateTime> occurredAt;
  final Value<DateTime> recordedAt;
  final Value<String> deviceId;
  final Value<String?> evidenceLevel;
  final Value<String> verification;
  final Value<String?> note;
  final Value<String> createdBy;
  final Value<String?> undoesEventId;
  final Value<bool> confirmedEarly;
  final Value<int> rowid;
  const DoseEventsCompanion({
    this.id = const Value.absent(),
    this.slotKey = const Value.absent(),
    this.itemId = const Value.absent(),
    this.patientId = const Value.absent(),
    this.type = const Value.absent(),
    this.occurredAt = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.evidenceLevel = const Value.absent(),
    this.verification = const Value.absent(),
    this.note = const Value.absent(),
    this.createdBy = const Value.absent(),
    this.undoesEventId = const Value.absent(),
    this.confirmedEarly = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DoseEventsCompanion.insert({
    required String id,
    required String slotKey,
    required String itemId,
    required String patientId,
    required String type,
    required DateTime occurredAt,
    required DateTime recordedAt,
    required String deviceId,
    this.evidenceLevel = const Value.absent(),
    this.verification = const Value.absent(),
    this.note = const Value.absent(),
    required String createdBy,
    this.undoesEventId = const Value.absent(),
    this.confirmedEarly = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       slotKey = Value(slotKey),
       itemId = Value(itemId),
       patientId = Value(patientId),
       type = Value(type),
       occurredAt = Value(occurredAt),
       recordedAt = Value(recordedAt),
       deviceId = Value(deviceId),
       createdBy = Value(createdBy);
  static Insertable<DoseEventRow> custom({
    Expression<String>? id,
    Expression<String>? slotKey,
    Expression<String>? itemId,
    Expression<String>? patientId,
    Expression<String>? type,
    Expression<DateTime>? occurredAt,
    Expression<DateTime>? recordedAt,
    Expression<String>? deviceId,
    Expression<String>? evidenceLevel,
    Expression<String>? verification,
    Expression<String>? note,
    Expression<String>? createdBy,
    Expression<String>? undoesEventId,
    Expression<bool>? confirmedEarly,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (slotKey != null) 'slot_key': slotKey,
      if (itemId != null) 'item_id': itemId,
      if (patientId != null) 'patient_id': patientId,
      if (type != null) 'type': type,
      if (occurredAt != null) 'occurred_at': occurredAt,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (evidenceLevel != null) 'evidence_level': evidenceLevel,
      if (verification != null) 'verification': verification,
      if (note != null) 'note': note,
      if (createdBy != null) 'created_by': createdBy,
      if (undoesEventId != null) 'undoes_event_id': undoesEventId,
      if (confirmedEarly != null) 'confirmed_early': confirmedEarly,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DoseEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? slotKey,
    Value<String>? itemId,
    Value<String>? patientId,
    Value<String>? type,
    Value<DateTime>? occurredAt,
    Value<DateTime>? recordedAt,
    Value<String>? deviceId,
    Value<String?>? evidenceLevel,
    Value<String>? verification,
    Value<String?>? note,
    Value<String>? createdBy,
    Value<String?>? undoesEventId,
    Value<bool>? confirmedEarly,
    Value<int>? rowid,
  }) {
    return DoseEventsCompanion(
      id: id ?? this.id,
      slotKey: slotKey ?? this.slotKey,
      itemId: itemId ?? this.itemId,
      patientId: patientId ?? this.patientId,
      type: type ?? this.type,
      occurredAt: occurredAt ?? this.occurredAt,
      recordedAt: recordedAt ?? this.recordedAt,
      deviceId: deviceId ?? this.deviceId,
      evidenceLevel: evidenceLevel ?? this.evidenceLevel,
      verification: verification ?? this.verification,
      note: note ?? this.note,
      createdBy: createdBy ?? this.createdBy,
      undoesEventId: undoesEventId ?? this.undoesEventId,
      confirmedEarly: confirmedEarly ?? this.confirmedEarly,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (slotKey.present) {
      map['slot_key'] = Variable<String>(slotKey.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (patientId.present) {
      map['patient_id'] = Variable<String>(patientId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (occurredAt.present) {
      map['occurred_at'] = Variable<DateTime>(occurredAt.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<DateTime>(recordedAt.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (evidenceLevel.present) {
      map['evidence_level'] = Variable<String>(evidenceLevel.value);
    }
    if (verification.present) {
      map['verification'] = Variable<String>(verification.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdBy.present) {
      map['created_by'] = Variable<String>(createdBy.value);
    }
    if (undoesEventId.present) {
      map['undoes_event_id'] = Variable<String>(undoesEventId.value);
    }
    if (confirmedEarly.present) {
      map['confirmed_early'] = Variable<bool>(confirmedEarly.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DoseEventsCompanion(')
          ..write('id: $id, ')
          ..write('slotKey: $slotKey, ')
          ..write('itemId: $itemId, ')
          ..write('patientId: $patientId, ')
          ..write('type: $type, ')
          ..write('occurredAt: $occurredAt, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('evidenceLevel: $evidenceLevel, ')
          ..write('verification: $verification, ')
          ..write('note: $note, ')
          ..write('createdBy: $createdBy, ')
          ..write('undoesEventId: $undoesEventId, ')
          ..write('confirmedEarly: $confirmedEarly, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ActiveTakesTable extends ActiveTakes
    with TableInfo<$ActiveTakesTable, ActiveTake> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActiveTakesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _slotKeyMeta = const VerificationMeta(
    'slotKey',
  );
  @override
  late final GeneratedColumn<String> slotKey = GeneratedColumn<String>(
    'slot_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dose_events (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [slotKey, eventId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'active_takes';
  @override
  VerificationContext validateIntegrity(
    Insertable<ActiveTake> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('slot_key')) {
      context.handle(
        _slotKeyMeta,
        slotKey.isAcceptableOrUnknown(data['slot_key']!, _slotKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_slotKeyMeta);
    }
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {slotKey};
  @override
  ActiveTake map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ActiveTake(
      slotKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}slot_key'],
      )!,
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
    );
  }

  @override
  $ActiveTakesTable createAlias(String alias) {
    return $ActiveTakesTable(attachedDatabase, alias);
  }
}

class ActiveTake extends DataClass implements Insertable<ActiveTake> {
  final String slotKey;
  final String eventId;
  const ActiveTake({required this.slotKey, required this.eventId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['slot_key'] = Variable<String>(slotKey);
    map['event_id'] = Variable<String>(eventId);
    return map;
  }

  ActiveTakesCompanion toCompanion(bool nullToAbsent) {
    return ActiveTakesCompanion(
      slotKey: Value(slotKey),
      eventId: Value(eventId),
    );
  }

  factory ActiveTake.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ActiveTake(
      slotKey: serializer.fromJson<String>(json['slotKey']),
      eventId: serializer.fromJson<String>(json['eventId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'slotKey': serializer.toJson<String>(slotKey),
      'eventId': serializer.toJson<String>(eventId),
    };
  }

  ActiveTake copyWith({String? slotKey, String? eventId}) => ActiveTake(
    slotKey: slotKey ?? this.slotKey,
    eventId: eventId ?? this.eventId,
  );
  ActiveTake copyWithCompanion(ActiveTakesCompanion data) {
    return ActiveTake(
      slotKey: data.slotKey.present ? data.slotKey.value : this.slotKey,
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ActiveTake(')
          ..write('slotKey: $slotKey, ')
          ..write('eventId: $eventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(slotKey, eventId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ActiveTake &&
          other.slotKey == this.slotKey &&
          other.eventId == this.eventId);
}

class ActiveTakesCompanion extends UpdateCompanion<ActiveTake> {
  final Value<String> slotKey;
  final Value<String> eventId;
  final Value<int> rowid;
  const ActiveTakesCompanion({
    this.slotKey = const Value.absent(),
    this.eventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ActiveTakesCompanion.insert({
    required String slotKey,
    required String eventId,
    this.rowid = const Value.absent(),
  }) : slotKey = Value(slotKey),
       eventId = Value(eventId);
  static Insertable<ActiveTake> custom({
    Expression<String>? slotKey,
    Expression<String>? eventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (slotKey != null) 'slot_key': slotKey,
      if (eventId != null) 'event_id': eventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ActiveTakesCompanion copyWith({
    Value<String>? slotKey,
    Value<String>? eventId,
    Value<int>? rowid,
  }) {
    return ActiveTakesCompanion(
      slotKey: slotKey ?? this.slotKey,
      eventId: eventId ?? this.eventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (slotKey.present) {
      map['slot_key'] = Variable<String>(slotKey.value);
    }
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActiveTakesCompanion(')
          ..write('slotKey: $slotKey, ')
          ..write('eventId: $eventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OutboxTable extends Outbox with TableInfo<$OutboxTable, OutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _eventIdMeta = const VerificationMeta(
    'eventId',
  );
  @override
  late final GeneratedColumn<String> eventId = GeneratedColumn<String>(
    'event_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dose_events (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [eventId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<OutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('event_id')) {
      context.handle(
        _eventIdMeta,
        eventId.isAcceptableOrUnknown(data['event_id']!, _eventIdMeta),
      );
    } else if (isInserting) {
      context.missing(_eventIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {eventId};
  @override
  OutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxData(
      eventId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_id'],
      )!,
    );
  }

  @override
  $OutboxTable createAlias(String alias) {
    return $OutboxTable(attachedDatabase, alias);
  }
}

class OutboxData extends DataClass implements Insertable<OutboxData> {
  final String eventId;
  const OutboxData({required this.eventId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['event_id'] = Variable<String>(eventId);
    return map;
  }

  OutboxCompanion toCompanion(bool nullToAbsent) {
    return OutboxCompanion(eventId: Value(eventId));
  }

  factory OutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxData(eventId: serializer.fromJson<String>(json['eventId']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'eventId': serializer.toJson<String>(eventId)};
  }

  OutboxData copyWith({String? eventId}) =>
      OutboxData(eventId: eventId ?? this.eventId);
  OutboxData copyWithCompanion(OutboxCompanion data) {
    return OutboxData(
      eventId: data.eventId.present ? data.eventId.value : this.eventId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxData(')
          ..write('eventId: $eventId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => eventId.hashCode;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxData && other.eventId == this.eventId);
}

class OutboxCompanion extends UpdateCompanion<OutboxData> {
  final Value<String> eventId;
  final Value<int> rowid;
  const OutboxCompanion({
    this.eventId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OutboxCompanion.insert({
    required String eventId,
    this.rowid = const Value.absent(),
  }) : eventId = Value(eventId);
  static Insertable<OutboxData> custom({
    Expression<String>? eventId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (eventId != null) 'event_id': eventId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OutboxCompanion copyWith({Value<String>? eventId, Value<int>? rowid}) {
    return OutboxCompanion(
      eventId: eventId ?? this.eventId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (eventId.present) {
      map['event_id'] = Variable<String>(eventId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OutboxCompanion(')
          ..write('eventId: $eventId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalSettingsTable extends LocalSettings
    with TableInfo<$LocalSettingsTable, LocalSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  $LocalSettingsTable createAlias(String alias) {
    return $LocalSettingsTable(attachedDatabase, alias);
  }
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

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $PersonsTable persons = $PersonsTable(this);
  late final $ItemsTable items = $ItemsTable(this);
  late final $SchedulesTable schedules = $SchedulesTable(this);
  late final $DoseEventsTable doseEvents = $DoseEventsTable(this);
  late final $ActiveTakesTable activeTakes = $ActiveTakesTable(this);
  late final $OutboxTable outbox = $OutboxTable(this);
  late final $LocalSettingsTable localSettings = $LocalSettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    persons,
    items,
    schedules,
    doseEvents,
    activeTakes,
    outbox,
    localSettings,
  ];
}

typedef $$PersonsTableCreateCompanionBuilder = PersonsCompanion Function({
  required String id,
  required String circleId,
  required String role,
  required String displayName,
  required String language,
  required String timeZone,
  Value<String?> authUserId,
  Value<String?> breakfastTime,
  Value<String?> lunchTime,
  Value<String?> dinnerTime,
  Value<String?> bedtime,
  required DateTime createdAt,
  Value<int> rowid,
});
typedef $$PersonsTableUpdateCompanionBuilder = PersonsCompanion Function({
  Value<String> id,
  Value<String> circleId,
  Value<String> role,
  Value<String> displayName,
  Value<String> language,
  Value<String> timeZone,
  Value<String?> authUserId,
  Value<String?> breakfastTime,
  Value<String?> lunchTime,
  Value<String?> dinnerTime,
  Value<String?> bedtime,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$PersonsTableReferences
    extends BaseReferences<_$AppDatabase, $PersonsTable, PersonRow> {
  $$PersonsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$ItemsTable, List<ItemRow>> _itemsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.items,
    aliasName: 'persons__id__items__patient_id',
  );

  $$ItemsTableProcessedTableManager get itemsRefs {
    final manager = $$ItemsTableTableManager(
      $_db,
      $_db.items,
    ).filter((f) => f.patientId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_itemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PersonsTableFilterComposer
    extends Composer<_$AppDatabase, $PersonsTable> {
  $$PersonsTableFilterComposer({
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

  ColumnFilters<String> get circleId => $composableBuilder(
    column: $table.circleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get authUserId => $composableBuilder(
    column: $table.authUserId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get breakfastTime => $composableBuilder(
    column: $table.breakfastTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lunchTime => $composableBuilder(
    column: $table.lunchTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dinnerTime => $composableBuilder(
    column: $table.dinnerTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bedtime => $composableBuilder(
    column: $table.bedtime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> itemsRefs(
    Expression<bool> Function($$ItemsTableFilterComposer f) f,
  ) {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.patientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PersonsTableOrderingComposer
    extends Composer<_$AppDatabase, $PersonsTable> {
  $$PersonsTableOrderingComposer({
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

  ColumnOrderings<String> get circleId => $composableBuilder(
    column: $table.circleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get language => $composableBuilder(
    column: $table.language,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get authUserId => $composableBuilder(
    column: $table.authUserId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get breakfastTime => $composableBuilder(
    column: $table.breakfastTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lunchTime => $composableBuilder(
    column: $table.lunchTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dinnerTime => $composableBuilder(
    column: $table.dinnerTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bedtime => $composableBuilder(
    column: $table.bedtime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PersonsTableAnnotationComposer
    extends Composer<_$AppDatabase, $PersonsTable> {
  $$PersonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get circleId =>
      $composableBuilder(column: $table.circleId, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get language =>
      $composableBuilder(column: $table.language, builder: (column) => column);

  GeneratedColumn<String> get timeZone =>
      $composableBuilder(column: $table.timeZone, builder: (column) => column);

  GeneratedColumn<String> get authUserId => $composableBuilder(
    column: $table.authUserId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get breakfastTime => $composableBuilder(
    column: $table.breakfastTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lunchTime =>
      $composableBuilder(column: $table.lunchTime, builder: (column) => column);

  GeneratedColumn<String> get dinnerTime => $composableBuilder(
    column: $table.dinnerTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bedtime =>
      $composableBuilder(column: $table.bedtime, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> itemsRefs<T extends Object>(
    Expression<T> Function($$ItemsTableAnnotationComposer a) f,
  ) {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.patientId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PersonsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PersonsTable,
          PersonRow,
          $$PersonsTableFilterComposer,
          $$PersonsTableOrderingComposer,
          $$PersonsTableAnnotationComposer,
          $$PersonsTableCreateCompanionBuilder,
          $$PersonsTableUpdateCompanionBuilder,
          (PersonRow, $$PersonsTableReferences),
          PersonRow,
          PrefetchHooks Function({bool itemsRefs})
        > {
  $$PersonsTableTableManager(_$AppDatabase db, $PersonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PersonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PersonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PersonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> circleId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String> language = const Value.absent(),
                Value<String> timeZone = const Value.absent(),
                Value<String?> authUserId = const Value.absent(),
                Value<String?> breakfastTime = const Value.absent(),
                Value<String?> lunchTime = const Value.absent(),
                Value<String?> dinnerTime = const Value.absent(),
                Value<String?> bedtime = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PersonsCompanion(
                id: id,
                circleId: circleId,
                role: role,
                displayName: displayName,
                language: language,
                timeZone: timeZone,
                authUserId: authUserId,
                breakfastTime: breakfastTime,
                lunchTime: lunchTime,
                dinnerTime: dinnerTime,
                bedtime: bedtime,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String circleId,
                required String role,
                required String displayName,
                required String language,
                required String timeZone,
                Value<String?> authUserId = const Value.absent(),
                Value<String?> breakfastTime = const Value.absent(),
                Value<String?> lunchTime = const Value.absent(),
                Value<String?> dinnerTime = const Value.absent(),
                Value<String?> bedtime = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PersonsCompanion.insert(
                id: id,
                circleId: circleId,
                role: role,
                displayName: displayName,
                language: language,
                timeZone: timeZone,
                authUserId: authUserId,
                breakfastTime: breakfastTime,
                lunchTime: lunchTime,
                dinnerTime: dinnerTime,
                bedtime: bedtime,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PersonsTable, PersonRow>(table),
                  $$PersonsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (itemsRefs) db.items],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (itemsRefs)
                    await $_getPrefetchedDataByColumns<
                      PersonRow,
                      $PersonsTable,
                      ItemRow,
                      $ItemsTable
                    >(
                      currentTable: table,
                      referencedTable: $$PersonsTableReferences._itemsRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$PersonsTableReferences(db, table, p0).itemsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'patient_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PersonsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PersonsTable,
      PersonRow,
      $$PersonsTableFilterComposer,
      $$PersonsTableOrderingComposer,
      $$PersonsTableAnnotationComposer,
      $$PersonsTableCreateCompanionBuilder,
      $$PersonsTableUpdateCompanionBuilder,
      (PersonRow, $$PersonsTableReferences),
      PersonRow,
      PrefetchHooks Function({bool itemsRefs})
    >;
typedef $$ItemsTableCreateCompanionBuilder = ItemsCompanion Function({
  required String id,
  required String circleId,
  required String patientId,
  required String kind,
  required String displayName,
  Value<String?> strengthText,
  Value<String?> strengthValue,
  Value<String?> strengthUnit,
  Value<String?> form,
  Value<String?> quantityPerDoseText,
  Value<String?> directionsText,
  Value<String?> din,
  Value<String> aliases,
  required String verificationMethod,
  Value<String> verificationParams,
  Value<DateTime?> verificationUpdatedAt,
  required String source,
  required String priority,
  Value<DateTime?> archivedAt,
  required DateTime createdAt,
  required String createdZone,
  Value<int> rowid,
});
typedef $$ItemsTableUpdateCompanionBuilder = ItemsCompanion Function({
  Value<String> id,
  Value<String> circleId,
  Value<String> patientId,
  Value<String> kind,
  Value<String> displayName,
  Value<String?> strengthText,
  Value<String?> strengthValue,
  Value<String?> strengthUnit,
  Value<String?> form,
  Value<String?> quantityPerDoseText,
  Value<String?> directionsText,
  Value<String?> din,
  Value<String> aliases,
  Value<String> verificationMethod,
  Value<String> verificationParams,
  Value<DateTime?> verificationUpdatedAt,
  Value<String> source,
  Value<String> priority,
  Value<DateTime?> archivedAt,
  Value<DateTime> createdAt,
  Value<String> createdZone,
  Value<int> rowid,
});

final class $$ItemsTableReferences
    extends BaseReferences<_$AppDatabase, $ItemsTable, ItemRow> {
  $$ItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PersonsTable _patientIdTable(_$AppDatabase db) =>
      db.persons.createAlias('items__patient_id__persons__id');

  $$PersonsTableProcessedTableManager get patientId {
    final $_column = $_itemColumn<String>('patient_id')!;

    final manager = $$PersonsTableTableManager(
      $_db,
      $_db.persons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_patientIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SchedulesTable, List<ScheduleRow>>
  _schedulesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.schedules,
    aliasName: 'items__id__schedules__item_id',
  );

  $$SchedulesTableProcessedTableManager get schedulesRefs {
    final manager = $$SchedulesTableTableManager(
      $_db,
      $_db.schedules,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_schedulesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DoseEventsTable, List<DoseEventRow>>
  _doseEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.doseEvents,
    aliasName: 'items__id__dose_events__item_id',
  );

  $$DoseEventsTableProcessedTableManager get doseEventsRefs {
    final manager = $$DoseEventsTableTableManager(
      $_db,
      $_db.doseEvents,
    ).filter((f) => f.itemId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_doseEventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ItemsTableFilterComposer extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableFilterComposer({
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

  ColumnFilters<String> get circleId => $composableBuilder(
    column: $table.circleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get strengthText => $composableBuilder(
    column: $table.strengthText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get strengthValue => $composableBuilder(
    column: $table.strengthValue,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get strengthUnit => $composableBuilder(
    column: $table.strengthUnit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get form => $composableBuilder(
    column: $table.form,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quantityPerDoseText => $composableBuilder(
    column: $table.quantityPerDoseText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get directionsText => $composableBuilder(
    column: $table.directionsText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get din => $composableBuilder(
    column: $table.din,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get aliases => $composableBuilder(
    column: $table.aliases,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verificationMethod => $composableBuilder(
    column: $table.verificationMethod,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verificationParams => $composableBuilder(
    column: $table.verificationParams,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get verificationUpdatedAt => $composableBuilder(
    column: $table.verificationUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdZone => $composableBuilder(
    column: $table.createdZone,
    builder: (column) => ColumnFilters(column),
  );

  $$PersonsTableFilterComposer get patientId {
    final $$PersonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.persons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonsTableFilterComposer(
            $db: $db,
            $table: $db.persons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> schedulesRefs(
    Expression<bool> Function($$SchedulesTableFilterComposer f) f,
  ) {
    final $$SchedulesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.schedules,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SchedulesTableFilterComposer(
            $db: $db,
            $table: $db.schedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> doseEventsRefs(
    Expression<bool> Function($$DoseEventsTableFilterComposer f) f,
  ) {
    final $$DoseEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableFilterComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableOrderingComposer({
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

  ColumnOrderings<String> get circleId => $composableBuilder(
    column: $table.circleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get strengthText => $composableBuilder(
    column: $table.strengthText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get strengthValue => $composableBuilder(
    column: $table.strengthValue,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get strengthUnit => $composableBuilder(
    column: $table.strengthUnit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get form => $composableBuilder(
    column: $table.form,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quantityPerDoseText => $composableBuilder(
    column: $table.quantityPerDoseText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directionsText => $composableBuilder(
    column: $table.directionsText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get din => $composableBuilder(
    column: $table.din,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get aliases => $composableBuilder(
    column: $table.aliases,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verificationMethod => $composableBuilder(
    column: $table.verificationMethod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verificationParams => $composableBuilder(
    column: $table.verificationParams,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get verificationUpdatedAt => $composableBuilder(
    column: $table.verificationUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdZone => $composableBuilder(
    column: $table.createdZone,
    builder: (column) => ColumnOrderings(column),
  );

  $$PersonsTableOrderingComposer get patientId {
    final $$PersonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.persons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonsTableOrderingComposer(
            $db: $db,
            $table: $db.persons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ItemsTable> {
  $$ItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get circleId =>
      $composableBuilder(column: $table.circleId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get strengthText => $composableBuilder(
    column: $table.strengthText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get strengthValue => $composableBuilder(
    column: $table.strengthValue,
    builder: (column) => column,
  );

  GeneratedColumn<String> get strengthUnit => $composableBuilder(
    column: $table.strengthUnit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get form =>
      $composableBuilder(column: $table.form, builder: (column) => column);

  GeneratedColumn<String> get quantityPerDoseText => $composableBuilder(
    column: $table.quantityPerDoseText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get directionsText => $composableBuilder(
    column: $table.directionsText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get din =>
      $composableBuilder(column: $table.din, builder: (column) => column);

  GeneratedColumn<String> get aliases =>
      $composableBuilder(column: $table.aliases, builder: (column) => column);

  GeneratedColumn<String> get verificationMethod => $composableBuilder(
    column: $table.verificationMethod,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verificationParams => $composableBuilder(
    column: $table.verificationParams,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get verificationUpdatedAt => $composableBuilder(
    column: $table.verificationUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<DateTime> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get createdZone => $composableBuilder(
    column: $table.createdZone,
    builder: (column) => column,
  );

  $$PersonsTableAnnotationComposer get patientId {
    final $$PersonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.patientId,
      referencedTable: $db.persons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PersonsTableAnnotationComposer(
            $db: $db,
            $table: $db.persons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> schedulesRefs<T extends Object>(
    Expression<T> Function($$SchedulesTableAnnotationComposer a) f,
  ) {
    final $$SchedulesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.schedules,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SchedulesTableAnnotationComposer(
            $db: $db,
            $table: $db.schedules,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> doseEventsRefs<T extends Object>(
    Expression<T> Function($$DoseEventsTableAnnotationComposer a) f,
  ) {
    final $$DoseEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.itemId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ItemsTable,
          ItemRow,
          $$ItemsTableFilterComposer,
          $$ItemsTableOrderingComposer,
          $$ItemsTableAnnotationComposer,
          $$ItemsTableCreateCompanionBuilder,
          $$ItemsTableUpdateCompanionBuilder,
          (ItemRow, $$ItemsTableReferences),
          ItemRow,
          PrefetchHooks Function({
            bool patientId,
            bool schedulesRefs,
            bool doseEventsRefs,
          })
        > {
  $$ItemsTableTableManager(_$AppDatabase db, $ItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> circleId = const Value.absent(),
                Value<String> patientId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> displayName = const Value.absent(),
                Value<String?> strengthText = const Value.absent(),
                Value<String?> strengthValue = const Value.absent(),
                Value<String?> strengthUnit = const Value.absent(),
                Value<String?> form = const Value.absent(),
                Value<String?> quantityPerDoseText = const Value.absent(),
                Value<String?> directionsText = const Value.absent(),
                Value<String?> din = const Value.absent(),
                Value<String> aliases = const Value.absent(),
                Value<String> verificationMethod = const Value.absent(),
                Value<String> verificationParams = const Value.absent(),
                Value<DateTime?> verificationUpdatedAt = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> priority = const Value.absent(),
                Value<DateTime?> archivedAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String> createdZone = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ItemsCompanion(
                id: id,
                circleId: circleId,
                patientId: patientId,
                kind: kind,
                displayName: displayName,
                strengthText: strengthText,
                strengthValue: strengthValue,
                strengthUnit: strengthUnit,
                form: form,
                quantityPerDoseText: quantityPerDoseText,
                directionsText: directionsText,
                din: din,
                aliases: aliases,
                verificationMethod: verificationMethod,
                verificationParams: verificationParams,
                verificationUpdatedAt: verificationUpdatedAt,
                source: source,
                priority: priority,
                archivedAt: archivedAt,
                createdAt: createdAt,
                createdZone: createdZone,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String circleId,
                required String patientId,
                required String kind,
                required String displayName,
                Value<String?> strengthText = const Value.absent(),
                Value<String?> strengthValue = const Value.absent(),
                Value<String?> strengthUnit = const Value.absent(),
                Value<String?> form = const Value.absent(),
                Value<String?> quantityPerDoseText = const Value.absent(),
                Value<String?> directionsText = const Value.absent(),
                Value<String?> din = const Value.absent(),
                Value<String> aliases = const Value.absent(),
                required String verificationMethod,
                Value<String> verificationParams = const Value.absent(),
                Value<DateTime?> verificationUpdatedAt = const Value.absent(),
                required String source,
                required String priority,
                Value<DateTime?> archivedAt = const Value.absent(),
                required DateTime createdAt,
                required String createdZone,
                Value<int> rowid = const Value.absent(),
              }) => ItemsCompanion.insert(
                id: id,
                circleId: circleId,
                patientId: patientId,
                kind: kind,
                displayName: displayName,
                strengthText: strengthText,
                strengthValue: strengthValue,
                strengthUnit: strengthUnit,
                form: form,
                quantityPerDoseText: quantityPerDoseText,
                directionsText: directionsText,
                din: din,
                aliases: aliases,
                verificationMethod: verificationMethod,
                verificationParams: verificationParams,
                verificationUpdatedAt: verificationUpdatedAt,
                source: source,
                priority: priority,
                archivedAt: archivedAt,
                createdAt: createdAt,
                createdZone: createdZone,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ItemsTable, ItemRow>(table),
                  $$ItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                patientId = false,
                schedulesRefs = false,
                doseEventsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (schedulesRefs) db.schedules,
                    if (doseEventsRefs) db.doseEvents,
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
                        if (patientId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.patientId,
                            referencedTable: $$ItemsTableReferences
                                ._patientIdTable(db),
                            referencedColumn: $$ItemsTableReferences
                                ._patientIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (schedulesRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          $ItemsTable,
                          ScheduleRow,
                          $SchedulesTable
                        >(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences
                              ._schedulesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).schedulesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                      if (doseEventsRefs)
                        await $_getPrefetchedDataByColumns<
                          ItemRow,
                          $ItemsTable,
                          DoseEventRow,
                          $DoseEventsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ItemsTableReferences
                              ._doseEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).doseEventsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'item_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ItemsTable,
      ItemRow,
      $$ItemsTableFilterComposer,
      $$ItemsTableOrderingComposer,
      $$ItemsTableAnnotationComposer,
      $$ItemsTableCreateCompanionBuilder,
      $$ItemsTableUpdateCompanionBuilder,
      (ItemRow, $$ItemsTableReferences),
      ItemRow,
      PrefetchHooks Function({
        bool patientId,
        bool schedulesRefs,
        bool doseEventsRefs,
      })
    >;
typedef $$SchedulesTableCreateCompanionBuilder = SchedulesCompanion Function({
  required String id,
  required String itemId,
  required int version,
  required String pattern,
  required bool lockedPattern,
  required String times,
  Value<int?> intervalHours,
  Value<String> daysOfWeek,
  Value<int?> everyNDays,
  Value<String?> anchorDate,
  Value<double?> asNeededMinIntervalHours,
  Value<int?> asNeededMaxPerDay,
  required String timeZone,
  required DateTime effectiveFrom,
  Value<int> rowid,
});
typedef $$SchedulesTableUpdateCompanionBuilder = SchedulesCompanion Function({
  Value<String> id,
  Value<String> itemId,
  Value<int> version,
  Value<String> pattern,
  Value<bool> lockedPattern,
  Value<String> times,
  Value<int?> intervalHours,
  Value<String> daysOfWeek,
  Value<int?> everyNDays,
  Value<String?> anchorDate,
  Value<double?> asNeededMinIntervalHours,
  Value<int?> asNeededMaxPerDay,
  Value<String> timeZone,
  Value<DateTime> effectiveFrom,
  Value<int> rowid,
});

final class $$SchedulesTableReferences
    extends BaseReferences<_$AppDatabase, $SchedulesTable, ScheduleRow> {
  $$SchedulesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _itemIdTable(_$AppDatabase db) =>
      db.items.createAlias('schedules__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $$ItemsTableTableManager(
      $_db,
      $_db.items,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SchedulesTableFilterComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableFilterComposer({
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

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lockedPattern => $composableBuilder(
    column: $table.lockedPattern,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalHours => $composableBuilder(
    column: $table.intervalHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get daysOfWeek => $composableBuilder(
    column: $table.daysOfWeek,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get everyNDays => $composableBuilder(
    column: $table.everyNDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get asNeededMinIntervalHours => $composableBuilder(
    column: $table.asNeededMinIntervalHours,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get asNeededMaxPerDay => $composableBuilder(
    column: $table.asNeededMaxPerDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnFilters(column),
  );

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SchedulesTableOrderingComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableOrderingComposer({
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

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pattern => $composableBuilder(
    column: $table.pattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lockedPattern => $composableBuilder(
    column: $table.lockedPattern,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get times => $composableBuilder(
    column: $table.times,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalHours => $composableBuilder(
    column: $table.intervalHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get daysOfWeek => $composableBuilder(
    column: $table.daysOfWeek,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get everyNDays => $composableBuilder(
    column: $table.everyNDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get asNeededMinIntervalHours => $composableBuilder(
    column: $table.asNeededMinIntervalHours,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get asNeededMaxPerDay => $composableBuilder(
    column: $table.asNeededMaxPerDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => ColumnOrderings(column),
  );

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SchedulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SchedulesTable> {
  $$SchedulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get pattern =>
      $composableBuilder(column: $table.pattern, builder: (column) => column);

  GeneratedColumn<bool> get lockedPattern => $composableBuilder(
    column: $table.lockedPattern,
    builder: (column) => column,
  );

  GeneratedColumn<String> get times =>
      $composableBuilder(column: $table.times, builder: (column) => column);

  GeneratedColumn<int> get intervalHours => $composableBuilder(
    column: $table.intervalHours,
    builder: (column) => column,
  );

  GeneratedColumn<String> get daysOfWeek => $composableBuilder(
    column: $table.daysOfWeek,
    builder: (column) => column,
  );

  GeneratedColumn<int> get everyNDays => $composableBuilder(
    column: $table.everyNDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get anchorDate => $composableBuilder(
    column: $table.anchorDate,
    builder: (column) => column,
  );

  GeneratedColumn<double> get asNeededMinIntervalHours => $composableBuilder(
    column: $table.asNeededMinIntervalHours,
    builder: (column) => column,
  );

  GeneratedColumn<int> get asNeededMaxPerDay => $composableBuilder(
    column: $table.asNeededMaxPerDay,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timeZone =>
      $composableBuilder(column: $table.timeZone, builder: (column) => column);

  GeneratedColumn<DateTime> get effectiveFrom => $composableBuilder(
    column: $table.effectiveFrom,
    builder: (column) => column,
  );

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SchedulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SchedulesTable,
          ScheduleRow,
          $$SchedulesTableFilterComposer,
          $$SchedulesTableOrderingComposer,
          $$SchedulesTableAnnotationComposer,
          $$SchedulesTableCreateCompanionBuilder,
          $$SchedulesTableUpdateCompanionBuilder,
          (ScheduleRow, $$SchedulesTableReferences),
          ScheduleRow,
          PrefetchHooks Function({bool itemId})
        > {
  $$SchedulesTableTableManager(_$AppDatabase db, $SchedulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SchedulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SchedulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SchedulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> pattern = const Value.absent(),
                Value<bool> lockedPattern = const Value.absent(),
                Value<String> times = const Value.absent(),
                Value<int?> intervalHours = const Value.absent(),
                Value<String> daysOfWeek = const Value.absent(),
                Value<int?> everyNDays = const Value.absent(),
                Value<String?> anchorDate = const Value.absent(),
                Value<double?> asNeededMinIntervalHours = const Value.absent(),
                Value<int?> asNeededMaxPerDay = const Value.absent(),
                Value<String> timeZone = const Value.absent(),
                Value<DateTime> effectiveFrom = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion(
                id: id,
                itemId: itemId,
                version: version,
                pattern: pattern,
                lockedPattern: lockedPattern,
                times: times,
                intervalHours: intervalHours,
                daysOfWeek: daysOfWeek,
                everyNDays: everyNDays,
                anchorDate: anchorDate,
                asNeededMinIntervalHours: asNeededMinIntervalHours,
                asNeededMaxPerDay: asNeededMaxPerDay,
                timeZone: timeZone,
                effectiveFrom: effectiveFrom,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String itemId,
                required int version,
                required String pattern,
                required bool lockedPattern,
                required String times,
                Value<int?> intervalHours = const Value.absent(),
                Value<String> daysOfWeek = const Value.absent(),
                Value<int?> everyNDays = const Value.absent(),
                Value<String?> anchorDate = const Value.absent(),
                Value<double?> asNeededMinIntervalHours = const Value.absent(),
                Value<int?> asNeededMaxPerDay = const Value.absent(),
                required String timeZone,
                required DateTime effectiveFrom,
                Value<int> rowid = const Value.absent(),
              }) => SchedulesCompanion.insert(
                id: id,
                itemId: itemId,
                version: version,
                pattern: pattern,
                lockedPattern: lockedPattern,
                times: times,
                intervalHours: intervalHours,
                daysOfWeek: daysOfWeek,
                everyNDays: everyNDays,
                anchorDate: anchorDate,
                asNeededMinIntervalHours: asNeededMinIntervalHours,
                asNeededMaxPerDay: asNeededMaxPerDay,
                timeZone: timeZone,
                effectiveFrom: effectiveFrom,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SchedulesTable, ScheduleRow>(table),
                  $$SchedulesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({itemId = false}) {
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
                    if (itemId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.itemId,
                        referencedTable: $$SchedulesTableReferences
                            ._itemIdTable(db),
                        referencedColumn: $$SchedulesTableReferences
                            ._itemIdTable(db)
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

typedef $$SchedulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SchedulesTable,
      ScheduleRow,
      $$SchedulesTableFilterComposer,
      $$SchedulesTableOrderingComposer,
      $$SchedulesTableAnnotationComposer,
      $$SchedulesTableCreateCompanionBuilder,
      $$SchedulesTableUpdateCompanionBuilder,
      (ScheduleRow, $$SchedulesTableReferences),
      ScheduleRow,
      PrefetchHooks Function({bool itemId})
    >;
typedef $$DoseEventsTableCreateCompanionBuilder = DoseEventsCompanion Function({
  required String id,
  required String slotKey,
  required String itemId,
  required String patientId,
  required String type,
  required DateTime occurredAt,
  required DateTime recordedAt,
  required String deviceId,
  Value<String?> evidenceLevel,
  Value<String> verification,
  Value<String?> note,
  required String createdBy,
  Value<String?> undoesEventId,
  Value<bool> confirmedEarly,
  Value<int> rowid,
});
typedef $$DoseEventsTableUpdateCompanionBuilder = DoseEventsCompanion Function({
  Value<String> id,
  Value<String> slotKey,
  Value<String> itemId,
  Value<String> patientId,
  Value<String> type,
  Value<DateTime> occurredAt,
  Value<DateTime> recordedAt,
  Value<String> deviceId,
  Value<String?> evidenceLevel,
  Value<String> verification,
  Value<String?> note,
  Value<String> createdBy,
  Value<String?> undoesEventId,
  Value<bool> confirmedEarly,
  Value<int> rowid,
});

final class $$DoseEventsTableReferences
    extends BaseReferences<_$AppDatabase, $DoseEventsTable, DoseEventRow> {
  $$DoseEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ItemsTable _itemIdTable(_$AppDatabase db) =>
      db.items.createAlias('dose_events__item_id__items__id');

  $$ItemsTableProcessedTableManager get itemId {
    final $_column = $_itemColumn<String>('item_id')!;

    final manager = $$ItemsTableTableManager(
      $_db,
      $_db.items,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_itemIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DoseEventsTable _undoesEventIdTable(_$AppDatabase db) => db.doseEvents
      .createAlias('dose_events__undoes_event_id__dose_events__id');

  $$DoseEventsTableProcessedTableManager? get undoesEventId {
    final $_column = $_itemColumn<String>('undoes_event_id');
    if ($_column == null) return null;
    final manager = $$DoseEventsTableTableManager(
      $_db,
      $_db.doseEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_undoesEventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ActiveTakesTable, List<ActiveTake>>
  _activeTakesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.activeTakes,
    aliasName: 'dose_events__id__active_takes__event_id',
  );

  $$ActiveTakesTableProcessedTableManager get activeTakesRefs {
    final manager = $$ActiveTakesTableTableManager(
      $_db,
      $_db.activeTakes,
    ).filter((f) => f.eventId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_activeTakesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$OutboxTable, List<OutboxData>> _outboxRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.outbox,
    aliasName: 'dose_events__id__outbox__event_id',
  );

  $$OutboxTableProcessedTableManager get outboxRefs {
    final manager = $$OutboxTableTableManager(
      $_db,
      $_db.outbox,
    ).filter((f) => f.eventId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_outboxRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DoseEventsTableFilterComposer
    extends Composer<_$AppDatabase, $DoseEventsTable> {
  $$DoseEventsTableFilterComposer({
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

  ColumnFilters<String> get slotKey => $composableBuilder(
    column: $table.slotKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceLevel => $composableBuilder(
    column: $table.evidenceLevel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verification => $composableBuilder(
    column: $table.verification,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get confirmedEarly => $composableBuilder(
    column: $table.confirmedEarly,
    builder: (column) => ColumnFilters(column),
  );

  $$ItemsTableFilterComposer get itemId {
    final $$ItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableFilterComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DoseEventsTableFilterComposer get undoesEventId {
    final $$DoseEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.undoesEventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableFilterComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> activeTakesRefs(
    Expression<bool> Function($$ActiveTakesTableFilterComposer f) f,
  ) {
    final $$ActiveTakesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeTakes,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActiveTakesTableFilterComposer(
            $db: $db,
            $table: $db.activeTakes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> outboxRefs(
    Expression<bool> Function($$OutboxTableFilterComposer f) f,
  ) {
    final $$OutboxTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outbox,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutboxTableFilterComposer(
            $db: $db,
            $table: $db.outbox,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DoseEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $DoseEventsTable> {
  $$DoseEventsTableOrderingComposer({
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

  ColumnOrderings<String> get slotKey => $composableBuilder(
    column: $table.slotKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get patientId => $composableBuilder(
    column: $table.patientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceLevel => $composableBuilder(
    column: $table.evidenceLevel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verification => $composableBuilder(
    column: $table.verification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdBy => $composableBuilder(
    column: $table.createdBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get confirmedEarly => $composableBuilder(
    column: $table.confirmedEarly,
    builder: (column) => ColumnOrderings(column),
  );

  $$ItemsTableOrderingComposer get itemId {
    final $$ItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableOrderingComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DoseEventsTableOrderingComposer get undoesEventId {
    final $$DoseEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.undoesEventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableOrderingComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DoseEventsTable> {
  $$DoseEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get slotKey =>
      $composableBuilder(column: $table.slotKey, builder: (column) => column);

  GeneratedColumn<String> get patientId =>
      $composableBuilder(column: $table.patientId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<DateTime> get occurredAt => $composableBuilder(
    column: $table.occurredAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get evidenceLevel => $composableBuilder(
    column: $table.evidenceLevel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get verification => $composableBuilder(
    column: $table.verification,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get createdBy =>
      $composableBuilder(column: $table.createdBy, builder: (column) => column);

  GeneratedColumn<bool> get confirmedEarly => $composableBuilder(
    column: $table.confirmedEarly,
    builder: (column) => column,
  );

  $$ItemsTableAnnotationComposer get itemId {
    final $$ItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.itemId,
      referencedTable: $db.items,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.items,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DoseEventsTableAnnotationComposer get undoesEventId {
    final $$DoseEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.undoesEventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> activeTakesRefs<T extends Object>(
    Expression<T> Function($$ActiveTakesTableAnnotationComposer a) f,
  ) {
    final $$ActiveTakesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.activeTakes,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ActiveTakesTableAnnotationComposer(
            $db: $db,
            $table: $db.activeTakes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> outboxRefs<T extends Object>(
    Expression<T> Function($$OutboxTableAnnotationComposer a) f,
  ) {
    final $$OutboxTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.outbox,
      getReferencedColumn: (t) => t.eventId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$OutboxTableAnnotationComposer(
            $db: $db,
            $table: $db.outbox,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DoseEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DoseEventsTable,
          DoseEventRow,
          $$DoseEventsTableFilterComposer,
          $$DoseEventsTableOrderingComposer,
          $$DoseEventsTableAnnotationComposer,
          $$DoseEventsTableCreateCompanionBuilder,
          $$DoseEventsTableUpdateCompanionBuilder,
          (DoseEventRow, $$DoseEventsTableReferences),
          DoseEventRow,
          PrefetchHooks Function({
            bool itemId,
            bool undoesEventId,
            bool activeTakesRefs,
            bool outboxRefs,
          })
        > {
  $$DoseEventsTableTableManager(_$AppDatabase db, $DoseEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DoseEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DoseEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DoseEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> slotKey = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<String> patientId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<DateTime> occurredAt = const Value.absent(),
                Value<DateTime> recordedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> evidenceLevel = const Value.absent(),
                Value<String> verification = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<String> createdBy = const Value.absent(),
                Value<String?> undoesEventId = const Value.absent(),
                Value<bool> confirmedEarly = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DoseEventsCompanion(
                id: id,
                slotKey: slotKey,
                itemId: itemId,
                patientId: patientId,
                type: type,
                occurredAt: occurredAt,
                recordedAt: recordedAt,
                deviceId: deviceId,
                evidenceLevel: evidenceLevel,
                verification: verification,
                note: note,
                createdBy: createdBy,
                undoesEventId: undoesEventId,
                confirmedEarly: confirmedEarly,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String slotKey,
                required String itemId,
                required String patientId,
                required String type,
                required DateTime occurredAt,
                required DateTime recordedAt,
                required String deviceId,
                Value<String?> evidenceLevel = const Value.absent(),
                Value<String> verification = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required String createdBy,
                Value<String?> undoesEventId = const Value.absent(),
                Value<bool> confirmedEarly = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DoseEventsCompanion.insert(
                id: id,
                slotKey: slotKey,
                itemId: itemId,
                patientId: patientId,
                type: type,
                occurredAt: occurredAt,
                recordedAt: recordedAt,
                deviceId: deviceId,
                evidenceLevel: evidenceLevel,
                verification: verification,
                note: note,
                createdBy: createdBy,
                undoesEventId: undoesEventId,
                confirmedEarly: confirmedEarly,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DoseEventsTable, DoseEventRow>(table),
                  $$DoseEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                itemId = false,
                undoesEventId = false,
                activeTakesRefs = false,
                outboxRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (activeTakesRefs) db.activeTakes,
                    if (outboxRefs) db.outbox,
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
                        if (itemId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.itemId,
                            referencedTable: $$DoseEventsTableReferences
                                ._itemIdTable(db),
                            referencedColumn: $$DoseEventsTableReferences
                                ._itemIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (undoesEventId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.undoesEventId,
                            referencedTable: $$DoseEventsTableReferences
                                ._undoesEventIdTable(db),
                            referencedColumn: $$DoseEventsTableReferences
                                ._undoesEventIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (activeTakesRefs)
                        await $_getPrefetchedDataByColumns<
                          DoseEventRow,
                          $DoseEventsTable,
                          ActiveTake,
                          $ActiveTakesTable
                        >(
                          currentTable: table,
                          referencedTable: $$DoseEventsTableReferences
                              ._activeTakesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DoseEventsTableReferences(
                                db,
                                table,
                                p0,
                              ).activeTakesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'event_id',
                          typedResults: items,
                        ),
                      if (outboxRefs)
                        await $_getPrefetchedDataByColumns<
                          DoseEventRow,
                          $DoseEventsTable,
                          OutboxData,
                          $OutboxTable
                        >(
                          currentTable: table,
                          referencedTable: $$DoseEventsTableReferences
                              ._outboxRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$DoseEventsTableReferences(
                                db,
                                table,
                                p0,
                              ).outboxRefs,
                          currentColumn: 'id',
                          referencedColumn: 'event_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$DoseEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DoseEventsTable,
      DoseEventRow,
      $$DoseEventsTableFilterComposer,
      $$DoseEventsTableOrderingComposer,
      $$DoseEventsTableAnnotationComposer,
      $$DoseEventsTableCreateCompanionBuilder,
      $$DoseEventsTableUpdateCompanionBuilder,
      (DoseEventRow, $$DoseEventsTableReferences),
      DoseEventRow,
      PrefetchHooks Function({
        bool itemId,
        bool undoesEventId,
        bool activeTakesRefs,
        bool outboxRefs,
      })
    >;
typedef $$ActiveTakesTableCreateCompanionBuilder =
    ActiveTakesCompanion Function({
      required String slotKey,
      required String eventId,
      Value<int> rowid,
    });
typedef $$ActiveTakesTableUpdateCompanionBuilder =
    ActiveTakesCompanion Function({
      Value<String> slotKey,
      Value<String> eventId,
      Value<int> rowid,
    });

final class $$ActiveTakesTableReferences
    extends BaseReferences<_$AppDatabase, $ActiveTakesTable, ActiveTake> {
  $$ActiveTakesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DoseEventsTable _eventIdTable(_$AppDatabase db) =>
      db.doseEvents.createAlias('active_takes__event_id__dose_events__id');

  $$DoseEventsTableProcessedTableManager get eventId {
    final $_column = $_itemColumn<String>('event_id')!;

    final manager = $$DoseEventsTableTableManager(
      $_db,
      $_db.doseEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_eventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ActiveTakesTableFilterComposer
    extends Composer<_$AppDatabase, $ActiveTakesTable> {
  $$ActiveTakesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get slotKey => $composableBuilder(
    column: $table.slotKey,
    builder: (column) => ColumnFilters(column),
  );

  $$DoseEventsTableFilterComposer get eventId {
    final $$DoseEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableFilterComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActiveTakesTableOrderingComposer
    extends Composer<_$AppDatabase, $ActiveTakesTable> {
  $$ActiveTakesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get slotKey => $composableBuilder(
    column: $table.slotKey,
    builder: (column) => ColumnOrderings(column),
  );

  $$DoseEventsTableOrderingComposer get eventId {
    final $$DoseEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableOrderingComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActiveTakesTableAnnotationComposer
    extends Composer<_$AppDatabase, $ActiveTakesTable> {
  $$ActiveTakesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get slotKey =>
      $composableBuilder(column: $table.slotKey, builder: (column) => column);

  $$DoseEventsTableAnnotationComposer get eventId {
    final $$DoseEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ActiveTakesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ActiveTakesTable,
          ActiveTake,
          $$ActiveTakesTableFilterComposer,
          $$ActiveTakesTableOrderingComposer,
          $$ActiveTakesTableAnnotationComposer,
          $$ActiveTakesTableCreateCompanionBuilder,
          $$ActiveTakesTableUpdateCompanionBuilder,
          (ActiveTake, $$ActiveTakesTableReferences),
          ActiveTake,
          PrefetchHooks Function({bool eventId})
        > {
  $$ActiveTakesTableTableManager(_$AppDatabase db, $ActiveTakesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActiveTakesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActiveTakesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActiveTakesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> slotKey = const Value.absent(),
                Value<String> eventId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ActiveTakesCompanion(
                slotKey: slotKey,
                eventId: eventId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String slotKey,
                required String eventId,
                Value<int> rowid = const Value.absent(),
              }) => ActiveTakesCompanion.insert(
                slotKey: slotKey,
                eventId: eventId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActiveTakesTable, ActiveTake>(table),
                  $$ActiveTakesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventId = false}) {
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
                    if (eventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.eventId,
                        referencedTable: $$ActiveTakesTableReferences
                            ._eventIdTable(db),
                        referencedColumn: $$ActiveTakesTableReferences
                            ._eventIdTable(db)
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

typedef $$ActiveTakesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ActiveTakesTable,
      ActiveTake,
      $$ActiveTakesTableFilterComposer,
      $$ActiveTakesTableOrderingComposer,
      $$ActiveTakesTableAnnotationComposer,
      $$ActiveTakesTableCreateCompanionBuilder,
      $$ActiveTakesTableUpdateCompanionBuilder,
      (ActiveTake, $$ActiveTakesTableReferences),
      ActiveTake,
      PrefetchHooks Function({bool eventId})
    >;
typedef $$OutboxTableCreateCompanionBuilder = OutboxCompanion Function({
  required String eventId,
  Value<int> rowid,
});
typedef $$OutboxTableUpdateCompanionBuilder = OutboxCompanion Function({
  Value<String> eventId,
  Value<int> rowid,
});

final class $$OutboxTableReferences
    extends BaseReferences<_$AppDatabase, $OutboxTable, OutboxData> {
  $$OutboxTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DoseEventsTable _eventIdTable(_$AppDatabase db) =>
      db.doseEvents.createAlias('outbox__event_id__dose_events__id');

  $$DoseEventsTableProcessedTableManager get eventId {
    final $_column = $_itemColumn<String>('event_id')!;

    final manager = $$DoseEventsTableTableManager(
      $_db,
      $_db.doseEvents,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_eventIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$OutboxTableFilterComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$DoseEventsTableFilterComposer get eventId {
    final $$DoseEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableFilterComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$DoseEventsTableOrderingComposer get eventId {
    final $$DoseEventsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableOrderingComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $OutboxTable> {
  $$OutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  $$DoseEventsTableAnnotationComposer get eventId {
    final $$DoseEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.eventId,
      referencedTable: $db.doseEvents,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.doseEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$OutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OutboxTable,
          OutboxData,
          $$OutboxTableFilterComposer,
          $$OutboxTableOrderingComposer,
          $$OutboxTableAnnotationComposer,
          $$OutboxTableCreateCompanionBuilder,
          $$OutboxTableUpdateCompanionBuilder,
          (OutboxData, $$OutboxTableReferences),
          OutboxData,
          PrefetchHooks Function({bool eventId})
        > {
  $$OutboxTableTableManager(_$AppDatabase db, $OutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> eventId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => OutboxCompanion(eventId: eventId, rowid: rowid),
          createCompanionCallback: ({
            required String eventId,
            Value<int> rowid = const Value.absent(),
          }) => OutboxCompanion.insert(eventId: eventId, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$OutboxTable, OutboxData>(table),
                  $$OutboxTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({eventId = false}) {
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
                    if (eventId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.eventId,
                        referencedTable: $$OutboxTableReferences._eventIdTable(
                          db,
                        ),
                        referencedColumn: $$OutboxTableReferences
                            ._eventIdTable(db)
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

typedef $$OutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OutboxTable,
      OutboxData,
      $$OutboxTableFilterComposer,
      $$OutboxTableOrderingComposer,
      $$OutboxTableAnnotationComposer,
      $$OutboxTableCreateCompanionBuilder,
      $$OutboxTableUpdateCompanionBuilder,
      (OutboxData, $$OutboxTableReferences),
      OutboxData,
      PrefetchHooks Function({bool eventId})
    >;
typedef $$LocalSettingsTableCreateCompanionBuilder =
    LocalSettingsCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$LocalSettingsTableUpdateCompanionBuilder =
    LocalSettingsCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$LocalSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableFilterComposer({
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

class $$LocalSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableOrderingComposer({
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

class $$LocalSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocalSettingsTable> {
  $$LocalSettingsTableAnnotationComposer({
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

class $$LocalSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocalSettingsTable,
          LocalSetting,
          $$LocalSettingsTableFilterComposer,
          $$LocalSettingsTableOrderingComposer,
          $$LocalSettingsTableAnnotationComposer,
          $$LocalSettingsTableCreateCompanionBuilder,
          $$LocalSettingsTableUpdateCompanionBuilder,
          (
            LocalSetting,
            BaseReferences<_$AppDatabase, $LocalSettingsTable, LocalSetting>,
          ),
          LocalSetting,
          PrefetchHooks Function()
        > {
  $$LocalSettingsTableTableManager(_$AppDatabase db, $LocalSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalSettingsTableAnnotationComposer($db: db, $table: table),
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
                  e.readTable<$LocalSettingsTable, LocalSetting>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $LocalSettingsTable,
                    LocalSetting
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LocalSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocalSettingsTable,
      LocalSetting,
      $$LocalSettingsTableFilterComposer,
      $$LocalSettingsTableOrderingComposer,
      $$LocalSettingsTableAnnotationComposer,
      $$LocalSettingsTableCreateCompanionBuilder,
      $$LocalSettingsTableUpdateCompanionBuilder,
      (
        LocalSetting,
        BaseReferences<_$AppDatabase, $LocalSettingsTable, LocalSetting>,
      ),
      LocalSetting,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$PersonsTableTableManager get persons =>
      $$PersonsTableTableManager(_db, _db.persons);
  $$ItemsTableTableManager get items =>
      $$ItemsTableTableManager(_db, _db.items);
  $$SchedulesTableTableManager get schedules =>
      $$SchedulesTableTableManager(_db, _db.schedules);
  $$DoseEventsTableTableManager get doseEvents =>
      $$DoseEventsTableTableManager(_db, _db.doseEvents);
  $$ActiveTakesTableTableManager get activeTakes =>
      $$ActiveTakesTableTableManager(_db, _db.activeTakes);
  $$OutboxTableTableManager get outbox =>
      $$OutboxTableTableManager(_db, _db.outbox);
  $$LocalSettingsTableTableManager get localSettings =>
      $$LocalSettingsTableTableManager(_db, _db.localSettings);
}
