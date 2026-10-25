import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/report_photos_table.dart';

part 'report_photos_dao.g.dart';

@DriftAccessor(tables: [ReportPhotosTable])
class ReportPhotosDao extends DatabaseAccessor<AppDatabase>
    with _$ReportPhotosDaoMixin {
  ReportPhotosDao(super.db);

  Future<List<ReportPhotosTableData>> getPhotosForReport(String reportId) =>
      (select(
        reportPhotosTable,
      )..where((t) => t.reportId.equals(reportId))).get();

  Stream<List<ReportPhotosTableData>> watchPhotosForReport(String reportId) =>
      (select(
        reportPhotosTable,
      )..where((t) => t.reportId.equals(reportId))).watch();

  Future<ReportPhotosTableData?> getPhotoBySlot(
    String reportId,
    String fieldKey,
  ) =>
      (select(reportPhotosTable)
            ..where(
              (t) => t.reportId.equals(reportId) & t.fieldKey.equals(fieldKey),
            )
            ..limit(1))
          .getSingleOrNull();

  Future<List<ReportPhotosTableData>> getPhotosBySlot(
    String reportId,
    String fieldKey,
  ) =>
      (select(reportPhotosTable)..where(
            (t) => t.reportId.equals(reportId) & t.fieldKey.equals(fieldKey),
          ))
          .get();

  Future<int> upsertPhoto(Insertable<ReportPhotosTableData> photo) =>
      into(reportPhotosTable).insertOnConflictUpdate(photo);

  Future<int> updateUploadSuccess(String id, String remoteUrl) =>
      (update(reportPhotosTable)..where((t) => t.id.equals(id))).write(
        ReportPhotosTableCompanion(
          remoteUrl: Value(remoteUrl),
          uploadStatus: const Value('uploaded'),
        ),
      );

  Future<int> updateUploadStatus(String id, String status) =>
      (update(reportPhotosTable)..where((t) => t.id.equals(id))).write(
        ReportPhotosTableCompanion(uploadStatus: Value(status)),
      );

  Future<int> deletePhotoBySlot(String reportId, String fieldKey) =>
      (delete(reportPhotosTable)..where(
            (t) => t.reportId.equals(reportId) & t.fieldKey.equals(fieldKey),
          ))
          .go();

  Future<int> deletePhotoById(String id) =>
      (delete(reportPhotosTable)..where((t) => t.id.equals(id))).go();
}
