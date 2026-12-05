import 'package:drift/drift.dart';

/// Local Drift mirror of authoritative `packing_list_items` from backend.
class PackingListItemsTable extends Table {
  @override
  String get tableName => 'packing_list_items';

  TextColumn get id => text()();
  TextColumn get shippingSessionId => text()();
  TextColumn get sourceDocumentId => text().nullable()();
  IntColumn get lineNo => integer()();
  TextColumn get itemName => text()();
  RealColumn get totalQuantity => real()();
  TextColumn get unit => text().withDefault(const Constant('UNIT'))();
  TextColumn get measureType => text().withDefault(const Constant('COUNT'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get updatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
        {shippingSessionId, lineNo},
      ];
}
