// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_checkpoint_pics_dao.dart';

// ignore_for_file: type=lint
mixin _$SessionCheckpointPicsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShippingSessionsTableTable get shippingSessionsTable =>
      attachedDatabase.shippingSessionsTable;
  $UsersTableTable get usersTable => attachedDatabase.usersTable;
  $SessionCheckpointsTableTable get sessionCheckpointsTable =>
      attachedDatabase.sessionCheckpointsTable;
  $SessionCheckpointPicsTableTable get sessionCheckpointPicsTable =>
      attachedDatabase.sessionCheckpointPicsTable;
  SessionCheckpointPicsDaoManager get managers =>
      SessionCheckpointPicsDaoManager(this);
}

class SessionCheckpointPicsDaoManager {
  final _$SessionCheckpointPicsDaoMixin _db;
  SessionCheckpointPicsDaoManager(this._db);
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
  $$SessionCheckpointPicsTableTableTableManager
  get sessionCheckpointPicsTable =>
      $$SessionCheckpointPicsTableTableTableManager(
        _db.attachedDatabase,
        _db.sessionCheckpointPicsTable,
      );
}
