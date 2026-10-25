// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discharge_progress_logs_dao.dart';

// ignore_for_file: type=lint
mixin _$DischargeProgressLogsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShippingSessionsTableTable get shippingSessionsTable =>
      attachedDatabase.shippingSessionsTable;
  $UsersTableTable get usersTable => attachedDatabase.usersTable;
  $SessionCheckpointsTableTable get sessionCheckpointsTable =>
      attachedDatabase.sessionCheckpointsTable;
  $MovementsTableTable get movementsTable => attachedDatabase.movementsTable;
  $ReportsTableTable get reportsTable => attachedDatabase.reportsTable;
  $DischargeProgressLogsTableTable get dischargeProgressLogsTable =>
      attachedDatabase.dischargeProgressLogsTable;
  DischargeProgressLogsDaoManager get managers =>
      DischargeProgressLogsDaoManager(this);
}

class DischargeProgressLogsDaoManager {
  final _$DischargeProgressLogsDaoMixin _db;
  DischargeProgressLogsDaoManager(this._db);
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
  $$ReportsTableTableTableManager get reportsTable =>
      $$ReportsTableTableTableManager(_db.attachedDatabase, _db.reportsTable);
  $$DischargeProgressLogsTableTableTableManager
  get dischargeProgressLogsTable =>
      $$DischargeProgressLogsTableTableTableManager(
        _db.attachedDatabase,
        _db.dischargeProgressLogsTable,
      );
}
