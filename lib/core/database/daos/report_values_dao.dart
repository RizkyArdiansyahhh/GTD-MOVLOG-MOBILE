import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/report_values_table.dart';

part 'report_values_dao.g.dart';

@DriftAccessor(tables: [ReportValuesTable])
class ReportValuesDao extends DatabaseAccessor<AppDatabase>
    with _$ReportValuesDaoMixin {
  ReportValuesDao(super.db);

  Future<List<ReportValuesTableData>> getValuesForReport(String reportId) =>
      (select(
        reportValuesTable,
      )..where((t) => t.reportId.equals(reportId))).get();

  Stream<List<ReportValuesTableData>> watchValuesForReport(String reportId) =>
      (select(
        reportValuesTable,
      )..where((t) => t.reportId.equals(reportId))).watch();

  Future<ReportValuesTableData?> getValue(String reportId, String fieldKey) =>
      (select(reportValuesTable)..where(
            (t) => t.reportId.equals(reportId) & t.fieldKey.equals(fieldKey),
          ))
          .getSingleOrNull();

  Future<int> upsertValue(Insertable<ReportValuesTableData> value) =>
      into(reportValuesTable).insert(
        value,
        onConflict: DoUpdate(
          (old) => value,
          target: [reportValuesTable.reportId, reportValuesTable.fieldKey],
        ),
      );

  Future<void> batchUpsertValues(
    List<Insertable<ReportValuesTableData>> values,
  ) async {
    await batch((b) {
      for (final val in values) {
        b.insert(
          reportValuesTable,
          val,
          onConflict: DoUpdate(
            (old) => val,
            target: [reportValuesTable.reportId, reportValuesTable.fieldKey],
          ),
        );
      }
    });
  }

  Future<int> deleteValuesForReport(String reportId) => (delete(
    reportValuesTable,
  )..where((t) => t.reportId.equals(reportId))).go();
}
