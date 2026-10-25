// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'movements_dao.dart';

// ignore_for_file: type=lint
mixin _$MovementsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShippingSessionsTableTable get shippingSessionsTable =>
      attachedDatabase.shippingSessionsTable;
  $UsersTableTable get usersTable => attachedDatabase.usersTable;
  $SessionCheckpointsTableTable get sessionCheckpointsTable =>
      attachedDatabase.sessionCheckpointsTable;
  $MovementsTableTable get movementsTable => attachedDatabase.movementsTable;
  MovementsDaoManager get managers => MovementsDaoManager(this);
}

class MovementsDaoManager {
  final _$MovementsDaoMixin _db;
  MovementsDaoManager(this._db);
  $$ShippingSessionsTableTableTableManager get shippingSessionsTable =>
      $$ShippingSessionsTableTableTableManager(
        _db.attachedDatabase,
        _db.shippingSessionsTable,
      );
  $$UsersTableTableTableManager get usersTable =>
      $$UsersTableTableTableManager(_db.attachedDatabase, _db.usersTable);
  $$SessionCheckpointsTableTableTableManager get sessionCheckpointsTable =>
      $$SessionCheckpointsTableTableTableManager(
        _db.attachedDatabase,
        _db.sessionCheckpointsTable,
      );
  $$MovementsTableTableTableManager get movementsTable =>
      $$MovementsTableTableTableManager(
        _db.attachedDatabase,
        _db.movementsTable,
      );
}
