import 'package:drift/drift.dart';
import 'reports_table.dart';

@TableIndex(
  name: 'report_values_report_field_idx',
  columns: {#reportId, #fieldKey},
)
class ReportValuesTable extends Table {
  @override
  String get tableName => 'report_values';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get reportId => text().references(
    ReportsTable,
    #id,
    onDelete: KeyAction.cascade,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get fieldKey => text()();
  TextColumn get actionKey => text().nullable()();
  TextColumn get fieldValue => text().nullable()();
  TextColumn get syncedAt => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {reportId, fieldKey},
  ];
}
