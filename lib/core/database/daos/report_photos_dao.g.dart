// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_photos_dao.dart';

// ignore_for_file: type=lint
mixin _$ReportPhotosDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShippingSessionsTableTable get shippingSessionsTable =>
      attachedDatabase.shippingSessionsTable;
  $UsersTableTable get usersTable => attachedDatabase.usersTable;
  $SessionCheckpointsTableTable get sessionCheckpointsTable =>
      attachedDatabase.sessionCheckpointsTable;
  $MovementsTableTable get movementsTable => attachedDatabase.movementsTable;
  $ReportsTableTable get reportsTable => attachedDatabase.reportsTable;
  $ReportPhotosTableTable get reportPhotosTable =>
      attachedDatabase.reportPhotosTable;
  ReportPhotosDaoManager get managers => ReportPhotosDaoManager(this);
}

class ReportPhotosDaoManager {
  final _$ReportPhotosDaoMixin _db;
  ReportPhotosDaoManager(this._db);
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
  $$ReportPhotosTableTableTableManager get reportPhotosTable =>
      $$ReportPhotosTableTableTableManager(
        _db.attachedDatabase,
        _db.reportPhotosTable,
      );
}
