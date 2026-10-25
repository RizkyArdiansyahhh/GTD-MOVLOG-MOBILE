import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/session_checkpoint_pics_table.dart';

part 'session_checkpoint_pics_dao.g.dart';

@DriftAccessor(tables: [SessionCheckpointPicsTable])
class SessionCheckpointPicsDao extends DatabaseAccessor<AppDatabase>
    with _$SessionCheckpointPicsDaoMixin {
  SessionCheckpointPicsDao(super.db);

  Future<List<SessionCheckpointPicsTableData>> getPicsForCheckpoint(
    String checkpointId,
  ) =>
      (select(sessionCheckpointPicsTable)
            ..where((t) => t.sessionCheckpointId.equals(checkpointId)))
          .get();

  Stream<List<SessionCheckpointPicsTableData>> watchPicsForCheckpoint(
    String checkpointId,
  ) =>
      (select(sessionCheckpointPicsTable)
            ..where((t) => t.sessionCheckpointId.equals(checkpointId)))
          .watch();

  Future<int> upsertPic(
    Insertable<SessionCheckpointPicsTableData> pic,
  ) => into(sessionCheckpointPicsTable).insertOnConflictUpdate(pic);

  Future<int> deletePicsForCheckpoint(String checkpointId) =>
      (delete(sessionCheckpointPicsTable)
            ..where((t) => t.sessionCheckpointId.equals(checkpointId)))
          .go();
}
