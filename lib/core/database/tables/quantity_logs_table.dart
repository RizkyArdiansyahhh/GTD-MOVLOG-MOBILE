import 'package:drift/drift.dart';

/// Local immutable Drift mirror of `quantity_logs` (supports pending unsynced logs).
class QuantityLogsTable extends Table {
  @override
  String get tableName => 'quantity_logs';

  TextColumn get id => text()();
  TextColumn get shippingSessionId => text()();
  TextColumn get sessionCheckpointId => text()();
  TextColumn get movementId => text().nullable()();
  TextColumn get packingListItemId => text()();
  TextColumn get reportId => text().nullable()();
  TextColumn get actionKey => text()();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  TextColumn get clientEventId => text().unique()();
  TextColumn get reportedBy => text().nullable()();
  TextColumn get reportedAt => text()();
  TextColumn get voidedAt => text().nullable()();
  TextColumn get voidReason => text().nullable()();
  BoolColumn get isPendingSync =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
