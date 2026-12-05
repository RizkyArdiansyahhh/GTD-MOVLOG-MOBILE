// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'packing_list_dao.dart';

// ignore_for_file: type=lint
mixin _$PackingListDaoMixin on DatabaseAccessor<AppDatabase> {
  $PackingListItemsTableTable get packingListItemsTable =>
      attachedDatabase.packingListItemsTable;
  $QuantityLogsTableTable get quantityLogsTable =>
      attachedDatabase.quantityLogsTable;
  PackingListDaoManager get managers => PackingListDaoManager(this);
}

class PackingListDaoManager {
  final _$PackingListDaoMixin _db;
  PackingListDaoManager(this._db);
  $$PackingListItemsTableTableTableManager get packingListItemsTable =>
      $$PackingListItemsTableTableTableManager(
        _db.attachedDatabase,
        _db.packingListItemsTable,
      );
  $$QuantityLogsTableTableTableManager get quantityLogsTable =>
      $$QuantityLogsTableTableTableManager(
        _db.attachedDatabase,
        _db.quantityLogsTable,
      );
}
