import 'package:drift/drift.dart';

class MasterEntitiesTable extends Table {
  @override
  String get tableName => 'master_entities';

  TextColumn get type => text()(); // barge, truck, berth, storage_location, driver
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get code => text().nullable()();
  TextColumn get metadataJson => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {type, id};
}
