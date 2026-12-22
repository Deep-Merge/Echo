// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ProfilesTable extends Profiles with TableInfo<$ProfilesTable, Profile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _goalMeta = const VerificationMeta('goal');
  @override
  late final GeneratedColumn<String> goal = GeneratedColumn<String>(
    'goal',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('meetings'),
  );
  static const VerificationMeta _dailyMinutesMeta = const VerificationMeta(
    'dailyMinutes',
  );
  @override
  late final GeneratedColumn<int> dailyMinutes = GeneratedColumn<int>(
    'daily_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(15),
  );
  static const VerificationMeta _retentionPolicyMeta = const VerificationMeta(
    'retentionPolicy',
  );
  @override
  late final GeneratedColumn<String> retentionPolicy = GeneratedColumn<String>(
    'retention_policy',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('all_takes'),
  );
  static const VerificationMeta _baselineHzMeta = const VerificationMeta(
    'baselineHz',
  );
  @override
  late final GeneratedColumn<double> baselineHz = GeneratedColumn<double>(
    'baseline_hz',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baselineMeasuredAtMeta =
      const VerificationMeta('baselineMeasuredAt');
  @override
  late final GeneratedColumn<DateTime> baselineMeasuredAt =
      GeneratedColumn<DateTime>(
        'baseline_measured_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _inputDeviceIdMeta = const VerificationMeta(
    'inputDeviceId',
  );
  @override
  late final GeneratedColumn<String> inputDeviceId = GeneratedColumn<String>(
    'input_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outputDeviceIdMeta = const VerificationMeta(
    'outputDeviceId',
  );
  @override
  late final GeneratedColumn<String> outputDeviceId = GeneratedColumn<String>(
    'output_device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latencyUsMeta = const VerificationMeta(
    'latencyUs',
  );
  @override
  late final GeneratedColumn<int> latencyUs = GeneratedColumn<int>(
    'latency_us',
    aliasedName,
    true,
    type: DriftSqlType.int,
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
    goal,
    dailyMinutes,
    retentionPolicy,
    baselineHz,
    baselineMeasuredAt,
    inputDeviceId,
    outputDeviceId,
    latencyUs,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<Profile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('goal')) {
      context.handle(
        _goalMeta,
        goal.isAcceptableOrUnknown(data['goal']!, _goalMeta),
      );
    }
    if (data.containsKey('daily_minutes')) {
      context.handle(
        _dailyMinutesMeta,
        dailyMinutes.isAcceptableOrUnknown(
          data['daily_minutes']!,
          _dailyMinutesMeta,
        ),
      );
    }
    if (data.containsKey('retention_policy')) {
      context.handle(
        _retentionPolicyMeta,
        retentionPolicy.isAcceptableOrUnknown(
          data['retention_policy']!,
          _retentionPolicyMeta,
        ),
      );
    }
    if (data.containsKey('baseline_hz')) {
      context.handle(
        _baselineHzMeta,
        baselineHz.isAcceptableOrUnknown(data['baseline_hz']!, _baselineHzMeta),
      );
    }
    if (data.containsKey('baseline_measured_at')) {
      context.handle(
        _baselineMeasuredAtMeta,
        baselineMeasuredAt.isAcceptableOrUnknown(
          data['baseline_measured_at']!,
          _baselineMeasuredAtMeta,
        ),
      );
    }
    if (data.containsKey('input_device_id')) {
      context.handle(
        _inputDeviceIdMeta,
        inputDeviceId.isAcceptableOrUnknown(
          data['input_device_id']!,
          _inputDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('output_device_id')) {
      context.handle(
        _outputDeviceIdMeta,
        outputDeviceId.isAcceptableOrUnknown(
          data['output_device_id']!,
          _outputDeviceIdMeta,
        ),
      );
    }
    if (data.containsKey('latency_us')) {
      context.handle(
        _latencyUsMeta,
        latencyUs.isAcceptableOrUnknown(data['latency_us']!, _latencyUsMeta),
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
  Profile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Profile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      goal: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal'],
      )!,
      dailyMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_minutes'],
      )!,
      retentionPolicy: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}retention_policy'],
      )!,
      baselineHz: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}baseline_hz'],
      ),
      baselineMeasuredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}baseline_measured_at'],
      ),
      inputDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}input_device_id'],
      ),
      outputDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}output_device_id'],
      ),
      latencyUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}latency_us'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $ProfilesTable createAlias(String alias) {
    return $ProfilesTable(attachedDatabase, alias);
  }
}

class Profile extends DataClass implements Insertable<Profile> {
  final String id;
  final String goal;
  final int dailyMinutes;
  final String retentionPolicy;

  /// Learner pitch baseline from calibration (robust median, Hz).
  final double? baselineHz;
  final DateTime? baselineMeasuredAt;
  final String? inputDeviceId;
  final String? outputDeviceId;
  final int? latencyUs;
  final DateTime createdAt;
  const Profile({
    required this.id,
    required this.goal,
    required this.dailyMinutes,
    required this.retentionPolicy,
    this.baselineHz,
    this.baselineMeasuredAt,
    this.inputDeviceId,
    this.outputDeviceId,
    this.latencyUs,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['goal'] = Variable<String>(goal);
    map['daily_minutes'] = Variable<int>(dailyMinutes);
    map['retention_policy'] = Variable<String>(retentionPolicy);
    if (!nullToAbsent || baselineHz != null) {
      map['baseline_hz'] = Variable<double>(baselineHz);
    }
    if (!nullToAbsent || baselineMeasuredAt != null) {
      map['baseline_measured_at'] = Variable<DateTime>(baselineMeasuredAt);
    }
    if (!nullToAbsent || inputDeviceId != null) {
      map['input_device_id'] = Variable<String>(inputDeviceId);
    }
    if (!nullToAbsent || outputDeviceId != null) {
      map['output_device_id'] = Variable<String>(outputDeviceId);
    }
    if (!nullToAbsent || latencyUs != null) {
      map['latency_us'] = Variable<int>(latencyUs);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  ProfilesCompanion toCompanion(bool nullToAbsent) {
    return ProfilesCompanion(
      id: Value(id),
      goal: Value(goal),
      dailyMinutes: Value(dailyMinutes),
      retentionPolicy: Value(retentionPolicy),
      baselineHz: baselineHz == null && nullToAbsent
          ? const Value.absent()
          : Value(baselineHz),
      baselineMeasuredAt: baselineMeasuredAt == null && nullToAbsent
          ? const Value.absent()
          : Value(baselineMeasuredAt),
      inputDeviceId: inputDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(inputDeviceId),
      outputDeviceId: outputDeviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(outputDeviceId),
      latencyUs: latencyUs == null && nullToAbsent
          ? const Value.absent()
          : Value(latencyUs),
      createdAt: Value(createdAt),
    );
  }

  factory Profile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Profile(
      id: serializer.fromJson<String>(json['id']),
      goal: serializer.fromJson<String>(json['goal']),
      dailyMinutes: serializer.fromJson<int>(json['dailyMinutes']),
      retentionPolicy: serializer.fromJson<String>(json['retentionPolicy']),
      baselineHz: serializer.fromJson<double?>(json['baselineHz']),
      baselineMeasuredAt: serializer.fromJson<DateTime?>(
        json['baselineMeasuredAt'],
      ),
      inputDeviceId: serializer.fromJson<String?>(json['inputDeviceId']),
      outputDeviceId: serializer.fromJson<String?>(json['outputDeviceId']),
      latencyUs: serializer.fromJson<int?>(json['latencyUs']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'goal': serializer.toJson<String>(goal),
      'dailyMinutes': serializer.toJson<int>(dailyMinutes),
      'retentionPolicy': serializer.toJson<String>(retentionPolicy),
      'baselineHz': serializer.toJson<double?>(baselineHz),
      'baselineMeasuredAt': serializer.toJson<DateTime?>(baselineMeasuredAt),
      'inputDeviceId': serializer.toJson<String?>(inputDeviceId),
      'outputDeviceId': serializer.toJson<String?>(outputDeviceId),
      'latencyUs': serializer.toJson<int?>(latencyUs),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Profile copyWith({
    String? id,
    String? goal,
    int? dailyMinutes,
    String? retentionPolicy,
    Value<double?> baselineHz = const Value.absent(),
    Value<DateTime?> baselineMeasuredAt = const Value.absent(),
    Value<String?> inputDeviceId = const Value.absent(),
    Value<String?> outputDeviceId = const Value.absent(),
    Value<int?> latencyUs = const Value.absent(),
    DateTime? createdAt,
  }) => Profile(
    id: id ?? this.id,
    goal: goal ?? this.goal,
    dailyMinutes: dailyMinutes ?? this.dailyMinutes,
    retentionPolicy: retentionPolicy ?? this.retentionPolicy,
    baselineHz: baselineHz.present ? baselineHz.value : this.baselineHz,
    baselineMeasuredAt: baselineMeasuredAt.present
        ? baselineMeasuredAt.value
        : this.baselineMeasuredAt,
    inputDeviceId: inputDeviceId.present
        ? inputDeviceId.value
        : this.inputDeviceId,
    outputDeviceId: outputDeviceId.present
        ? outputDeviceId.value
        : this.outputDeviceId,
    latencyUs: latencyUs.present ? latencyUs.value : this.latencyUs,
    createdAt: createdAt ?? this.createdAt,
  );
  Profile copyWithCompanion(ProfilesCompanion data) {
    return Profile(
      id: data.id.present ? data.id.value : this.id,
      goal: data.goal.present ? data.goal.value : this.goal,
      dailyMinutes: data.dailyMinutes.present
          ? data.dailyMinutes.value
          : this.dailyMinutes,
      retentionPolicy: data.retentionPolicy.present
          ? data.retentionPolicy.value
          : this.retentionPolicy,
      baselineHz: data.baselineHz.present
          ? data.baselineHz.value
          : this.baselineHz,
      baselineMeasuredAt: data.baselineMeasuredAt.present
          ? data.baselineMeasuredAt.value
          : this.baselineMeasuredAt,
      inputDeviceId: data.inputDeviceId.present
          ? data.inputDeviceId.value
          : this.inputDeviceId,
      outputDeviceId: data.outputDeviceId.present
          ? data.outputDeviceId.value
          : this.outputDeviceId,
      latencyUs: data.latencyUs.present ? data.latencyUs.value : this.latencyUs,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Profile(')
          ..write('id: $id, ')
          ..write('goal: $goal, ')
          ..write('dailyMinutes: $dailyMinutes, ')
          ..write('retentionPolicy: $retentionPolicy, ')
          ..write('baselineHz: $baselineHz, ')
          ..write('baselineMeasuredAt: $baselineMeasuredAt, ')
          ..write('inputDeviceId: $inputDeviceId, ')
          ..write('outputDeviceId: $outputDeviceId, ')
          ..write('latencyUs: $latencyUs, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    goal,
    dailyMinutes,
    retentionPolicy,
    baselineHz,
    baselineMeasuredAt,
    inputDeviceId,
    outputDeviceId,
    latencyUs,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Profile &&
          other.id == this.id &&
          other.goal == this.goal &&
          other.dailyMinutes == this.dailyMinutes &&
          other.retentionPolicy == this.retentionPolicy &&
          other.baselineHz == this.baselineHz &&
          other.baselineMeasuredAt == this.baselineMeasuredAt &&
          other.inputDeviceId == this.inputDeviceId &&
          other.outputDeviceId == this.outputDeviceId &&
          other.latencyUs == this.latencyUs &&
          other.createdAt == this.createdAt);
}

class ProfilesCompanion extends UpdateCompanion<Profile> {
  final Value<String> id;
  final Value<String> goal;
  final Value<int> dailyMinutes;
  final Value<String> retentionPolicy;
  final Value<double?> baselineHz;
  final Value<DateTime?> baselineMeasuredAt;
  final Value<String?> inputDeviceId;
  final Value<String?> outputDeviceId;
  final Value<int?> latencyUs;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const ProfilesCompanion({
    this.id = const Value.absent(),
    this.goal = const Value.absent(),
    this.dailyMinutes = const Value.absent(),
    this.retentionPolicy = const Value.absent(),
    this.baselineHz = const Value.absent(),
    this.baselineMeasuredAt = const Value.absent(),
    this.inputDeviceId = const Value.absent(),
    this.outputDeviceId = const Value.absent(),
    this.latencyUs = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProfilesCompanion.insert({
    required String id,
    this.goal = const Value.absent(),
    this.dailyMinutes = const Value.absent(),
    this.retentionPolicy = const Value.absent(),
    this.baselineHz = const Value.absent(),
    this.baselineMeasuredAt = const Value.absent(),
    this.inputDeviceId = const Value.absent(),
    this.outputDeviceId = const Value.absent(),
    this.latencyUs = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       createdAt = Value(createdAt);
  static Insertable<Profile> custom({
    Expression<String>? id,
    Expression<String>? goal,
    Expression<int>? dailyMinutes,
    Expression<String>? retentionPolicy,
    Expression<double>? baselineHz,
    Expression<DateTime>? baselineMeasuredAt,
    Expression<String>? inputDeviceId,
    Expression<String>? outputDeviceId,
    Expression<int>? latencyUs,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (goal != null) 'goal': goal,
      if (dailyMinutes != null) 'daily_minutes': dailyMinutes,
      if (retentionPolicy != null) 'retention_policy': retentionPolicy,
      if (baselineHz != null) 'baseline_hz': baselineHz,
      if (baselineMeasuredAt != null)
        'baseline_measured_at': baselineMeasuredAt,
      if (inputDeviceId != null) 'input_device_id': inputDeviceId,
      if (outputDeviceId != null) 'output_device_id': outputDeviceId,
      if (latencyUs != null) 'latency_us': latencyUs,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProfilesCompanion copyWith({
    Value<String>? id,
    Value<String>? goal,
    Value<int>? dailyMinutes,
    Value<String>? retentionPolicy,
    Value<double?>? baselineHz,
    Value<DateTime?>? baselineMeasuredAt,
    Value<String?>? inputDeviceId,
    Value<String?>? outputDeviceId,
    Value<int?>? latencyUs,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return ProfilesCompanion(
      id: id ?? this.id,
      goal: goal ?? this.goal,
      dailyMinutes: dailyMinutes ?? this.dailyMinutes,
      retentionPolicy: retentionPolicy ?? this.retentionPolicy,
      baselineHz: baselineHz ?? this.baselineHz,
      baselineMeasuredAt: baselineMeasuredAt ?? this.baselineMeasuredAt,
      inputDeviceId: inputDeviceId ?? this.inputDeviceId,
      outputDeviceId: outputDeviceId ?? this.outputDeviceId,
      latencyUs: latencyUs ?? this.latencyUs,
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
    if (goal.present) {
      map['goal'] = Variable<String>(goal.value);
    }
    if (dailyMinutes.present) {
      map['daily_minutes'] = Variable<int>(dailyMinutes.value);
    }
    if (retentionPolicy.present) {
      map['retention_policy'] = Variable<String>(retentionPolicy.value);
    }
    if (baselineHz.present) {
      map['baseline_hz'] = Variable<double>(baselineHz.value);
    }
    if (baselineMeasuredAt.present) {
      map['baseline_measured_at'] = Variable<DateTime>(
        baselineMeasuredAt.value,
      );
    }
    if (inputDeviceId.present) {
      map['input_device_id'] = Variable<String>(inputDeviceId.value);
    }
    if (outputDeviceId.present) {
      map['output_device_id'] = Variable<String>(outputDeviceId.value);
    }
    if (latencyUs.present) {
      map['latency_us'] = Variable<int>(latencyUs.value);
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
    return (StringBuffer('ProfilesCompanion(')
          ..write('id: $id, ')
          ..write('goal: $goal, ')
          ..write('dailyMinutes: $dailyMinutes, ')
          ..write('retentionPolicy: $retentionPolicy, ')
          ..write('baselineHz: $baselineHz, ')
          ..write('baselineMeasuredAt: $baselineMeasuredAt, ')
          ..write('inputDeviceId: $inputDeviceId, ')
          ..write('outputDeviceId: $outputDeviceId, ')
          ..write('latencyUs: $latencyUs, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LessonsTable extends Lessons with TableInfo<$LessonsTable, Lesson> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LessonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sourceTypeMeta = const VerificationMeta(
    'sourceType',
  );
  @override
  late final GeneratedColumn<String> sourceType = GeneratedColumn<String>(
    'source_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _coverPathMeta = const VerificationMeta(
    'coverPath',
  );
  @override
  late final GeneratedColumn<String> coverPath = GeneratedColumn<String>(
    'cover_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _activeRevisionIdMeta = const VerificationMeta(
    'activeRevisionId',
  );
  @override
  late final GeneratedColumn<String> activeRevisionId = GeneratedColumn<String>(
    'active_revision_id',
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
    defaultValue: const Constant('preparing'),
  );
  static const VerificationMeta _favoriteMeta = const VerificationMeta(
    'favorite',
  );
  @override
  late final GeneratedColumn<bool> favorite = GeneratedColumn<bool>(
    'favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastPositionJsonMeta = const VerificationMeta(
    'lastPositionJson',
  );
  @override
  late final GeneratedColumn<String> lastPositionJson = GeneratedColumn<String>(
    'last_position_json',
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
  static const VerificationMeta _lastOpenedAtMeta = const VerificationMeta(
    'lastOpenedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastOpenedAt = GeneratedColumn<DateTime>(
    'last_opened_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    sourceType,
    tagsJson,
    coverPath,
    activeRevisionId,
    status,
    favorite,
    lastPositionJson,
    createdAt,
    lastOpenedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'lessons';
  @override
  VerificationContext validateIntegrity(
    Insertable<Lesson> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('source_type')) {
      context.handle(
        _sourceTypeMeta,
        sourceType.isAcceptableOrUnknown(data['source_type']!, _sourceTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_sourceTypeMeta);
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('cover_path')) {
      context.handle(
        _coverPathMeta,
        coverPath.isAcceptableOrUnknown(data['cover_path']!, _coverPathMeta),
      );
    }
    if (data.containsKey('active_revision_id')) {
      context.handle(
        _activeRevisionIdMeta,
        activeRevisionId.isAcceptableOrUnknown(
          data['active_revision_id']!,
          _activeRevisionIdMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('favorite')) {
      context.handle(
        _favoriteMeta,
        favorite.isAcceptableOrUnknown(data['favorite']!, _favoriteMeta),
      );
    }
    if (data.containsKey('last_position_json')) {
      context.handle(
        _lastPositionJsonMeta,
        lastPositionJson.isAcceptableOrUnknown(
          data['last_position_json']!,
          _lastPositionJsonMeta,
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
    if (data.containsKey('last_opened_at')) {
      context.handle(
        _lastOpenedAtMeta,
        lastOpenedAt.isAcceptableOrUnknown(
          data['last_opened_at']!,
          _lastOpenedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Lesson map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Lesson(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      sourceType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_type'],
      )!,
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      coverPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_path'],
      ),
      activeRevisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}active_revision_id'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      favorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}favorite'],
      )!,
      lastPositionJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_position_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      lastOpenedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_opened_at'],
      ),
    );
  }

  @override
  $LessonsTable createAlias(String alias) {
    return $LessonsTable(attachedDatabase, alias);
  }
}

class Lesson extends DataClass implements Insertable<Lesson> {
  final String id;
  final String title;

  /// audio | video | script | microphone | pack | starter | group (a
  /// sentence group's practice lesson, made from saved sentences)
  final String sourceType;
  final String tagsJson;
  final String? coverPath;
  final String? activeRevisionId;

  /// preparing | needs_review | ready | failed | archived
  final String status;
  final bool favorite;
  final String? lastPositionJson;
  final DateTime createdAt;
  final DateTime? lastOpenedAt;
  const Lesson({
    required this.id,
    required this.title,
    required this.sourceType,
    required this.tagsJson,
    this.coverPath,
    this.activeRevisionId,
    required this.status,
    required this.favorite,
    this.lastPositionJson,
    required this.createdAt,
    this.lastOpenedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['source_type'] = Variable<String>(sourceType);
    map['tags_json'] = Variable<String>(tagsJson);
    if (!nullToAbsent || coverPath != null) {
      map['cover_path'] = Variable<String>(coverPath);
    }
    if (!nullToAbsent || activeRevisionId != null) {
      map['active_revision_id'] = Variable<String>(activeRevisionId);
    }
    map['status'] = Variable<String>(status);
    map['favorite'] = Variable<bool>(favorite);
    if (!nullToAbsent || lastPositionJson != null) {
      map['last_position_json'] = Variable<String>(lastPositionJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || lastOpenedAt != null) {
      map['last_opened_at'] = Variable<DateTime>(lastOpenedAt);
    }
    return map;
  }

  LessonsCompanion toCompanion(bool nullToAbsent) {
    return LessonsCompanion(
      id: Value(id),
      title: Value(title),
      sourceType: Value(sourceType),
      tagsJson: Value(tagsJson),
      coverPath: coverPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverPath),
      activeRevisionId: activeRevisionId == null && nullToAbsent
          ? const Value.absent()
          : Value(activeRevisionId),
      status: Value(status),
      favorite: Value(favorite),
      lastPositionJson: lastPositionJson == null && nullToAbsent
          ? const Value.absent()
          : Value(lastPositionJson),
      createdAt: Value(createdAt),
      lastOpenedAt: lastOpenedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedAt),
    );
  }

  factory Lesson.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Lesson(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      sourceType: serializer.fromJson<String>(json['sourceType']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      coverPath: serializer.fromJson<String?>(json['coverPath']),
      activeRevisionId: serializer.fromJson<String?>(json['activeRevisionId']),
      status: serializer.fromJson<String>(json['status']),
      favorite: serializer.fromJson<bool>(json['favorite']),
      lastPositionJson: serializer.fromJson<String?>(json['lastPositionJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      lastOpenedAt: serializer.fromJson<DateTime?>(json['lastOpenedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'sourceType': serializer.toJson<String>(sourceType),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'coverPath': serializer.toJson<String?>(coverPath),
      'activeRevisionId': serializer.toJson<String?>(activeRevisionId),
      'status': serializer.toJson<String>(status),
      'favorite': serializer.toJson<bool>(favorite),
      'lastPositionJson': serializer.toJson<String?>(lastPositionJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'lastOpenedAt': serializer.toJson<DateTime?>(lastOpenedAt),
    };
  }

  Lesson copyWith({
    String? id,
    String? title,
    String? sourceType,
    String? tagsJson,
    Value<String?> coverPath = const Value.absent(),
    Value<String?> activeRevisionId = const Value.absent(),
    String? status,
    bool? favorite,
    Value<String?> lastPositionJson = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> lastOpenedAt = const Value.absent(),
  }) => Lesson(
    id: id ?? this.id,
    title: title ?? this.title,
    sourceType: sourceType ?? this.sourceType,
    tagsJson: tagsJson ?? this.tagsJson,
    coverPath: coverPath.present ? coverPath.value : this.coverPath,
    activeRevisionId: activeRevisionId.present
        ? activeRevisionId.value
        : this.activeRevisionId,
    status: status ?? this.status,
    favorite: favorite ?? this.favorite,
    lastPositionJson: lastPositionJson.present
        ? lastPositionJson.value
        : this.lastPositionJson,
    createdAt: createdAt ?? this.createdAt,
    lastOpenedAt: lastOpenedAt.present ? lastOpenedAt.value : this.lastOpenedAt,
  );
  Lesson copyWithCompanion(LessonsCompanion data) {
    return Lesson(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      sourceType: data.sourceType.present
          ? data.sourceType.value
          : this.sourceType,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      coverPath: data.coverPath.present ? data.coverPath.value : this.coverPath,
      activeRevisionId: data.activeRevisionId.present
          ? data.activeRevisionId.value
          : this.activeRevisionId,
      status: data.status.present ? data.status.value : this.status,
      favorite: data.favorite.present ? data.favorite.value : this.favorite,
      lastPositionJson: data.lastPositionJson.present
          ? data.lastPositionJson.value
          : this.lastPositionJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      lastOpenedAt: data.lastOpenedAt.present
          ? data.lastOpenedAt.value
          : this.lastOpenedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Lesson(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('sourceType: $sourceType, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('coverPath: $coverPath, ')
          ..write('activeRevisionId: $activeRevisionId, ')
          ..write('status: $status, ')
          ..write('favorite: $favorite, ')
          ..write('lastPositionJson: $lastPositionJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastOpenedAt: $lastOpenedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    sourceType,
    tagsJson,
    coverPath,
    activeRevisionId,
    status,
    favorite,
    lastPositionJson,
    createdAt,
    lastOpenedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Lesson &&
          other.id == this.id &&
          other.title == this.title &&
          other.sourceType == this.sourceType &&
          other.tagsJson == this.tagsJson &&
          other.coverPath == this.coverPath &&
          other.activeRevisionId == this.activeRevisionId &&
          other.status == this.status &&
          other.favorite == this.favorite &&
          other.lastPositionJson == this.lastPositionJson &&
          other.createdAt == this.createdAt &&
          other.lastOpenedAt == this.lastOpenedAt);
}

class LessonsCompanion extends UpdateCompanion<Lesson> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> sourceType;
  final Value<String> tagsJson;
  final Value<String?> coverPath;
  final Value<String?> activeRevisionId;
  final Value<String> status;
  final Value<bool> favorite;
  final Value<String?> lastPositionJson;
  final Value<DateTime> createdAt;
  final Value<DateTime?> lastOpenedAt;
  final Value<int> rowid;
  const LessonsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.sourceType = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.activeRevisionId = const Value.absent(),
    this.status = const Value.absent(),
    this.favorite = const Value.absent(),
    this.lastPositionJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.lastOpenedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LessonsCompanion.insert({
    required String id,
    required String title,
    required String sourceType,
    this.tagsJson = const Value.absent(),
    this.coverPath = const Value.absent(),
    this.activeRevisionId = const Value.absent(),
    this.status = const Value.absent(),
    this.favorite = const Value.absent(),
    this.lastPositionJson = const Value.absent(),
    required DateTime createdAt,
    this.lastOpenedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       sourceType = Value(sourceType),
       createdAt = Value(createdAt);
  static Insertable<Lesson> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? sourceType,
    Expression<String>? tagsJson,
    Expression<String>? coverPath,
    Expression<String>? activeRevisionId,
    Expression<String>? status,
    Expression<bool>? favorite,
    Expression<String>? lastPositionJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? lastOpenedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (sourceType != null) 'source_type': sourceType,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (coverPath != null) 'cover_path': coverPath,
      if (activeRevisionId != null) 'active_revision_id': activeRevisionId,
      if (status != null) 'status': status,
      if (favorite != null) 'favorite': favorite,
      if (lastPositionJson != null) 'last_position_json': lastPositionJson,
      if (createdAt != null) 'created_at': createdAt,
      if (lastOpenedAt != null) 'last_opened_at': lastOpenedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LessonsCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? sourceType,
    Value<String>? tagsJson,
    Value<String?>? coverPath,
    Value<String?>? activeRevisionId,
    Value<String>? status,
    Value<bool>? favorite,
    Value<String?>? lastPositionJson,
    Value<DateTime>? createdAt,
    Value<DateTime?>? lastOpenedAt,
    Value<int>? rowid,
  }) {
    return LessonsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      sourceType: sourceType ?? this.sourceType,
      tagsJson: tagsJson ?? this.tagsJson,
      coverPath: coverPath ?? this.coverPath,
      activeRevisionId: activeRevisionId ?? this.activeRevisionId,
      status: status ?? this.status,
      favorite: favorite ?? this.favorite,
      lastPositionJson: lastPositionJson ?? this.lastPositionJson,
      createdAt: createdAt ?? this.createdAt,
      lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (sourceType.present) {
      map['source_type'] = Variable<String>(sourceType.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (coverPath.present) {
      map['cover_path'] = Variable<String>(coverPath.value);
    }
    if (activeRevisionId.present) {
      map['active_revision_id'] = Variable<String>(activeRevisionId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (favorite.present) {
      map['favorite'] = Variable<bool>(favorite.value);
    }
    if (lastPositionJson.present) {
      map['last_position_json'] = Variable<String>(lastPositionJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (lastOpenedAt.present) {
      map['last_opened_at'] = Variable<DateTime>(lastOpenedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LessonsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('sourceType: $sourceType, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('coverPath: $coverPath, ')
          ..write('activeRevisionId: $activeRevisionId, ')
          ..write('status: $status, ')
          ..write('favorite: $favorite, ')
          ..write('lastPositionJson: $lastPositionJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('lastOpenedAt: $lastOpenedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpeakersTable extends Speakers with TableInfo<$SpeakersTable, Speaker> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpeakersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baselineHzMeta = const VerificationMeta(
    'baselineHz',
  );
  @override
  late final GeneratedColumn<double> baselineHz = GeneratedColumn<double>(
    'baseline_hz',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isSyntheticMeta = const VerificationMeta(
    'isSynthetic',
  );
  @override
  late final GeneratedColumn<bool> isSynthetic = GeneratedColumn<bool>(
    'is_synthetic',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_synthetic" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _voiceIdMeta = const VerificationMeta(
    'voiceId',
  );
  @override
  late final GeneratedColumn<String> voiceId = GeneratedColumn<String>(
    'voice_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lessonId,
    label,
    baselineHz,
    isSynthetic,
    voiceId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'speakers';
  @override
  VerificationContext validateIntegrity(
    Insertable<Speaker> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('baseline_hz')) {
      context.handle(
        _baselineHzMeta,
        baselineHz.isAcceptableOrUnknown(data['baseline_hz']!, _baselineHzMeta),
      );
    }
    if (data.containsKey('is_synthetic')) {
      context.handle(
        _isSyntheticMeta,
        isSynthetic.isAcceptableOrUnknown(
          data['is_synthetic']!,
          _isSyntheticMeta,
        ),
      );
    }
    if (data.containsKey('voice_id')) {
      context.handle(
        _voiceIdMeta,
        voiceId.isAcceptableOrUnknown(data['voice_id']!, _voiceIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Speaker map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Speaker(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      baselineHz: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}baseline_hz'],
      ),
      isSynthetic: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_synthetic'],
      )!,
      voiceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}voice_id'],
      ),
    );
  }

  @override
  $SpeakersTable createAlias(String alias) {
    return $SpeakersTable(attachedDatabase, alias);
  }
}

class Speaker extends DataClass implements Insertable<Speaker> {
  final String id;
  final String lessonId;
  final String label;
  final double? baselineHz;
  final bool isSynthetic;
  final String? voiceId;
  const Speaker({
    required this.id,
    required this.lessonId,
    required this.label,
    this.baselineHz,
    required this.isSynthetic,
    this.voiceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || baselineHz != null) {
      map['baseline_hz'] = Variable<double>(baselineHz);
    }
    map['is_synthetic'] = Variable<bool>(isSynthetic);
    if (!nullToAbsent || voiceId != null) {
      map['voice_id'] = Variable<String>(voiceId);
    }
    return map;
  }

  SpeakersCompanion toCompanion(bool nullToAbsent) {
    return SpeakersCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      label: Value(label),
      baselineHz: baselineHz == null && nullToAbsent
          ? const Value.absent()
          : Value(baselineHz),
      isSynthetic: Value(isSynthetic),
      voiceId: voiceId == null && nullToAbsent
          ? const Value.absent()
          : Value(voiceId),
    );
  }

  factory Speaker.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Speaker(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      label: serializer.fromJson<String>(json['label']),
      baselineHz: serializer.fromJson<double?>(json['baselineHz']),
      isSynthetic: serializer.fromJson<bool>(json['isSynthetic']),
      voiceId: serializer.fromJson<String?>(json['voiceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'label': serializer.toJson<String>(label),
      'baselineHz': serializer.toJson<double?>(baselineHz),
      'isSynthetic': serializer.toJson<bool>(isSynthetic),
      'voiceId': serializer.toJson<String?>(voiceId),
    };
  }

  Speaker copyWith({
    String? id,
    String? lessonId,
    String? label,
    Value<double?> baselineHz = const Value.absent(),
    bool? isSynthetic,
    Value<String?> voiceId = const Value.absent(),
  }) => Speaker(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    label: label ?? this.label,
    baselineHz: baselineHz.present ? baselineHz.value : this.baselineHz,
    isSynthetic: isSynthetic ?? this.isSynthetic,
    voiceId: voiceId.present ? voiceId.value : this.voiceId,
  );
  Speaker copyWithCompanion(SpeakersCompanion data) {
    return Speaker(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      label: data.label.present ? data.label.value : this.label,
      baselineHz: data.baselineHz.present
          ? data.baselineHz.value
          : this.baselineHz,
      isSynthetic: data.isSynthetic.present
          ? data.isSynthetic.value
          : this.isSynthetic,
      voiceId: data.voiceId.present ? data.voiceId.value : this.voiceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Speaker(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('label: $label, ')
          ..write('baselineHz: $baselineHz, ')
          ..write('isSynthetic: $isSynthetic, ')
          ..write('voiceId: $voiceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, lessonId, label, baselineHz, isSynthetic, voiceId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Speaker &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.label == this.label &&
          other.baselineHz == this.baselineHz &&
          other.isSynthetic == this.isSynthetic &&
          other.voiceId == this.voiceId);
}

class SpeakersCompanion extends UpdateCompanion<Speaker> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<String> label;
  final Value<double?> baselineHz;
  final Value<bool> isSynthetic;
  final Value<String?> voiceId;
  final Value<int> rowid;
  const SpeakersCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.label = const Value.absent(),
    this.baselineHz = const Value.absent(),
    this.isSynthetic = const Value.absent(),
    this.voiceId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SpeakersCompanion.insert({
    required String id,
    required String lessonId,
    required String label,
    this.baselineHz = const Value.absent(),
    this.isSynthetic = const Value.absent(),
    this.voiceId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       label = Value(label);
  static Insertable<Speaker> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<String>? label,
    Expression<double>? baselineHz,
    Expression<bool>? isSynthetic,
    Expression<String>? voiceId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (label != null) 'label': label,
      if (baselineHz != null) 'baseline_hz': baselineHz,
      if (isSynthetic != null) 'is_synthetic': isSynthetic,
      if (voiceId != null) 'voice_id': voiceId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SpeakersCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<String>? label,
    Value<double?>? baselineHz,
    Value<bool>? isSynthetic,
    Value<String?>? voiceId,
    Value<int>? rowid,
  }) {
    return SpeakersCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      label: label ?? this.label,
      baselineHz: baselineHz ?? this.baselineHz,
      isSynthetic: isSynthetic ?? this.isSynthetic,
      voiceId: voiceId ?? this.voiceId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (baselineHz.present) {
      map['baseline_hz'] = Variable<double>(baselineHz.value);
    }
    if (isSynthetic.present) {
      map['is_synthetic'] = Variable<bool>(isSynthetic.value);
    }
    if (voiceId.present) {
      map['voice_id'] = Variable<String>(voiceId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpeakersCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('label: $label, ')
          ..write('baselineHz: $baselineHz, ')
          ..write('isSynthetic: $isSynthetic, ')
          ..write('voiceId: $voiceId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MediaItemsTable extends MediaItems
    with TableInfo<$MediaItemsTable, MediaItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MediaItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationUsMeta = const VerificationMeta(
    'durationUs',
  );
  @override
  late final GeneratedColumn<int> durationUs = GeneratedColumn<int>(
    'duration_us',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _channelsMeta = const VerificationMeta(
    'channels',
  );
  @override
  late final GeneratedColumn<int> channels = GeneratedColumn<int>(
    'channels',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sampleRateMeta = const VerificationMeta(
    'sampleRate',
  );
  @override
  late final GeneratedColumn<int> sampleRate = GeneratedColumn<int>(
    'sample_rate',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _originMeta = const VerificationMeta('origin');
  @override
  late final GeneratedColumn<String> origin = GeneratedColumn<String>(
    'origin',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rightsMeta = const VerificationMeta('rights');
  @override
  late final GeneratedColumn<String> rights = GeneratedColumn<String>(
    'rights',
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
    relativePath,
    checksum,
    durationUs,
    channels,
    sampleRate,
    origin,
    rights,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'media_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<MediaItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    } else if (isInserting) {
      context.missing(_checksumMeta);
    }
    if (data.containsKey('duration_us')) {
      context.handle(
        _durationUsMeta,
        durationUs.isAcceptableOrUnknown(data['duration_us']!, _durationUsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationUsMeta);
    }
    if (data.containsKey('channels')) {
      context.handle(
        _channelsMeta,
        channels.isAcceptableOrUnknown(data['channels']!, _channelsMeta),
      );
    } else if (isInserting) {
      context.missing(_channelsMeta);
    }
    if (data.containsKey('sample_rate')) {
      context.handle(
        _sampleRateMeta,
        sampleRate.isAcceptableOrUnknown(data['sample_rate']!, _sampleRateMeta),
      );
    } else if (isInserting) {
      context.missing(_sampleRateMeta);
    }
    if (data.containsKey('origin')) {
      context.handle(
        _originMeta,
        origin.isAcceptableOrUnknown(data['origin']!, _originMeta),
      );
    } else if (isInserting) {
      context.missing(_originMeta);
    }
    if (data.containsKey('rights')) {
      context.handle(
        _rightsMeta,
        rights.isAcceptableOrUnknown(data['rights']!, _rightsMeta),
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
  MediaItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MediaItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      )!,
      durationUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_us'],
      )!,
      channels: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}channels'],
      )!,
      sampleRate: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sample_rate'],
      )!,
      origin: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}origin'],
      )!,
      rights: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rights'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $MediaItemsTable createAlias(String alias) {
    return $MediaItemsTable(attachedDatabase, alias);
  }
}

class MediaItem extends DataClass implements Insertable<MediaItem> {
  final String id;

  /// Relative to the managed media root.
  final String relativePath;
  final String checksum;
  final int durationUs;
  final int channels;
  final int sampleRate;

  /// import | tts | take | reference_recording
  final String origin;
  final String? rights;
  final DateTime createdAt;
  const MediaItem({
    required this.id,
    required this.relativePath,
    required this.checksum,
    required this.durationUs,
    required this.channels,
    required this.sampleRate,
    required this.origin,
    this.rights,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['relative_path'] = Variable<String>(relativePath);
    map['checksum'] = Variable<String>(checksum);
    map['duration_us'] = Variable<int>(durationUs);
    map['channels'] = Variable<int>(channels);
    map['sample_rate'] = Variable<int>(sampleRate);
    map['origin'] = Variable<String>(origin);
    if (!nullToAbsent || rights != null) {
      map['rights'] = Variable<String>(rights);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  MediaItemsCompanion toCompanion(bool nullToAbsent) {
    return MediaItemsCompanion(
      id: Value(id),
      relativePath: Value(relativePath),
      checksum: Value(checksum),
      durationUs: Value(durationUs),
      channels: Value(channels),
      sampleRate: Value(sampleRate),
      origin: Value(origin),
      rights: rights == null && nullToAbsent
          ? const Value.absent()
          : Value(rights),
      createdAt: Value(createdAt),
    );
  }

  factory MediaItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MediaItem(
      id: serializer.fromJson<String>(json['id']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      checksum: serializer.fromJson<String>(json['checksum']),
      durationUs: serializer.fromJson<int>(json['durationUs']),
      channels: serializer.fromJson<int>(json['channels']),
      sampleRate: serializer.fromJson<int>(json['sampleRate']),
      origin: serializer.fromJson<String>(json['origin']),
      rights: serializer.fromJson<String?>(json['rights']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'relativePath': serializer.toJson<String>(relativePath),
      'checksum': serializer.toJson<String>(checksum),
      'durationUs': serializer.toJson<int>(durationUs),
      'channels': serializer.toJson<int>(channels),
      'sampleRate': serializer.toJson<int>(sampleRate),
      'origin': serializer.toJson<String>(origin),
      'rights': serializer.toJson<String?>(rights),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  MediaItem copyWith({
    String? id,
    String? relativePath,
    String? checksum,
    int? durationUs,
    int? channels,
    int? sampleRate,
    String? origin,
    Value<String?> rights = const Value.absent(),
    DateTime? createdAt,
  }) => MediaItem(
    id: id ?? this.id,
    relativePath: relativePath ?? this.relativePath,
    checksum: checksum ?? this.checksum,
    durationUs: durationUs ?? this.durationUs,
    channels: channels ?? this.channels,
    sampleRate: sampleRate ?? this.sampleRate,
    origin: origin ?? this.origin,
    rights: rights.present ? rights.value : this.rights,
    createdAt: createdAt ?? this.createdAt,
  );
  MediaItem copyWithCompanion(MediaItemsCompanion data) {
    return MediaItem(
      id: data.id.present ? data.id.value : this.id,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      durationUs: data.durationUs.present
          ? data.durationUs.value
          : this.durationUs,
      channels: data.channels.present ? data.channels.value : this.channels,
      sampleRate: data.sampleRate.present
          ? data.sampleRate.value
          : this.sampleRate,
      origin: data.origin.present ? data.origin.value : this.origin,
      rights: data.rights.present ? data.rights.value : this.rights,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MediaItem(')
          ..write('id: $id, ')
          ..write('relativePath: $relativePath, ')
          ..write('checksum: $checksum, ')
          ..write('durationUs: $durationUs, ')
          ..write('channels: $channels, ')
          ..write('sampleRate: $sampleRate, ')
          ..write('origin: $origin, ')
          ..write('rights: $rights, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    relativePath,
    checksum,
    durationUs,
    channels,
    sampleRate,
    origin,
    rights,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MediaItem &&
          other.id == this.id &&
          other.relativePath == this.relativePath &&
          other.checksum == this.checksum &&
          other.durationUs == this.durationUs &&
          other.channels == this.channels &&
          other.sampleRate == this.sampleRate &&
          other.origin == this.origin &&
          other.rights == this.rights &&
          other.createdAt == this.createdAt);
}

class MediaItemsCompanion extends UpdateCompanion<MediaItem> {
  final Value<String> id;
  final Value<String> relativePath;
  final Value<String> checksum;
  final Value<int> durationUs;
  final Value<int> channels;
  final Value<int> sampleRate;
  final Value<String> origin;
  final Value<String?> rights;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const MediaItemsCompanion({
    this.id = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.checksum = const Value.absent(),
    this.durationUs = const Value.absent(),
    this.channels = const Value.absent(),
    this.sampleRate = const Value.absent(),
    this.origin = const Value.absent(),
    this.rights = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MediaItemsCompanion.insert({
    required String id,
    required String relativePath,
    required String checksum,
    required int durationUs,
    required int channels,
    required int sampleRate,
    required String origin,
    this.rights = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       relativePath = Value(relativePath),
       checksum = Value(checksum),
       durationUs = Value(durationUs),
       channels = Value(channels),
       sampleRate = Value(sampleRate),
       origin = Value(origin),
       createdAt = Value(createdAt);
  static Insertable<MediaItem> custom({
    Expression<String>? id,
    Expression<String>? relativePath,
    Expression<String>? checksum,
    Expression<int>? durationUs,
    Expression<int>? channels,
    Expression<int>? sampleRate,
    Expression<String>? origin,
    Expression<String>? rights,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (relativePath != null) 'relative_path': relativePath,
      if (checksum != null) 'checksum': checksum,
      if (durationUs != null) 'duration_us': durationUs,
      if (channels != null) 'channels': channels,
      if (sampleRate != null) 'sample_rate': sampleRate,
      if (origin != null) 'origin': origin,
      if (rights != null) 'rights': rights,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MediaItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? relativePath,
    Value<String>? checksum,
    Value<int>? durationUs,
    Value<int>? channels,
    Value<int>? sampleRate,
    Value<String>? origin,
    Value<String?>? rights,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return MediaItemsCompanion(
      id: id ?? this.id,
      relativePath: relativePath ?? this.relativePath,
      checksum: checksum ?? this.checksum,
      durationUs: durationUs ?? this.durationUs,
      channels: channels ?? this.channels,
      sampleRate: sampleRate ?? this.sampleRate,
      origin: origin ?? this.origin,
      rights: rights ?? this.rights,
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
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (durationUs.present) {
      map['duration_us'] = Variable<int>(durationUs.value);
    }
    if (channels.present) {
      map['channels'] = Variable<int>(channels.value);
    }
    if (sampleRate.present) {
      map['sample_rate'] = Variable<int>(sampleRate.value);
    }
    if (origin.present) {
      map['origin'] = Variable<String>(origin.value);
    }
    if (rights.present) {
      map['rights'] = Variable<String>(rights.value);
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
    return (StringBuffer('MediaItemsCompanion(')
          ..write('id: $id, ')
          ..write('relativePath: $relativePath, ')
          ..write('checksum: $checksum, ')
          ..write('durationUs: $durationUs, ')
          ..write('channels: $channels, ')
          ..write('sampleRate: $sampleRate, ')
          ..write('origin: $origin, ')
          ..write('rights: $rights, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RevisionsTable extends Revisions
    with TableInfo<$RevisionsTable, Revision> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RevisionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _originalTextMeta = const VerificationMeta(
    'originalText',
  );
  @override
  late final GeneratedColumn<String> originalText = GeneratedColumn<String>(
    'original_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _spokenTextMeta = const VerificationMeta(
    'spokenText',
  );
  @override
  late final GeneratedColumn<String> spokenText = GeneratedColumn<String>(
    'spoken_text',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id)',
    ),
  );
  static const VerificationMeta _voiceMeta = const VerificationMeta('voice');
  @override
  late final GeneratedColumn<String> voice = GeneratedColumn<String>(
    'voice',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pipelineVersionMeta = const VerificationMeta(
    'pipelineVersion',
  );
  @override
  late final GeneratedColumn<String> pipelineVersion = GeneratedColumn<String>(
    'pipeline_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    lessonId,
    originalText,
    spokenText,
    mediaId,
    voice,
    pipelineVersion,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'revisions';
  @override
  VerificationContext validateIntegrity(
    Insertable<Revision> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('original_text')) {
      context.handle(
        _originalTextMeta,
        originalText.isAcceptableOrUnknown(
          data['original_text']!,
          _originalTextMeta,
        ),
      );
    }
    if (data.containsKey('spoken_text')) {
      context.handle(
        _spokenTextMeta,
        spokenText.isAcceptableOrUnknown(data['spoken_text']!, _spokenTextMeta),
      );
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    }
    if (data.containsKey('voice')) {
      context.handle(
        _voiceMeta,
        voice.isAcceptableOrUnknown(data['voice']!, _voiceMeta),
      );
    }
    if (data.containsKey('pipeline_version')) {
      context.handle(
        _pipelineVersionMeta,
        pipelineVersion.isAcceptableOrUnknown(
          data['pipeline_version']!,
          _pipelineVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pipelineVersionMeta);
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
  Revision map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Revision(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      originalText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}original_text'],
      ),
      spokenText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}spoken_text'],
      ),
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      ),
      voice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}voice'],
      ),
      pipelineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pipeline_version'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $RevisionsTable createAlias(String alias) {
    return $RevisionsTable(attachedDatabase, alias);
  }
}

class Revision extends DataClass implements Insertable<Revision> {
  final String id;
  final String lessonId;
  final String? originalText;
  final String? spokenText;
  final String? mediaId;
  final String? voice;
  final String pipelineVersion;
  final DateTime createdAt;
  const Revision({
    required this.id,
    required this.lessonId,
    this.originalText,
    this.spokenText,
    this.mediaId,
    this.voice,
    required this.pipelineVersion,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['lesson_id'] = Variable<String>(lessonId);
    if (!nullToAbsent || originalText != null) {
      map['original_text'] = Variable<String>(originalText);
    }
    if (!nullToAbsent || spokenText != null) {
      map['spoken_text'] = Variable<String>(spokenText);
    }
    if (!nullToAbsent || mediaId != null) {
      map['media_id'] = Variable<String>(mediaId);
    }
    if (!nullToAbsent || voice != null) {
      map['voice'] = Variable<String>(voice);
    }
    map['pipeline_version'] = Variable<String>(pipelineVersion);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  RevisionsCompanion toCompanion(bool nullToAbsent) {
    return RevisionsCompanion(
      id: Value(id),
      lessonId: Value(lessonId),
      originalText: originalText == null && nullToAbsent
          ? const Value.absent()
          : Value(originalText),
      spokenText: spokenText == null && nullToAbsent
          ? const Value.absent()
          : Value(spokenText),
      mediaId: mediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(mediaId),
      voice: voice == null && nullToAbsent
          ? const Value.absent()
          : Value(voice),
      pipelineVersion: Value(pipelineVersion),
      createdAt: Value(createdAt),
    );
  }

  factory Revision.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Revision(
      id: serializer.fromJson<String>(json['id']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      originalText: serializer.fromJson<String?>(json['originalText']),
      spokenText: serializer.fromJson<String?>(json['spokenText']),
      mediaId: serializer.fromJson<String?>(json['mediaId']),
      voice: serializer.fromJson<String?>(json['voice']),
      pipelineVersion: serializer.fromJson<String>(json['pipelineVersion']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'lessonId': serializer.toJson<String>(lessonId),
      'originalText': serializer.toJson<String?>(originalText),
      'spokenText': serializer.toJson<String?>(spokenText),
      'mediaId': serializer.toJson<String?>(mediaId),
      'voice': serializer.toJson<String?>(voice),
      'pipelineVersion': serializer.toJson<String>(pipelineVersion),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  Revision copyWith({
    String? id,
    String? lessonId,
    Value<String?> originalText = const Value.absent(),
    Value<String?> spokenText = const Value.absent(),
    Value<String?> mediaId = const Value.absent(),
    Value<String?> voice = const Value.absent(),
    String? pipelineVersion,
    DateTime? createdAt,
  }) => Revision(
    id: id ?? this.id,
    lessonId: lessonId ?? this.lessonId,
    originalText: originalText.present ? originalText.value : this.originalText,
    spokenText: spokenText.present ? spokenText.value : this.spokenText,
    mediaId: mediaId.present ? mediaId.value : this.mediaId,
    voice: voice.present ? voice.value : this.voice,
    pipelineVersion: pipelineVersion ?? this.pipelineVersion,
    createdAt: createdAt ?? this.createdAt,
  );
  Revision copyWithCompanion(RevisionsCompanion data) {
    return Revision(
      id: data.id.present ? data.id.value : this.id,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      originalText: data.originalText.present
          ? data.originalText.value
          : this.originalText,
      spokenText: data.spokenText.present
          ? data.spokenText.value
          : this.spokenText,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      voice: data.voice.present ? data.voice.value : this.voice,
      pipelineVersion: data.pipelineVersion.present
          ? data.pipelineVersion.value
          : this.pipelineVersion,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Revision(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('originalText: $originalText, ')
          ..write('spokenText: $spokenText, ')
          ..write('mediaId: $mediaId, ')
          ..write('voice: $voice, ')
          ..write('pipelineVersion: $pipelineVersion, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    lessonId,
    originalText,
    spokenText,
    mediaId,
    voice,
    pipelineVersion,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Revision &&
          other.id == this.id &&
          other.lessonId == this.lessonId &&
          other.originalText == this.originalText &&
          other.spokenText == this.spokenText &&
          other.mediaId == this.mediaId &&
          other.voice == this.voice &&
          other.pipelineVersion == this.pipelineVersion &&
          other.createdAt == this.createdAt);
}

class RevisionsCompanion extends UpdateCompanion<Revision> {
  final Value<String> id;
  final Value<String> lessonId;
  final Value<String?> originalText;
  final Value<String?> spokenText;
  final Value<String?> mediaId;
  final Value<String?> voice;
  final Value<String> pipelineVersion;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const RevisionsCompanion({
    this.id = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.originalText = const Value.absent(),
    this.spokenText = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.voice = const Value.absent(),
    this.pipelineVersion = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RevisionsCompanion.insert({
    required String id,
    required String lessonId,
    this.originalText = const Value.absent(),
    this.spokenText = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.voice = const Value.absent(),
    required String pipelineVersion,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       lessonId = Value(lessonId),
       pipelineVersion = Value(pipelineVersion),
       createdAt = Value(createdAt);
  static Insertable<Revision> custom({
    Expression<String>? id,
    Expression<String>? lessonId,
    Expression<String>? originalText,
    Expression<String>? spokenText,
    Expression<String>? mediaId,
    Expression<String>? voice,
    Expression<String>? pipelineVersion,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lessonId != null) 'lesson_id': lessonId,
      if (originalText != null) 'original_text': originalText,
      if (spokenText != null) 'spoken_text': spokenText,
      if (mediaId != null) 'media_id': mediaId,
      if (voice != null) 'voice': voice,
      if (pipelineVersion != null) 'pipeline_version': pipelineVersion,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RevisionsCompanion copyWith({
    Value<String>? id,
    Value<String>? lessonId,
    Value<String?>? originalText,
    Value<String?>? spokenText,
    Value<String?>? mediaId,
    Value<String?>? voice,
    Value<String>? pipelineVersion,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return RevisionsCompanion(
      id: id ?? this.id,
      lessonId: lessonId ?? this.lessonId,
      originalText: originalText ?? this.originalText,
      spokenText: spokenText ?? this.spokenText,
      mediaId: mediaId ?? this.mediaId,
      voice: voice ?? this.voice,
      pipelineVersion: pipelineVersion ?? this.pipelineVersion,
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
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (originalText.present) {
      map['original_text'] = Variable<String>(originalText.value);
    }
    if (spokenText.present) {
      map['spoken_text'] = Variable<String>(spokenText.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (voice.present) {
      map['voice'] = Variable<String>(voice.value);
    }
    if (pipelineVersion.present) {
      map['pipeline_version'] = Variable<String>(pipelineVersion.value);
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
    return (StringBuffer('RevisionsCompanion(')
          ..write('id: $id, ')
          ..write('lessonId: $lessonId, ')
          ..write('originalText: $originalText, ')
          ..write('spokenText: $spokenText, ')
          ..write('mediaId: $mediaId, ')
          ..write('voice: $voice, ')
          ..write('pipelineVersion: $pipelineVersion, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SegmentsTable extends Segments with TableInfo<$SegmentsTable, Segment> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SegmentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _revisionIdMeta = const VerificationMeta(
    'revisionId',
  );
  @override
  late final GeneratedColumn<String> revisionId = GeneratedColumn<String>(
    'revision_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES revisions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speakerIdMeta = const VerificationMeta(
    'speakerId',
  );
  @override
  late final GeneratedColumn<String> speakerId = GeneratedColumn<String>(
    'speaker_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES speakers (id)',
    ),
  );
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  @override
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startUsMeta = const VerificationMeta(
    'startUs',
  );
  @override
  late final GeneratedColumn<int> startUs = GeneratedColumn<int>(
    'start_us',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endUsMeta = const VerificationMeta('endUs');
  @override
  late final GeneratedColumn<int> endUs = GeneratedColumn<int>(
    'end_us',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _segmentTextMeta = const VerificationMeta(
    'segmentText',
  );
  @override
  late final GeneratedColumn<String> segmentText = GeneratedColumn<String>(
    'text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dictStressMeta = const VerificationMeta(
    'dictStress',
  );
  @override
  late final GeneratedColumn<int> dictStress = GeneratedColumn<int>(
    'dict_stress',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uncertainMeta = const VerificationMeta(
    'uncertain',
  );
  @override
  late final GeneratedColumn<bool> uncertain = GeneratedColumn<bool>(
    'uncertain',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("uncertain" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _detailJsonMeta = const VerificationMeta(
    'detailJson',
  );
  @override
  late final GeneratedColumn<String> detailJson = GeneratedColumn<String>(
    'detail_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    revisionId,
    parentId,
    type,
    speakerId,
    ordinal,
    startUs,
    endUs,
    segmentText,
    confidence,
    dictStress,
    uncertain,
    detailJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'segments';
  @override
  VerificationContext validateIntegrity(
    Insertable<Segment> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('revision_id')) {
      context.handle(
        _revisionIdMeta,
        revisionId.isAcceptableOrUnknown(data['revision_id']!, _revisionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionIdMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('speaker_id')) {
      context.handle(
        _speakerIdMeta,
        speakerId.isAcceptableOrUnknown(data['speaker_id']!, _speakerIdMeta),
      );
    }
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
      );
    } else if (isInserting) {
      context.missing(_ordinalMeta);
    }
    if (data.containsKey('start_us')) {
      context.handle(
        _startUsMeta,
        startUs.isAcceptableOrUnknown(data['start_us']!, _startUsMeta),
      );
    } else if (isInserting) {
      context.missing(_startUsMeta);
    }
    if (data.containsKey('end_us')) {
      context.handle(
        _endUsMeta,
        endUs.isAcceptableOrUnknown(data['end_us']!, _endUsMeta),
      );
    } else if (isInserting) {
      context.missing(_endUsMeta);
    }
    if (data.containsKey('text')) {
      context.handle(
        _segmentTextMeta,
        segmentText.isAcceptableOrUnknown(data['text']!, _segmentTextMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    }
    if (data.containsKey('dict_stress')) {
      context.handle(
        _dictStressMeta,
        dictStress.isAcceptableOrUnknown(data['dict_stress']!, _dictStressMeta),
      );
    }
    if (data.containsKey('uncertain')) {
      context.handle(
        _uncertainMeta,
        uncertain.isAcceptableOrUnknown(data['uncertain']!, _uncertainMeta),
      );
    }
    if (data.containsKey('detail_json')) {
      context.handle(
        _detailJsonMeta,
        detailJson.isAcceptableOrUnknown(data['detail_json']!, _detailJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Segment map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Segment(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      revisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revision_id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      speakerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}speaker_id'],
      ),
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      startUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}start_us'],
      )!,
      endUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_us'],
      )!,
      segmentText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}text'],
      )!,
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      ),
      dictStress: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}dict_stress'],
      ),
      uncertain: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uncertain'],
      )!,
      detailJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detail_json'],
      ),
    );
  }

  @override
  $SegmentsTable createAlias(String alias) {
    return $SegmentsTable(attachedDatabase, alias);
  }
}

class Segment extends DataClass implements Insertable<Segment> {
  final String id;
  final String revisionId;
  final String? parentId;

  /// sentence | group | word | syllable | phone
  final String type;
  final String? speakerId;
  final int ordinal;
  final int startUs;
  final int endUs;
  final String segmentText;
  final double? confidence;

  /// Dictionary stress digit for syllables (0, 1, 2); null otherwise.
  final int? dictStress;

  /// Flagged for the learner to check (schema v2): a word the recogniser was
  /// unsure of, whose pronunciation was guessed, or that didn't fit the audio.
  final bool uncertain;

  /// Evidence behind [confidence] and [uncertain] (schema v2), e.g.
  /// {"asr": 0.97, "align": -0.4, "known": true} for words.
  final String? detailJson;
  const Segment({
    required this.id,
    required this.revisionId,
    this.parentId,
    required this.type,
    this.speakerId,
    required this.ordinal,
    required this.startUs,
    required this.endUs,
    required this.segmentText,
    this.confidence,
    this.dictStress,
    required this.uncertain,
    this.detailJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['revision_id'] = Variable<String>(revisionId);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || speakerId != null) {
      map['speaker_id'] = Variable<String>(speakerId);
    }
    map['ordinal'] = Variable<int>(ordinal);
    map['start_us'] = Variable<int>(startUs);
    map['end_us'] = Variable<int>(endUs);
    map['text'] = Variable<String>(segmentText);
    if (!nullToAbsent || confidence != null) {
      map['confidence'] = Variable<double>(confidence);
    }
    if (!nullToAbsent || dictStress != null) {
      map['dict_stress'] = Variable<int>(dictStress);
    }
    map['uncertain'] = Variable<bool>(uncertain);
    if (!nullToAbsent || detailJson != null) {
      map['detail_json'] = Variable<String>(detailJson);
    }
    return map;
  }

  SegmentsCompanion toCompanion(bool nullToAbsent) {
    return SegmentsCompanion(
      id: Value(id),
      revisionId: Value(revisionId),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      type: Value(type),
      speakerId: speakerId == null && nullToAbsent
          ? const Value.absent()
          : Value(speakerId),
      ordinal: Value(ordinal),
      startUs: Value(startUs),
      endUs: Value(endUs),
      segmentText: Value(segmentText),
      confidence: confidence == null && nullToAbsent
          ? const Value.absent()
          : Value(confidence),
      dictStress: dictStress == null && nullToAbsent
          ? const Value.absent()
          : Value(dictStress),
      uncertain: Value(uncertain),
      detailJson: detailJson == null && nullToAbsent
          ? const Value.absent()
          : Value(detailJson),
    );
  }

  factory Segment.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Segment(
      id: serializer.fromJson<String>(json['id']),
      revisionId: serializer.fromJson<String>(json['revisionId']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      type: serializer.fromJson<String>(json['type']),
      speakerId: serializer.fromJson<String?>(json['speakerId']),
      ordinal: serializer.fromJson<int>(json['ordinal']),
      startUs: serializer.fromJson<int>(json['startUs']),
      endUs: serializer.fromJson<int>(json['endUs']),
      segmentText: serializer.fromJson<String>(json['segmentText']),
      confidence: serializer.fromJson<double?>(json['confidence']),
      dictStress: serializer.fromJson<int?>(json['dictStress']),
      uncertain: serializer.fromJson<bool>(json['uncertain']),
      detailJson: serializer.fromJson<String?>(json['detailJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'revisionId': serializer.toJson<String>(revisionId),
      'parentId': serializer.toJson<String?>(parentId),
      'type': serializer.toJson<String>(type),
      'speakerId': serializer.toJson<String?>(speakerId),
      'ordinal': serializer.toJson<int>(ordinal),
      'startUs': serializer.toJson<int>(startUs),
      'endUs': serializer.toJson<int>(endUs),
      'segmentText': serializer.toJson<String>(segmentText),
      'confidence': serializer.toJson<double?>(confidence),
      'dictStress': serializer.toJson<int?>(dictStress),
      'uncertain': serializer.toJson<bool>(uncertain),
      'detailJson': serializer.toJson<String?>(detailJson),
    };
  }

  Segment copyWith({
    String? id,
    String? revisionId,
    Value<String?> parentId = const Value.absent(),
    String? type,
    Value<String?> speakerId = const Value.absent(),
    int? ordinal,
    int? startUs,
    int? endUs,
    String? segmentText,
    Value<double?> confidence = const Value.absent(),
    Value<int?> dictStress = const Value.absent(),
    bool? uncertain,
    Value<String?> detailJson = const Value.absent(),
  }) => Segment(
    id: id ?? this.id,
    revisionId: revisionId ?? this.revisionId,
    parentId: parentId.present ? parentId.value : this.parentId,
    type: type ?? this.type,
    speakerId: speakerId.present ? speakerId.value : this.speakerId,
    ordinal: ordinal ?? this.ordinal,
    startUs: startUs ?? this.startUs,
    endUs: endUs ?? this.endUs,
    segmentText: segmentText ?? this.segmentText,
    confidence: confidence.present ? confidence.value : this.confidence,
    dictStress: dictStress.present ? dictStress.value : this.dictStress,
    uncertain: uncertain ?? this.uncertain,
    detailJson: detailJson.present ? detailJson.value : this.detailJson,
  );
  Segment copyWithCompanion(SegmentsCompanion data) {
    return Segment(
      id: data.id.present ? data.id.value : this.id,
      revisionId: data.revisionId.present
          ? data.revisionId.value
          : this.revisionId,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      type: data.type.present ? data.type.value : this.type,
      speakerId: data.speakerId.present ? data.speakerId.value : this.speakerId,
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
      startUs: data.startUs.present ? data.startUs.value : this.startUs,
      endUs: data.endUs.present ? data.endUs.value : this.endUs,
      segmentText: data.segmentText.present
          ? data.segmentText.value
          : this.segmentText,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      dictStress: data.dictStress.present
          ? data.dictStress.value
          : this.dictStress,
      uncertain: data.uncertain.present ? data.uncertain.value : this.uncertain,
      detailJson: data.detailJson.present
          ? data.detailJson.value
          : this.detailJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Segment(')
          ..write('id: $id, ')
          ..write('revisionId: $revisionId, ')
          ..write('parentId: $parentId, ')
          ..write('type: $type, ')
          ..write('speakerId: $speakerId, ')
          ..write('ordinal: $ordinal, ')
          ..write('startUs: $startUs, ')
          ..write('endUs: $endUs, ')
          ..write('segmentText: $segmentText, ')
          ..write('confidence: $confidence, ')
          ..write('dictStress: $dictStress, ')
          ..write('uncertain: $uncertain, ')
          ..write('detailJson: $detailJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    revisionId,
    parentId,
    type,
    speakerId,
    ordinal,
    startUs,
    endUs,
    segmentText,
    confidence,
    dictStress,
    uncertain,
    detailJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Segment &&
          other.id == this.id &&
          other.revisionId == this.revisionId &&
          other.parentId == this.parentId &&
          other.type == this.type &&
          other.speakerId == this.speakerId &&
          other.ordinal == this.ordinal &&
          other.startUs == this.startUs &&
          other.endUs == this.endUs &&
          other.segmentText == this.segmentText &&
          other.confidence == this.confidence &&
          other.dictStress == this.dictStress &&
          other.uncertain == this.uncertain &&
          other.detailJson == this.detailJson);
}

class SegmentsCompanion extends UpdateCompanion<Segment> {
  final Value<String> id;
  final Value<String> revisionId;
  final Value<String?> parentId;
  final Value<String> type;
  final Value<String?> speakerId;
  final Value<int> ordinal;
  final Value<int> startUs;
  final Value<int> endUs;
  final Value<String> segmentText;
  final Value<double?> confidence;
  final Value<int?> dictStress;
  final Value<bool> uncertain;
  final Value<String?> detailJson;
  final Value<int> rowid;
  const SegmentsCompanion({
    this.id = const Value.absent(),
    this.revisionId = const Value.absent(),
    this.parentId = const Value.absent(),
    this.type = const Value.absent(),
    this.speakerId = const Value.absent(),
    this.ordinal = const Value.absent(),
    this.startUs = const Value.absent(),
    this.endUs = const Value.absent(),
    this.segmentText = const Value.absent(),
    this.confidence = const Value.absent(),
    this.dictStress = const Value.absent(),
    this.uncertain = const Value.absent(),
    this.detailJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SegmentsCompanion.insert({
    required String id,
    required String revisionId,
    this.parentId = const Value.absent(),
    required String type,
    this.speakerId = const Value.absent(),
    required int ordinal,
    required int startUs,
    required int endUs,
    this.segmentText = const Value.absent(),
    this.confidence = const Value.absent(),
    this.dictStress = const Value.absent(),
    this.uncertain = const Value.absent(),
    this.detailJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       revisionId = Value(revisionId),
       type = Value(type),
       ordinal = Value(ordinal),
       startUs = Value(startUs),
       endUs = Value(endUs);
  static Insertable<Segment> custom({
    Expression<String>? id,
    Expression<String>? revisionId,
    Expression<String>? parentId,
    Expression<String>? type,
    Expression<String>? speakerId,
    Expression<int>? ordinal,
    Expression<int>? startUs,
    Expression<int>? endUs,
    Expression<String>? segmentText,
    Expression<double>? confidence,
    Expression<int>? dictStress,
    Expression<bool>? uncertain,
    Expression<String>? detailJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (revisionId != null) 'revision_id': revisionId,
      if (parentId != null) 'parent_id': parentId,
      if (type != null) 'type': type,
      if (speakerId != null) 'speaker_id': speakerId,
      if (ordinal != null) 'ordinal': ordinal,
      if (startUs != null) 'start_us': startUs,
      if (endUs != null) 'end_us': endUs,
      if (segmentText != null) 'text': segmentText,
      if (confidence != null) 'confidence': confidence,
      if (dictStress != null) 'dict_stress': dictStress,
      if (uncertain != null) 'uncertain': uncertain,
      if (detailJson != null) 'detail_json': detailJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SegmentsCompanion copyWith({
    Value<String>? id,
    Value<String>? revisionId,
    Value<String?>? parentId,
    Value<String>? type,
    Value<String?>? speakerId,
    Value<int>? ordinal,
    Value<int>? startUs,
    Value<int>? endUs,
    Value<String>? segmentText,
    Value<double?>? confidence,
    Value<int?>? dictStress,
    Value<bool>? uncertain,
    Value<String?>? detailJson,
    Value<int>? rowid,
  }) {
    return SegmentsCompanion(
      id: id ?? this.id,
      revisionId: revisionId ?? this.revisionId,
      parentId: parentId ?? this.parentId,
      type: type ?? this.type,
      speakerId: speakerId ?? this.speakerId,
      ordinal: ordinal ?? this.ordinal,
      startUs: startUs ?? this.startUs,
      endUs: endUs ?? this.endUs,
      segmentText: segmentText ?? this.segmentText,
      confidence: confidence ?? this.confidence,
      dictStress: dictStress ?? this.dictStress,
      uncertain: uncertain ?? this.uncertain,
      detailJson: detailJson ?? this.detailJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (revisionId.present) {
      map['revision_id'] = Variable<String>(revisionId.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (speakerId.present) {
      map['speaker_id'] = Variable<String>(speakerId.value);
    }
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
    }
    if (startUs.present) {
      map['start_us'] = Variable<int>(startUs.value);
    }
    if (endUs.present) {
      map['end_us'] = Variable<int>(endUs.value);
    }
    if (segmentText.present) {
      map['text'] = Variable<String>(segmentText.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (dictStress.present) {
      map['dict_stress'] = Variable<int>(dictStress.value);
    }
    if (uncertain.present) {
      map['uncertain'] = Variable<bool>(uncertain.value);
    }
    if (detailJson.present) {
      map['detail_json'] = Variable<String>(detailJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SegmentsCompanion(')
          ..write('id: $id, ')
          ..write('revisionId: $revisionId, ')
          ..write('parentId: $parentId, ')
          ..write('type: $type, ')
          ..write('speakerId: $speakerId, ')
          ..write('ordinal: $ordinal, ')
          ..write('startUs: $startUs, ')
          ..write('endUs: $endUs, ')
          ..write('segmentText: $segmentText, ')
          ..write('confidence: $confidence, ')
          ..write('dictStress: $dictStress, ')
          ..write('uncertain: $uncertain, ')
          ..write('detailJson: $detailJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FeatureTracksTable extends FeatureTracks
    with TableInfo<$FeatureTracksTable, FeatureTrack> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeatureTracksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mediaIdMeta = const VerificationMeta(
    'mediaId',
  );
  @override
  late final GeneratedColumn<String> mediaId = GeneratedColumn<String>(
    'media_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _extractorVersionMeta = const VerificationMeta(
    'extractorVersion',
  );
  @override
  late final GeneratedColumn<String> extractorVersion = GeneratedColumn<String>(
    'extractor_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hopUsMeta = const VerificationMeta('hopUs');
  @override
  late final GeneratedColumn<int> hopUs = GeneratedColumn<int>(
    'hop_us',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baselineHzMeta = const VerificationMeta(
    'baselineHz',
  );
  @override
  late final GeneratedColumn<double> baselineHz = GeneratedColumn<double>(
    'baseline_hz',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cachePathMeta = const VerificationMeta(
    'cachePath',
  );
  @override
  late final GeneratedColumn<String> cachePath = GeneratedColumn<String>(
    'cache_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    mediaId,
    kind,
    extractorVersion,
    hopUs,
    baselineHz,
    cachePath,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feature_tracks';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeatureTrack> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('media_id')) {
      context.handle(
        _mediaIdMeta,
        mediaId.isAcceptableOrUnknown(data['media_id']!, _mediaIdMeta),
      );
    } else if (isInserting) {
      context.missing(_mediaIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('extractor_version')) {
      context.handle(
        _extractorVersionMeta,
        extractorVersion.isAcceptableOrUnknown(
          data['extractor_version']!,
          _extractorVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_extractorVersionMeta);
    }
    if (data.containsKey('hop_us')) {
      context.handle(
        _hopUsMeta,
        hopUs.isAcceptableOrUnknown(data['hop_us']!, _hopUsMeta),
      );
    } else if (isInserting) {
      context.missing(_hopUsMeta);
    }
    if (data.containsKey('baseline_hz')) {
      context.handle(
        _baselineHzMeta,
        baselineHz.isAcceptableOrUnknown(data['baseline_hz']!, _baselineHzMeta),
      );
    }
    if (data.containsKey('cache_path')) {
      context.handle(
        _cachePathMeta,
        cachePath.isAcceptableOrUnknown(data['cache_path']!, _cachePathMeta),
      );
    } else if (isInserting) {
      context.missing(_cachePathMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FeatureTrack map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeatureTrack(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      mediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}media_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      extractorVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extractor_version'],
      )!,
      hopUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hop_us'],
      )!,
      baselineHz: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}baseline_hz'],
      ),
      cachePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_path'],
      )!,
    );
  }

  @override
  $FeatureTracksTable createAlias(String alias) {
    return $FeatureTracksTable(attachedDatabase, alias);
  }
}

class FeatureTrack extends DataClass implements Insertable<FeatureTrack> {
  final String id;
  final String mediaId;

  /// pitch | intensity | voicing | prominence
  final String kind;
  final String extractorVersion;
  final int hopUs;
  final double? baselineHz;
  final String cachePath;
  const FeatureTrack({
    required this.id,
    required this.mediaId,
    required this.kind,
    required this.extractorVersion,
    required this.hopUs,
    this.baselineHz,
    required this.cachePath,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['media_id'] = Variable<String>(mediaId);
    map['kind'] = Variable<String>(kind);
    map['extractor_version'] = Variable<String>(extractorVersion);
    map['hop_us'] = Variable<int>(hopUs);
    if (!nullToAbsent || baselineHz != null) {
      map['baseline_hz'] = Variable<double>(baselineHz);
    }
    map['cache_path'] = Variable<String>(cachePath);
    return map;
  }

  FeatureTracksCompanion toCompanion(bool nullToAbsent) {
    return FeatureTracksCompanion(
      id: Value(id),
      mediaId: Value(mediaId),
      kind: Value(kind),
      extractorVersion: Value(extractorVersion),
      hopUs: Value(hopUs),
      baselineHz: baselineHz == null && nullToAbsent
          ? const Value.absent()
          : Value(baselineHz),
      cachePath: Value(cachePath),
    );
  }

  factory FeatureTrack.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FeatureTrack(
      id: serializer.fromJson<String>(json['id']),
      mediaId: serializer.fromJson<String>(json['mediaId']),
      kind: serializer.fromJson<String>(json['kind']),
      extractorVersion: serializer.fromJson<String>(json['extractorVersion']),
      hopUs: serializer.fromJson<int>(json['hopUs']),
      baselineHz: serializer.fromJson<double?>(json['baselineHz']),
      cachePath: serializer.fromJson<String>(json['cachePath']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'mediaId': serializer.toJson<String>(mediaId),
      'kind': serializer.toJson<String>(kind),
      'extractorVersion': serializer.toJson<String>(extractorVersion),
      'hopUs': serializer.toJson<int>(hopUs),
      'baselineHz': serializer.toJson<double?>(baselineHz),
      'cachePath': serializer.toJson<String>(cachePath),
    };
  }

  FeatureTrack copyWith({
    String? id,
    String? mediaId,
    String? kind,
    String? extractorVersion,
    int? hopUs,
    Value<double?> baselineHz = const Value.absent(),
    String? cachePath,
  }) => FeatureTrack(
    id: id ?? this.id,
    mediaId: mediaId ?? this.mediaId,
    kind: kind ?? this.kind,
    extractorVersion: extractorVersion ?? this.extractorVersion,
    hopUs: hopUs ?? this.hopUs,
    baselineHz: baselineHz.present ? baselineHz.value : this.baselineHz,
    cachePath: cachePath ?? this.cachePath,
  );
  FeatureTrack copyWithCompanion(FeatureTracksCompanion data) {
    return FeatureTrack(
      id: data.id.present ? data.id.value : this.id,
      mediaId: data.mediaId.present ? data.mediaId.value : this.mediaId,
      kind: data.kind.present ? data.kind.value : this.kind,
      extractorVersion: data.extractorVersion.present
          ? data.extractorVersion.value
          : this.extractorVersion,
      hopUs: data.hopUs.present ? data.hopUs.value : this.hopUs,
      baselineHz: data.baselineHz.present
          ? data.baselineHz.value
          : this.baselineHz,
      cachePath: data.cachePath.present ? data.cachePath.value : this.cachePath,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FeatureTrack(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('kind: $kind, ')
          ..write('extractorVersion: $extractorVersion, ')
          ..write('hopUs: $hopUs, ')
          ..write('baselineHz: $baselineHz, ')
          ..write('cachePath: $cachePath')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    mediaId,
    kind,
    extractorVersion,
    hopUs,
    baselineHz,
    cachePath,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FeatureTrack &&
          other.id == this.id &&
          other.mediaId == this.mediaId &&
          other.kind == this.kind &&
          other.extractorVersion == this.extractorVersion &&
          other.hopUs == this.hopUs &&
          other.baselineHz == this.baselineHz &&
          other.cachePath == this.cachePath);
}

class FeatureTracksCompanion extends UpdateCompanion<FeatureTrack> {
  final Value<String> id;
  final Value<String> mediaId;
  final Value<String> kind;
  final Value<String> extractorVersion;
  final Value<int> hopUs;
  final Value<double?> baselineHz;
  final Value<String> cachePath;
  final Value<int> rowid;
  const FeatureTracksCompanion({
    this.id = const Value.absent(),
    this.mediaId = const Value.absent(),
    this.kind = const Value.absent(),
    this.extractorVersion = const Value.absent(),
    this.hopUs = const Value.absent(),
    this.baselineHz = const Value.absent(),
    this.cachePath = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FeatureTracksCompanion.insert({
    required String id,
    required String mediaId,
    required String kind,
    required String extractorVersion,
    required int hopUs,
    this.baselineHz = const Value.absent(),
    required String cachePath,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       mediaId = Value(mediaId),
       kind = Value(kind),
       extractorVersion = Value(extractorVersion),
       hopUs = Value(hopUs),
       cachePath = Value(cachePath);
  static Insertable<FeatureTrack> custom({
    Expression<String>? id,
    Expression<String>? mediaId,
    Expression<String>? kind,
    Expression<String>? extractorVersion,
    Expression<int>? hopUs,
    Expression<double>? baselineHz,
    Expression<String>? cachePath,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (mediaId != null) 'media_id': mediaId,
      if (kind != null) 'kind': kind,
      if (extractorVersion != null) 'extractor_version': extractorVersion,
      if (hopUs != null) 'hop_us': hopUs,
      if (baselineHz != null) 'baseline_hz': baselineHz,
      if (cachePath != null) 'cache_path': cachePath,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FeatureTracksCompanion copyWith({
    Value<String>? id,
    Value<String>? mediaId,
    Value<String>? kind,
    Value<String>? extractorVersion,
    Value<int>? hopUs,
    Value<double?>? baselineHz,
    Value<String>? cachePath,
    Value<int>? rowid,
  }) {
    return FeatureTracksCompanion(
      id: id ?? this.id,
      mediaId: mediaId ?? this.mediaId,
      kind: kind ?? this.kind,
      extractorVersion: extractorVersion ?? this.extractorVersion,
      hopUs: hopUs ?? this.hopUs,
      baselineHz: baselineHz ?? this.baselineHz,
      cachePath: cachePath ?? this.cachePath,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (mediaId.present) {
      map['media_id'] = Variable<String>(mediaId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (extractorVersion.present) {
      map['extractor_version'] = Variable<String>(extractorVersion.value);
    }
    if (hopUs.present) {
      map['hop_us'] = Variable<int>(hopUs.value);
    }
    if (baselineHz.present) {
      map['baseline_hz'] = Variable<double>(baselineHz.value);
    }
    if (cachePath.present) {
      map['cache_path'] = Variable<String>(cachePath.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeatureTracksCompanion(')
          ..write('id: $id, ')
          ..write('mediaId: $mediaId, ')
          ..write('kind: $kind, ')
          ..write('extractorVersion: $extractorVersion, ')
          ..write('hopUs: $hopUs, ')
          ..write('baselineHz: $baselineHz, ')
          ..write('cachePath: $cachePath, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AttemptsTable extends Attempts with TableInfo<$AttemptsTable, Attempt> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AttemptsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  @override
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES segments (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _revisionIdMeta = const VerificationMeta(
    'revisionId',
  );
  @override
  late final GeneratedColumn<String> revisionId = GeneratedColumn<String>(
    'revision_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES revisions (id)',
    ),
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<double> speed = GeneratedColumn<double>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1.0),
  );
  static const VerificationMeta _takeMediaIdMeta = const VerificationMeta(
    'takeMediaId',
  );
  @override
  late final GeneratedColumn<String> takeMediaId = GeneratedColumn<String>(
    'take_media_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES media_items (id)',
    ),
  );
  static const VerificationMeta _qualityJsonMeta = const VerificationMeta(
    'qualityJson',
  );
  @override
  late final GeneratedColumn<String> qualityJson = GeneratedColumn<String>(
    'quality_json',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isBestMeta = const VerificationMeta('isBest');
  @override
  late final GeneratedColumn<bool> isBest = GeneratedColumn<bool>(
    'is_best',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_best" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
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
  static const VerificationMeta _sentenceKeyMeta = const VerificationMeta(
    'sentenceKey',
  );
  @override
  late final GeneratedColumn<String> sentenceKey = GeneratedColumn<String>(
    'sentence_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wordFirstMeta = const VerificationMeta(
    'wordFirst',
  );
  @override
  late final GeneratedColumn<int> wordFirst = GeneratedColumn<int>(
    'word_first',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _wordEndMeta = const VerificationMeta(
    'wordEnd',
  );
  @override
  late final GeneratedColumn<int> wordEnd = GeneratedColumn<int>(
    'word_end',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _analysisJsonMeta = const VerificationMeta(
    'analysisJson',
  );
  @override
  late final GeneratedColumn<String> analysisJson = GeneratedColumn<String>(
    'analysis_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    segmentId,
    revisionId,
    mode,
    speed,
    takeMediaId,
    qualityJson,
    status,
    isBest,
    createdAt,
    sentenceKey,
    wordFirst,
    wordEnd,
    analysisJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'attempts';
  @override
  VerificationContext validateIntegrity(
    Insertable<Attempt> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('revision_id')) {
      context.handle(
        _revisionIdMeta,
        revisionId.isAcceptableOrUnknown(data['revision_id']!, _revisionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionIdMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    }
    if (data.containsKey('take_media_id')) {
      context.handle(
        _takeMediaIdMeta,
        takeMediaId.isAcceptableOrUnknown(
          data['take_media_id']!,
          _takeMediaIdMeta,
        ),
      );
    }
    if (data.containsKey('quality_json')) {
      context.handle(
        _qualityJsonMeta,
        qualityJson.isAcceptableOrUnknown(
          data['quality_json']!,
          _qualityJsonMeta,
        ),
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
    if (data.containsKey('is_best')) {
      context.handle(
        _isBestMeta,
        isBest.isAcceptableOrUnknown(data['is_best']!, _isBestMeta),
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
    if (data.containsKey('sentence_key')) {
      context.handle(
        _sentenceKeyMeta,
        sentenceKey.isAcceptableOrUnknown(
          data['sentence_key']!,
          _sentenceKeyMeta,
        ),
      );
    }
    if (data.containsKey('word_first')) {
      context.handle(
        _wordFirstMeta,
        wordFirst.isAcceptableOrUnknown(data['word_first']!, _wordFirstMeta),
      );
    }
    if (data.containsKey('word_end')) {
      context.handle(
        _wordEndMeta,
        wordEnd.isAcceptableOrUnknown(data['word_end']!, _wordEndMeta),
      );
    }
    if (data.containsKey('analysis_json')) {
      context.handle(
        _analysisJsonMeta,
        analysisJson.isAcceptableOrUnknown(
          data['analysis_json']!,
          _analysisJsonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Attempt map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Attempt(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      revisionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}revision_id'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}speed'],
      )!,
      takeMediaId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}take_media_id'],
      ),
      qualityJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quality_json'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      isBest: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_best'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      sentenceKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sentence_key'],
      ),
      wordFirst: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_first'],
      ),
      wordEnd: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}word_end'],
      ),
      analysisJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}analysis_json'],
      ),
    );
  }

  @override
  $AttemptsTable createAlias(String alias) {
    return $AttemptsTable(attachedDatabase, alias);
  }
}

class Attempt extends DataClass implements Insertable<Attempt> {
  final String id;
  final String segmentId;
  final String revisionId;

  /// listen | echo | build_up | blind_recall | melody | shadow | contrast | role_play
  final String mode;
  final double speed;
  final String? takeMediaId;
  final String? qualityJson;

  /// ok | no_speech | clipped | interrupted | low_signal
  final String status;
  final bool isBest;
  final DateTime createdAt;

  /// Which sentence the take is of (schema v5): its lesson and its words
  /// ("lessonId|good morning everyone"). A take made in a group of saved
  /// sentences carries its sentence's own lesson, so it is found from both.
  final String? sentenceKey;

  /// The words taken, [wordFirst, wordEnd) of the sentence (schema v5).
  final int? wordFirst;
  final int? wordEnd;

  /// What reopening the take needs (schema v5): the words heard and when,
  /// and its pitch. Takes made before v5 have none and aren't reopened.
  final String? analysisJson;
  const Attempt({
    required this.id,
    required this.segmentId,
    required this.revisionId,
    required this.mode,
    required this.speed,
    this.takeMediaId,
    this.qualityJson,
    required this.status,
    required this.isBest,
    required this.createdAt,
    this.sentenceKey,
    this.wordFirst,
    this.wordEnd,
    this.analysisJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['segment_id'] = Variable<String>(segmentId);
    map['revision_id'] = Variable<String>(revisionId);
    map['mode'] = Variable<String>(mode);
    map['speed'] = Variable<double>(speed);
    if (!nullToAbsent || takeMediaId != null) {
      map['take_media_id'] = Variable<String>(takeMediaId);
    }
    if (!nullToAbsent || qualityJson != null) {
      map['quality_json'] = Variable<String>(qualityJson);
    }
    map['status'] = Variable<String>(status);
    map['is_best'] = Variable<bool>(isBest);
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || sentenceKey != null) {
      map['sentence_key'] = Variable<String>(sentenceKey);
    }
    if (!nullToAbsent || wordFirst != null) {
      map['word_first'] = Variable<int>(wordFirst);
    }
    if (!nullToAbsent || wordEnd != null) {
      map['word_end'] = Variable<int>(wordEnd);
    }
    if (!nullToAbsent || analysisJson != null) {
      map['analysis_json'] = Variable<String>(analysisJson);
    }
    return map;
  }

  AttemptsCompanion toCompanion(bool nullToAbsent) {
    return AttemptsCompanion(
      id: Value(id),
      segmentId: Value(segmentId),
      revisionId: Value(revisionId),
      mode: Value(mode),
      speed: Value(speed),
      takeMediaId: takeMediaId == null && nullToAbsent
          ? const Value.absent()
          : Value(takeMediaId),
      qualityJson: qualityJson == null && nullToAbsent
          ? const Value.absent()
          : Value(qualityJson),
      status: Value(status),
      isBest: Value(isBest),
      createdAt: Value(createdAt),
      sentenceKey: sentenceKey == null && nullToAbsent
          ? const Value.absent()
          : Value(sentenceKey),
      wordFirst: wordFirst == null && nullToAbsent
          ? const Value.absent()
          : Value(wordFirst),
      wordEnd: wordEnd == null && nullToAbsent
          ? const Value.absent()
          : Value(wordEnd),
      analysisJson: analysisJson == null && nullToAbsent
          ? const Value.absent()
          : Value(analysisJson),
    );
  }

  factory Attempt.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Attempt(
      id: serializer.fromJson<String>(json['id']),
      segmentId: serializer.fromJson<String>(json['segmentId']),
      revisionId: serializer.fromJson<String>(json['revisionId']),
      mode: serializer.fromJson<String>(json['mode']),
      speed: serializer.fromJson<double>(json['speed']),
      takeMediaId: serializer.fromJson<String?>(json['takeMediaId']),
      qualityJson: serializer.fromJson<String?>(json['qualityJson']),
      status: serializer.fromJson<String>(json['status']),
      isBest: serializer.fromJson<bool>(json['isBest']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      sentenceKey: serializer.fromJson<String?>(json['sentenceKey']),
      wordFirst: serializer.fromJson<int?>(json['wordFirst']),
      wordEnd: serializer.fromJson<int?>(json['wordEnd']),
      analysisJson: serializer.fromJson<String?>(json['analysisJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'segmentId': serializer.toJson<String>(segmentId),
      'revisionId': serializer.toJson<String>(revisionId),
      'mode': serializer.toJson<String>(mode),
      'speed': serializer.toJson<double>(speed),
      'takeMediaId': serializer.toJson<String?>(takeMediaId),
      'qualityJson': serializer.toJson<String?>(qualityJson),
      'status': serializer.toJson<String>(status),
      'isBest': serializer.toJson<bool>(isBest),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'sentenceKey': serializer.toJson<String?>(sentenceKey),
      'wordFirst': serializer.toJson<int?>(wordFirst),
      'wordEnd': serializer.toJson<int?>(wordEnd),
      'analysisJson': serializer.toJson<String?>(analysisJson),
    };
  }

  Attempt copyWith({
    String? id,
    String? segmentId,
    String? revisionId,
    String? mode,
    double? speed,
    Value<String?> takeMediaId = const Value.absent(),
    Value<String?> qualityJson = const Value.absent(),
    String? status,
    bool? isBest,
    DateTime? createdAt,
    Value<String?> sentenceKey = const Value.absent(),
    Value<int?> wordFirst = const Value.absent(),
    Value<int?> wordEnd = const Value.absent(),
    Value<String?> analysisJson = const Value.absent(),
  }) => Attempt(
    id: id ?? this.id,
    segmentId: segmentId ?? this.segmentId,
    revisionId: revisionId ?? this.revisionId,
    mode: mode ?? this.mode,
    speed: speed ?? this.speed,
    takeMediaId: takeMediaId.present ? takeMediaId.value : this.takeMediaId,
    qualityJson: qualityJson.present ? qualityJson.value : this.qualityJson,
    status: status ?? this.status,
    isBest: isBest ?? this.isBest,
    createdAt: createdAt ?? this.createdAt,
    sentenceKey: sentenceKey.present ? sentenceKey.value : this.sentenceKey,
    wordFirst: wordFirst.present ? wordFirst.value : this.wordFirst,
    wordEnd: wordEnd.present ? wordEnd.value : this.wordEnd,
    analysisJson: analysisJson.present ? analysisJson.value : this.analysisJson,
  );
  Attempt copyWithCompanion(AttemptsCompanion data) {
    return Attempt(
      id: data.id.present ? data.id.value : this.id,
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      revisionId: data.revisionId.present
          ? data.revisionId.value
          : this.revisionId,
      mode: data.mode.present ? data.mode.value : this.mode,
      speed: data.speed.present ? data.speed.value : this.speed,
      takeMediaId: data.takeMediaId.present
          ? data.takeMediaId.value
          : this.takeMediaId,
      qualityJson: data.qualityJson.present
          ? data.qualityJson.value
          : this.qualityJson,
      status: data.status.present ? data.status.value : this.status,
      isBest: data.isBest.present ? data.isBest.value : this.isBest,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      sentenceKey: data.sentenceKey.present
          ? data.sentenceKey.value
          : this.sentenceKey,
      wordFirst: data.wordFirst.present ? data.wordFirst.value : this.wordFirst,
      wordEnd: data.wordEnd.present ? data.wordEnd.value : this.wordEnd,
      analysisJson: data.analysisJson.present
          ? data.analysisJson.value
          : this.analysisJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Attempt(')
          ..write('id: $id, ')
          ..write('segmentId: $segmentId, ')
          ..write('revisionId: $revisionId, ')
          ..write('mode: $mode, ')
          ..write('speed: $speed, ')
          ..write('takeMediaId: $takeMediaId, ')
          ..write('qualityJson: $qualityJson, ')
          ..write('status: $status, ')
          ..write('isBest: $isBest, ')
          ..write('createdAt: $createdAt, ')
          ..write('sentenceKey: $sentenceKey, ')
          ..write('wordFirst: $wordFirst, ')
          ..write('wordEnd: $wordEnd, ')
          ..write('analysisJson: $analysisJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    segmentId,
    revisionId,
    mode,
    speed,
    takeMediaId,
    qualityJson,
    status,
    isBest,
    createdAt,
    sentenceKey,
    wordFirst,
    wordEnd,
    analysisJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Attempt &&
          other.id == this.id &&
          other.segmentId == this.segmentId &&
          other.revisionId == this.revisionId &&
          other.mode == this.mode &&
          other.speed == this.speed &&
          other.takeMediaId == this.takeMediaId &&
          other.qualityJson == this.qualityJson &&
          other.status == this.status &&
          other.isBest == this.isBest &&
          other.createdAt == this.createdAt &&
          other.sentenceKey == this.sentenceKey &&
          other.wordFirst == this.wordFirst &&
          other.wordEnd == this.wordEnd &&
          other.analysisJson == this.analysisJson);
}

class AttemptsCompanion extends UpdateCompanion<Attempt> {
  final Value<String> id;
  final Value<String> segmentId;
  final Value<String> revisionId;
  final Value<String> mode;
  final Value<double> speed;
  final Value<String?> takeMediaId;
  final Value<String?> qualityJson;
  final Value<String> status;
  final Value<bool> isBest;
  final Value<DateTime> createdAt;
  final Value<String?> sentenceKey;
  final Value<int?> wordFirst;
  final Value<int?> wordEnd;
  final Value<String?> analysisJson;
  final Value<int> rowid;
  const AttemptsCompanion({
    this.id = const Value.absent(),
    this.segmentId = const Value.absent(),
    this.revisionId = const Value.absent(),
    this.mode = const Value.absent(),
    this.speed = const Value.absent(),
    this.takeMediaId = const Value.absent(),
    this.qualityJson = const Value.absent(),
    this.status = const Value.absent(),
    this.isBest = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.sentenceKey = const Value.absent(),
    this.wordFirst = const Value.absent(),
    this.wordEnd = const Value.absent(),
    this.analysisJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AttemptsCompanion.insert({
    required String id,
    required String segmentId,
    required String revisionId,
    required String mode,
    this.speed = const Value.absent(),
    this.takeMediaId = const Value.absent(),
    this.qualityJson = const Value.absent(),
    required String status,
    this.isBest = const Value.absent(),
    required DateTime createdAt,
    this.sentenceKey = const Value.absent(),
    this.wordFirst = const Value.absent(),
    this.wordEnd = const Value.absent(),
    this.analysisJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       segmentId = Value(segmentId),
       revisionId = Value(revisionId),
       mode = Value(mode),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<Attempt> custom({
    Expression<String>? id,
    Expression<String>? segmentId,
    Expression<String>? revisionId,
    Expression<String>? mode,
    Expression<double>? speed,
    Expression<String>? takeMediaId,
    Expression<String>? qualityJson,
    Expression<String>? status,
    Expression<bool>? isBest,
    Expression<DateTime>? createdAt,
    Expression<String>? sentenceKey,
    Expression<int>? wordFirst,
    Expression<int>? wordEnd,
    Expression<String>? analysisJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (segmentId != null) 'segment_id': segmentId,
      if (revisionId != null) 'revision_id': revisionId,
      if (mode != null) 'mode': mode,
      if (speed != null) 'speed': speed,
      if (takeMediaId != null) 'take_media_id': takeMediaId,
      if (qualityJson != null) 'quality_json': qualityJson,
      if (status != null) 'status': status,
      if (isBest != null) 'is_best': isBest,
      if (createdAt != null) 'created_at': createdAt,
      if (sentenceKey != null) 'sentence_key': sentenceKey,
      if (wordFirst != null) 'word_first': wordFirst,
      if (wordEnd != null) 'word_end': wordEnd,
      if (analysisJson != null) 'analysis_json': analysisJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AttemptsCompanion copyWith({
    Value<String>? id,
    Value<String>? segmentId,
    Value<String>? revisionId,
    Value<String>? mode,
    Value<double>? speed,
    Value<String?>? takeMediaId,
    Value<String?>? qualityJson,
    Value<String>? status,
    Value<bool>? isBest,
    Value<DateTime>? createdAt,
    Value<String?>? sentenceKey,
    Value<int?>? wordFirst,
    Value<int?>? wordEnd,
    Value<String?>? analysisJson,
    Value<int>? rowid,
  }) {
    return AttemptsCompanion(
      id: id ?? this.id,
      segmentId: segmentId ?? this.segmentId,
      revisionId: revisionId ?? this.revisionId,
      mode: mode ?? this.mode,
      speed: speed ?? this.speed,
      takeMediaId: takeMediaId ?? this.takeMediaId,
      qualityJson: qualityJson ?? this.qualityJson,
      status: status ?? this.status,
      isBest: isBest ?? this.isBest,
      createdAt: createdAt ?? this.createdAt,
      sentenceKey: sentenceKey ?? this.sentenceKey,
      wordFirst: wordFirst ?? this.wordFirst,
      wordEnd: wordEnd ?? this.wordEnd,
      analysisJson: analysisJson ?? this.analysisJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (revisionId.present) {
      map['revision_id'] = Variable<String>(revisionId.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (speed.present) {
      map['speed'] = Variable<double>(speed.value);
    }
    if (takeMediaId.present) {
      map['take_media_id'] = Variable<String>(takeMediaId.value);
    }
    if (qualityJson.present) {
      map['quality_json'] = Variable<String>(qualityJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isBest.present) {
      map['is_best'] = Variable<bool>(isBest.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (sentenceKey.present) {
      map['sentence_key'] = Variable<String>(sentenceKey.value);
    }
    if (wordFirst.present) {
      map['word_first'] = Variable<int>(wordFirst.value);
    }
    if (wordEnd.present) {
      map['word_end'] = Variable<int>(wordEnd.value);
    }
    if (analysisJson.present) {
      map['analysis_json'] = Variable<String>(analysisJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AttemptsCompanion(')
          ..write('id: $id, ')
          ..write('segmentId: $segmentId, ')
          ..write('revisionId: $revisionId, ')
          ..write('mode: $mode, ')
          ..write('speed: $speed, ')
          ..write('takeMediaId: $takeMediaId, ')
          ..write('qualityJson: $qualityJson, ')
          ..write('status: $status, ')
          ..write('isBest: $isBest, ')
          ..write('createdAt: $createdAt, ')
          ..write('sentenceKey: $sentenceKey, ')
          ..write('wordFirst: $wordFirst, ')
          ..write('wordEnd: $wordEnd, ')
          ..write('analysisJson: $analysisJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ComparisonsTable extends Comparisons
    with TableInfo<$ComparisonsTable, Comparison> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ComparisonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptIdMeta = const VerificationMeta(
    'attemptId',
  );
  @override
  late final GeneratedColumn<String> attemptId = GeneratedColumn<String>(
    'attempt_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES attempts (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _engineVersionMeta = const VerificationMeta(
    'engineVersion',
  );
  @override
  late final GeneratedColumn<String> engineVersion = GeneratedColumn<String>(
    'engine_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeMapMeta = const VerificationMeta(
    'timeMap',
  );
  @override
  late final GeneratedColumn<Uint8List> timeMap = GeneratedColumn<Uint8List>(
    'time_map',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _coverageMeta = const VerificationMeta(
    'coverage',
  );
  @override
  late final GeneratedColumn<double> coverage = GeneratedColumn<double>(
    'coverage',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _metricsJsonMeta = const VerificationMeta(
    'metricsJson',
  );
  @override
  late final GeneratedColumn<String> metricsJson = GeneratedColumn<String>(
    'metrics_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _evidenceJsonMeta = const VerificationMeta(
    'evidenceJson',
  );
  @override
  late final GeneratedColumn<String> evidenceJson = GeneratedColumn<String>(
    'evidence_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    attemptId,
    engineVersion,
    timeMap,
    coverage,
    metricsJson,
    evidenceJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'comparisons';
  @override
  VerificationContext validateIntegrity(
    Insertable<Comparison> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('attempt_id')) {
      context.handle(
        _attemptIdMeta,
        attemptId.isAcceptableOrUnknown(data['attempt_id']!, _attemptIdMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptIdMeta);
    }
    if (data.containsKey('engine_version')) {
      context.handle(
        _engineVersionMeta,
        engineVersion.isAcceptableOrUnknown(
          data['engine_version']!,
          _engineVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_engineVersionMeta);
    }
    if (data.containsKey('time_map')) {
      context.handle(
        _timeMapMeta,
        timeMap.isAcceptableOrUnknown(data['time_map']!, _timeMapMeta),
      );
    }
    if (data.containsKey('coverage')) {
      context.handle(
        _coverageMeta,
        coverage.isAcceptableOrUnknown(data['coverage']!, _coverageMeta),
      );
    } else if (isInserting) {
      context.missing(_coverageMeta);
    }
    if (data.containsKey('metrics_json')) {
      context.handle(
        _metricsJsonMeta,
        metricsJson.isAcceptableOrUnknown(
          data['metrics_json']!,
          _metricsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_metricsJsonMeta);
    }
    if (data.containsKey('evidence_json')) {
      context.handle(
        _evidenceJsonMeta,
        evidenceJson.isAcceptableOrUnknown(
          data['evidence_json']!,
          _evidenceJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_evidenceJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Comparison map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Comparison(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      attemptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_id'],
      )!,
      engineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}engine_version'],
      )!,
      timeMap: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}time_map'],
      ),
      coverage: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}coverage'],
      )!,
      metricsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}metrics_json'],
      )!,
      evidenceJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}evidence_json'],
      )!,
    );
  }

  @override
  $ComparisonsTable createAlias(String alias) {
    return $ComparisonsTable(attachedDatabase, alias);
  }
}

class Comparison extends DataClass implements Insertable<Comparison> {
  final String id;
  final String attemptId;
  final String engineVersion;
  final Uint8List? timeMap;
  final double coverage;
  final String metricsJson;
  final String evidenceJson;
  const Comparison({
    required this.id,
    required this.attemptId,
    required this.engineVersion,
    this.timeMap,
    required this.coverage,
    required this.metricsJson,
    required this.evidenceJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['attempt_id'] = Variable<String>(attemptId);
    map['engine_version'] = Variable<String>(engineVersion);
    if (!nullToAbsent || timeMap != null) {
      map['time_map'] = Variable<Uint8List>(timeMap);
    }
    map['coverage'] = Variable<double>(coverage);
    map['metrics_json'] = Variable<String>(metricsJson);
    map['evidence_json'] = Variable<String>(evidenceJson);
    return map;
  }

  ComparisonsCompanion toCompanion(bool nullToAbsent) {
    return ComparisonsCompanion(
      id: Value(id),
      attemptId: Value(attemptId),
      engineVersion: Value(engineVersion),
      timeMap: timeMap == null && nullToAbsent
          ? const Value.absent()
          : Value(timeMap),
      coverage: Value(coverage),
      metricsJson: Value(metricsJson),
      evidenceJson: Value(evidenceJson),
    );
  }

  factory Comparison.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Comparison(
      id: serializer.fromJson<String>(json['id']),
      attemptId: serializer.fromJson<String>(json['attemptId']),
      engineVersion: serializer.fromJson<String>(json['engineVersion']),
      timeMap: serializer.fromJson<Uint8List?>(json['timeMap']),
      coverage: serializer.fromJson<double>(json['coverage']),
      metricsJson: serializer.fromJson<String>(json['metricsJson']),
      evidenceJson: serializer.fromJson<String>(json['evidenceJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'attemptId': serializer.toJson<String>(attemptId),
      'engineVersion': serializer.toJson<String>(engineVersion),
      'timeMap': serializer.toJson<Uint8List?>(timeMap),
      'coverage': serializer.toJson<double>(coverage),
      'metricsJson': serializer.toJson<String>(metricsJson),
      'evidenceJson': serializer.toJson<String>(evidenceJson),
    };
  }

  Comparison copyWith({
    String? id,
    String? attemptId,
    String? engineVersion,
    Value<Uint8List?> timeMap = const Value.absent(),
    double? coverage,
    String? metricsJson,
    String? evidenceJson,
  }) => Comparison(
    id: id ?? this.id,
    attemptId: attemptId ?? this.attemptId,
    engineVersion: engineVersion ?? this.engineVersion,
    timeMap: timeMap.present ? timeMap.value : this.timeMap,
    coverage: coverage ?? this.coverage,
    metricsJson: metricsJson ?? this.metricsJson,
    evidenceJson: evidenceJson ?? this.evidenceJson,
  );
  Comparison copyWithCompanion(ComparisonsCompanion data) {
    return Comparison(
      id: data.id.present ? data.id.value : this.id,
      attemptId: data.attemptId.present ? data.attemptId.value : this.attemptId,
      engineVersion: data.engineVersion.present
          ? data.engineVersion.value
          : this.engineVersion,
      timeMap: data.timeMap.present ? data.timeMap.value : this.timeMap,
      coverage: data.coverage.present ? data.coverage.value : this.coverage,
      metricsJson: data.metricsJson.present
          ? data.metricsJson.value
          : this.metricsJson,
      evidenceJson: data.evidenceJson.present
          ? data.evidenceJson.value
          : this.evidenceJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Comparison(')
          ..write('id: $id, ')
          ..write('attemptId: $attemptId, ')
          ..write('engineVersion: $engineVersion, ')
          ..write('timeMap: $timeMap, ')
          ..write('coverage: $coverage, ')
          ..write('metricsJson: $metricsJson, ')
          ..write('evidenceJson: $evidenceJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    attemptId,
    engineVersion,
    $driftBlobEquality.hash(timeMap),
    coverage,
    metricsJson,
    evidenceJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Comparison &&
          other.id == this.id &&
          other.attemptId == this.attemptId &&
          other.engineVersion == this.engineVersion &&
          $driftBlobEquality.equals(other.timeMap, this.timeMap) &&
          other.coverage == this.coverage &&
          other.metricsJson == this.metricsJson &&
          other.evidenceJson == this.evidenceJson);
}

class ComparisonsCompanion extends UpdateCompanion<Comparison> {
  final Value<String> id;
  final Value<String> attemptId;
  final Value<String> engineVersion;
  final Value<Uint8List?> timeMap;
  final Value<double> coverage;
  final Value<String> metricsJson;
  final Value<String> evidenceJson;
  final Value<int> rowid;
  const ComparisonsCompanion({
    this.id = const Value.absent(),
    this.attemptId = const Value.absent(),
    this.engineVersion = const Value.absent(),
    this.timeMap = const Value.absent(),
    this.coverage = const Value.absent(),
    this.metricsJson = const Value.absent(),
    this.evidenceJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ComparisonsCompanion.insert({
    required String id,
    required String attemptId,
    required String engineVersion,
    this.timeMap = const Value.absent(),
    required double coverage,
    required String metricsJson,
    required String evidenceJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       attemptId = Value(attemptId),
       engineVersion = Value(engineVersion),
       coverage = Value(coverage),
       metricsJson = Value(metricsJson),
       evidenceJson = Value(evidenceJson);
  static Insertable<Comparison> custom({
    Expression<String>? id,
    Expression<String>? attemptId,
    Expression<String>? engineVersion,
    Expression<Uint8List>? timeMap,
    Expression<double>? coverage,
    Expression<String>? metricsJson,
    Expression<String>? evidenceJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (attemptId != null) 'attempt_id': attemptId,
      if (engineVersion != null) 'engine_version': engineVersion,
      if (timeMap != null) 'time_map': timeMap,
      if (coverage != null) 'coverage': coverage,
      if (metricsJson != null) 'metrics_json': metricsJson,
      if (evidenceJson != null) 'evidence_json': evidenceJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ComparisonsCompanion copyWith({
    Value<String>? id,
    Value<String>? attemptId,
    Value<String>? engineVersion,
    Value<Uint8List?>? timeMap,
    Value<double>? coverage,
    Value<String>? metricsJson,
    Value<String>? evidenceJson,
    Value<int>? rowid,
  }) {
    return ComparisonsCompanion(
      id: id ?? this.id,
      attemptId: attemptId ?? this.attemptId,
      engineVersion: engineVersion ?? this.engineVersion,
      timeMap: timeMap ?? this.timeMap,
      coverage: coverage ?? this.coverage,
      metricsJson: metricsJson ?? this.metricsJson,
      evidenceJson: evidenceJson ?? this.evidenceJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (attemptId.present) {
      map['attempt_id'] = Variable<String>(attemptId.value);
    }
    if (engineVersion.present) {
      map['engine_version'] = Variable<String>(engineVersion.value);
    }
    if (timeMap.present) {
      map['time_map'] = Variable<Uint8List>(timeMap.value);
    }
    if (coverage.present) {
      map['coverage'] = Variable<double>(coverage.value);
    }
    if (metricsJson.present) {
      map['metrics_json'] = Variable<String>(metricsJson.value);
    }
    if (evidenceJson.present) {
      map['evidence_json'] = Variable<String>(evidenceJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ComparisonsCompanion(')
          ..write('id: $id, ')
          ..write('attemptId: $attemptId, ')
          ..write('engineVersion: $engineVersion, ')
          ..write('timeMap: $timeMap, ')
          ..write('coverage: $coverage, ')
          ..write('metricsJson: $metricsJson, ')
          ..write('evidenceJson: $evidenceJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FeedbackItemsTable extends FeedbackItems
    with TableInfo<$FeedbackItemsTable, FeedbackItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FeedbackItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _comparisonIdMeta = const VerificationMeta(
    'comparisonId',
  );
  @override
  late final GeneratedColumn<String> comparisonId = GeneratedColumn<String>(
    'comparison_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES comparisons (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wordsJsonMeta = const VerificationMeta(
    'wordsJson',
  );
  @override
  late final GeneratedColumn<String> wordsJson = GeneratedColumn<String>(
    'words_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refStartUsMeta = const VerificationMeta(
    'refStartUs',
  );
  @override
  late final GeneratedColumn<int> refStartUs = GeneratedColumn<int>(
    'ref_start_us',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _refEndUsMeta = const VerificationMeta(
    'refEndUs',
  );
  @override
  late final GeneratedColumn<int> refEndUs = GeneratedColumn<int>(
    'ref_end_us',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _takeStartUsMeta = const VerificationMeta(
    'takeStartUs',
  );
  @override
  late final GeneratedColumn<int> takeStartUs = GeneratedColumn<int>(
    'take_start_us',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _takeEndUsMeta = const VerificationMeta(
    'takeEndUs',
  );
  @override
  late final GeneratedColumn<int> takeEndUs = GeneratedColumn<int>(
    'take_end_us',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _confidenceMeta = const VerificationMeta(
    'confidence',
  );
  @override
  late final GeneratedColumn<double> confidence = GeneratedColumn<double>(
    'confidence',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateIdMeta = const VerificationMeta(
    'templateId',
  );
  @override
  late final GeneratedColumn<String> templateId = GeneratedColumn<String>(
    'template_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _messageMeta = const VerificationMeta(
    'message',
  );
  @override
  late final GeneratedColumn<String> message = GeneratedColumn<String>(
    'message',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _userReactionMeta = const VerificationMeta(
    'userReaction',
  );
  @override
  late final GeneratedColumn<String> userReaction = GeneratedColumn<String>(
    'user_reaction',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    comparisonId,
    category,
    wordsJson,
    refStartUs,
    refEndUs,
    takeStartUs,
    takeEndUs,
    confidence,
    templateId,
    message,
    userReaction,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'feedback_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<FeedbackItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('comparison_id')) {
      context.handle(
        _comparisonIdMeta,
        comparisonId.isAcceptableOrUnknown(
          data['comparison_id']!,
          _comparisonIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_comparisonIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('words_json')) {
      context.handle(
        _wordsJsonMeta,
        wordsJson.isAcceptableOrUnknown(data['words_json']!, _wordsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_wordsJsonMeta);
    }
    if (data.containsKey('ref_start_us')) {
      context.handle(
        _refStartUsMeta,
        refStartUs.isAcceptableOrUnknown(
          data['ref_start_us']!,
          _refStartUsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_refStartUsMeta);
    }
    if (data.containsKey('ref_end_us')) {
      context.handle(
        _refEndUsMeta,
        refEndUs.isAcceptableOrUnknown(data['ref_end_us']!, _refEndUsMeta),
      );
    } else if (isInserting) {
      context.missing(_refEndUsMeta);
    }
    if (data.containsKey('take_start_us')) {
      context.handle(
        _takeStartUsMeta,
        takeStartUs.isAcceptableOrUnknown(
          data['take_start_us']!,
          _takeStartUsMeta,
        ),
      );
    }
    if (data.containsKey('take_end_us')) {
      context.handle(
        _takeEndUsMeta,
        takeEndUs.isAcceptableOrUnknown(data['take_end_us']!, _takeEndUsMeta),
      );
    }
    if (data.containsKey('confidence')) {
      context.handle(
        _confidenceMeta,
        confidence.isAcceptableOrUnknown(data['confidence']!, _confidenceMeta),
      );
    } else if (isInserting) {
      context.missing(_confidenceMeta);
    }
    if (data.containsKey('template_id')) {
      context.handle(
        _templateIdMeta,
        templateId.isAcceptableOrUnknown(data['template_id']!, _templateIdMeta),
      );
    } else if (isInserting) {
      context.missing(_templateIdMeta);
    }
    if (data.containsKey('message')) {
      context.handle(
        _messageMeta,
        message.isAcceptableOrUnknown(data['message']!, _messageMeta),
      );
    } else if (isInserting) {
      context.missing(_messageMeta);
    }
    if (data.containsKey('user_reaction')) {
      context.handle(
        _userReactionMeta,
        userReaction.isAcceptableOrUnknown(
          data['user_reaction']!,
          _userReactionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  FeedbackItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FeedbackItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      comparisonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}comparison_id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      wordsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}words_json'],
      )!,
      refStartUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ref_start_us'],
      )!,
      refEndUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ref_end_us'],
      )!,
      takeStartUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}take_start_us'],
      ),
      takeEndUs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}take_end_us'],
      ),
      confidence: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}confidence'],
      )!,
      templateId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template_id'],
      )!,
      message: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}message'],
      )!,
      userReaction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_reaction'],
      ),
    );
  }

  @override
  $FeedbackItemsTable createAlias(String alias) {
    return $FeedbackItemsTable(attachedDatabase, alias);
  }
}

class FeedbackItem extends DataClass implements Insertable<FeedbackItem> {
  final String id;
  final String comparisonId;

  /// melody | range | emphasis | rhythm | pauses | pace | linking | evidence
  final String category;
  final String wordsJson;
  final int refStartUs;
  final int refEndUs;
  final int? takeStartUs;
  final int? takeEndUs;
  final double confidence;
  final String templateId;
  final String message;

  /// null | accepted | dismissed | applied_next_try
  final String? userReaction;
  const FeedbackItem({
    required this.id,
    required this.comparisonId,
    required this.category,
    required this.wordsJson,
    required this.refStartUs,
    required this.refEndUs,
    this.takeStartUs,
    this.takeEndUs,
    required this.confidence,
    required this.templateId,
    required this.message,
    this.userReaction,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['comparison_id'] = Variable<String>(comparisonId);
    map['category'] = Variable<String>(category);
    map['words_json'] = Variable<String>(wordsJson);
    map['ref_start_us'] = Variable<int>(refStartUs);
    map['ref_end_us'] = Variable<int>(refEndUs);
    if (!nullToAbsent || takeStartUs != null) {
      map['take_start_us'] = Variable<int>(takeStartUs);
    }
    if (!nullToAbsent || takeEndUs != null) {
      map['take_end_us'] = Variable<int>(takeEndUs);
    }
    map['confidence'] = Variable<double>(confidence);
    map['template_id'] = Variable<String>(templateId);
    map['message'] = Variable<String>(message);
    if (!nullToAbsent || userReaction != null) {
      map['user_reaction'] = Variable<String>(userReaction);
    }
    return map;
  }

  FeedbackItemsCompanion toCompanion(bool nullToAbsent) {
    return FeedbackItemsCompanion(
      id: Value(id),
      comparisonId: Value(comparisonId),
      category: Value(category),
      wordsJson: Value(wordsJson),
      refStartUs: Value(refStartUs),
      refEndUs: Value(refEndUs),
      takeStartUs: takeStartUs == null && nullToAbsent
          ? const Value.absent()
          : Value(takeStartUs),
      takeEndUs: takeEndUs == null && nullToAbsent
          ? const Value.absent()
          : Value(takeEndUs),
      confidence: Value(confidence),
      templateId: Value(templateId),
      message: Value(message),
      userReaction: userReaction == null && nullToAbsent
          ? const Value.absent()
          : Value(userReaction),
    );
  }

  factory FeedbackItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FeedbackItem(
      id: serializer.fromJson<String>(json['id']),
      comparisonId: serializer.fromJson<String>(json['comparisonId']),
      category: serializer.fromJson<String>(json['category']),
      wordsJson: serializer.fromJson<String>(json['wordsJson']),
      refStartUs: serializer.fromJson<int>(json['refStartUs']),
      refEndUs: serializer.fromJson<int>(json['refEndUs']),
      takeStartUs: serializer.fromJson<int?>(json['takeStartUs']),
      takeEndUs: serializer.fromJson<int?>(json['takeEndUs']),
      confidence: serializer.fromJson<double>(json['confidence']),
      templateId: serializer.fromJson<String>(json['templateId']),
      message: serializer.fromJson<String>(json['message']),
      userReaction: serializer.fromJson<String?>(json['userReaction']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'comparisonId': serializer.toJson<String>(comparisonId),
      'category': serializer.toJson<String>(category),
      'wordsJson': serializer.toJson<String>(wordsJson),
      'refStartUs': serializer.toJson<int>(refStartUs),
      'refEndUs': serializer.toJson<int>(refEndUs),
      'takeStartUs': serializer.toJson<int?>(takeStartUs),
      'takeEndUs': serializer.toJson<int?>(takeEndUs),
      'confidence': serializer.toJson<double>(confidence),
      'templateId': serializer.toJson<String>(templateId),
      'message': serializer.toJson<String>(message),
      'userReaction': serializer.toJson<String?>(userReaction),
    };
  }

  FeedbackItem copyWith({
    String? id,
    String? comparisonId,
    String? category,
    String? wordsJson,
    int? refStartUs,
    int? refEndUs,
    Value<int?> takeStartUs = const Value.absent(),
    Value<int?> takeEndUs = const Value.absent(),
    double? confidence,
    String? templateId,
    String? message,
    Value<String?> userReaction = const Value.absent(),
  }) => FeedbackItem(
    id: id ?? this.id,
    comparisonId: comparisonId ?? this.comparisonId,
    category: category ?? this.category,
    wordsJson: wordsJson ?? this.wordsJson,
    refStartUs: refStartUs ?? this.refStartUs,
    refEndUs: refEndUs ?? this.refEndUs,
    takeStartUs: takeStartUs.present ? takeStartUs.value : this.takeStartUs,
    takeEndUs: takeEndUs.present ? takeEndUs.value : this.takeEndUs,
    confidence: confidence ?? this.confidence,
    templateId: templateId ?? this.templateId,
    message: message ?? this.message,
    userReaction: userReaction.present ? userReaction.value : this.userReaction,
  );
  FeedbackItem copyWithCompanion(FeedbackItemsCompanion data) {
    return FeedbackItem(
      id: data.id.present ? data.id.value : this.id,
      comparisonId: data.comparisonId.present
          ? data.comparisonId.value
          : this.comparisonId,
      category: data.category.present ? data.category.value : this.category,
      wordsJson: data.wordsJson.present ? data.wordsJson.value : this.wordsJson,
      refStartUs: data.refStartUs.present
          ? data.refStartUs.value
          : this.refStartUs,
      refEndUs: data.refEndUs.present ? data.refEndUs.value : this.refEndUs,
      takeStartUs: data.takeStartUs.present
          ? data.takeStartUs.value
          : this.takeStartUs,
      takeEndUs: data.takeEndUs.present ? data.takeEndUs.value : this.takeEndUs,
      confidence: data.confidence.present
          ? data.confidence.value
          : this.confidence,
      templateId: data.templateId.present
          ? data.templateId.value
          : this.templateId,
      message: data.message.present ? data.message.value : this.message,
      userReaction: data.userReaction.present
          ? data.userReaction.value
          : this.userReaction,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FeedbackItem(')
          ..write('id: $id, ')
          ..write('comparisonId: $comparisonId, ')
          ..write('category: $category, ')
          ..write('wordsJson: $wordsJson, ')
          ..write('refStartUs: $refStartUs, ')
          ..write('refEndUs: $refEndUs, ')
          ..write('takeStartUs: $takeStartUs, ')
          ..write('takeEndUs: $takeEndUs, ')
          ..write('confidence: $confidence, ')
          ..write('templateId: $templateId, ')
          ..write('message: $message, ')
          ..write('userReaction: $userReaction')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    comparisonId,
    category,
    wordsJson,
    refStartUs,
    refEndUs,
    takeStartUs,
    takeEndUs,
    confidence,
    templateId,
    message,
    userReaction,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FeedbackItem &&
          other.id == this.id &&
          other.comparisonId == this.comparisonId &&
          other.category == this.category &&
          other.wordsJson == this.wordsJson &&
          other.refStartUs == this.refStartUs &&
          other.refEndUs == this.refEndUs &&
          other.takeStartUs == this.takeStartUs &&
          other.takeEndUs == this.takeEndUs &&
          other.confidence == this.confidence &&
          other.templateId == this.templateId &&
          other.message == this.message &&
          other.userReaction == this.userReaction);
}

class FeedbackItemsCompanion extends UpdateCompanion<FeedbackItem> {
  final Value<String> id;
  final Value<String> comparisonId;
  final Value<String> category;
  final Value<String> wordsJson;
  final Value<int> refStartUs;
  final Value<int> refEndUs;
  final Value<int?> takeStartUs;
  final Value<int?> takeEndUs;
  final Value<double> confidence;
  final Value<String> templateId;
  final Value<String> message;
  final Value<String?> userReaction;
  final Value<int> rowid;
  const FeedbackItemsCompanion({
    this.id = const Value.absent(),
    this.comparisonId = const Value.absent(),
    this.category = const Value.absent(),
    this.wordsJson = const Value.absent(),
    this.refStartUs = const Value.absent(),
    this.refEndUs = const Value.absent(),
    this.takeStartUs = const Value.absent(),
    this.takeEndUs = const Value.absent(),
    this.confidence = const Value.absent(),
    this.templateId = const Value.absent(),
    this.message = const Value.absent(),
    this.userReaction = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FeedbackItemsCompanion.insert({
    required String id,
    required String comparisonId,
    required String category,
    required String wordsJson,
    required int refStartUs,
    required int refEndUs,
    this.takeStartUs = const Value.absent(),
    this.takeEndUs = const Value.absent(),
    required double confidence,
    required String templateId,
    required String message,
    this.userReaction = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       comparisonId = Value(comparisonId),
       category = Value(category),
       wordsJson = Value(wordsJson),
       refStartUs = Value(refStartUs),
       refEndUs = Value(refEndUs),
       confidence = Value(confidence),
       templateId = Value(templateId),
       message = Value(message);
  static Insertable<FeedbackItem> custom({
    Expression<String>? id,
    Expression<String>? comparisonId,
    Expression<String>? category,
    Expression<String>? wordsJson,
    Expression<int>? refStartUs,
    Expression<int>? refEndUs,
    Expression<int>? takeStartUs,
    Expression<int>? takeEndUs,
    Expression<double>? confidence,
    Expression<String>? templateId,
    Expression<String>? message,
    Expression<String>? userReaction,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (comparisonId != null) 'comparison_id': comparisonId,
      if (category != null) 'category': category,
      if (wordsJson != null) 'words_json': wordsJson,
      if (refStartUs != null) 'ref_start_us': refStartUs,
      if (refEndUs != null) 'ref_end_us': refEndUs,
      if (takeStartUs != null) 'take_start_us': takeStartUs,
      if (takeEndUs != null) 'take_end_us': takeEndUs,
      if (confidence != null) 'confidence': confidence,
      if (templateId != null) 'template_id': templateId,
      if (message != null) 'message': message,
      if (userReaction != null) 'user_reaction': userReaction,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FeedbackItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? comparisonId,
    Value<String>? category,
    Value<String>? wordsJson,
    Value<int>? refStartUs,
    Value<int>? refEndUs,
    Value<int?>? takeStartUs,
    Value<int?>? takeEndUs,
    Value<double>? confidence,
    Value<String>? templateId,
    Value<String>? message,
    Value<String?>? userReaction,
    Value<int>? rowid,
  }) {
    return FeedbackItemsCompanion(
      id: id ?? this.id,
      comparisonId: comparisonId ?? this.comparisonId,
      category: category ?? this.category,
      wordsJson: wordsJson ?? this.wordsJson,
      refStartUs: refStartUs ?? this.refStartUs,
      refEndUs: refEndUs ?? this.refEndUs,
      takeStartUs: takeStartUs ?? this.takeStartUs,
      takeEndUs: takeEndUs ?? this.takeEndUs,
      confidence: confidence ?? this.confidence,
      templateId: templateId ?? this.templateId,
      message: message ?? this.message,
      userReaction: userReaction ?? this.userReaction,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (comparisonId.present) {
      map['comparison_id'] = Variable<String>(comparisonId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (wordsJson.present) {
      map['words_json'] = Variable<String>(wordsJson.value);
    }
    if (refStartUs.present) {
      map['ref_start_us'] = Variable<int>(refStartUs.value);
    }
    if (refEndUs.present) {
      map['ref_end_us'] = Variable<int>(refEndUs.value);
    }
    if (takeStartUs.present) {
      map['take_start_us'] = Variable<int>(takeStartUs.value);
    }
    if (takeEndUs.present) {
      map['take_end_us'] = Variable<int>(takeEndUs.value);
    }
    if (confidence.present) {
      map['confidence'] = Variable<double>(confidence.value);
    }
    if (templateId.present) {
      map['template_id'] = Variable<String>(templateId.value);
    }
    if (message.present) {
      map['message'] = Variable<String>(message.value);
    }
    if (userReaction.present) {
      map['user_reaction'] = Variable<String>(userReaction.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FeedbackItemsCompanion(')
          ..write('id: $id, ')
          ..write('comparisonId: $comparisonId, ')
          ..write('category: $category, ')
          ..write('wordsJson: $wordsJson, ')
          ..write('refStartUs: $refStartUs, ')
          ..write('refEndUs: $refEndUs, ')
          ..write('takeStartUs: $takeStartUs, ')
          ..write('takeEndUs: $takeEndUs, ')
          ..write('confidence: $confidence, ')
          ..write('templateId: $templateId, ')
          ..write('message: $message, ')
          ..write('userReaction: $userReaction, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewItemsTable extends ReviewItems
    with TableInfo<$ReviewItemsTable, ReviewItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  @override
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES segments (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _skillMeta = const VerificationMeta('skill');
  @override
  late final GeneratedColumn<String> skill = GeneratedColumn<String>(
    'skill',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueAtMeta = const VerificationMeta('dueAt');
  @override
  late final GeneratedColumn<DateTime> dueAt = GeneratedColumn<DateTime>(
    'due_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('practiced'),
  );
  static const VerificationMeta _lastAttemptIdMeta = const VerificationMeta(
    'lastAttemptId',
  );
  @override
  late final GeneratedColumn<String> lastAttemptId = GeneratedColumn<String>(
    'last_attempt_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES attempts (id)',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    segmentId,
    skill,
    dueAt,
    intervalDays,
    state,
    lastAttemptId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('skill')) {
      context.handle(
        _skillMeta,
        skill.isAcceptableOrUnknown(data['skill']!, _skillMeta),
      );
    } else if (isInserting) {
      context.missing(_skillMeta);
    }
    if (data.containsKey('due_at')) {
      context.handle(
        _dueAtMeta,
        dueAt.isAcceptableOrUnknown(data['due_at']!, _dueAtMeta),
      );
    } else if (isInserting) {
      context.missing(_dueAtMeta);
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('last_attempt_id')) {
      context.handle(
        _lastAttemptIdMeta,
        lastAttemptId.isAcceptableOrUnknown(
          data['last_attempt_id']!,
          _lastAttemptIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewItem(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      skill: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}skill'],
      )!,
      dueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due_at'],
      )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      lastAttemptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_attempt_id'],
      ),
    );
  }

  @override
  $ReviewItemsTable createAlias(String alias) {
    return $ReviewItemsTable(attachedDatabase, alias);
  }
}

class ReviewItem extends DataClass implements Insertable<ReviewItem> {
  final String id;
  final String segmentId;
  final String skill;
  final DateTime dueAt;
  final int intervalDays;

  /// practiced | matched_with_help | recalled_independently
  final String state;
  final String? lastAttemptId;
  const ReviewItem({
    required this.id,
    required this.segmentId,
    required this.skill,
    required this.dueAt,
    required this.intervalDays,
    required this.state,
    this.lastAttemptId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['segment_id'] = Variable<String>(segmentId);
    map['skill'] = Variable<String>(skill);
    map['due_at'] = Variable<DateTime>(dueAt);
    map['interval_days'] = Variable<int>(intervalDays);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || lastAttemptId != null) {
      map['last_attempt_id'] = Variable<String>(lastAttemptId);
    }
    return map;
  }

  ReviewItemsCompanion toCompanion(bool nullToAbsent) {
    return ReviewItemsCompanion(
      id: Value(id),
      segmentId: Value(segmentId),
      skill: Value(skill),
      dueAt: Value(dueAt),
      intervalDays: Value(intervalDays),
      state: Value(state),
      lastAttemptId: lastAttemptId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastAttemptId),
    );
  }

  factory ReviewItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewItem(
      id: serializer.fromJson<String>(json['id']),
      segmentId: serializer.fromJson<String>(json['segmentId']),
      skill: serializer.fromJson<String>(json['skill']),
      dueAt: serializer.fromJson<DateTime>(json['dueAt']),
      intervalDays: serializer.fromJson<int>(json['intervalDays']),
      state: serializer.fromJson<String>(json['state']),
      lastAttemptId: serializer.fromJson<String?>(json['lastAttemptId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'segmentId': serializer.toJson<String>(segmentId),
      'skill': serializer.toJson<String>(skill),
      'dueAt': serializer.toJson<DateTime>(dueAt),
      'intervalDays': serializer.toJson<int>(intervalDays),
      'state': serializer.toJson<String>(state),
      'lastAttemptId': serializer.toJson<String?>(lastAttemptId),
    };
  }

  ReviewItem copyWith({
    String? id,
    String? segmentId,
    String? skill,
    DateTime? dueAt,
    int? intervalDays,
    String? state,
    Value<String?> lastAttemptId = const Value.absent(),
  }) => ReviewItem(
    id: id ?? this.id,
    segmentId: segmentId ?? this.segmentId,
    skill: skill ?? this.skill,
    dueAt: dueAt ?? this.dueAt,
    intervalDays: intervalDays ?? this.intervalDays,
    state: state ?? this.state,
    lastAttemptId: lastAttemptId.present
        ? lastAttemptId.value
        : this.lastAttemptId,
  );
  ReviewItem copyWithCompanion(ReviewItemsCompanion data) {
    return ReviewItem(
      id: data.id.present ? data.id.value : this.id,
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      skill: data.skill.present ? data.skill.value : this.skill,
      dueAt: data.dueAt.present ? data.dueAt.value : this.dueAt,
      intervalDays: data.intervalDays.present
          ? data.intervalDays.value
          : this.intervalDays,
      state: data.state.present ? data.state.value : this.state,
      lastAttemptId: data.lastAttemptId.present
          ? data.lastAttemptId.value
          : this.lastAttemptId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItem(')
          ..write('id: $id, ')
          ..write('segmentId: $segmentId, ')
          ..write('skill: $skill, ')
          ..write('dueAt: $dueAt, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('state: $state, ')
          ..write('lastAttemptId: $lastAttemptId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    segmentId,
    skill,
    dueAt,
    intervalDays,
    state,
    lastAttemptId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewItem &&
          other.id == this.id &&
          other.segmentId == this.segmentId &&
          other.skill == this.skill &&
          other.dueAt == this.dueAt &&
          other.intervalDays == this.intervalDays &&
          other.state == this.state &&
          other.lastAttemptId == this.lastAttemptId);
}

class ReviewItemsCompanion extends UpdateCompanion<ReviewItem> {
  final Value<String> id;
  final Value<String> segmentId;
  final Value<String> skill;
  final Value<DateTime> dueAt;
  final Value<int> intervalDays;
  final Value<String> state;
  final Value<String?> lastAttemptId;
  final Value<int> rowid;
  const ReviewItemsCompanion({
    this.id = const Value.absent(),
    this.segmentId = const Value.absent(),
    this.skill = const Value.absent(),
    this.dueAt = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.state = const Value.absent(),
    this.lastAttemptId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReviewItemsCompanion.insert({
    required String id,
    required String segmentId,
    required String skill,
    required DateTime dueAt,
    this.intervalDays = const Value.absent(),
    this.state = const Value.absent(),
    this.lastAttemptId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       segmentId = Value(segmentId),
       skill = Value(skill),
       dueAt = Value(dueAt);
  static Insertable<ReviewItem> custom({
    Expression<String>? id,
    Expression<String>? segmentId,
    Expression<String>? skill,
    Expression<DateTime>? dueAt,
    Expression<int>? intervalDays,
    Expression<String>? state,
    Expression<String>? lastAttemptId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (segmentId != null) 'segment_id': segmentId,
      if (skill != null) 'skill': skill,
      if (dueAt != null) 'due_at': dueAt,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (state != null) 'state': state,
      if (lastAttemptId != null) 'last_attempt_id': lastAttemptId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReviewItemsCompanion copyWith({
    Value<String>? id,
    Value<String>? segmentId,
    Value<String>? skill,
    Value<DateTime>? dueAt,
    Value<int>? intervalDays,
    Value<String>? state,
    Value<String?>? lastAttemptId,
    Value<int>? rowid,
  }) {
    return ReviewItemsCompanion(
      id: id ?? this.id,
      segmentId: segmentId ?? this.segmentId,
      skill: skill ?? this.skill,
      dueAt: dueAt ?? this.dueAt,
      intervalDays: intervalDays ?? this.intervalDays,
      state: state ?? this.state,
      lastAttemptId: lastAttemptId ?? this.lastAttemptId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (skill.present) {
      map['skill'] = Variable<String>(skill.value);
    }
    if (dueAt.present) {
      map['due_at'] = Variable<DateTime>(dueAt.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (lastAttemptId.present) {
      map['last_attempt_id'] = Variable<String>(lastAttemptId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewItemsCompanion(')
          ..write('id: $id, ')
          ..write('segmentId: $segmentId, ')
          ..write('skill: $skill, ')
          ..write('dueAt: $dueAt, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('state: $state, ')
          ..write('lastAttemptId: $lastAttemptId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PracticeSessionsTable extends PracticeSessions
    with TableInfo<$PracticeSessionsTable, PracticeSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PracticeSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _planJsonMeta = const VerificationMeta(
    'planJson',
  );
  @override
  late final GeneratedColumn<String> planJson = GeneratedColumn<String>(
    'plan_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _speakingMsMeta = const VerificationMeta(
    'speakingMs',
  );
  @override
  late final GeneratedColumn<int> speakingMs = GeneratedColumn<int>(
    'speaking_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _listeningMsMeta = const VerificationMeta(
    'listeningMs',
  );
  @override
  late final GeneratedColumn<int> listeningMs = GeneratedColumn<int>(
    'listening_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    startedAt,
    endedAt,
    planJson,
    speakingMs,
    listeningMs,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'practice_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PracticeSession> instance, {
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
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    if (data.containsKey('plan_json')) {
      context.handle(
        _planJsonMeta,
        planJson.isAcceptableOrUnknown(data['plan_json']!, _planJsonMeta),
      );
    }
    if (data.containsKey('speaking_ms')) {
      context.handle(
        _speakingMsMeta,
        speakingMs.isAcceptableOrUnknown(data['speaking_ms']!, _speakingMsMeta),
      );
    }
    if (data.containsKey('listening_ms')) {
      context.handle(
        _listeningMsMeta,
        listeningMs.isAcceptableOrUnknown(
          data['listening_ms']!,
          _listeningMsMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PracticeSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PracticeSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
      planJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plan_json'],
      ),
      speakingMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}speaking_ms'],
      )!,
      listeningMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}listening_ms'],
      )!,
    );
  }

  @override
  $PracticeSessionsTable createAlias(String alias) {
    return $PracticeSessionsTable(attachedDatabase, alias);
  }
}

class PracticeSession extends DataClass implements Insertable<PracticeSession> {
  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? planJson;
  final int speakingMs;
  final int listeningMs;
  const PracticeSession({
    required this.id,
    required this.startedAt,
    this.endedAt,
    this.planJson,
    required this.speakingMs,
    required this.listeningMs,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    if (!nullToAbsent || planJson != null) {
      map['plan_json'] = Variable<String>(planJson);
    }
    map['speaking_ms'] = Variable<int>(speakingMs);
    map['listening_ms'] = Variable<int>(listeningMs);
    return map;
  }

  PracticeSessionsCompanion toCompanion(bool nullToAbsent) {
    return PracticeSessionsCompanion(
      id: Value(id),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
      planJson: planJson == null && nullToAbsent
          ? const Value.absent()
          : Value(planJson),
      speakingMs: Value(speakingMs),
      listeningMs: Value(listeningMs),
    );
  }

  factory PracticeSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PracticeSession(
      id: serializer.fromJson<String>(json['id']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
      planJson: serializer.fromJson<String?>(json['planJson']),
      speakingMs: serializer.fromJson<int>(json['speakingMs']),
      listeningMs: serializer.fromJson<int>(json['listeningMs']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
      'planJson': serializer.toJson<String?>(planJson),
      'speakingMs': serializer.toJson<int>(speakingMs),
      'listeningMs': serializer.toJson<int>(listeningMs),
    };
  }

  PracticeSession copyWith({
    String? id,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
    Value<String?> planJson = const Value.absent(),
    int? speakingMs,
    int? listeningMs,
  }) => PracticeSession(
    id: id ?? this.id,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
    planJson: planJson.present ? planJson.value : this.planJson,
    speakingMs: speakingMs ?? this.speakingMs,
    listeningMs: listeningMs ?? this.listeningMs,
  );
  PracticeSession copyWithCompanion(PracticeSessionsCompanion data) {
    return PracticeSession(
      id: data.id.present ? data.id.value : this.id,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
      planJson: data.planJson.present ? data.planJson.value : this.planJson,
      speakingMs: data.speakingMs.present
          ? data.speakingMs.value
          : this.speakingMs,
      listeningMs: data.listeningMs.present
          ? data.listeningMs.value
          : this.listeningMs,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PracticeSession(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('planJson: $planJson, ')
          ..write('speakingMs: $speakingMs, ')
          ..write('listeningMs: $listeningMs')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, startedAt, endedAt, planJson, speakingMs, listeningMs);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PracticeSession &&
          other.id == this.id &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt &&
          other.planJson == this.planJson &&
          other.speakingMs == this.speakingMs &&
          other.listeningMs == this.listeningMs);
}

class PracticeSessionsCompanion extends UpdateCompanion<PracticeSession> {
  final Value<String> id;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  final Value<String?> planJson;
  final Value<int> speakingMs;
  final Value<int> listeningMs;
  final Value<int> rowid;
  const PracticeSessionsCompanion({
    this.id = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
    this.planJson = const Value.absent(),
    this.speakingMs = const Value.absent(),
    this.listeningMs = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PracticeSessionsCompanion.insert({
    required String id,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
    this.planJson = const Value.absent(),
    this.speakingMs = const Value.absent(),
    this.listeningMs = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       startedAt = Value(startedAt);
  static Insertable<PracticeSession> custom({
    Expression<String>? id,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
    Expression<String>? planJson,
    Expression<int>? speakingMs,
    Expression<int>? listeningMs,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
      if (planJson != null) 'plan_json': planJson,
      if (speakingMs != null) 'speaking_ms': speakingMs,
      if (listeningMs != null) 'listening_ms': listeningMs,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PracticeSessionsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
    Value<String?>? planJson,
    Value<int>? speakingMs,
    Value<int>? listeningMs,
    Value<int>? rowid,
  }) {
    return PracticeSessionsCompanion(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      planJson: planJson ?? this.planJson,
      speakingMs: speakingMs ?? this.speakingMs,
      listeningMs: listeningMs ?? this.listeningMs,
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
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    if (planJson.present) {
      map['plan_json'] = Variable<String>(planJson.value);
    }
    if (speakingMs.present) {
      map['speaking_ms'] = Variable<int>(speakingMs.value);
    }
    if (listeningMs.present) {
      map['listening_ms'] = Variable<int>(listeningMs.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PracticeSessionsCompanion(')
          ..write('id: $id, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt, ')
          ..write('planJson: $planJson, ')
          ..write('speakingMs: $speakingMs, ')
          ..write('listeningMs: $listeningMs, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JobsTable extends Jobs with TableInfo<$JobsTable, Job> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _operationMeta = const VerificationMeta(
    'operation',
  );
  @override
  late final GeneratedColumn<String> operation = GeneratedColumn<String>(
    'operation',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputHashMeta = const VerificationMeta(
    'inputHash',
  );
  @override
  late final GeneratedColumn<String> inputHash = GeneratedColumn<String>(
    'input_hash',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pipelineVersionMeta = const VerificationMeta(
    'pipelineVersion',
  );
  @override
  late final GeneratedColumn<String> pipelineVersion = GeneratedColumn<String>(
    'pipeline_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stageMeta = const VerificationMeta('stage');
  @override
  late final GeneratedColumn<String> stage = GeneratedColumn<String>(
    'stage',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<double> progress = GeneratedColumn<double>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _checkpointJsonMeta = const VerificationMeta(
    'checkpointJson',
  );
  @override
  late final GeneratedColumn<String> checkpointJson = GeneratedColumn<String>(
    'checkpoint_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMeta = const VerificationMeta('error');
  @override
  late final GeneratedColumn<String> error = GeneratedColumn<String>(
    'error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    operation,
    inputHash,
    pipelineVersion,
    stage,
    progress,
    checkpointJson,
    error,
    retryCount,
    lessonId,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<Job> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('operation')) {
      context.handle(
        _operationMeta,
        operation.isAcceptableOrUnknown(data['operation']!, _operationMeta),
      );
    } else if (isInserting) {
      context.missing(_operationMeta);
    }
    if (data.containsKey('input_hash')) {
      context.handle(
        _inputHashMeta,
        inputHash.isAcceptableOrUnknown(data['input_hash']!, _inputHashMeta),
      );
    } else if (isInserting) {
      context.missing(_inputHashMeta);
    }
    if (data.containsKey('pipeline_version')) {
      context.handle(
        _pipelineVersionMeta,
        pipelineVersion.isAcceptableOrUnknown(
          data['pipeline_version']!,
          _pipelineVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pipelineVersionMeta);
    }
    if (data.containsKey('stage')) {
      context.handle(
        _stageMeta,
        stage.isAcceptableOrUnknown(data['stage']!, _stageMeta),
      );
    } else if (isInserting) {
      context.missing(_stageMeta);
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    }
    if (data.containsKey('checkpoint_json')) {
      context.handle(
        _checkpointJsonMeta,
        checkpointJson.isAcceptableOrUnknown(
          data['checkpoint_json']!,
          _checkpointJsonMeta,
        ),
      );
    }
    if (data.containsKey('error')) {
      context.handle(
        _errorMeta,
        error.isAcceptableOrUnknown(data['error']!, _errorMeta),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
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
  Job map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Job(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      operation: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation'],
      )!,
      inputHash: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}input_hash'],
      )!,
      pipelineVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pipeline_version'],
      )!,
      stage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stage'],
      )!,
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress'],
      )!,
      checkpointJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checkpoint_json'],
      ),
      error: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error'],
      ),
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $JobsTable createAlias(String alias) {
    return $JobsTable(attachedDatabase, alias);
  }
}

class Job extends DataClass implements Insertable<Job> {
  final String id;
  final String operation;
  final String inputHash;
  final String pipelineVersion;

  /// queued | decoding | transcribing | synthesizing | aligning | segmenting
  /// | analyzing | needs_review | ready | failed | cancelled
  final String stage;
  final double progress;
  final String? checkpointJson;
  final String? error;
  final int retryCount;
  final String? lessonId;
  final DateTime updatedAt;
  const Job({
    required this.id,
    required this.operation,
    required this.inputHash,
    required this.pipelineVersion,
    required this.stage,
    required this.progress,
    this.checkpointJson,
    this.error,
    required this.retryCount,
    this.lessonId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['operation'] = Variable<String>(operation);
    map['input_hash'] = Variable<String>(inputHash);
    map['pipeline_version'] = Variable<String>(pipelineVersion);
    map['stage'] = Variable<String>(stage);
    map['progress'] = Variable<double>(progress);
    if (!nullToAbsent || checkpointJson != null) {
      map['checkpoint_json'] = Variable<String>(checkpointJson);
    }
    if (!nullToAbsent || error != null) {
      map['error'] = Variable<String>(error);
    }
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || lessonId != null) {
      map['lesson_id'] = Variable<String>(lessonId);
    }
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  JobsCompanion toCompanion(bool nullToAbsent) {
    return JobsCompanion(
      id: Value(id),
      operation: Value(operation),
      inputHash: Value(inputHash),
      pipelineVersion: Value(pipelineVersion),
      stage: Value(stage),
      progress: Value(progress),
      checkpointJson: checkpointJson == null && nullToAbsent
          ? const Value.absent()
          : Value(checkpointJson),
      error: error == null && nullToAbsent
          ? const Value.absent()
          : Value(error),
      retryCount: Value(retryCount),
      lessonId: lessonId == null && nullToAbsent
          ? const Value.absent()
          : Value(lessonId),
      updatedAt: Value(updatedAt),
    );
  }

  factory Job.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Job(
      id: serializer.fromJson<String>(json['id']),
      operation: serializer.fromJson<String>(json['operation']),
      inputHash: serializer.fromJson<String>(json['inputHash']),
      pipelineVersion: serializer.fromJson<String>(json['pipelineVersion']),
      stage: serializer.fromJson<String>(json['stage']),
      progress: serializer.fromJson<double>(json['progress']),
      checkpointJson: serializer.fromJson<String?>(json['checkpointJson']),
      error: serializer.fromJson<String?>(json['error']),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      lessonId: serializer.fromJson<String?>(json['lessonId']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'operation': serializer.toJson<String>(operation),
      'inputHash': serializer.toJson<String>(inputHash),
      'pipelineVersion': serializer.toJson<String>(pipelineVersion),
      'stage': serializer.toJson<String>(stage),
      'progress': serializer.toJson<double>(progress),
      'checkpointJson': serializer.toJson<String?>(checkpointJson),
      'error': serializer.toJson<String?>(error),
      'retryCount': serializer.toJson<int>(retryCount),
      'lessonId': serializer.toJson<String?>(lessonId),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  Job copyWith({
    String? id,
    String? operation,
    String? inputHash,
    String? pipelineVersion,
    String? stage,
    double? progress,
    Value<String?> checkpointJson = const Value.absent(),
    Value<String?> error = const Value.absent(),
    int? retryCount,
    Value<String?> lessonId = const Value.absent(),
    DateTime? updatedAt,
  }) => Job(
    id: id ?? this.id,
    operation: operation ?? this.operation,
    inputHash: inputHash ?? this.inputHash,
    pipelineVersion: pipelineVersion ?? this.pipelineVersion,
    stage: stage ?? this.stage,
    progress: progress ?? this.progress,
    checkpointJson: checkpointJson.present
        ? checkpointJson.value
        : this.checkpointJson,
    error: error.present ? error.value : this.error,
    retryCount: retryCount ?? this.retryCount,
    lessonId: lessonId.present ? lessonId.value : this.lessonId,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Job copyWithCompanion(JobsCompanion data) {
    return Job(
      id: data.id.present ? data.id.value : this.id,
      operation: data.operation.present ? data.operation.value : this.operation,
      inputHash: data.inputHash.present ? data.inputHash.value : this.inputHash,
      pipelineVersion: data.pipelineVersion.present
          ? data.pipelineVersion.value
          : this.pipelineVersion,
      stage: data.stage.present ? data.stage.value : this.stage,
      progress: data.progress.present ? data.progress.value : this.progress,
      checkpointJson: data.checkpointJson.present
          ? data.checkpointJson.value
          : this.checkpointJson,
      error: data.error.present ? data.error.value : this.error,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Job(')
          ..write('id: $id, ')
          ..write('operation: $operation, ')
          ..write('inputHash: $inputHash, ')
          ..write('pipelineVersion: $pipelineVersion, ')
          ..write('stage: $stage, ')
          ..write('progress: $progress, ')
          ..write('checkpointJson: $checkpointJson, ')
          ..write('error: $error, ')
          ..write('retryCount: $retryCount, ')
          ..write('lessonId: $lessonId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    operation,
    inputHash,
    pipelineVersion,
    stage,
    progress,
    checkpointJson,
    error,
    retryCount,
    lessonId,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Job &&
          other.id == this.id &&
          other.operation == this.operation &&
          other.inputHash == this.inputHash &&
          other.pipelineVersion == this.pipelineVersion &&
          other.stage == this.stage &&
          other.progress == this.progress &&
          other.checkpointJson == this.checkpointJson &&
          other.error == this.error &&
          other.retryCount == this.retryCount &&
          other.lessonId == this.lessonId &&
          other.updatedAt == this.updatedAt);
}

class JobsCompanion extends UpdateCompanion<Job> {
  final Value<String> id;
  final Value<String> operation;
  final Value<String> inputHash;
  final Value<String> pipelineVersion;
  final Value<String> stage;
  final Value<double> progress;
  final Value<String?> checkpointJson;
  final Value<String?> error;
  final Value<int> retryCount;
  final Value<String?> lessonId;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const JobsCompanion({
    this.id = const Value.absent(),
    this.operation = const Value.absent(),
    this.inputHash = const Value.absent(),
    this.pipelineVersion = const Value.absent(),
    this.stage = const Value.absent(),
    this.progress = const Value.absent(),
    this.checkpointJson = const Value.absent(),
    this.error = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JobsCompanion.insert({
    required String id,
    required String operation,
    required String inputHash,
    required String pipelineVersion,
    required String stage,
    this.progress = const Value.absent(),
    this.checkpointJson = const Value.absent(),
    this.error = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.lessonId = const Value.absent(),
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       operation = Value(operation),
       inputHash = Value(inputHash),
       pipelineVersion = Value(pipelineVersion),
       stage = Value(stage),
       updatedAt = Value(updatedAt);
  static Insertable<Job> custom({
    Expression<String>? id,
    Expression<String>? operation,
    Expression<String>? inputHash,
    Expression<String>? pipelineVersion,
    Expression<String>? stage,
    Expression<double>? progress,
    Expression<String>? checkpointJson,
    Expression<String>? error,
    Expression<int>? retryCount,
    Expression<String>? lessonId,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (operation != null) 'operation': operation,
      if (inputHash != null) 'input_hash': inputHash,
      if (pipelineVersion != null) 'pipeline_version': pipelineVersion,
      if (stage != null) 'stage': stage,
      if (progress != null) 'progress': progress,
      if (checkpointJson != null) 'checkpoint_json': checkpointJson,
      if (error != null) 'error': error,
      if (retryCount != null) 'retry_count': retryCount,
      if (lessonId != null) 'lesson_id': lessonId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JobsCompanion copyWith({
    Value<String>? id,
    Value<String>? operation,
    Value<String>? inputHash,
    Value<String>? pipelineVersion,
    Value<String>? stage,
    Value<double>? progress,
    Value<String?>? checkpointJson,
    Value<String?>? error,
    Value<int>? retryCount,
    Value<String?>? lessonId,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return JobsCompanion(
      id: id ?? this.id,
      operation: operation ?? this.operation,
      inputHash: inputHash ?? this.inputHash,
      pipelineVersion: pipelineVersion ?? this.pipelineVersion,
      stage: stage ?? this.stage,
      progress: progress ?? this.progress,
      checkpointJson: checkpointJson ?? this.checkpointJson,
      error: error ?? this.error,
      retryCount: retryCount ?? this.retryCount,
      lessonId: lessonId ?? this.lessonId,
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
    if (operation.present) {
      map['operation'] = Variable<String>(operation.value);
    }
    if (inputHash.present) {
      map['input_hash'] = Variable<String>(inputHash.value);
    }
    if (pipelineVersion.present) {
      map['pipeline_version'] = Variable<String>(pipelineVersion.value);
    }
    if (stage.present) {
      map['stage'] = Variable<String>(stage.value);
    }
    if (progress.present) {
      map['progress'] = Variable<double>(progress.value);
    }
    if (checkpointJson.present) {
      map['checkpoint_json'] = Variable<String>(checkpointJson.value);
    }
    if (error.present) {
      map['error'] = Variable<String>(error.value);
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JobsCompanion(')
          ..write('id: $id, ')
          ..write('operation: $operation, ')
          ..write('inputHash: $inputHash, ')
          ..write('pipelineVersion: $pipelineVersion, ')
          ..write('stage: $stage, ')
          ..write('progress: $progress, ')
          ..write('checkpointJson: $checkpointJson, ')
          ..write('error: $error, ')
          ..write('retryCount: $retryCount, ')
          ..write('lessonId: $lessonId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SentenceGroupsTable extends SentenceGroups
    with TableInfo<$SentenceGroupsTable, SentenceGroup> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SentenceGroupsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _ordinalMeta = const VerificationMeta(
    'ordinal',
  );
  @override
  late final GeneratedColumn<int> ordinal = GeneratedColumn<int>(
    'ordinal',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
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
  List<GeneratedColumn> get $columns => [id, name, ordinal, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sentence_groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<SentenceGroup> instance, {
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
    if (data.containsKey('ordinal')) {
      context.handle(
        _ordinalMeta,
        ordinal.isAcceptableOrUnknown(data['ordinal']!, _ordinalMeta),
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
  SentenceGroup map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SentenceGroup(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      ordinal: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ordinal'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SentenceGroupsTable createAlias(String alias) {
    return $SentenceGroupsTable(attachedDatabase, alias);
  }
}

class SentenceGroup extends DataClass implements Insertable<SentenceGroup> {
  final String id;
  final String name;
  final int ordinal;
  final DateTime createdAt;
  const SentenceGroup({
    required this.id,
    required this.name,
    required this.ordinal,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['ordinal'] = Variable<int>(ordinal);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SentenceGroupsCompanion toCompanion(bool nullToAbsent) {
    return SentenceGroupsCompanion(
      id: Value(id),
      name: Value(name),
      ordinal: Value(ordinal),
      createdAt: Value(createdAt),
    );
  }

  factory SentenceGroup.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SentenceGroup(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      ordinal: serializer.fromJson<int>(json['ordinal']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'ordinal': serializer.toJson<int>(ordinal),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SentenceGroup copyWith({
    String? id,
    String? name,
    int? ordinal,
    DateTime? createdAt,
  }) => SentenceGroup(
    id: id ?? this.id,
    name: name ?? this.name,
    ordinal: ordinal ?? this.ordinal,
    createdAt: createdAt ?? this.createdAt,
  );
  SentenceGroup copyWithCompanion(SentenceGroupsCompanion data) {
    return SentenceGroup(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      ordinal: data.ordinal.present ? data.ordinal.value : this.ordinal,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SentenceGroup(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ordinal: $ordinal, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, ordinal, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SentenceGroup &&
          other.id == this.id &&
          other.name == this.name &&
          other.ordinal == this.ordinal &&
          other.createdAt == this.createdAt);
}

class SentenceGroupsCompanion extends UpdateCompanion<SentenceGroup> {
  final Value<String> id;
  final Value<String> name;
  final Value<int> ordinal;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SentenceGroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.ordinal = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SentenceGroupsCompanion.insert({
    required String id,
    required String name,
    this.ordinal = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<SentenceGroup> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<int>? ordinal,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (ordinal != null) 'ordinal': ordinal,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SentenceGroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<int>? ordinal,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SentenceGroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      ordinal: ordinal ?? this.ordinal,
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
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (ordinal.present) {
      map['ordinal'] = Variable<int>(ordinal.value);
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
    return (StringBuffer('SentenceGroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ordinal: $ordinal, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SavedSentencesTable extends SavedSentences
    with TableInfo<$SavedSentencesTable, SavedSentence> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedSentencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sentence_groups (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _lessonIdMeta = const VerificationMeta(
    'lessonId',
  );
  @override
  late final GeneratedColumn<String> lessonId = GeneratedColumn<String>(
    'lesson_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES lessons (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _segmentIdMeta = const VerificationMeta(
    'segmentId',
  );
  @override
  late final GeneratedColumn<String> segmentId = GeneratedColumn<String>(
    'segment_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sentenceTextMeta = const VerificationMeta(
    'sentenceText',
  );
  @override
  late final GeneratedColumn<String> sentenceText = GeneratedColumn<String>(
    'sentence_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
    groupId,
    lessonId,
    segmentId,
    sentenceText,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_sentences';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedSentence> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('lesson_id')) {
      context.handle(
        _lessonIdMeta,
        lessonId.isAcceptableOrUnknown(data['lesson_id']!, _lessonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonIdMeta);
    }
    if (data.containsKey('segment_id')) {
      context.handle(
        _segmentIdMeta,
        segmentId.isAcceptableOrUnknown(data['segment_id']!, _segmentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_segmentIdMeta);
    }
    if (data.containsKey('sentence_text')) {
      context.handle(
        _sentenceTextMeta,
        sentenceText.isAcceptableOrUnknown(
          data['sentence_text']!,
          _sentenceTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sentenceTextMeta);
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
  SavedSentence map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedSentence(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      lessonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson_id'],
      )!,
      segmentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}segment_id'],
      )!,
      sentenceText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sentence_text'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SavedSentencesTable createAlias(String alias) {
    return $SavedSentencesTable(attachedDatabase, alias);
  }
}

class SavedSentence extends DataClass implements Insertable<SavedSentence> {
  final String id;
  final String groupId;
  final String lessonId;
  final String segmentId;
  final String sentenceText;
  final DateTime createdAt;
  const SavedSentence({
    required this.id,
    required this.groupId,
    required this.lessonId,
    required this.segmentId,
    required this.sentenceText,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    map['lesson_id'] = Variable<String>(lessonId);
    map['segment_id'] = Variable<String>(segmentId);
    map['sentence_text'] = Variable<String>(sentenceText);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SavedSentencesCompanion toCompanion(bool nullToAbsent) {
    return SavedSentencesCompanion(
      id: Value(id),
      groupId: Value(groupId),
      lessonId: Value(lessonId),
      segmentId: Value(segmentId),
      sentenceText: Value(sentenceText),
      createdAt: Value(createdAt),
    );
  }

  factory SavedSentence.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedSentence(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      lessonId: serializer.fromJson<String>(json['lessonId']),
      segmentId: serializer.fromJson<String>(json['segmentId']),
      sentenceText: serializer.fromJson<String>(json['sentenceText']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'lessonId': serializer.toJson<String>(lessonId),
      'segmentId': serializer.toJson<String>(segmentId),
      'sentenceText': serializer.toJson<String>(sentenceText),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SavedSentence copyWith({
    String? id,
    String? groupId,
    String? lessonId,
    String? segmentId,
    String? sentenceText,
    DateTime? createdAt,
  }) => SavedSentence(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    lessonId: lessonId ?? this.lessonId,
    segmentId: segmentId ?? this.segmentId,
    sentenceText: sentenceText ?? this.sentenceText,
    createdAt: createdAt ?? this.createdAt,
  );
  SavedSentence copyWithCompanion(SavedSentencesCompanion data) {
    return SavedSentence(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      lessonId: data.lessonId.present ? data.lessonId.value : this.lessonId,
      segmentId: data.segmentId.present ? data.segmentId.value : this.segmentId,
      sentenceText: data.sentenceText.present
          ? data.sentenceText.value
          : this.sentenceText,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedSentence(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('lessonId: $lessonId, ')
          ..write('segmentId: $segmentId, ')
          ..write('sentenceText: $sentenceText, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, groupId, lessonId, segmentId, sentenceText, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedSentence &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.lessonId == this.lessonId &&
          other.segmentId == this.segmentId &&
          other.sentenceText == this.sentenceText &&
          other.createdAt == this.createdAt);
}

class SavedSentencesCompanion extends UpdateCompanion<SavedSentence> {
  final Value<String> id;
  final Value<String> groupId;
  final Value<String> lessonId;
  final Value<String> segmentId;
  final Value<String> sentenceText;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SavedSentencesCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.lessonId = const Value.absent(),
    this.segmentId = const Value.absent(),
    this.sentenceText = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedSentencesCompanion.insert({
    required String id,
    required String groupId,
    required String lessonId,
    required String segmentId,
    required String sentenceText,
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupId = Value(groupId),
       lessonId = Value(lessonId),
       segmentId = Value(segmentId),
       sentenceText = Value(sentenceText),
       createdAt = Value(createdAt);
  static Insertable<SavedSentence> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? lessonId,
    Expression<String>? segmentId,
    Expression<String>? sentenceText,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (segmentId != null) 'segment_id': segmentId,
      if (sentenceText != null) 'sentence_text': sentenceText,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedSentencesCompanion copyWith({
    Value<String>? id,
    Value<String>? groupId,
    Value<String>? lessonId,
    Value<String>? segmentId,
    Value<String>? sentenceText,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return SavedSentencesCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      lessonId: lessonId ?? this.lessonId,
      segmentId: segmentId ?? this.segmentId,
      sentenceText: sentenceText ?? this.sentenceText,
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
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (lessonId.present) {
      map['lesson_id'] = Variable<String>(lessonId.value);
    }
    if (segmentId.present) {
      map['segment_id'] = Variable<String>(segmentId.value);
    }
    if (sentenceText.present) {
      map['sentence_text'] = Variable<String>(sentenceText.value);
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
    return (StringBuffer('SavedSentencesCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('lessonId: $lessonId, ')
          ..write('segmentId: $segmentId, ')
          ..write('sentenceText: $sentenceText, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$EchoDatabase extends GeneratedDatabase {
  _$EchoDatabase(QueryExecutor e) : super(e);
  $EchoDatabaseManager get managers => $EchoDatabaseManager(this);
  late final $ProfilesTable profiles = $ProfilesTable(this);
  late final $LessonsTable lessons = $LessonsTable(this);
  late final $SpeakersTable speakers = $SpeakersTable(this);
  late final $MediaItemsTable mediaItems = $MediaItemsTable(this);
  late final $RevisionsTable revisions = $RevisionsTable(this);
  late final $SegmentsTable segments = $SegmentsTable(this);
  late final $FeatureTracksTable featureTracks = $FeatureTracksTable(this);
  late final $AttemptsTable attempts = $AttemptsTable(this);
  late final $ComparisonsTable comparisons = $ComparisonsTable(this);
  late final $FeedbackItemsTable feedbackItems = $FeedbackItemsTable(this);
  late final $ReviewItemsTable reviewItems = $ReviewItemsTable(this);
  late final $PracticeSessionsTable practiceSessions = $PracticeSessionsTable(
    this,
  );
  late final $JobsTable jobs = $JobsTable(this);
  late final $SentenceGroupsTable sentenceGroups = $SentenceGroupsTable(this);
  late final $SavedSentencesTable savedSentences = $SavedSentencesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    profiles,
    lessons,
    speakers,
    mediaItems,
    revisions,
    segments,
    featureTracks,
    attempts,
    comparisons,
    feedbackItems,
    reviewItems,
    practiceSessions,
    jobs,
    sentenceGroups,
    savedSentences,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'lessons',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('speakers', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'lessons',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('revisions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'revisions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('segments', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'media_items',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('feature_tracks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'segments',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('attempts', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'attempts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('comparisons', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'comparisons',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('feedback_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'segments',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('review_items', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'lessons',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('jobs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sentence_groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('saved_sentences', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'lessons',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('saved_sentences', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ProfilesTableCreateCompanionBuilder =
    ProfilesCompanion Function({
      required String id,
      Value<String> goal,
      Value<int> dailyMinutes,
      Value<String> retentionPolicy,
      Value<double?> baselineHz,
      Value<DateTime?> baselineMeasuredAt,
      Value<String?> inputDeviceId,
      Value<String?> outputDeviceId,
      Value<int?> latencyUs,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$ProfilesTableUpdateCompanionBuilder =
    ProfilesCompanion Function({
      Value<String> id,
      Value<String> goal,
      Value<int> dailyMinutes,
      Value<String> retentionPolicy,
      Value<double?> baselineHz,
      Value<DateTime?> baselineMeasuredAt,
      Value<String?> inputDeviceId,
      Value<String?> outputDeviceId,
      Value<int?> latencyUs,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$ProfilesTableFilterComposer
    extends Composer<_$EchoDatabase, $ProfilesTable> {
  $$ProfilesTableFilterComposer({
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

  ColumnFilters<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyMinutes => $composableBuilder(
    column: $table.dailyMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get retentionPolicy => $composableBuilder(
    column: $table.retentionPolicy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get baselineMeasuredAt => $composableBuilder(
    column: $table.baselineMeasuredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inputDeviceId => $composableBuilder(
    column: $table.inputDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outputDeviceId => $composableBuilder(
    column: $table.outputDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get latencyUs => $composableBuilder(
    column: $table.latencyUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ProfilesTableOrderingComposer
    extends Composer<_$EchoDatabase, $ProfilesTable> {
  $$ProfilesTableOrderingComposer({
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

  ColumnOrderings<String> get goal => $composableBuilder(
    column: $table.goal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyMinutes => $composableBuilder(
    column: $table.dailyMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get retentionPolicy => $composableBuilder(
    column: $table.retentionPolicy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get baselineMeasuredAt => $composableBuilder(
    column: $table.baselineMeasuredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inputDeviceId => $composableBuilder(
    column: $table.inputDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outputDeviceId => $composableBuilder(
    column: $table.outputDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get latencyUs => $composableBuilder(
    column: $table.latencyUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProfilesTableAnnotationComposer
    extends Composer<_$EchoDatabase, $ProfilesTable> {
  $$ProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get goal =>
      $composableBuilder(column: $table.goal, builder: (column) => column);

  GeneratedColumn<int> get dailyMinutes => $composableBuilder(
    column: $table.dailyMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get retentionPolicy => $composableBuilder(
    column: $table.retentionPolicy,
    builder: (column) => column,
  );

  GeneratedColumn<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get baselineMeasuredAt => $composableBuilder(
    column: $table.baselineMeasuredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get inputDeviceId => $composableBuilder(
    column: $table.inputDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outputDeviceId => $composableBuilder(
    column: $table.outputDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get latencyUs =>
      $composableBuilder(column: $table.latencyUs, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$ProfilesTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $ProfilesTable,
          Profile,
          $$ProfilesTableFilterComposer,
          $$ProfilesTableOrderingComposer,
          $$ProfilesTableAnnotationComposer,
          $$ProfilesTableCreateCompanionBuilder,
          $$ProfilesTableUpdateCompanionBuilder,
          (Profile, BaseReferences<_$EchoDatabase, $ProfilesTable, Profile>),
          Profile,
          PrefetchHooks Function()
        > {
  $$ProfilesTableTableManager(_$EchoDatabase db, $ProfilesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProfilesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProfilesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> goal = const Value.absent(),
                Value<int> dailyMinutes = const Value.absent(),
                Value<String> retentionPolicy = const Value.absent(),
                Value<double?> baselineHz = const Value.absent(),
                Value<DateTime?> baselineMeasuredAt = const Value.absent(),
                Value<String?> inputDeviceId = const Value.absent(),
                Value<String?> outputDeviceId = const Value.absent(),
                Value<int?> latencyUs = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion(
                id: id,
                goal: goal,
                dailyMinutes: dailyMinutes,
                retentionPolicy: retentionPolicy,
                baselineHz: baselineHz,
                baselineMeasuredAt: baselineMeasuredAt,
                inputDeviceId: inputDeviceId,
                outputDeviceId: outputDeviceId,
                latencyUs: latencyUs,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String> goal = const Value.absent(),
                Value<int> dailyMinutes = const Value.absent(),
                Value<String> retentionPolicy = const Value.absent(),
                Value<double?> baselineHz = const Value.absent(),
                Value<DateTime?> baselineMeasuredAt = const Value.absent(),
                Value<String?> inputDeviceId = const Value.absent(),
                Value<String?> outputDeviceId = const Value.absent(),
                Value<int?> latencyUs = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => ProfilesCompanion.insert(
                id: id,
                goal: goal,
                dailyMinutes: dailyMinutes,
                retentionPolicy: retentionPolicy,
                baselineHz: baselineHz,
                baselineMeasuredAt: baselineMeasuredAt,
                inputDeviceId: inputDeviceId,
                outputDeviceId: outputDeviceId,
                latencyUs: latencyUs,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProfilesTable, Profile>(table),
                  BaseReferences<_$EchoDatabase, $ProfilesTable, Profile>(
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

typedef $$ProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $ProfilesTable,
      Profile,
      $$ProfilesTableFilterComposer,
      $$ProfilesTableOrderingComposer,
      $$ProfilesTableAnnotationComposer,
      $$ProfilesTableCreateCompanionBuilder,
      $$ProfilesTableUpdateCompanionBuilder,
      (Profile, BaseReferences<_$EchoDatabase, $ProfilesTable, Profile>),
      Profile,
      PrefetchHooks Function()
    >;
typedef $$LessonsTableCreateCompanionBuilder =
    LessonsCompanion Function({
      required String id,
      required String title,
      required String sourceType,
      Value<String> tagsJson,
      Value<String?> coverPath,
      Value<String?> activeRevisionId,
      Value<String> status,
      Value<bool> favorite,
      Value<String?> lastPositionJson,
      required DateTime createdAt,
      Value<DateTime?> lastOpenedAt,
      Value<int> rowid,
    });
typedef $$LessonsTableUpdateCompanionBuilder =
    LessonsCompanion Function({
      Value<String> id,
      Value<String> title,
      Value<String> sourceType,
      Value<String> tagsJson,
      Value<String?> coverPath,
      Value<String?> activeRevisionId,
      Value<String> status,
      Value<bool> favorite,
      Value<String?> lastPositionJson,
      Value<DateTime> createdAt,
      Value<DateTime?> lastOpenedAt,
      Value<int> rowid,
    });

final class $$LessonsTableReferences
    extends BaseReferences<_$EchoDatabase, $LessonsTable, Lesson> {
  $$LessonsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SpeakersTable, List<Speaker>> _speakersRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.speakers,
    aliasName: 'lessons__id__speakers__lesson_id',
  );

  $$SpeakersTableProcessedTableManager get speakersRefs {
    final manager = $$SpeakersTableTableManager(
      $_db,
      $_db.speakers,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_speakersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$RevisionsTable, List<Revision>>
  _revisionsRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.revisions,
    aliasName: 'lessons__id__revisions__lesson_id',
  );

  $$RevisionsTableProcessedTableManager get revisionsRefs {
    final manager = $$RevisionsTableTableManager(
      $_db,
      $_db.revisions,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_revisionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$JobsTable, List<Job>> _jobsRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.jobs,
    aliasName: 'lessons__id__jobs__lesson_id',
  );

  $$JobsTableProcessedTableManager get jobsRefs {
    final manager = $$JobsTableTableManager(
      $_db,
      $_db.jobs,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_jobsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SavedSentencesTable, List<SavedSentence>>
  _savedSentencesRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.savedSentences,
    aliasName: 'lessons__id__saved_sentences__lesson_id',
  );

  $$SavedSentencesTableProcessedTableManager get savedSentencesRefs {
    final manager = $$SavedSentencesTableTableManager(
      $_db,
      $_db.savedSentences,
    ).filter((f) => f.lessonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_savedSentencesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LessonsTableFilterComposer
    extends Composer<_$EchoDatabase, $LessonsTable> {
  $$LessonsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get activeRevisionId => $composableBuilder(
    column: $table.activeRevisionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastPositionJson => $composableBuilder(
    column: $table.lastPositionJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> speakersRefs(
    Expression<bool> Function($$SpeakersTableFilterComposer f) f,
  ) {
    final $$SpeakersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.speakers,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeakersTableFilterComposer(
            $db: $db,
            $table: $db.speakers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> revisionsRefs(
    Expression<bool> Function($$RevisionsTableFilterComposer f) f,
  ) {
    final $$RevisionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableFilterComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> jobsRefs(
    Expression<bool> Function($$JobsTableFilterComposer f) f,
  ) {
    final $$JobsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.jobs,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JobsTableFilterComposer(
            $db: $db,
            $table: $db.jobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> savedSentencesRefs(
    Expression<bool> Function($$SavedSentencesTableFilterComposer f) f,
  ) {
    final $$SavedSentencesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedSentences,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedSentencesTableFilterComposer(
            $db: $db,
            $table: $db.savedSentences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LessonsTableOrderingComposer
    extends Composer<_$EchoDatabase, $LessonsTable> {
  $$LessonsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverPath => $composableBuilder(
    column: $table.coverPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get activeRevisionId => $composableBuilder(
    column: $table.activeRevisionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get favorite => $composableBuilder(
    column: $table.favorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastPositionJson => $composableBuilder(
    column: $table.lastPositionJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LessonsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $LessonsTable> {
  $$LessonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get sourceType => $composableBuilder(
    column: $table.sourceType,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<String> get coverPath =>
      $composableBuilder(column: $table.coverPath, builder: (column) => column);

  GeneratedColumn<String> get activeRevisionId => $composableBuilder(
    column: $table.activeRevisionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get favorite =>
      $composableBuilder(column: $table.favorite, builder: (column) => column);

  GeneratedColumn<String> get lastPositionJson => $composableBuilder(
    column: $table.lastPositionJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get lastOpenedAt => $composableBuilder(
    column: $table.lastOpenedAt,
    builder: (column) => column,
  );

  Expression<T> speakersRefs<T extends Object>(
    Expression<T> Function($$SpeakersTableAnnotationComposer a) f,
  ) {
    final $$SpeakersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.speakers,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeakersTableAnnotationComposer(
            $db: $db,
            $table: $db.speakers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> revisionsRefs<T extends Object>(
    Expression<T> Function($$RevisionsTableAnnotationComposer a) f,
  ) {
    final $$RevisionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableAnnotationComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> jobsRefs<T extends Object>(
    Expression<T> Function($$JobsTableAnnotationComposer a) f,
  ) {
    final $$JobsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.jobs,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$JobsTableAnnotationComposer(
            $db: $db,
            $table: $db.jobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> savedSentencesRefs<T extends Object>(
    Expression<T> Function($$SavedSentencesTableAnnotationComposer a) f,
  ) {
    final $$SavedSentencesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedSentences,
      getReferencedColumn: (t) => t.lessonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedSentencesTableAnnotationComposer(
            $db: $db,
            $table: $db.savedSentences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LessonsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $LessonsTable,
          Lesson,
          $$LessonsTableFilterComposer,
          $$LessonsTableOrderingComposer,
          $$LessonsTableAnnotationComposer,
          $$LessonsTableCreateCompanionBuilder,
          $$LessonsTableUpdateCompanionBuilder,
          (Lesson, $$LessonsTableReferences),
          Lesson,
          PrefetchHooks Function({
            bool speakersRefs,
            bool revisionsRefs,
            bool jobsRefs,
            bool savedSentencesRefs,
          })
        > {
  $$LessonsTableTableManager(_$EchoDatabase db, $LessonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LessonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LessonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LessonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> sourceType = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> activeRevisionId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<String?> lastPositionJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> lastOpenedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonsCompanion(
                id: id,
                title: title,
                sourceType: sourceType,
                tagsJson: tagsJson,
                coverPath: coverPath,
                activeRevisionId: activeRevisionId,
                status: status,
                favorite: favorite,
                lastPositionJson: lastPositionJson,
                createdAt: createdAt,
                lastOpenedAt: lastOpenedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String sourceType,
                Value<String> tagsJson = const Value.absent(),
                Value<String?> coverPath = const Value.absent(),
                Value<String?> activeRevisionId = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> favorite = const Value.absent(),
                Value<String?> lastPositionJson = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> lastOpenedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LessonsCompanion.insert(
                id: id,
                title: title,
                sourceType: sourceType,
                tagsJson: tagsJson,
                coverPath: coverPath,
                activeRevisionId: activeRevisionId,
                status: status,
                favorite: favorite,
                lastPositionJson: lastPositionJson,
                createdAt: createdAt,
                lastOpenedAt: lastOpenedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LessonsTable, Lesson>(table),
                  $$LessonsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                speakersRefs = false,
                revisionsRefs = false,
                jobsRefs = false,
                savedSentencesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (speakersRefs) db.speakers,
                    if (revisionsRefs) db.revisions,
                    if (jobsRefs) db.jobs,
                    if (savedSentencesRefs) db.savedSentences,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (speakersRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          Speaker,
                          $SpeakersTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._speakersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).speakersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (revisionsRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          Revision,
                          $RevisionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._revisionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).revisionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (jobsRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          Job,
                          $JobsTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._jobsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(db, table, p0).jobsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                      if (savedSentencesRefs)
                        await $_getPrefetchedDataByColumns<
                          Lesson,
                          $LessonsTable,
                          SavedSentence,
                          $SavedSentencesTable
                        >(
                          currentTable: table,
                          referencedTable: $$LessonsTableReferences
                              ._savedSentencesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LessonsTableReferences(
                                db,
                                table,
                                p0,
                              ).savedSentencesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'lesson_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LessonsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $LessonsTable,
      Lesson,
      $$LessonsTableFilterComposer,
      $$LessonsTableOrderingComposer,
      $$LessonsTableAnnotationComposer,
      $$LessonsTableCreateCompanionBuilder,
      $$LessonsTableUpdateCompanionBuilder,
      (Lesson, $$LessonsTableReferences),
      Lesson,
      PrefetchHooks Function({
        bool speakersRefs,
        bool revisionsRefs,
        bool jobsRefs,
        bool savedSentencesRefs,
      })
    >;
typedef $$SpeakersTableCreateCompanionBuilder =
    SpeakersCompanion Function({
      required String id,
      required String lessonId,
      required String label,
      Value<double?> baselineHz,
      Value<bool> isSynthetic,
      Value<String?> voiceId,
      Value<int> rowid,
    });
typedef $$SpeakersTableUpdateCompanionBuilder =
    SpeakersCompanion Function({
      Value<String> id,
      Value<String> lessonId,
      Value<String> label,
      Value<double?> baselineHz,
      Value<bool> isSynthetic,
      Value<String?> voiceId,
      Value<int> rowid,
    });

final class $$SpeakersTableReferences
    extends BaseReferences<_$EchoDatabase, $SpeakersTable, Speaker> {
  $$SpeakersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LessonsTable _lessonIdTable(_$EchoDatabase db) =>
      db.lessons.createAlias('speakers__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SegmentsTable, List<Segment>> _segmentsRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.segments,
    aliasName: 'speakers__id__segments__speaker_id',
  );

  $$SegmentsTableProcessedTableManager get segmentsRefs {
    final manager = $$SegmentsTableTableManager(
      $_db,
      $_db.segments,
    ).filter((f) => f.speakerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_segmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SpeakersTableFilterComposer
    extends Composer<_$EchoDatabase, $SpeakersTable> {
  $$SpeakersTableFilterComposer({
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

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSynthetic => $composableBuilder(
    column: $table.isSynthetic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voiceId => $composableBuilder(
    column: $table.voiceId,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> segmentsRefs(
    Expression<bool> Function($$SegmentsTableFilterComposer f) f,
  ) {
    final $$SegmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.speakerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableFilterComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpeakersTableOrderingComposer
    extends Composer<_$EchoDatabase, $SpeakersTable> {
  $$SpeakersTableOrderingComposer({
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

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSynthetic => $composableBuilder(
    column: $table.isSynthetic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voiceId => $composableBuilder(
    column: $table.voiceId,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SpeakersTableAnnotationComposer
    extends Composer<_$EchoDatabase, $SpeakersTable> {
  $$SpeakersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isSynthetic => $composableBuilder(
    column: $table.isSynthetic,
    builder: (column) => column,
  );

  GeneratedColumn<String> get voiceId =>
      $composableBuilder(column: $table.voiceId, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> segmentsRefs<T extends Object>(
    Expression<T> Function($$SegmentsTableAnnotationComposer a) f,
  ) {
    final $$SegmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.speakerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SpeakersTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $SpeakersTable,
          Speaker,
          $$SpeakersTableFilterComposer,
          $$SpeakersTableOrderingComposer,
          $$SpeakersTableAnnotationComposer,
          $$SpeakersTableCreateCompanionBuilder,
          $$SpeakersTableUpdateCompanionBuilder,
          (Speaker, $$SpeakersTableReferences),
          Speaker,
          PrefetchHooks Function({bool lessonId, bool segmentsRefs})
        > {
  $$SpeakersTableTableManager(_$EchoDatabase db, $SpeakersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpeakersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpeakersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpeakersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<double?> baselineHz = const Value.absent(),
                Value<bool> isSynthetic = const Value.absent(),
                Value<String?> voiceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpeakersCompanion(
                id: id,
                lessonId: lessonId,
                label: label,
                baselineHz: baselineHz,
                isSynthetic: isSynthetic,
                voiceId: voiceId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                required String label,
                Value<double?> baselineHz = const Value.absent(),
                Value<bool> isSynthetic = const Value.absent(),
                Value<String?> voiceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SpeakersCompanion.insert(
                id: id,
                lessonId: lessonId,
                label: label,
                baselineHz: baselineHz,
                isSynthetic: isSynthetic,
                voiceId: voiceId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SpeakersTable, Speaker>(table),
                  $$SpeakersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false, segmentsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (segmentsRefs) db.segments],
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
                    if (lessonId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.lessonId,
                                referencedTable: $$SpeakersTableReferences
                                    ._lessonIdTable(db),
                                referencedColumn: $$SpeakersTableReferences
                                    ._lessonIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (segmentsRefs)
                    await $_getPrefetchedDataByColumns<
                      Speaker,
                      $SpeakersTable,
                      Segment,
                      $SegmentsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SpeakersTableReferences
                          ._segmentsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SpeakersTableReferences(db, table, p0).segmentsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'speaker_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SpeakersTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $SpeakersTable,
      Speaker,
      $$SpeakersTableFilterComposer,
      $$SpeakersTableOrderingComposer,
      $$SpeakersTableAnnotationComposer,
      $$SpeakersTableCreateCompanionBuilder,
      $$SpeakersTableUpdateCompanionBuilder,
      (Speaker, $$SpeakersTableReferences),
      Speaker,
      PrefetchHooks Function({bool lessonId, bool segmentsRefs})
    >;
typedef $$MediaItemsTableCreateCompanionBuilder =
    MediaItemsCompanion Function({
      required String id,
      required String relativePath,
      required String checksum,
      required int durationUs,
      required int channels,
      required int sampleRate,
      required String origin,
      Value<String?> rights,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$MediaItemsTableUpdateCompanionBuilder =
    MediaItemsCompanion Function({
      Value<String> id,
      Value<String> relativePath,
      Value<String> checksum,
      Value<int> durationUs,
      Value<int> channels,
      Value<int> sampleRate,
      Value<String> origin,
      Value<String?> rights,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$MediaItemsTableReferences
    extends BaseReferences<_$EchoDatabase, $MediaItemsTable, MediaItem> {
  $$MediaItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$RevisionsTable, List<Revision>>
  _revisionsRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.revisions,
    aliasName: 'media_items__id__revisions__media_id',
  );

  $$RevisionsTableProcessedTableManager get revisionsRefs {
    final manager = $$RevisionsTableTableManager(
      $_db,
      $_db.revisions,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_revisionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$FeatureTracksTable, List<FeatureTrack>>
  _featureTracksRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.featureTracks,
    aliasName: 'media_items__id__feature_tracks__media_id',
  );

  $$FeatureTracksTableProcessedTableManager get featureTracksRefs {
    final manager = $$FeatureTracksTableTableManager(
      $_db,
      $_db.featureTracks,
    ).filter((f) => f.mediaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_featureTracksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AttemptsTable, List<Attempt>> _attemptsRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.attempts,
    aliasName: 'media_items__id__attempts__take_media_id',
  );

  $$AttemptsTableProcessedTableManager get attemptsRefs {
    final manager = $$AttemptsTableTableManager(
      $_db,
      $_db.attempts,
    ).filter((f) => f.takeMediaId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_attemptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MediaItemsTableFilterComposer
    extends Composer<_$EchoDatabase, $MediaItemsTable> {
  $$MediaItemsTableFilterComposer({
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

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationUs => $composableBuilder(
    column: $table.durationUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get channels => $composableBuilder(
    column: $table.channels,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sampleRate => $composableBuilder(
    column: $table.sampleRate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rights => $composableBuilder(
    column: $table.rights,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> revisionsRefs(
    Expression<bool> Function($$RevisionsTableFilterComposer f) f,
  ) {
    final $$RevisionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableFilterComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> featureTracksRefs(
    Expression<bool> Function($$FeatureTracksTableFilterComposer f) f,
  ) {
    final $$FeatureTracksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.featureTracks,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeatureTracksTableFilterComposer(
            $db: $db,
            $table: $db.featureTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> attemptsRefs(
    Expression<bool> Function($$AttemptsTableFilterComposer f) f,
  ) {
    final $$AttemptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.takeMediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableFilterComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MediaItemsTableOrderingComposer
    extends Composer<_$EchoDatabase, $MediaItemsTable> {
  $$MediaItemsTableOrderingComposer({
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

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationUs => $composableBuilder(
    column: $table.durationUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get channels => $composableBuilder(
    column: $table.channels,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sampleRate => $composableBuilder(
    column: $table.sampleRate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get origin => $composableBuilder(
    column: $table.origin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rights => $composableBuilder(
    column: $table.rights,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MediaItemsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $MediaItemsTable> {
  $$MediaItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<int> get durationUs => $composableBuilder(
    column: $table.durationUs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get channels =>
      $composableBuilder(column: $table.channels, builder: (column) => column);

  GeneratedColumn<int> get sampleRate => $composableBuilder(
    column: $table.sampleRate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get origin =>
      $composableBuilder(column: $table.origin, builder: (column) => column);

  GeneratedColumn<String> get rights =>
      $composableBuilder(column: $table.rights, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> revisionsRefs<T extends Object>(
    Expression<T> Function($$RevisionsTableAnnotationComposer a) f,
  ) {
    final $$RevisionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableAnnotationComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> featureTracksRefs<T extends Object>(
    Expression<T> Function($$FeatureTracksTableAnnotationComposer a) f,
  ) {
    final $$FeatureTracksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.featureTracks,
      getReferencedColumn: (t) => t.mediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeatureTracksTableAnnotationComposer(
            $db: $db,
            $table: $db.featureTracks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> attemptsRefs<T extends Object>(
    Expression<T> Function($$AttemptsTableAnnotationComposer a) f,
  ) {
    final $$AttemptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.takeMediaId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableAnnotationComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MediaItemsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $MediaItemsTable,
          MediaItem,
          $$MediaItemsTableFilterComposer,
          $$MediaItemsTableOrderingComposer,
          $$MediaItemsTableAnnotationComposer,
          $$MediaItemsTableCreateCompanionBuilder,
          $$MediaItemsTableUpdateCompanionBuilder,
          (MediaItem, $$MediaItemsTableReferences),
          MediaItem,
          PrefetchHooks Function({
            bool revisionsRefs,
            bool featureTracksRefs,
            bool attemptsRefs,
          })
        > {
  $$MediaItemsTableTableManager(_$EchoDatabase db, $MediaItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MediaItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MediaItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MediaItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String> checksum = const Value.absent(),
                Value<int> durationUs = const Value.absent(),
                Value<int> channels = const Value.absent(),
                Value<int> sampleRate = const Value.absent(),
                Value<String> origin = const Value.absent(),
                Value<String?> rights = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MediaItemsCompanion(
                id: id,
                relativePath: relativePath,
                checksum: checksum,
                durationUs: durationUs,
                channels: channels,
                sampleRate: sampleRate,
                origin: origin,
                rights: rights,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String relativePath,
                required String checksum,
                required int durationUs,
                required int channels,
                required int sampleRate,
                required String origin,
                Value<String?> rights = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => MediaItemsCompanion.insert(
                id: id,
                relativePath: relativePath,
                checksum: checksum,
                durationUs: durationUs,
                channels: channels,
                sampleRate: sampleRate,
                origin: origin,
                rights: rights,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MediaItemsTable, MediaItem>(table),
                  $$MediaItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                revisionsRefs = false,
                featureTracksRefs = false,
                attemptsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (revisionsRefs) db.revisions,
                    if (featureTracksRefs) db.featureTracks,
                    if (attemptsRefs) db.attempts,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (revisionsRefs)
                        await $_getPrefetchedDataByColumns<
                          MediaItem,
                          $MediaItemsTable,
                          Revision,
                          $RevisionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._revisionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).revisionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'media_id',
                          typedResults: items,
                        ),
                      if (featureTracksRefs)
                        await $_getPrefetchedDataByColumns<
                          MediaItem,
                          $MediaItemsTable,
                          FeatureTrack,
                          $FeatureTracksTable
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._featureTracksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).featureTracksRefs,
                          currentColumn: 'id',
                          referencedColumn: 'media_id',
                          typedResults: items,
                        ),
                      if (attemptsRefs)
                        await $_getPrefetchedDataByColumns<
                          MediaItem,
                          $MediaItemsTable,
                          Attempt,
                          $AttemptsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MediaItemsTableReferences
                              ._attemptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MediaItemsTableReferences(
                                db,
                                table,
                                p0,
                              ).attemptsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'take_media_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MediaItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $MediaItemsTable,
      MediaItem,
      $$MediaItemsTableFilterComposer,
      $$MediaItemsTableOrderingComposer,
      $$MediaItemsTableAnnotationComposer,
      $$MediaItemsTableCreateCompanionBuilder,
      $$MediaItemsTableUpdateCompanionBuilder,
      (MediaItem, $$MediaItemsTableReferences),
      MediaItem,
      PrefetchHooks Function({
        bool revisionsRefs,
        bool featureTracksRefs,
        bool attemptsRefs,
      })
    >;
typedef $$RevisionsTableCreateCompanionBuilder =
    RevisionsCompanion Function({
      required String id,
      required String lessonId,
      Value<String?> originalText,
      Value<String?> spokenText,
      Value<String?> mediaId,
      Value<String?> voice,
      required String pipelineVersion,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$RevisionsTableUpdateCompanionBuilder =
    RevisionsCompanion Function({
      Value<String> id,
      Value<String> lessonId,
      Value<String?> originalText,
      Value<String?> spokenText,
      Value<String?> mediaId,
      Value<String?> voice,
      Value<String> pipelineVersion,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$RevisionsTableReferences
    extends BaseReferences<_$EchoDatabase, $RevisionsTable, Revision> {
  $$RevisionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LessonsTable _lessonIdTable(_$EchoDatabase db) =>
      db.lessons.createAlias('revisions__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MediaItemsTable _mediaIdTable(_$EchoDatabase db) =>
      db.mediaItems.createAlias('revisions__media_id__media_items__id');

  $$MediaItemsTableProcessedTableManager? get mediaId {
    final $_column = $_itemColumn<String>('media_id');
    if ($_column == null) return null;
    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SegmentsTable, List<Segment>> _segmentsRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.segments,
    aliasName: 'revisions__id__segments__revision_id',
  );

  $$SegmentsTableProcessedTableManager get segmentsRefs {
    final manager = $$SegmentsTableTableManager(
      $_db,
      $_db.segments,
    ).filter((f) => f.revisionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_segmentsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AttemptsTable, List<Attempt>> _attemptsRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.attempts,
    aliasName: 'revisions__id__attempts__revision_id',
  );

  $$AttemptsTableProcessedTableManager get attemptsRefs {
    final manager = $$AttemptsTableTableManager(
      $_db,
      $_db.attempts,
    ).filter((f) => f.revisionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_attemptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$RevisionsTableFilterComposer
    extends Composer<_$EchoDatabase, $RevisionsTable> {
  $$RevisionsTableFilterComposer({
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

  ColumnFilters<String> get originalText => $composableBuilder(
    column: $table.originalText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get spokenText => $composableBuilder(
    column: $table.spokenText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get voice => $composableBuilder(
    column: $table.voice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> segmentsRefs(
    Expression<bool> Function($$SegmentsTableFilterComposer f) f,
  ) {
    final $$SegmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.revisionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableFilterComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> attemptsRefs(
    Expression<bool> Function($$AttemptsTableFilterComposer f) f,
  ) {
    final $$AttemptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.revisionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableFilterComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RevisionsTableOrderingComposer
    extends Composer<_$EchoDatabase, $RevisionsTable> {
  $$RevisionsTableOrderingComposer({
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

  ColumnOrderings<String> get originalText => $composableBuilder(
    column: $table.originalText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get spokenText => $composableBuilder(
    column: $table.spokenText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get voice => $composableBuilder(
    column: $table.voice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$RevisionsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $RevisionsTable> {
  $$RevisionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get originalText => $composableBuilder(
    column: $table.originalText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get spokenText => $composableBuilder(
    column: $table.spokenText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get voice =>
      $composableBuilder(column: $table.voice, builder: (column) => column);

  GeneratedColumn<String> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> segmentsRefs<T extends Object>(
    Expression<T> Function($$SegmentsTableAnnotationComposer a) f,
  ) {
    final $$SegmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.revisionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> attemptsRefs<T extends Object>(
    Expression<T> Function($$AttemptsTableAnnotationComposer a) f,
  ) {
    final $$AttemptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.revisionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableAnnotationComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$RevisionsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $RevisionsTable,
          Revision,
          $$RevisionsTableFilterComposer,
          $$RevisionsTableOrderingComposer,
          $$RevisionsTableAnnotationComposer,
          $$RevisionsTableCreateCompanionBuilder,
          $$RevisionsTableUpdateCompanionBuilder,
          (Revision, $$RevisionsTableReferences),
          Revision,
          PrefetchHooks Function({
            bool lessonId,
            bool mediaId,
            bool segmentsRefs,
            bool attemptsRefs,
          })
        > {
  $$RevisionsTableTableManager(_$EchoDatabase db, $RevisionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RevisionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RevisionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RevisionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String?> originalText = const Value.absent(),
                Value<String?> spokenText = const Value.absent(),
                Value<String?> mediaId = const Value.absent(),
                Value<String?> voice = const Value.absent(),
                Value<String> pipelineVersion = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RevisionsCompanion(
                id: id,
                lessonId: lessonId,
                originalText: originalText,
                spokenText: spokenText,
                mediaId: mediaId,
                voice: voice,
                pipelineVersion: pipelineVersion,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String lessonId,
                Value<String?> originalText = const Value.absent(),
                Value<String?> spokenText = const Value.absent(),
                Value<String?> mediaId = const Value.absent(),
                Value<String?> voice = const Value.absent(),
                required String pipelineVersion,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => RevisionsCompanion.insert(
                id: id,
                lessonId: lessonId,
                originalText: originalText,
                spokenText: spokenText,
                mediaId: mediaId,
                voice: voice,
                pipelineVersion: pipelineVersion,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RevisionsTable, Revision>(table),
                  $$RevisionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                lessonId = false,
                mediaId = false,
                segmentsRefs = false,
                attemptsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (segmentsRefs) db.segments,
                    if (attemptsRefs) db.attempts,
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
                        if (lessonId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.lessonId,
                                    referencedTable: $$RevisionsTableReferences
                                        ._lessonIdTable(db),
                                    referencedColumn: $$RevisionsTableReferences
                                        ._lessonIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (mediaId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.mediaId,
                                    referencedTable: $$RevisionsTableReferences
                                        ._mediaIdTable(db),
                                    referencedColumn: $$RevisionsTableReferences
                                        ._mediaIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (segmentsRefs)
                        await $_getPrefetchedDataByColumns<
                          Revision,
                          $RevisionsTable,
                          Segment,
                          $SegmentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RevisionsTableReferences
                              ._segmentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RevisionsTableReferences(
                                db,
                                table,
                                p0,
                              ).segmentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'revision_id',
                          typedResults: items,
                        ),
                      if (attemptsRefs)
                        await $_getPrefetchedDataByColumns<
                          Revision,
                          $RevisionsTable,
                          Attempt,
                          $AttemptsTable
                        >(
                          currentTable: table,
                          referencedTable: $$RevisionsTableReferences
                              ._attemptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$RevisionsTableReferences(
                                db,
                                table,
                                p0,
                              ).attemptsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'revision_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$RevisionsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $RevisionsTable,
      Revision,
      $$RevisionsTableFilterComposer,
      $$RevisionsTableOrderingComposer,
      $$RevisionsTableAnnotationComposer,
      $$RevisionsTableCreateCompanionBuilder,
      $$RevisionsTableUpdateCompanionBuilder,
      (Revision, $$RevisionsTableReferences),
      Revision,
      PrefetchHooks Function({
        bool lessonId,
        bool mediaId,
        bool segmentsRefs,
        bool attemptsRefs,
      })
    >;
typedef $$SegmentsTableCreateCompanionBuilder =
    SegmentsCompanion Function({
      required String id,
      required String revisionId,
      Value<String?> parentId,
      required String type,
      Value<String?> speakerId,
      required int ordinal,
      required int startUs,
      required int endUs,
      Value<String> segmentText,
      Value<double?> confidence,
      Value<int?> dictStress,
      Value<bool> uncertain,
      Value<String?> detailJson,
      Value<int> rowid,
    });
typedef $$SegmentsTableUpdateCompanionBuilder =
    SegmentsCompanion Function({
      Value<String> id,
      Value<String> revisionId,
      Value<String?> parentId,
      Value<String> type,
      Value<String?> speakerId,
      Value<int> ordinal,
      Value<int> startUs,
      Value<int> endUs,
      Value<String> segmentText,
      Value<double?> confidence,
      Value<int?> dictStress,
      Value<bool> uncertain,
      Value<String?> detailJson,
      Value<int> rowid,
    });

final class $$SegmentsTableReferences
    extends BaseReferences<_$EchoDatabase, $SegmentsTable, Segment> {
  $$SegmentsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $RevisionsTable _revisionIdTable(_$EchoDatabase db) =>
      db.revisions.createAlias('segments__revision_id__revisions__id');

  $$RevisionsTableProcessedTableManager get revisionId {
    final $_column = $_itemColumn<String>('revision_id')!;

    final manager = $$RevisionsTableTableManager(
      $_db,
      $_db.revisions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_revisionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SpeakersTable _speakerIdTable(_$EchoDatabase db) =>
      db.speakers.createAlias('segments__speaker_id__speakers__id');

  $$SpeakersTableProcessedTableManager? get speakerId {
    final $_column = $_itemColumn<String>('speaker_id');
    if ($_column == null) return null;
    final manager = $$SpeakersTableTableManager(
      $_db,
      $_db.speakers,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_speakerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$AttemptsTable, List<Attempt>> _attemptsRefsTable(
    _$EchoDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.attempts,
    aliasName: 'segments__id__attempts__segment_id',
  );

  $$AttemptsTableProcessedTableManager get attemptsRefs {
    final manager = $$AttemptsTableTableManager(
      $_db,
      $_db.attempts,
    ).filter((f) => f.segmentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_attemptsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReviewItemsTable, List<ReviewItem>>
  _reviewItemsRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.reviewItems,
    aliasName: 'segments__id__review_items__segment_id',
  );

  $$ReviewItemsTableProcessedTableManager get reviewItemsRefs {
    final manager = $$ReviewItemsTableTableManager(
      $_db,
      $_db.reviewItems,
    ).filter((f) => f.segmentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_reviewItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SegmentsTableFilterComposer
    extends Composer<_$EchoDatabase, $SegmentsTable> {
  $$SegmentsTableFilterComposer({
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

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startUs => $composableBuilder(
    column: $table.startUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endUs => $composableBuilder(
    column: $table.endUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get segmentText => $composableBuilder(
    column: $table.segmentText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dictStress => $composableBuilder(
    column: $table.dictStress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get uncertain => $composableBuilder(
    column: $table.uncertain,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnFilters(column),
  );

  $$RevisionsTableFilterComposer get revisionId {
    final $$RevisionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.revisionId,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableFilterComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpeakersTableFilterComposer get speakerId {
    final $$SpeakersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speakerId,
      referencedTable: $db.speakers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeakersTableFilterComposer(
            $db: $db,
            $table: $db.speakers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> attemptsRefs(
    Expression<bool> Function($$AttemptsTableFilterComposer f) f,
  ) {
    final $$AttemptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableFilterComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> reviewItemsRefs(
    Expression<bool> Function($$ReviewItemsTableFilterComposer f) f,
  ) {
    final $$ReviewItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewItems,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewItemsTableFilterComposer(
            $db: $db,
            $table: $db.reviewItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SegmentsTableOrderingComposer
    extends Composer<_$EchoDatabase, $SegmentsTable> {
  $$SegmentsTableOrderingComposer({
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

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startUs => $composableBuilder(
    column: $table.startUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endUs => $composableBuilder(
    column: $table.endUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get segmentText => $composableBuilder(
    column: $table.segmentText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dictStress => $composableBuilder(
    column: $table.dictStress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get uncertain => $composableBuilder(
    column: $table.uncertain,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$RevisionsTableOrderingComposer get revisionId {
    final $$RevisionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.revisionId,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableOrderingComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpeakersTableOrderingComposer get speakerId {
    final $$SpeakersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speakerId,
      referencedTable: $db.speakers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeakersTableOrderingComposer(
            $db: $db,
            $table: $db.speakers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SegmentsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $SegmentsTable> {
  $$SegmentsTableAnnotationComposer({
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

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<int> get ordinal =>
      $composableBuilder(column: $table.ordinal, builder: (column) => column);

  GeneratedColumn<int> get startUs =>
      $composableBuilder(column: $table.startUs, builder: (column) => column);

  GeneratedColumn<int> get endUs =>
      $composableBuilder(column: $table.endUs, builder: (column) => column);

  GeneratedColumn<String> get segmentText => $composableBuilder(
    column: $table.segmentText,
    builder: (column) => column,
  );

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dictStress => $composableBuilder(
    column: $table.dictStress,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get uncertain =>
      $composableBuilder(column: $table.uncertain, builder: (column) => column);

  GeneratedColumn<String> get detailJson => $composableBuilder(
    column: $table.detailJson,
    builder: (column) => column,
  );

  $$RevisionsTableAnnotationComposer get revisionId {
    final $$RevisionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.revisionId,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableAnnotationComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SpeakersTableAnnotationComposer get speakerId {
    final $$SpeakersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.speakerId,
      referencedTable: $db.speakers,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SpeakersTableAnnotationComposer(
            $db: $db,
            $table: $db.speakers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> attemptsRefs<T extends Object>(
    Expression<T> Function($$AttemptsTableAnnotationComposer a) f,
  ) {
    final $$AttemptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableAnnotationComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> reviewItemsRefs<T extends Object>(
    Expression<T> Function($$ReviewItemsTableAnnotationComposer a) f,
  ) {
    final $$ReviewItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewItems,
      getReferencedColumn: (t) => t.segmentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.reviewItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SegmentsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $SegmentsTable,
          Segment,
          $$SegmentsTableFilterComposer,
          $$SegmentsTableOrderingComposer,
          $$SegmentsTableAnnotationComposer,
          $$SegmentsTableCreateCompanionBuilder,
          $$SegmentsTableUpdateCompanionBuilder,
          (Segment, $$SegmentsTableReferences),
          Segment,
          PrefetchHooks Function({
            bool revisionId,
            bool speakerId,
            bool attemptsRefs,
            bool reviewItemsRefs,
          })
        > {
  $$SegmentsTableTableManager(_$EchoDatabase db, $SegmentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SegmentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SegmentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SegmentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> revisionId = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> speakerId = const Value.absent(),
                Value<int> ordinal = const Value.absent(),
                Value<int> startUs = const Value.absent(),
                Value<int> endUs = const Value.absent(),
                Value<String> segmentText = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<int?> dictStress = const Value.absent(),
                Value<bool> uncertain = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SegmentsCompanion(
                id: id,
                revisionId: revisionId,
                parentId: parentId,
                type: type,
                speakerId: speakerId,
                ordinal: ordinal,
                startUs: startUs,
                endUs: endUs,
                segmentText: segmentText,
                confidence: confidence,
                dictStress: dictStress,
                uncertain: uncertain,
                detailJson: detailJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String revisionId,
                Value<String?> parentId = const Value.absent(),
                required String type,
                Value<String?> speakerId = const Value.absent(),
                required int ordinal,
                required int startUs,
                required int endUs,
                Value<String> segmentText = const Value.absent(),
                Value<double?> confidence = const Value.absent(),
                Value<int?> dictStress = const Value.absent(),
                Value<bool> uncertain = const Value.absent(),
                Value<String?> detailJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SegmentsCompanion.insert(
                id: id,
                revisionId: revisionId,
                parentId: parentId,
                type: type,
                speakerId: speakerId,
                ordinal: ordinal,
                startUs: startUs,
                endUs: endUs,
                segmentText: segmentText,
                confidence: confidence,
                dictStress: dictStress,
                uncertain: uncertain,
                detailJson: detailJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SegmentsTable, Segment>(table),
                  $$SegmentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                revisionId = false,
                speakerId = false,
                attemptsRefs = false,
                reviewItemsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (attemptsRefs) db.attempts,
                    if (reviewItemsRefs) db.reviewItems,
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
                        if (revisionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.revisionId,
                                    referencedTable: $$SegmentsTableReferences
                                        ._revisionIdTable(db),
                                    referencedColumn: $$SegmentsTableReferences
                                        ._revisionIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (speakerId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.speakerId,
                                    referencedTable: $$SegmentsTableReferences
                                        ._speakerIdTable(db),
                                    referencedColumn: $$SegmentsTableReferences
                                        ._speakerIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (attemptsRefs)
                        await $_getPrefetchedDataByColumns<
                          Segment,
                          $SegmentsTable,
                          Attempt,
                          $AttemptsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SegmentsTableReferences
                              ._attemptsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SegmentsTableReferences(
                                db,
                                table,
                                p0,
                              ).attemptsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'segment_id',
                          typedResults: items,
                        ),
                      if (reviewItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Segment,
                          $SegmentsTable,
                          ReviewItem,
                          $ReviewItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SegmentsTableReferences
                              ._reviewItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SegmentsTableReferences(
                                db,
                                table,
                                p0,
                              ).reviewItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'segment_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SegmentsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $SegmentsTable,
      Segment,
      $$SegmentsTableFilterComposer,
      $$SegmentsTableOrderingComposer,
      $$SegmentsTableAnnotationComposer,
      $$SegmentsTableCreateCompanionBuilder,
      $$SegmentsTableUpdateCompanionBuilder,
      (Segment, $$SegmentsTableReferences),
      Segment,
      PrefetchHooks Function({
        bool revisionId,
        bool speakerId,
        bool attemptsRefs,
        bool reviewItemsRefs,
      })
    >;
typedef $$FeatureTracksTableCreateCompanionBuilder =
    FeatureTracksCompanion Function({
      required String id,
      required String mediaId,
      required String kind,
      required String extractorVersion,
      required int hopUs,
      Value<double?> baselineHz,
      required String cachePath,
      Value<int> rowid,
    });
typedef $$FeatureTracksTableUpdateCompanionBuilder =
    FeatureTracksCompanion Function({
      Value<String> id,
      Value<String> mediaId,
      Value<String> kind,
      Value<String> extractorVersion,
      Value<int> hopUs,
      Value<double?> baselineHz,
      Value<String> cachePath,
      Value<int> rowid,
    });

final class $$FeatureTracksTableReferences
    extends BaseReferences<_$EchoDatabase, $FeatureTracksTable, FeatureTrack> {
  $$FeatureTracksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $MediaItemsTable _mediaIdTable(_$EchoDatabase db) =>
      db.mediaItems.createAlias('feature_tracks__media_id__media_items__id');

  $$MediaItemsTableProcessedTableManager get mediaId {
    final $_column = $_itemColumn<String>('media_id')!;

    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_mediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FeatureTracksTableFilterComposer
    extends Composer<_$EchoDatabase, $FeatureTracksTable> {
  $$FeatureTracksTableFilterComposer({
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

  ColumnFilters<String> get extractorVersion => $composableBuilder(
    column: $table.extractorVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hopUs => $composableBuilder(
    column: $table.hopUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cachePath => $composableBuilder(
    column: $table.cachePath,
    builder: (column) => ColumnFilters(column),
  );

  $$MediaItemsTableFilterComposer get mediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeatureTracksTableOrderingComposer
    extends Composer<_$EchoDatabase, $FeatureTracksTable> {
  $$FeatureTracksTableOrderingComposer({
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

  ColumnOrderings<String> get extractorVersion => $composableBuilder(
    column: $table.extractorVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hopUs => $composableBuilder(
    column: $table.hopUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cachePath => $composableBuilder(
    column: $table.cachePath,
    builder: (column) => ColumnOrderings(column),
  );

  $$MediaItemsTableOrderingComposer get mediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeatureTracksTableAnnotationComposer
    extends Composer<_$EchoDatabase, $FeatureTracksTable> {
  $$FeatureTracksTableAnnotationComposer({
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

  GeneratedColumn<String> get extractorVersion => $composableBuilder(
    column: $table.extractorVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hopUs =>
      $composableBuilder(column: $table.hopUs, builder: (column) => column);

  GeneratedColumn<double> get baselineHz => $composableBuilder(
    column: $table.baselineHz,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cachePath =>
      $composableBuilder(column: $table.cachePath, builder: (column) => column);

  $$MediaItemsTableAnnotationComposer get mediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.mediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeatureTracksTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $FeatureTracksTable,
          FeatureTrack,
          $$FeatureTracksTableFilterComposer,
          $$FeatureTracksTableOrderingComposer,
          $$FeatureTracksTableAnnotationComposer,
          $$FeatureTracksTableCreateCompanionBuilder,
          $$FeatureTracksTableUpdateCompanionBuilder,
          (FeatureTrack, $$FeatureTracksTableReferences),
          FeatureTrack,
          PrefetchHooks Function({bool mediaId})
        > {
  $$FeatureTracksTableTableManager(_$EchoDatabase db, $FeatureTracksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FeatureTracksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FeatureTracksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FeatureTracksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> mediaId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> extractorVersion = const Value.absent(),
                Value<int> hopUs = const Value.absent(),
                Value<double?> baselineHz = const Value.absent(),
                Value<String> cachePath = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FeatureTracksCompanion(
                id: id,
                mediaId: mediaId,
                kind: kind,
                extractorVersion: extractorVersion,
                hopUs: hopUs,
                baselineHz: baselineHz,
                cachePath: cachePath,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String mediaId,
                required String kind,
                required String extractorVersion,
                required int hopUs,
                Value<double?> baselineHz = const Value.absent(),
                required String cachePath,
                Value<int> rowid = const Value.absent(),
              }) => FeatureTracksCompanion.insert(
                id: id,
                mediaId: mediaId,
                kind: kind,
                extractorVersion: extractorVersion,
                hopUs: hopUs,
                baselineHz: baselineHz,
                cachePath: cachePath,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FeatureTracksTable, FeatureTrack>(table),
                  $$FeatureTracksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({mediaId = false}) {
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
                    if (mediaId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.mediaId,
                                referencedTable: $$FeatureTracksTableReferences
                                    ._mediaIdTable(db),
                                referencedColumn: $$FeatureTracksTableReferences
                                    ._mediaIdTable(db)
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

typedef $$FeatureTracksTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $FeatureTracksTable,
      FeatureTrack,
      $$FeatureTracksTableFilterComposer,
      $$FeatureTracksTableOrderingComposer,
      $$FeatureTracksTableAnnotationComposer,
      $$FeatureTracksTableCreateCompanionBuilder,
      $$FeatureTracksTableUpdateCompanionBuilder,
      (FeatureTrack, $$FeatureTracksTableReferences),
      FeatureTrack,
      PrefetchHooks Function({bool mediaId})
    >;
typedef $$AttemptsTableCreateCompanionBuilder =
    AttemptsCompanion Function({
      required String id,
      required String segmentId,
      required String revisionId,
      required String mode,
      Value<double> speed,
      Value<String?> takeMediaId,
      Value<String?> qualityJson,
      required String status,
      Value<bool> isBest,
      required DateTime createdAt,
      Value<String?> sentenceKey,
      Value<int?> wordFirst,
      Value<int?> wordEnd,
      Value<String?> analysisJson,
      Value<int> rowid,
    });
typedef $$AttemptsTableUpdateCompanionBuilder =
    AttemptsCompanion Function({
      Value<String> id,
      Value<String> segmentId,
      Value<String> revisionId,
      Value<String> mode,
      Value<double> speed,
      Value<String?> takeMediaId,
      Value<String?> qualityJson,
      Value<String> status,
      Value<bool> isBest,
      Value<DateTime> createdAt,
      Value<String?> sentenceKey,
      Value<int?> wordFirst,
      Value<int?> wordEnd,
      Value<String?> analysisJson,
      Value<int> rowid,
    });

final class $$AttemptsTableReferences
    extends BaseReferences<_$EchoDatabase, $AttemptsTable, Attempt> {
  $$AttemptsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SegmentsTable _segmentIdTable(_$EchoDatabase db) =>
      db.segments.createAlias('attempts__segment_id__segments__id');

  $$SegmentsTableProcessedTableManager get segmentId {
    final $_column = $_itemColumn<String>('segment_id')!;

    final manager = $$SegmentsTableTableManager(
      $_db,
      $_db.segments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_segmentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $RevisionsTable _revisionIdTable(_$EchoDatabase db) =>
      db.revisions.createAlias('attempts__revision_id__revisions__id');

  $$RevisionsTableProcessedTableManager get revisionId {
    final $_column = $_itemColumn<String>('revision_id')!;

    final manager = $$RevisionsTableTableManager(
      $_db,
      $_db.revisions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_revisionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $MediaItemsTable _takeMediaIdTable(_$EchoDatabase db) =>
      db.mediaItems.createAlias('attempts__take_media_id__media_items__id');

  $$MediaItemsTableProcessedTableManager? get takeMediaId {
    final $_column = $_itemColumn<String>('take_media_id');
    if ($_column == null) return null;
    final manager = $$MediaItemsTableTableManager(
      $_db,
      $_db.mediaItems,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_takeMediaIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ComparisonsTable, List<Comparison>>
  _comparisonsRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.comparisons,
    aliasName: 'attempts__id__comparisons__attempt_id',
  );

  $$ComparisonsTableProcessedTableManager get comparisonsRefs {
    final manager = $$ComparisonsTableTableManager(
      $_db,
      $_db.comparisons,
    ).filter((f) => f.attemptId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_comparisonsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ReviewItemsTable, List<ReviewItem>>
  _reviewItemsRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.reviewItems,
    aliasName: 'attempts__id__review_items__last_attempt_id',
  );

  $$ReviewItemsTableProcessedTableManager get reviewItemsRefs {
    final manager = $$ReviewItemsTableTableManager(
      $_db,
      $_db.reviewItems,
    ).filter((f) => f.lastAttemptId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_reviewItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$AttemptsTableFilterComposer
    extends Composer<_$EchoDatabase, $AttemptsTable> {
  $$AttemptsTableFilterComposer({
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

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get qualityJson => $composableBuilder(
    column: $table.qualityJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBest => $composableBuilder(
    column: $table.isBest,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wordFirst => $composableBuilder(
    column: $table.wordFirst,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wordEnd => $composableBuilder(
    column: $table.wordEnd,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get analysisJson => $composableBuilder(
    column: $table.analysisJson,
    builder: (column) => ColumnFilters(column),
  );

  $$SegmentsTableFilterComposer get segmentId {
    final $$SegmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableFilterComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RevisionsTableFilterComposer get revisionId {
    final $$RevisionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.revisionId,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableFilterComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaItemsTableFilterComposer get takeMediaId {
    final $$MediaItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.takeMediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableFilterComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> comparisonsRefs(
    Expression<bool> Function($$ComparisonsTableFilterComposer f) f,
  ) {
    final $$ComparisonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.comparisons,
      getReferencedColumn: (t) => t.attemptId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComparisonsTableFilterComposer(
            $db: $db,
            $table: $db.comparisons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> reviewItemsRefs(
    Expression<bool> Function($$ReviewItemsTableFilterComposer f) f,
  ) {
    final $$ReviewItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewItems,
      getReferencedColumn: (t) => t.lastAttemptId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewItemsTableFilterComposer(
            $db: $db,
            $table: $db.reviewItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AttemptsTableOrderingComposer
    extends Composer<_$EchoDatabase, $AttemptsTable> {
  $$AttemptsTableOrderingComposer({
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

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get qualityJson => $composableBuilder(
    column: $table.qualityJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBest => $composableBuilder(
    column: $table.isBest,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wordFirst => $composableBuilder(
    column: $table.wordFirst,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wordEnd => $composableBuilder(
    column: $table.wordEnd,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get analysisJson => $composableBuilder(
    column: $table.analysisJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$SegmentsTableOrderingComposer get segmentId {
    final $$SegmentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableOrderingComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RevisionsTableOrderingComposer get revisionId {
    final $$RevisionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.revisionId,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableOrderingComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaItemsTableOrderingComposer get takeMediaId {
    final $$MediaItemsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.takeMediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableOrderingComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AttemptsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $AttemptsTable> {
  $$AttemptsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<double> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumn<String> get qualityJson => $composableBuilder(
    column: $table.qualityJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isBest =>
      $composableBuilder(column: $table.isBest, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get sentenceKey => $composableBuilder(
    column: $table.sentenceKey,
    builder: (column) => column,
  );

  GeneratedColumn<int> get wordFirst =>
      $composableBuilder(column: $table.wordFirst, builder: (column) => column);

  GeneratedColumn<int> get wordEnd =>
      $composableBuilder(column: $table.wordEnd, builder: (column) => column);

  GeneratedColumn<String> get analysisJson => $composableBuilder(
    column: $table.analysisJson,
    builder: (column) => column,
  );

  $$SegmentsTableAnnotationComposer get segmentId {
    final $$SegmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$RevisionsTableAnnotationComposer get revisionId {
    final $$RevisionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.revisionId,
      referencedTable: $db.revisions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$RevisionsTableAnnotationComposer(
            $db: $db,
            $table: $db.revisions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$MediaItemsTableAnnotationComposer get takeMediaId {
    final $$MediaItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.takeMediaId,
      referencedTable: $db.mediaItems,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MediaItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.mediaItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> comparisonsRefs<T extends Object>(
    Expression<T> Function($$ComparisonsTableAnnotationComposer a) f,
  ) {
    final $$ComparisonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.comparisons,
      getReferencedColumn: (t) => t.attemptId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComparisonsTableAnnotationComposer(
            $db: $db,
            $table: $db.comparisons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> reviewItemsRefs<T extends Object>(
    Expression<T> Function($$ReviewItemsTableAnnotationComposer a) f,
  ) {
    final $$ReviewItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewItems,
      getReferencedColumn: (t) => t.lastAttemptId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.reviewItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$AttemptsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $AttemptsTable,
          Attempt,
          $$AttemptsTableFilterComposer,
          $$AttemptsTableOrderingComposer,
          $$AttemptsTableAnnotationComposer,
          $$AttemptsTableCreateCompanionBuilder,
          $$AttemptsTableUpdateCompanionBuilder,
          (Attempt, $$AttemptsTableReferences),
          Attempt,
          PrefetchHooks Function({
            bool segmentId,
            bool revisionId,
            bool takeMediaId,
            bool comparisonsRefs,
            bool reviewItemsRefs,
          })
        > {
  $$AttemptsTableTableManager(_$EchoDatabase db, $AttemptsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AttemptsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AttemptsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AttemptsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> segmentId = const Value.absent(),
                Value<String> revisionId = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<double> speed = const Value.absent(),
                Value<String?> takeMediaId = const Value.absent(),
                Value<String?> qualityJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<bool> isBest = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<String?> sentenceKey = const Value.absent(),
                Value<int?> wordFirst = const Value.absent(),
                Value<int?> wordEnd = const Value.absent(),
                Value<String?> analysisJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttemptsCompanion(
                id: id,
                segmentId: segmentId,
                revisionId: revisionId,
                mode: mode,
                speed: speed,
                takeMediaId: takeMediaId,
                qualityJson: qualityJson,
                status: status,
                isBest: isBest,
                createdAt: createdAt,
                sentenceKey: sentenceKey,
                wordFirst: wordFirst,
                wordEnd: wordEnd,
                analysisJson: analysisJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String segmentId,
                required String revisionId,
                required String mode,
                Value<double> speed = const Value.absent(),
                Value<String?> takeMediaId = const Value.absent(),
                Value<String?> qualityJson = const Value.absent(),
                required String status,
                Value<bool> isBest = const Value.absent(),
                required DateTime createdAt,
                Value<String?> sentenceKey = const Value.absent(),
                Value<int?> wordFirst = const Value.absent(),
                Value<int?> wordEnd = const Value.absent(),
                Value<String?> analysisJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AttemptsCompanion.insert(
                id: id,
                segmentId: segmentId,
                revisionId: revisionId,
                mode: mode,
                speed: speed,
                takeMediaId: takeMediaId,
                qualityJson: qualityJson,
                status: status,
                isBest: isBest,
                createdAt: createdAt,
                sentenceKey: sentenceKey,
                wordFirst: wordFirst,
                wordEnd: wordEnd,
                analysisJson: analysisJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AttemptsTable, Attempt>(table),
                  $$AttemptsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                segmentId = false,
                revisionId = false,
                takeMediaId = false,
                comparisonsRefs = false,
                reviewItemsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (comparisonsRefs) db.comparisons,
                    if (reviewItemsRefs) db.reviewItems,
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
                        if (segmentId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.segmentId,
                                    referencedTable: $$AttemptsTableReferences
                                        ._segmentIdTable(db),
                                    referencedColumn: $$AttemptsTableReferences
                                        ._segmentIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (revisionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.revisionId,
                                    referencedTable: $$AttemptsTableReferences
                                        ._revisionIdTable(db),
                                    referencedColumn: $$AttemptsTableReferences
                                        ._revisionIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (takeMediaId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.takeMediaId,
                                    referencedTable: $$AttemptsTableReferences
                                        ._takeMediaIdTable(db),
                                    referencedColumn: $$AttemptsTableReferences
                                        ._takeMediaIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (comparisonsRefs)
                        await $_getPrefetchedDataByColumns<
                          Attempt,
                          $AttemptsTable,
                          Comparison,
                          $ComparisonsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AttemptsTableReferences
                              ._comparisonsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AttemptsTableReferences(
                                db,
                                table,
                                p0,
                              ).comparisonsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'attempt_id',
                          typedResults: items,
                        ),
                      if (reviewItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Attempt,
                          $AttemptsTable,
                          ReviewItem,
                          $ReviewItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$AttemptsTableReferences
                              ._reviewItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$AttemptsTableReferences(
                                db,
                                table,
                                p0,
                              ).reviewItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'last_attempt_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$AttemptsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $AttemptsTable,
      Attempt,
      $$AttemptsTableFilterComposer,
      $$AttemptsTableOrderingComposer,
      $$AttemptsTableAnnotationComposer,
      $$AttemptsTableCreateCompanionBuilder,
      $$AttemptsTableUpdateCompanionBuilder,
      (Attempt, $$AttemptsTableReferences),
      Attempt,
      PrefetchHooks Function({
        bool segmentId,
        bool revisionId,
        bool takeMediaId,
        bool comparisonsRefs,
        bool reviewItemsRefs,
      })
    >;
typedef $$ComparisonsTableCreateCompanionBuilder =
    ComparisonsCompanion Function({
      required String id,
      required String attemptId,
      required String engineVersion,
      Value<Uint8List?> timeMap,
      required double coverage,
      required String metricsJson,
      required String evidenceJson,
      Value<int> rowid,
    });
typedef $$ComparisonsTableUpdateCompanionBuilder =
    ComparisonsCompanion Function({
      Value<String> id,
      Value<String> attemptId,
      Value<String> engineVersion,
      Value<Uint8List?> timeMap,
      Value<double> coverage,
      Value<String> metricsJson,
      Value<String> evidenceJson,
      Value<int> rowid,
    });

final class $$ComparisonsTableReferences
    extends BaseReferences<_$EchoDatabase, $ComparisonsTable, Comparison> {
  $$ComparisonsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $AttemptsTable _attemptIdTable(_$EchoDatabase db) =>
      db.attempts.createAlias('comparisons__attempt_id__attempts__id');

  $$AttemptsTableProcessedTableManager get attemptId {
    final $_column = $_itemColumn<String>('attempt_id')!;

    final manager = $$AttemptsTableTableManager(
      $_db,
      $_db.attempts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_attemptIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$FeedbackItemsTable, List<FeedbackItem>>
  _feedbackItemsRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.feedbackItems,
    aliasName: 'comparisons__id__feedback_items__comparison_id',
  );

  $$FeedbackItemsTableProcessedTableManager get feedbackItemsRefs {
    final manager = $$FeedbackItemsTableTableManager(
      $_db,
      $_db.feedbackItems,
    ).filter((f) => f.comparisonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_feedbackItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ComparisonsTableFilterComposer
    extends Composer<_$EchoDatabase, $ComparisonsTable> {
  $$ComparisonsTableFilterComposer({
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

  ColumnFilters<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get timeMap => $composableBuilder(
    column: $table.timeMap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get coverage => $composableBuilder(
    column: $table.coverage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get metricsJson => $composableBuilder(
    column: $table.metricsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get evidenceJson => $composableBuilder(
    column: $table.evidenceJson,
    builder: (column) => ColumnFilters(column),
  );

  $$AttemptsTableFilterComposer get attemptId {
    final $$AttemptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.attemptId,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableFilterComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> feedbackItemsRefs(
    Expression<bool> Function($$FeedbackItemsTableFilterComposer f) f,
  ) {
    final $$FeedbackItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.feedbackItems,
      getReferencedColumn: (t) => t.comparisonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedbackItemsTableFilterComposer(
            $db: $db,
            $table: $db.feedbackItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ComparisonsTableOrderingComposer
    extends Composer<_$EchoDatabase, $ComparisonsTable> {
  $$ComparisonsTableOrderingComposer({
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

  ColumnOrderings<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get timeMap => $composableBuilder(
    column: $table.timeMap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get coverage => $composableBuilder(
    column: $table.coverage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get metricsJson => $composableBuilder(
    column: $table.metricsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get evidenceJson => $composableBuilder(
    column: $table.evidenceJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$AttemptsTableOrderingComposer get attemptId {
    final $$AttemptsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.attemptId,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableOrderingComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ComparisonsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $ComparisonsTable> {
  $$ComparisonsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get engineVersion => $composableBuilder(
    column: $table.engineVersion,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get timeMap =>
      $composableBuilder(column: $table.timeMap, builder: (column) => column);

  GeneratedColumn<double> get coverage =>
      $composableBuilder(column: $table.coverage, builder: (column) => column);

  GeneratedColumn<String> get metricsJson => $composableBuilder(
    column: $table.metricsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get evidenceJson => $composableBuilder(
    column: $table.evidenceJson,
    builder: (column) => column,
  );

  $$AttemptsTableAnnotationComposer get attemptId {
    final $$AttemptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.attemptId,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableAnnotationComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> feedbackItemsRefs<T extends Object>(
    Expression<T> Function($$FeedbackItemsTableAnnotationComposer a) f,
  ) {
    final $$FeedbackItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.feedbackItems,
      getReferencedColumn: (t) => t.comparisonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$FeedbackItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.feedbackItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ComparisonsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $ComparisonsTable,
          Comparison,
          $$ComparisonsTableFilterComposer,
          $$ComparisonsTableOrderingComposer,
          $$ComparisonsTableAnnotationComposer,
          $$ComparisonsTableCreateCompanionBuilder,
          $$ComparisonsTableUpdateCompanionBuilder,
          (Comparison, $$ComparisonsTableReferences),
          Comparison,
          PrefetchHooks Function({bool attemptId, bool feedbackItemsRefs})
        > {
  $$ComparisonsTableTableManager(_$EchoDatabase db, $ComparisonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ComparisonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ComparisonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ComparisonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> attemptId = const Value.absent(),
                Value<String> engineVersion = const Value.absent(),
                Value<Uint8List?> timeMap = const Value.absent(),
                Value<double> coverage = const Value.absent(),
                Value<String> metricsJson = const Value.absent(),
                Value<String> evidenceJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ComparisonsCompanion(
                id: id,
                attemptId: attemptId,
                engineVersion: engineVersion,
                timeMap: timeMap,
                coverage: coverage,
                metricsJson: metricsJson,
                evidenceJson: evidenceJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String attemptId,
                required String engineVersion,
                Value<Uint8List?> timeMap = const Value.absent(),
                required double coverage,
                required String metricsJson,
                required String evidenceJson,
                Value<int> rowid = const Value.absent(),
              }) => ComparisonsCompanion.insert(
                id: id,
                attemptId: attemptId,
                engineVersion: engineVersion,
                timeMap: timeMap,
                coverage: coverage,
                metricsJson: metricsJson,
                evidenceJson: evidenceJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ComparisonsTable, Comparison>(table),
                  $$ComparisonsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({attemptId = false, feedbackItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (feedbackItemsRefs) db.feedbackItems,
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
                        if (attemptId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.attemptId,
                                    referencedTable:
                                        $$ComparisonsTableReferences
                                            ._attemptIdTable(db),
                                    referencedColumn:
                                        $$ComparisonsTableReferences
                                            ._attemptIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (feedbackItemsRefs)
                        await $_getPrefetchedDataByColumns<
                          Comparison,
                          $ComparisonsTable,
                          FeedbackItem,
                          $FeedbackItemsTable
                        >(
                          currentTable: table,
                          referencedTable: $$ComparisonsTableReferences
                              ._feedbackItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$ComparisonsTableReferences(
                                db,
                                table,
                                p0,
                              ).feedbackItemsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'comparison_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ComparisonsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $ComparisonsTable,
      Comparison,
      $$ComparisonsTableFilterComposer,
      $$ComparisonsTableOrderingComposer,
      $$ComparisonsTableAnnotationComposer,
      $$ComparisonsTableCreateCompanionBuilder,
      $$ComparisonsTableUpdateCompanionBuilder,
      (Comparison, $$ComparisonsTableReferences),
      Comparison,
      PrefetchHooks Function({bool attemptId, bool feedbackItemsRefs})
    >;
typedef $$FeedbackItemsTableCreateCompanionBuilder =
    FeedbackItemsCompanion Function({
      required String id,
      required String comparisonId,
      required String category,
      required String wordsJson,
      required int refStartUs,
      required int refEndUs,
      Value<int?> takeStartUs,
      Value<int?> takeEndUs,
      required double confidence,
      required String templateId,
      required String message,
      Value<String?> userReaction,
      Value<int> rowid,
    });
typedef $$FeedbackItemsTableUpdateCompanionBuilder =
    FeedbackItemsCompanion Function({
      Value<String> id,
      Value<String> comparisonId,
      Value<String> category,
      Value<String> wordsJson,
      Value<int> refStartUs,
      Value<int> refEndUs,
      Value<int?> takeStartUs,
      Value<int?> takeEndUs,
      Value<double> confidence,
      Value<String> templateId,
      Value<String> message,
      Value<String?> userReaction,
      Value<int> rowid,
    });

final class $$FeedbackItemsTableReferences
    extends BaseReferences<_$EchoDatabase, $FeedbackItemsTable, FeedbackItem> {
  $$FeedbackItemsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ComparisonsTable _comparisonIdTable(_$EchoDatabase db) => db
      .comparisons
      .createAlias('feedback_items__comparison_id__comparisons__id');

  $$ComparisonsTableProcessedTableManager get comparisonId {
    final $_column = $_itemColumn<String>('comparison_id')!;

    final manager = $$ComparisonsTableTableManager(
      $_db,
      $_db.comparisons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_comparisonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$FeedbackItemsTableFilterComposer
    extends Composer<_$EchoDatabase, $FeedbackItemsTable> {
  $$FeedbackItemsTableFilterComposer({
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

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wordsJson => $composableBuilder(
    column: $table.wordsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get refStartUs => $composableBuilder(
    column: $table.refStartUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get refEndUs => $composableBuilder(
    column: $table.refEndUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get takeStartUs => $composableBuilder(
    column: $table.takeStartUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get takeEndUs => $composableBuilder(
    column: $table.takeEndUs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userReaction => $composableBuilder(
    column: $table.userReaction,
    builder: (column) => ColumnFilters(column),
  );

  $$ComparisonsTableFilterComposer get comparisonId {
    final $$ComparisonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.comparisonId,
      referencedTable: $db.comparisons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComparisonsTableFilterComposer(
            $db: $db,
            $table: $db.comparisons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeedbackItemsTableOrderingComposer
    extends Composer<_$EchoDatabase, $FeedbackItemsTable> {
  $$FeedbackItemsTableOrderingComposer({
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

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wordsJson => $composableBuilder(
    column: $table.wordsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get refStartUs => $composableBuilder(
    column: $table.refStartUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get refEndUs => $composableBuilder(
    column: $table.refEndUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get takeStartUs => $composableBuilder(
    column: $table.takeStartUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get takeEndUs => $composableBuilder(
    column: $table.takeEndUs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get message => $composableBuilder(
    column: $table.message,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userReaction => $composableBuilder(
    column: $table.userReaction,
    builder: (column) => ColumnOrderings(column),
  );

  $$ComparisonsTableOrderingComposer get comparisonId {
    final $$ComparisonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.comparisonId,
      referencedTable: $db.comparisons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComparisonsTableOrderingComposer(
            $db: $db,
            $table: $db.comparisons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeedbackItemsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $FeedbackItemsTable> {
  $$FeedbackItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get wordsJson =>
      $composableBuilder(column: $table.wordsJson, builder: (column) => column);

  GeneratedColumn<int> get refStartUs => $composableBuilder(
    column: $table.refStartUs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get refEndUs =>
      $composableBuilder(column: $table.refEndUs, builder: (column) => column);

  GeneratedColumn<int> get takeStartUs => $composableBuilder(
    column: $table.takeStartUs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get takeEndUs =>
      $composableBuilder(column: $table.takeEndUs, builder: (column) => column);

  GeneratedColumn<double> get confidence => $composableBuilder(
    column: $table.confidence,
    builder: (column) => column,
  );

  GeneratedColumn<String> get templateId => $composableBuilder(
    column: $table.templateId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get message =>
      $composableBuilder(column: $table.message, builder: (column) => column);

  GeneratedColumn<String> get userReaction => $composableBuilder(
    column: $table.userReaction,
    builder: (column) => column,
  );

  $$ComparisonsTableAnnotationComposer get comparisonId {
    final $$ComparisonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.comparisonId,
      referencedTable: $db.comparisons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ComparisonsTableAnnotationComposer(
            $db: $db,
            $table: $db.comparisons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$FeedbackItemsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $FeedbackItemsTable,
          FeedbackItem,
          $$FeedbackItemsTableFilterComposer,
          $$FeedbackItemsTableOrderingComposer,
          $$FeedbackItemsTableAnnotationComposer,
          $$FeedbackItemsTableCreateCompanionBuilder,
          $$FeedbackItemsTableUpdateCompanionBuilder,
          (FeedbackItem, $$FeedbackItemsTableReferences),
          FeedbackItem,
          PrefetchHooks Function({bool comparisonId})
        > {
  $$FeedbackItemsTableTableManager(_$EchoDatabase db, $FeedbackItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FeedbackItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FeedbackItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FeedbackItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> comparisonId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<String> wordsJson = const Value.absent(),
                Value<int> refStartUs = const Value.absent(),
                Value<int> refEndUs = const Value.absent(),
                Value<int?> takeStartUs = const Value.absent(),
                Value<int?> takeEndUs = const Value.absent(),
                Value<double> confidence = const Value.absent(),
                Value<String> templateId = const Value.absent(),
                Value<String> message = const Value.absent(),
                Value<String?> userReaction = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FeedbackItemsCompanion(
                id: id,
                comparisonId: comparisonId,
                category: category,
                wordsJson: wordsJson,
                refStartUs: refStartUs,
                refEndUs: refEndUs,
                takeStartUs: takeStartUs,
                takeEndUs: takeEndUs,
                confidence: confidence,
                templateId: templateId,
                message: message,
                userReaction: userReaction,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String comparisonId,
                required String category,
                required String wordsJson,
                required int refStartUs,
                required int refEndUs,
                Value<int?> takeStartUs = const Value.absent(),
                Value<int?> takeEndUs = const Value.absent(),
                required double confidence,
                required String templateId,
                required String message,
                Value<String?> userReaction = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FeedbackItemsCompanion.insert(
                id: id,
                comparisonId: comparisonId,
                category: category,
                wordsJson: wordsJson,
                refStartUs: refStartUs,
                refEndUs: refEndUs,
                takeStartUs: takeStartUs,
                takeEndUs: takeEndUs,
                confidence: confidence,
                templateId: templateId,
                message: message,
                userReaction: userReaction,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$FeedbackItemsTable, FeedbackItem>(table),
                  $$FeedbackItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({comparisonId = false}) {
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
                    if (comparisonId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.comparisonId,
                                referencedTable: $$FeedbackItemsTableReferences
                                    ._comparisonIdTable(db),
                                referencedColumn: $$FeedbackItemsTableReferences
                                    ._comparisonIdTable(db)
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

typedef $$FeedbackItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $FeedbackItemsTable,
      FeedbackItem,
      $$FeedbackItemsTableFilterComposer,
      $$FeedbackItemsTableOrderingComposer,
      $$FeedbackItemsTableAnnotationComposer,
      $$FeedbackItemsTableCreateCompanionBuilder,
      $$FeedbackItemsTableUpdateCompanionBuilder,
      (FeedbackItem, $$FeedbackItemsTableReferences),
      FeedbackItem,
      PrefetchHooks Function({bool comparisonId})
    >;
typedef $$ReviewItemsTableCreateCompanionBuilder =
    ReviewItemsCompanion Function({
      required String id,
      required String segmentId,
      required String skill,
      required DateTime dueAt,
      Value<int> intervalDays,
      Value<String> state,
      Value<String?> lastAttemptId,
      Value<int> rowid,
    });
typedef $$ReviewItemsTableUpdateCompanionBuilder =
    ReviewItemsCompanion Function({
      Value<String> id,
      Value<String> segmentId,
      Value<String> skill,
      Value<DateTime> dueAt,
      Value<int> intervalDays,
      Value<String> state,
      Value<String?> lastAttemptId,
      Value<int> rowid,
    });

final class $$ReviewItemsTableReferences
    extends BaseReferences<_$EchoDatabase, $ReviewItemsTable, ReviewItem> {
  $$ReviewItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SegmentsTable _segmentIdTable(_$EchoDatabase db) =>
      db.segments.createAlias('review_items__segment_id__segments__id');

  $$SegmentsTableProcessedTableManager get segmentId {
    final $_column = $_itemColumn<String>('segment_id')!;

    final manager = $$SegmentsTableTableManager(
      $_db,
      $_db.segments,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_segmentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $AttemptsTable _lastAttemptIdTable(_$EchoDatabase db) =>
      db.attempts.createAlias('review_items__last_attempt_id__attempts__id');

  $$AttemptsTableProcessedTableManager? get lastAttemptId {
    final $_column = $_itemColumn<String>('last_attempt_id');
    if ($_column == null) return null;
    final manager = $$AttemptsTableTableManager(
      $_db,
      $_db.attempts,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lastAttemptIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReviewItemsTableFilterComposer
    extends Composer<_$EchoDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableFilterComposer({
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

  ColumnFilters<String> get skill => $composableBuilder(
    column: $table.skill,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  $$SegmentsTableFilterComposer get segmentId {
    final $$SegmentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableFilterComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AttemptsTableFilterComposer get lastAttemptId {
    final $$AttemptsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lastAttemptId,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableFilterComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReviewItemsTableOrderingComposer
    extends Composer<_$EchoDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableOrderingComposer({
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

  ColumnOrderings<String> get skill => $composableBuilder(
    column: $table.skill,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get dueAt => $composableBuilder(
    column: $table.dueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  $$SegmentsTableOrderingComposer get segmentId {
    final $$SegmentsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableOrderingComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AttemptsTableOrderingComposer get lastAttemptId {
    final $$AttemptsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lastAttemptId,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableOrderingComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReviewItemsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $ReviewItemsTable> {
  $$ReviewItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get skill =>
      $composableBuilder(column: $table.skill, builder: (column) => column);

  GeneratedColumn<DateTime> get dueAt =>
      $composableBuilder(column: $table.dueAt, builder: (column) => column);

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  $$SegmentsTableAnnotationComposer get segmentId {
    final $$SegmentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.segmentId,
      referencedTable: $db.segments,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SegmentsTableAnnotationComposer(
            $db: $db,
            $table: $db.segments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$AttemptsTableAnnotationComposer get lastAttemptId {
    final $$AttemptsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lastAttemptId,
      referencedTable: $db.attempts,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AttemptsTableAnnotationComposer(
            $db: $db,
            $table: $db.attempts,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReviewItemsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $ReviewItemsTable,
          ReviewItem,
          $$ReviewItemsTableFilterComposer,
          $$ReviewItemsTableOrderingComposer,
          $$ReviewItemsTableAnnotationComposer,
          $$ReviewItemsTableCreateCompanionBuilder,
          $$ReviewItemsTableUpdateCompanionBuilder,
          (ReviewItem, $$ReviewItemsTableReferences),
          ReviewItem,
          PrefetchHooks Function({bool segmentId, bool lastAttemptId})
        > {
  $$ReviewItemsTableTableManager(_$EchoDatabase db, $ReviewItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> segmentId = const Value.absent(),
                Value<String> skill = const Value.absent(),
                Value<DateTime> dueAt = const Value.absent(),
                Value<int> intervalDays = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> lastAttemptId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReviewItemsCompanion(
                id: id,
                segmentId: segmentId,
                skill: skill,
                dueAt: dueAt,
                intervalDays: intervalDays,
                state: state,
                lastAttemptId: lastAttemptId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String segmentId,
                required String skill,
                required DateTime dueAt,
                Value<int> intervalDays = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<String?> lastAttemptId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReviewItemsCompanion.insert(
                id: id,
                segmentId: segmentId,
                skill: skill,
                dueAt: dueAt,
                intervalDays: intervalDays,
                state: state,
                lastAttemptId: lastAttemptId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewItemsTable, ReviewItem>(table),
                  $$ReviewItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({segmentId = false, lastAttemptId = false}) {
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
                    if (segmentId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.segmentId,
                                referencedTable: $$ReviewItemsTableReferences
                                    ._segmentIdTable(db),
                                referencedColumn: $$ReviewItemsTableReferences
                                    ._segmentIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (lastAttemptId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.lastAttemptId,
                                referencedTable: $$ReviewItemsTableReferences
                                    ._lastAttemptIdTable(db),
                                referencedColumn: $$ReviewItemsTableReferences
                                    ._lastAttemptIdTable(db)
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

typedef $$ReviewItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $ReviewItemsTable,
      ReviewItem,
      $$ReviewItemsTableFilterComposer,
      $$ReviewItemsTableOrderingComposer,
      $$ReviewItemsTableAnnotationComposer,
      $$ReviewItemsTableCreateCompanionBuilder,
      $$ReviewItemsTableUpdateCompanionBuilder,
      (ReviewItem, $$ReviewItemsTableReferences),
      ReviewItem,
      PrefetchHooks Function({bool segmentId, bool lastAttemptId})
    >;
typedef $$PracticeSessionsTableCreateCompanionBuilder =
    PracticeSessionsCompanion Function({
      required String id,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
      Value<String?> planJson,
      Value<int> speakingMs,
      Value<int> listeningMs,
      Value<int> rowid,
    });
typedef $$PracticeSessionsTableUpdateCompanionBuilder =
    PracticeSessionsCompanion Function({
      Value<String> id,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
      Value<String?> planJson,
      Value<int> speakingMs,
      Value<int> listeningMs,
      Value<int> rowid,
    });

class $$PracticeSessionsTableFilterComposer
    extends Composer<_$EchoDatabase, $PracticeSessionsTable> {
  $$PracticeSessionsTableFilterComposer({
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

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get planJson => $composableBuilder(
    column: $table.planJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get speakingMs => $composableBuilder(
    column: $table.speakingMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get listeningMs => $composableBuilder(
    column: $table.listeningMs,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PracticeSessionsTableOrderingComposer
    extends Composer<_$EchoDatabase, $PracticeSessionsTable> {
  $$PracticeSessionsTableOrderingComposer({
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

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get planJson => $composableBuilder(
    column: $table.planJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get speakingMs => $composableBuilder(
    column: $table.speakingMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get listeningMs => $composableBuilder(
    column: $table.listeningMs,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PracticeSessionsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $PracticeSessionsTable> {
  $$PracticeSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  GeneratedColumn<String> get planJson =>
      $composableBuilder(column: $table.planJson, builder: (column) => column);

  GeneratedColumn<int> get speakingMs => $composableBuilder(
    column: $table.speakingMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get listeningMs => $composableBuilder(
    column: $table.listeningMs,
    builder: (column) => column,
  );
}

class $$PracticeSessionsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $PracticeSessionsTable,
          PracticeSession,
          $$PracticeSessionsTableFilterComposer,
          $$PracticeSessionsTableOrderingComposer,
          $$PracticeSessionsTableAnnotationComposer,
          $$PracticeSessionsTableCreateCompanionBuilder,
          $$PracticeSessionsTableUpdateCompanionBuilder,
          (
            PracticeSession,
            BaseReferences<
              _$EchoDatabase,
              $PracticeSessionsTable,
              PracticeSession
            >,
          ),
          PracticeSession,
          PrefetchHooks Function()
        > {
  $$PracticeSessionsTableTableManager(
    _$EchoDatabase db,
    $PracticeSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PracticeSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PracticeSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PracticeSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String?> planJson = const Value.absent(),
                Value<int> speakingMs = const Value.absent(),
                Value<int> listeningMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PracticeSessionsCompanion(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                planJson: planJson,
                speakingMs: speakingMs,
                listeningMs: listeningMs,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
                Value<String?> planJson = const Value.absent(),
                Value<int> speakingMs = const Value.absent(),
                Value<int> listeningMs = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PracticeSessionsCompanion.insert(
                id: id,
                startedAt: startedAt,
                endedAt: endedAt,
                planJson: planJson,
                speakingMs: speakingMs,
                listeningMs: listeningMs,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PracticeSessionsTable, PracticeSession>(table),
                  BaseReferences<
                    _$EchoDatabase,
                    $PracticeSessionsTable,
                    PracticeSession
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PracticeSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $PracticeSessionsTable,
      PracticeSession,
      $$PracticeSessionsTableFilterComposer,
      $$PracticeSessionsTableOrderingComposer,
      $$PracticeSessionsTableAnnotationComposer,
      $$PracticeSessionsTableCreateCompanionBuilder,
      $$PracticeSessionsTableUpdateCompanionBuilder,
      (
        PracticeSession,
        BaseReferences<_$EchoDatabase, $PracticeSessionsTable, PracticeSession>,
      ),
      PracticeSession,
      PrefetchHooks Function()
    >;
typedef $$JobsTableCreateCompanionBuilder =
    JobsCompanion Function({
      required String id,
      required String operation,
      required String inputHash,
      required String pipelineVersion,
      required String stage,
      Value<double> progress,
      Value<String?> checkpointJson,
      Value<String?> error,
      Value<int> retryCount,
      Value<String?> lessonId,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$JobsTableUpdateCompanionBuilder =
    JobsCompanion Function({
      Value<String> id,
      Value<String> operation,
      Value<String> inputHash,
      Value<String> pipelineVersion,
      Value<String> stage,
      Value<double> progress,
      Value<String?> checkpointJson,
      Value<String?> error,
      Value<int> retryCount,
      Value<String?> lessonId,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$JobsTableReferences
    extends BaseReferences<_$EchoDatabase, $JobsTable, Job> {
  $$JobsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LessonsTable _lessonIdTable(_$EchoDatabase db) =>
      db.lessons.createAlias('jobs__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager? get lessonId {
    final $_column = $_itemColumn<String>('lesson_id');
    if ($_column == null) return null;
    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$JobsTableFilterComposer extends Composer<_$EchoDatabase, $JobsTable> {
  $$JobsTableFilterComposer({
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

  ColumnFilters<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inputHash => $composableBuilder(
    column: $table.inputHash,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checkpointJson => $composableBuilder(
    column: $table.checkpointJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JobsTableOrderingComposer extends Composer<_$EchoDatabase, $JobsTable> {
  $$JobsTableOrderingComposer({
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

  ColumnOrderings<String> get operation => $composableBuilder(
    column: $table.operation,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inputHash => $composableBuilder(
    column: $table.inputHash,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stage => $composableBuilder(
    column: $table.stage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checkpointJson => $composableBuilder(
    column: $table.checkpointJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get error => $composableBuilder(
    column: $table.error,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JobsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $JobsTable> {
  $$JobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get operation =>
      $composableBuilder(column: $table.operation, builder: (column) => column);

  GeneratedColumn<String> get inputHash =>
      $composableBuilder(column: $table.inputHash, builder: (column) => column);

  GeneratedColumn<String> get pipelineVersion => $composableBuilder(
    column: $table.pipelineVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get stage =>
      $composableBuilder(column: $table.stage, builder: (column) => column);

  GeneratedColumn<double> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<String> get checkpointJson => $composableBuilder(
    column: $table.checkpointJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get error =>
      $composableBuilder(column: $table.error, builder: (column) => column);

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$JobsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $JobsTable,
          Job,
          $$JobsTableFilterComposer,
          $$JobsTableOrderingComposer,
          $$JobsTableAnnotationComposer,
          $$JobsTableCreateCompanionBuilder,
          $$JobsTableUpdateCompanionBuilder,
          (Job, $$JobsTableReferences),
          Job,
          PrefetchHooks Function({bool lessonId})
        > {
  $$JobsTableTableManager(_$EchoDatabase db, $JobsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> operation = const Value.absent(),
                Value<String> inputHash = const Value.absent(),
                Value<String> pipelineVersion = const Value.absent(),
                Value<String> stage = const Value.absent(),
                Value<double> progress = const Value.absent(),
                Value<String?> checkpointJson = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<String?> lessonId = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JobsCompanion(
                id: id,
                operation: operation,
                inputHash: inputHash,
                pipelineVersion: pipelineVersion,
                stage: stage,
                progress: progress,
                checkpointJson: checkpointJson,
                error: error,
                retryCount: retryCount,
                lessonId: lessonId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String operation,
                required String inputHash,
                required String pipelineVersion,
                required String stage,
                Value<double> progress = const Value.absent(),
                Value<String?> checkpointJson = const Value.absent(),
                Value<String?> error = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<String?> lessonId = const Value.absent(),
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => JobsCompanion.insert(
                id: id,
                operation: operation,
                inputHash: inputHash,
                pipelineVersion: pipelineVersion,
                stage: stage,
                progress: progress,
                checkpointJson: checkpointJson,
                error: error,
                retryCount: retryCount,
                lessonId: lessonId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$JobsTable, Job>(table),
                  $$JobsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({lessonId = false}) {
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
                    if (lessonId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.lessonId,
                                referencedTable: $$JobsTableReferences
                                    ._lessonIdTable(db),
                                referencedColumn: $$JobsTableReferences
                                    ._lessonIdTable(db)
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

typedef $$JobsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $JobsTable,
      Job,
      $$JobsTableFilterComposer,
      $$JobsTableOrderingComposer,
      $$JobsTableAnnotationComposer,
      $$JobsTableCreateCompanionBuilder,
      $$JobsTableUpdateCompanionBuilder,
      (Job, $$JobsTableReferences),
      Job,
      PrefetchHooks Function({bool lessonId})
    >;
typedef $$SentenceGroupsTableCreateCompanionBuilder =
    SentenceGroupsCompanion Function({
      required String id,
      required String name,
      Value<int> ordinal,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$SentenceGroupsTableUpdateCompanionBuilder =
    SentenceGroupsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<int> ordinal,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$SentenceGroupsTableReferences
    extends
        BaseReferences<_$EchoDatabase, $SentenceGroupsTable, SentenceGroup> {
  $$SentenceGroupsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SavedSentencesTable, List<SavedSentence>>
  _savedSentencesRefsTable(_$EchoDatabase db) => MultiTypedResultKey.fromTable(
    db.savedSentences,
    aliasName: 'sentence_groups__id__saved_sentences__group_id',
  );

  $$SavedSentencesTableProcessedTableManager get savedSentencesRefs {
    final manager = $$SavedSentencesTableTableManager(
      $_db,
      $_db.savedSentences,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_savedSentencesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SentenceGroupsTableFilterComposer
    extends Composer<_$EchoDatabase, $SentenceGroupsTable> {
  $$SentenceGroupsTableFilterComposer({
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

  ColumnFilters<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> savedSentencesRefs(
    Expression<bool> Function($$SavedSentencesTableFilterComposer f) f,
  ) {
    final $$SavedSentencesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedSentences,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedSentencesTableFilterComposer(
            $db: $db,
            $table: $db.savedSentences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SentenceGroupsTableOrderingComposer
    extends Composer<_$EchoDatabase, $SentenceGroupsTable> {
  $$SentenceGroupsTableOrderingComposer({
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

  ColumnOrderings<int> get ordinal => $composableBuilder(
    column: $table.ordinal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SentenceGroupsTableAnnotationComposer
    extends Composer<_$EchoDatabase, $SentenceGroupsTable> {
  $$SentenceGroupsTableAnnotationComposer({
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

  GeneratedColumn<int> get ordinal =>
      $composableBuilder(column: $table.ordinal, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> savedSentencesRefs<T extends Object>(
    Expression<T> Function($$SavedSentencesTableAnnotationComposer a) f,
  ) {
    final $$SavedSentencesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.savedSentences,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SavedSentencesTableAnnotationComposer(
            $db: $db,
            $table: $db.savedSentences,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SentenceGroupsTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $SentenceGroupsTable,
          SentenceGroup,
          $$SentenceGroupsTableFilterComposer,
          $$SentenceGroupsTableOrderingComposer,
          $$SentenceGroupsTableAnnotationComposer,
          $$SentenceGroupsTableCreateCompanionBuilder,
          $$SentenceGroupsTableUpdateCompanionBuilder,
          (SentenceGroup, $$SentenceGroupsTableReferences),
          SentenceGroup,
          PrefetchHooks Function({bool savedSentencesRefs})
        > {
  $$SentenceGroupsTableTableManager(
    _$EchoDatabase db,
    $SentenceGroupsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SentenceGroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SentenceGroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SentenceGroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> ordinal = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SentenceGroupsCompanion(
                id: id,
                name: name,
                ordinal: ordinal,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<int> ordinal = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => SentenceGroupsCompanion.insert(
                id: id,
                name: name,
                ordinal: ordinal,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SentenceGroupsTable, SentenceGroup>(table),
                  $$SentenceGroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({savedSentencesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (savedSentencesRefs) db.savedSentences,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (savedSentencesRefs)
                    await $_getPrefetchedDataByColumns<
                      SentenceGroup,
                      $SentenceGroupsTable,
                      SavedSentence,
                      $SavedSentencesTable
                    >(
                      currentTable: table,
                      referencedTable: $$SentenceGroupsTableReferences
                          ._savedSentencesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$SentenceGroupsTableReferences(
                            db,
                            table,
                            p0,
                          ).savedSentencesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'group_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SentenceGroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $SentenceGroupsTable,
      SentenceGroup,
      $$SentenceGroupsTableFilterComposer,
      $$SentenceGroupsTableOrderingComposer,
      $$SentenceGroupsTableAnnotationComposer,
      $$SentenceGroupsTableCreateCompanionBuilder,
      $$SentenceGroupsTableUpdateCompanionBuilder,
      (SentenceGroup, $$SentenceGroupsTableReferences),
      SentenceGroup,
      PrefetchHooks Function({bool savedSentencesRefs})
    >;
typedef $$SavedSentencesTableCreateCompanionBuilder =
    SavedSentencesCompanion Function({
      required String id,
      required String groupId,
      required String lessonId,
      required String segmentId,
      required String sentenceText,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$SavedSentencesTableUpdateCompanionBuilder =
    SavedSentencesCompanion Function({
      Value<String> id,
      Value<String> groupId,
      Value<String> lessonId,
      Value<String> segmentId,
      Value<String> sentenceText,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

final class $$SavedSentencesTableReferences
    extends
        BaseReferences<_$EchoDatabase, $SavedSentencesTable, SavedSentence> {
  $$SavedSentencesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SentenceGroupsTable _groupIdTable(_$EchoDatabase db) => db
      .sentenceGroups
      .createAlias('saved_sentences__group_id__sentence_groups__id');

  $$SentenceGroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $$SentenceGroupsTableTableManager(
      $_db,
      $_db.sentenceGroups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LessonsTable _lessonIdTable(_$EchoDatabase db) =>
      db.lessons.createAlias('saved_sentences__lesson_id__lessons__id');

  $$LessonsTableProcessedTableManager get lessonId {
    final $_column = $_itemColumn<String>('lesson_id')!;

    final manager = $$LessonsTableTableManager(
      $_db,
      $_db.lessons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_lessonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SavedSentencesTableFilterComposer
    extends Composer<_$EchoDatabase, $SavedSentencesTable> {
  $$SavedSentencesTableFilterComposer({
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

  ColumnFilters<String> get segmentId => $composableBuilder(
    column: $table.segmentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sentenceText => $composableBuilder(
    column: $table.sentenceText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SentenceGroupsTableFilterComposer get groupId {
    final $$SentenceGroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.sentenceGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SentenceGroupsTableFilterComposer(
            $db: $db,
            $table: $db.sentenceGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableFilterComposer get lessonId {
    final $$LessonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableFilterComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedSentencesTableOrderingComposer
    extends Composer<_$EchoDatabase, $SavedSentencesTable> {
  $$SavedSentencesTableOrderingComposer({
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

  ColumnOrderings<String> get segmentId => $composableBuilder(
    column: $table.segmentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sentenceText => $composableBuilder(
    column: $table.sentenceText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SentenceGroupsTableOrderingComposer get groupId {
    final $$SentenceGroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.sentenceGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SentenceGroupsTableOrderingComposer(
            $db: $db,
            $table: $db.sentenceGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableOrderingComposer get lessonId {
    final $$LessonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableOrderingComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedSentencesTableAnnotationComposer
    extends Composer<_$EchoDatabase, $SavedSentencesTable> {
  $$SavedSentencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get segmentId =>
      $composableBuilder(column: $table.segmentId, builder: (column) => column);

  GeneratedColumn<String> get sentenceText => $composableBuilder(
    column: $table.sentenceText,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SentenceGroupsTableAnnotationComposer get groupId {
    final $$SentenceGroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.sentenceGroups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SentenceGroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.sentenceGroups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LessonsTableAnnotationComposer get lessonId {
    final $$LessonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.lessonId,
      referencedTable: $db.lessons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LessonsTableAnnotationComposer(
            $db: $db,
            $table: $db.lessons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SavedSentencesTableTableManager
    extends
        RootTableManager<
          _$EchoDatabase,
          $SavedSentencesTable,
          SavedSentence,
          $$SavedSentencesTableFilterComposer,
          $$SavedSentencesTableOrderingComposer,
          $$SavedSentencesTableAnnotationComposer,
          $$SavedSentencesTableCreateCompanionBuilder,
          $$SavedSentencesTableUpdateCompanionBuilder,
          (SavedSentence, $$SavedSentencesTableReferences),
          SavedSentence,
          PrefetchHooks Function({bool groupId, bool lessonId})
        > {
  $$SavedSentencesTableTableManager(
    _$EchoDatabase db,
    $SavedSentencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedSentencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedSentencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedSentencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> lessonId = const Value.absent(),
                Value<String> segmentId = const Value.absent(),
                Value<String> sentenceText = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedSentencesCompanion(
                id: id,
                groupId: groupId,
                lessonId: lessonId,
                segmentId: segmentId,
                sentenceText: sentenceText,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupId,
                required String lessonId,
                required String segmentId,
                required String sentenceText,
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedSentencesCompanion.insert(
                id: id,
                groupId: groupId,
                lessonId: lessonId,
                segmentId: segmentId,
                sentenceText: sentenceText,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedSentencesTable, SavedSentence>(table),
                  $$SavedSentencesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false, lessonId = false}) {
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
                    if (groupId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.groupId,
                                referencedTable: $$SavedSentencesTableReferences
                                    ._groupIdTable(db),
                                referencedColumn:
                                    $$SavedSentencesTableReferences
                                        ._groupIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (lessonId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.lessonId,
                                referencedTable: $$SavedSentencesTableReferences
                                    ._lessonIdTable(db),
                                referencedColumn:
                                    $$SavedSentencesTableReferences
                                        ._lessonIdTable(db)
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

typedef $$SavedSentencesTableProcessedTableManager =
    ProcessedTableManager<
      _$EchoDatabase,
      $SavedSentencesTable,
      SavedSentence,
      $$SavedSentencesTableFilterComposer,
      $$SavedSentencesTableOrderingComposer,
      $$SavedSentencesTableAnnotationComposer,
      $$SavedSentencesTableCreateCompanionBuilder,
      $$SavedSentencesTableUpdateCompanionBuilder,
      (SavedSentence, $$SavedSentencesTableReferences),
      SavedSentence,
      PrefetchHooks Function({bool groupId, bool lessonId})
    >;

class $EchoDatabaseManager {
  final _$EchoDatabase _db;
  $EchoDatabaseManager(this._db);
  $$ProfilesTableTableManager get profiles =>
      $$ProfilesTableTableManager(_db, _db.profiles);
  $$LessonsTableTableManager get lessons =>
      $$LessonsTableTableManager(_db, _db.lessons);
  $$SpeakersTableTableManager get speakers =>
      $$SpeakersTableTableManager(_db, _db.speakers);
  $$MediaItemsTableTableManager get mediaItems =>
      $$MediaItemsTableTableManager(_db, _db.mediaItems);
  $$RevisionsTableTableManager get revisions =>
      $$RevisionsTableTableManager(_db, _db.revisions);
  $$SegmentsTableTableManager get segments =>
      $$SegmentsTableTableManager(_db, _db.segments);
  $$FeatureTracksTableTableManager get featureTracks =>
      $$FeatureTracksTableTableManager(_db, _db.featureTracks);
  $$AttemptsTableTableManager get attempts =>
      $$AttemptsTableTableManager(_db, _db.attempts);
  $$ComparisonsTableTableManager get comparisons =>
      $$ComparisonsTableTableManager(_db, _db.comparisons);
  $$FeedbackItemsTableTableManager get feedbackItems =>
      $$FeedbackItemsTableTableManager(_db, _db.feedbackItems);
  $$ReviewItemsTableTableManager get reviewItems =>
      $$ReviewItemsTableTableManager(_db, _db.reviewItems);
  $$PracticeSessionsTableTableManager get practiceSessions =>
      $$PracticeSessionsTableTableManager(_db, _db.practiceSessions);
  $$JobsTableTableManager get jobs => $$JobsTableTableManager(_db, _db.jobs);
  $$SentenceGroupsTableTableManager get sentenceGroups =>
      $$SentenceGroupsTableTableManager(_db, _db.sentenceGroups);
  $$SavedSentencesTableTableManager get savedSentences =>
      $$SavedSentencesTableTableManager(_db, _db.savedSentences);
}
