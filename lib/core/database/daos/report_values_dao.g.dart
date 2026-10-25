// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_values_dao.dart';

// ignore_for_file: type=lint
mixin _$ReportValuesDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShippingSessionsTableTable get shippingSessionsTable =>
      attachedDatabase.shippingSessionsTable;
  $UsersTableTable get usersTable => attachedDatabase.usersTable;
  $SessionCheckpointsTableTable get sessionCheckpointsTable =>
      attachedDatabase.sessionCheckpointsTable;
  $MovementsTableTable get movementsTable => attachedDatabase.movementsTable;
  $ReportsTableTable get reportsTable => attachedDatabase.reportsTable;
  $ReportValuesTableTable get reportValuesTable =>
      attachedDatabase.reportValuesTable;
  ReportValuesDaoManager get managers => ReportValuesDaoManager(this);
}

class ReportValuesDaoManager {
  final _$ReportValuesDaoMixin _db;
  ReportValuesDaoManager(this._db);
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
  $$ReportValuesTableTableTableManager get reportValuesTable =>
      $$ReportValuesTableTableTableManager(
        _db.attachedDatabase,
        _db.reportValuesTable,
      );
}
