// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'master_entities_dao.dart';

// ignore_for_file: type=lint
mixin _$MasterEntitiesDaoMixin on DatabaseAccessor<AppDatabase> {
  $MasterEntitiesTableTable get masterEntitiesTable =>
      attachedDatabase.masterEntitiesTable;
  MasterEntitiesDaoManager get managers => MasterEntitiesDaoManager(this);
}

class MasterEntitiesDaoManager {
  final _$MasterEntitiesDaoMixin _db;
  MasterEntitiesDaoManager(this._db);
  $$MasterEntitiesTableTableTableManager get masterEntitiesTable =>
      $$MasterEntitiesTableTableTableManager(
        _db.attachedDatabase,
        _db.masterEntitiesTable,
      );
}
