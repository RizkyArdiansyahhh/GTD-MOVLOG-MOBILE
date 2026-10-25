import 'package:drift/drift.dart';

class ShippingSessionsTable extends Table {
  @override
  String get tableName => 'shipping_sessions';

  TextColumn get id => text()();
  TextColumn get assignmentNo => text()();
  TextColumn get cargoName => text()();
  RealColumn get totalQuantity => real()();
  TextColumn get unit => text()();
  TextColumn get status => text()();
  TextColumn get customerName => text()();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
