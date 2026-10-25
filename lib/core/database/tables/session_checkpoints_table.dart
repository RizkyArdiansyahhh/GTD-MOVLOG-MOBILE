import 'package:drift/drift.dart';
import 'shipping_sessions_table.dart';
import 'users_table.dart';

@TableIndex(
  name: 'session_checkpoints_session_seq_idx',
  columns: {#shippingSessionId, #sequence},
)
class SessionCheckpointsTable extends Table {
  @override
  String get tableName => 'session_checkpoints';

  TextColumn get id => text()();
  TextColumn get shippingSessionId => text().references(
    ShippingSessionsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  IntColumn get sequence => integer()();
  TextColumn get name => text()();
  TextColumn get status => text()();
  TextColumn get picUserId => text().nullable().references(
    UsersTable,
    #id,
    onDelete: KeyAction.setNull,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get templateSnapshot => text()();
  BoolColumn get isPendingCompletion =>
      boolean().withDefault(const Constant(false))();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {shippingSessionId, sequence},
  ];
}
