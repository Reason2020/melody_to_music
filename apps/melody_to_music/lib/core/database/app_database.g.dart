// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SavedProgressionsTable extends SavedProgressions
    with TableInfo<$SavedProgressionsTable, SavedProgressionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedProgressionsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _tonicMeta = const VerificationMeta('tonic');
  @override
  late final GeneratedColumn<String> tonic = GeneratedColumn<String>(
    'tonic',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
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
  static const VerificationMeta _numeralsMeta = const VerificationMeta(
    'numerals',
  );
  @override
  late final GeneratedColumn<String> numerals = GeneratedColumn<String>(
    'numerals',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bpmMeta = const VerificationMeta('bpm');
  @override
  late final GeneratedColumn<int> bpm = GeneratedColumn<int>(
    'bpm',
    aliasedName,
    false,
    type: DriftSqlType.int,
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
    name,
    tonic,
    mode,
    numerals,
    bpm,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_progressions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedProgressionRow> instance, {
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
    if (data.containsKey('tonic')) {
      context.handle(
        _tonicMeta,
        tonic.isAcceptableOrUnknown(data['tonic']!, _tonicMeta),
      );
    } else if (isInserting) {
      context.missing(_tonicMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(
        _modeMeta,
        mode.isAcceptableOrUnknown(data['mode']!, _modeMeta),
      );
    } else if (isInserting) {
      context.missing(_modeMeta);
    }
    if (data.containsKey('numerals')) {
      context.handle(
        _numeralsMeta,
        numerals.isAcceptableOrUnknown(data['numerals']!, _numeralsMeta),
      );
    } else if (isInserting) {
      context.missing(_numeralsMeta);
    }
    if (data.containsKey('bpm')) {
      context.handle(
        _bpmMeta,
        bpm.isAcceptableOrUnknown(data['bpm']!, _bpmMeta),
      );
    } else if (isInserting) {
      context.missing(_bpmMeta);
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
  SavedProgressionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedProgressionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      tonic: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tonic'],
      )!,
      mode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mode'],
      )!,
      numerals: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}numerals'],
      )!,
      bpm: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bpm'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SavedProgressionsTable createAlias(String alias) {
    return $SavedProgressionsTable(attachedDatabase, alias);
  }
}

class SavedProgressionRow extends DataClass
    implements Insertable<SavedProgressionRow> {
  /// UUID, so rows can be synced later without renumbering (ADR 0004).
  final String id;
  final String name;

  /// Spelled tonic with octave in ASCII, e.g. `Bb4`.
  final String tonic;

  /// `major` or `minor`.
  final String mode;

  /// Roman numerals separated by spaces, e.g. `I V7/V V7 I`.
  final String numerals;
  final int bpm;
  final DateTime createdAt;
  final DateTime updatedAt;
  const SavedProgressionRow({
    required this.id,
    required this.name,
    required this.tonic,
    required this.mode,
    required this.numerals,
    required this.bpm,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['tonic'] = Variable<String>(tonic);
    map['mode'] = Variable<String>(mode);
    map['numerals'] = Variable<String>(numerals);
    map['bpm'] = Variable<int>(bpm);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  SavedProgressionsCompanion toCompanion(bool nullToAbsent) {
    return SavedProgressionsCompanion(
      id: Value(id),
      name: Value(name),
      tonic: Value(tonic),
      mode: Value(mode),
      numerals: Value(numerals),
      bpm: Value(bpm),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SavedProgressionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedProgressionRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      tonic: serializer.fromJson<String>(json['tonic']),
      mode: serializer.fromJson<String>(json['mode']),
      numerals: serializer.fromJson<String>(json['numerals']),
      bpm: serializer.fromJson<int>(json['bpm']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'tonic': serializer.toJson<String>(tonic),
      'mode': serializer.toJson<String>(mode),
      'numerals': serializer.toJson<String>(numerals),
      'bpm': serializer.toJson<int>(bpm),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  SavedProgressionRow copyWith({
    String? id,
    String? name,
    String? tonic,
    String? mode,
    String? numerals,
    int? bpm,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => SavedProgressionRow(
    id: id ?? this.id,
    name: name ?? this.name,
    tonic: tonic ?? this.tonic,
    mode: mode ?? this.mode,
    numerals: numerals ?? this.numerals,
    bpm: bpm ?? this.bpm,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SavedProgressionRow copyWithCompanion(SavedProgressionsCompanion data) {
    return SavedProgressionRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      tonic: data.tonic.present ? data.tonic.value : this.tonic,
      mode: data.mode.present ? data.mode.value : this.mode,
      numerals: data.numerals.present ? data.numerals.value : this.numerals,
      bpm: data.bpm.present ? data.bpm.value : this.bpm,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedProgressionRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('tonic: $tonic, ')
          ..write('mode: $mode, ')
          ..write('numerals: $numerals, ')
          ..write('bpm: $bpm, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, tonic, mode, numerals, bpm, createdAt, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedProgressionRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.tonic == this.tonic &&
          other.mode == this.mode &&
          other.numerals == this.numerals &&
          other.bpm == this.bpm &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SavedProgressionsCompanion extends UpdateCompanion<SavedProgressionRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> tonic;
  final Value<String> mode;
  final Value<String> numerals;
  final Value<int> bpm;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const SavedProgressionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.tonic = const Value.absent(),
    this.mode = const Value.absent(),
    this.numerals = const Value.absent(),
    this.bpm = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedProgressionsCompanion.insert({
    required String id,
    required String name,
    required String tonic,
    required String mode,
    required String numerals,
    required int bpm,
    required DateTime createdAt,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       tonic = Value(tonic),
       mode = Value(mode),
       numerals = Value(numerals),
       bpm = Value(bpm),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SavedProgressionRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? tonic,
    Expression<String>? mode,
    Expression<String>? numerals,
    Expression<int>? bpm,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (tonic != null) 'tonic': tonic,
      if (mode != null) 'mode': mode,
      if (numerals != null) 'numerals': numerals,
      if (bpm != null) 'bpm': bpm,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedProgressionsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? tonic,
    Value<String>? mode,
    Value<String>? numerals,
    Value<int>? bpm,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return SavedProgressionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      tonic: tonic ?? this.tonic,
      mode: mode ?? this.mode,
      numerals: numerals ?? this.numerals,
      bpm: bpm ?? this.bpm,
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
    if (tonic.present) {
      map['tonic'] = Variable<String>(tonic.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (numerals.present) {
      map['numerals'] = Variable<String>(numerals.value);
    }
    if (bpm.present) {
      map['bpm'] = Variable<int>(bpm.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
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
    return (StringBuffer('SavedProgressionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('tonic: $tonic, ')
          ..write('mode: $mode, ')
          ..write('numerals: $numerals, ')
          ..write('bpm: $bpm, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SavedProgressionsTable savedProgressions =
      $SavedProgressionsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [savedProgressions];
}

typedef $$SavedProgressionsTableCreateCompanionBuilder =
    SavedProgressionsCompanion Function({
      required String id,
      required String name,
      required String tonic,
      required String mode,
      required String numerals,
      required int bpm,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$SavedProgressionsTableUpdateCompanionBuilder =
    SavedProgressionsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> tonic,
      Value<String> mode,
      Value<String> numerals,
      Value<int> bpm,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$SavedProgressionsTableFilterComposer
    extends Composer<_$AppDatabase, $SavedProgressionsTable> {
  $$SavedProgressionsTableFilterComposer({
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

  ColumnFilters<String> get tonic => $composableBuilder(
    column: $table.tonic,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get numerals => $composableBuilder(
    column: $table.numerals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bpm => $composableBuilder(
    column: $table.bpm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SavedProgressionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SavedProgressionsTable> {
  $$SavedProgressionsTableOrderingComposer({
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

  ColumnOrderings<String> get tonic => $composableBuilder(
    column: $table.tonic,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get numerals => $composableBuilder(
    column: $table.numerals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bpm => $composableBuilder(
    column: $table.bpm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SavedProgressionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SavedProgressionsTable> {
  $$SavedProgressionsTableAnnotationComposer({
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

  GeneratedColumn<String> get tonic =>
      $composableBuilder(column: $table.tonic, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<String> get numerals =>
      $composableBuilder(column: $table.numerals, builder: (column) => column);

  GeneratedColumn<int> get bpm =>
      $composableBuilder(column: $table.bpm, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SavedProgressionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedProgressionsTable,
          SavedProgressionRow,
          $$SavedProgressionsTableFilterComposer,
          $$SavedProgressionsTableOrderingComposer,
          $$SavedProgressionsTableAnnotationComposer,
          $$SavedProgressionsTableCreateCompanionBuilder,
          $$SavedProgressionsTableUpdateCompanionBuilder,
          (
            SavedProgressionRow,
            BaseReferences<
              _$AppDatabase,
              $SavedProgressionsTable,
              SavedProgressionRow
            >,
          ),
          SavedProgressionRow,
          PrefetchHooks Function()
        > {
  $$SavedProgressionsTableTableManager(
    _$AppDatabase db,
    $SavedProgressionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SavedProgressionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SavedProgressionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SavedProgressionsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> tonic = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<String> numerals = const Value.absent(),
                Value<int> bpm = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SavedProgressionsCompanion(
                id: id,
                name: name,
                tonic: tonic,
                mode: mode,
                numerals: numerals,
                bpm: bpm,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String tonic,
                required String mode,
                required String numerals,
                required int bpm,
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SavedProgressionsCompanion.insert(
                id: id,
                name: name,
                tonic: tonic,
                mode: mode,
                numerals: numerals,
                bpm: bpm,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedProgressionsTable, SavedProgressionRow>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $SavedProgressionsTable,
                    SavedProgressionRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedProgressionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedProgressionsTable,
      SavedProgressionRow,
      $$SavedProgressionsTableFilterComposer,
      $$SavedProgressionsTableOrderingComposer,
      $$SavedProgressionsTableAnnotationComposer,
      $$SavedProgressionsTableCreateCompanionBuilder,
      $$SavedProgressionsTableUpdateCompanionBuilder,
      (
        SavedProgressionRow,
        BaseReferences<
          _$AppDatabase,
          $SavedProgressionsTable,
          SavedProgressionRow
        >,
      ),
      SavedProgressionRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SavedProgressionsTableTableManager get savedProgressions =>
      $$SavedProgressionsTableTableManager(_db, _db.savedProgressions);
}
