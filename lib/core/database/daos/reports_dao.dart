import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/reports_table.dart';

part 'reports_dao.g.dart';

@DriftAccessor(tables: [ReportsTable])
class ReportsDao extends DatabaseAccessor<AppDatabase> with _$ReportsDaoMixin {
  ReportsDao(super.db);

  Future<ReportsTableData?> getReportForCheckpointAndMovement(
    String checkpointId,
    String movementId,
  ) =>
      (select(reportsTable)..where(
            (t) =>
                t.sessionCheckpointId.equals(checkpointId) &
                t.movementId.equals(movementId),
          ))
          .getSingleOrNull();

  Stream<ReportsTableData?> watchReportForCheckpointAndMovement(
    String checkpointId,
    String movementId,
  ) =>
      (select(reportsTable)..where(
            (t) =>
                t.sessionCheckpointId.equals(checkpointId) &
                t.movementId.equals(movementId),
          ))
          .watchSingleOrNull();

  Future<ReportsTableData?> getGeneralReportForCheckpoint(String checkpointId) =>
      (select(reportsTable)..where(
            (t) =>
                t.sessionCheckpointId.equals(checkpointId) &
                t.scope.equals('CHECKPOINT'),
          ))
          .getSingleOrNull();

  Stream<ReportsTableData?> watchGeneralReportForCheckpoint(String checkpointId) =>
      (select(reportsTable)..where(
            (t) =>
                t.sessionCheckpointId.equals(checkpointId) &
                t.scope.equals('CHECKPOINT'),
          ))
          .watchSingleOrNull();

  Future<ReportsTableData?> getReportById(String id) =>
      (select(reportsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<int> insertReport(Insertable<ReportsTableData> report) =>
      into(reportsTable).insert(report);

  Future<int> upsertReport(Insertable<ReportsTableData> report) =>
      into(reportsTable).insertOnConflictUpdate(report);

  Future<int> setPendingCompletion(String id, bool isPending) =>
      (update(reportsTable)..where((t) => t.id.equals(id))).write(
        ReportsTableCompanion(isPendingCompletion: Value(isPending)),
      );

  Future<int> setPendingSync(String id, bool isPending) =>
      (update(reportsTable)..where((t) => t.id.equals(id))).write(
        ReportsTableCompanion(isPendingSync: Value(isPending)),
      );

  Future<int> updateStatus(String id, String status) =>
      (update(reportsTable)..where((t) => t.id.equals(id))).write(
        ReportsTableCompanion(status: Value(status)),
      );
}
