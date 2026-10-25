import 'package:drift/drift.dart';
import 'session_checkpoints_table.dart';
import 'users_table.dart';

@TableIndex(
  name: 'checkpoint_pics_chk_user_idx',
  columns: {#sessionCheckpointId, #userId},
)
class SessionCheckpointPicsTable extends Table {
  @override
  String get tableName => 'session_checkpoint_pics';

  TextColumn get id => text()();
  TextColumn get sessionCheckpointId => text().references(
    SessionCheckpointsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get userId => text().references(
    UsersTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get responsibilityScope =>
      text().withDefault(const Constant('all'))();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
