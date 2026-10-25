import 'package:drift/drift.dart';
import 'movements_table.dart';
import 'reports_table.dart';
import 'shipping_sessions_table.dart';

@TableIndex(
  name: 'discharge_progress_logs_movement_idx',
  columns: {#movementId},
)
@TableIndex(
  name: 'discharge_progress_logs_report_idx',
  columns: {#reportId},
)
class DischargeProgressLogsTable extends Table {
  @override
  String get tableName => 'discharge_progress_logs';

  TextColumn get id => text()();
  TextColumn get shippingSessionId => text().references(
    ShippingSessionsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get movementId => text().references(
    MovementsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get reportId => text().references(
    ReportsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  RealColumn get quantity => real()();
  TextColumn get eventAt => text()();
  TextColumn get notes => text().nullable()();
  TextColumn get clientEventId => text().nullable()();
  TextColumn get createdBy => text().nullable()();
  BoolColumn get isPendingSync =>
      boolean().withDefault(const Constant(false))();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
