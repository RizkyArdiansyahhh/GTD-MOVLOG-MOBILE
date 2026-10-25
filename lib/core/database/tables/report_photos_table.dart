import 'package:drift/drift.dart';
import 'reports_table.dart';

@TableIndex(
  name: 'report_photos_report_field_idx',
  columns: {#reportId, #fieldKey},
)
class ReportPhotosTable extends Table {
  @override
  String get tableName => 'report_photos';

  TextColumn get id => text()();
  TextColumn get reportId => text().references(
    ReportsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get fieldKey => text()();
  TextColumn get actionKey => text().nullable()();
  TextColumn get localFilePath => text().nullable()();
  TextColumn get remoteUrl => text().nullable()();
  TextColumn get uploadStatus =>
      text().withDefault(const Constant('pending'))();
  TextColumn get caption => text().nullable()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get capturedAt => text().nullable()();
  TextColumn get clientEventId => text().nullable()();
  TextColumn get syncedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

