import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/discharge_progress_logs_table.dart';

part 'discharge_progress_logs_dao.g.dart';

@DriftAccessor(tables: [DischargeProgressLogsTable])
class DischargeProgressLogsDao extends DatabaseAccessor<AppDatabase>
    with _$DischargeProgressLogsDaoMixin {
  DischargeProgressLogsDao(super.db);

  Future<List<DischargeProgressLogsTableData>> getLogsForMovement(
    String movementId,
  ) =>
      (select(dischargeProgressLogsTable)
            ..where((t) => t.movementId.equals(movementId))
            ..orderBy([(t) => OrderingTerm.desc(t.eventAt)]))
          .get();

  Stream<List<DischargeProgressLogsTableData>> watchLogsForMovement(
    String movementId,
  ) =>
      (select(dischargeProgressLogsTable)
            ..where((t) => t.movementId.equals(movementId))
            ..orderBy([(t) => OrderingTerm.desc(t.eventAt)]))
          .watch();

  Future<List<DischargeProgressLogsTableData>> getLogsForReport(
    String reportId,
  ) =>
      (select(dischargeProgressLogsTable)
            ..where((t) => t.reportId.equals(reportId))
            ..orderBy([(t) => OrderingTerm.desc(t.eventAt)]))
          .get();

  Stream<List<DischargeProgressLogsTableData>> watchLogsForReport(
    String reportId,
  ) =>
      (select(dischargeProgressLogsTable)
            ..where((t) => t.reportId.equals(reportId))
            ..orderBy([(t) => OrderingTerm.desc(t.eventAt)]))
          .watch();

  Future<double> getTotalQuantityForMovement(String movementId) async {
    final logs = await (select(dischargeProgressLogsTable)
          ..where((t) => t.movementId.equals(movementId)))
        .get();
    return logs.fold<double>(0.0, (sum, item) => sum + item.quantity);
  }

  Future<int> insertLog(Insertable<DischargeProgressLogsTableData> log) =>
      into(dischargeProgressLogsTable).insert(log);

  Future<int> upsertLog(Insertable<DischargeProgressLogsTableData> log) =>
      into(dischargeProgressLogsTable).insertOnConflictUpdate(log);

  Future<int> setPendingSync(String id, bool isPending) =>
      (update(dischargeProgressLogsTable)..where((t) => t.id.equals(id))).write(
        DischargeProgressLogsTableCompanion(isPendingSync: Value(isPending)),
      );
}
