import 'package:drift/drift.dart';
import 'movements_table.dart';
import 'session_checkpoints_table.dart';

@TableIndex(
  name: 'reports_checkpoint_movement_idx',
  columns: {#sessionCheckpointId, #movementId},
)
class ReportsTable extends Table {
  @override
  String get tableName => 'reports';

  TextColumn get id => text()();
  TextColumn get sessionCheckpointId => text().references(
    SessionCheckpointsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get movementId => text().nullable().references(
    MovementsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get scope => text().withDefault(const Constant('MOVEMENT'))();
  TextColumn get status => text()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  RealColumn get movedQuantity => real().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get eventAt => text().nullable()();
  BoolColumn get isPendingSync =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get isPendingCompletion =>
      boolean().withDefault(const Constant(false))();
  TextColumn get syncedAt => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {sessionCheckpointId, movementId},
  ];
}
