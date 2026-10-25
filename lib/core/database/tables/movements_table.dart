import 'package:drift/drift.dart';
import 'session_checkpoints_table.dart';

@TableIndex(
  name: 'movements_origin_checkpoint_idx',
  columns: {#originCheckpointId},
)
@TableIndex(name: 'movements_parent_movement_idx', columns: {#parentMovementId})
class MovementsTable extends Table {
  @override
  String get tableName => 'movements';

  TextColumn get id => text()();
  TextColumn get originCheckpointId => text().references(
    SessionCheckpointsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get parentMovementId => text().nullable().references(
    MovementsTable,
    #id,
    onDelete: KeyAction.setNull,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get movementName => text()();
  TextColumn get movementType => text()();
  RealColumn get allocatedQuantity => real().nullable()();
  RealColumn get movedQuantity => real().nullable()();
  IntColumn get sequence => integer().withDefault(const Constant(0))();
  TextColumn get status => text()();
  BoolColumn get isPendingSync =>
      boolean().withDefault(const Constant(false))();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
