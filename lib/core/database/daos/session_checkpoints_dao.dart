import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/session_checkpoints_table.dart';

part 'session_checkpoints_dao.g.dart';

@DriftAccessor(tables: [SessionCheckpointsTable])
class SessionCheckpointsDao extends DatabaseAccessor<AppDatabase>
    with _$SessionCheckpointsDaoMixin {
  SessionCheckpointsDao(super.db);

  Future<List<SessionCheckpointsTableData>> getCheckpointsForSession(
    String sessionId,
  ) =>
      (select(sessionCheckpointsTable)
            ..where((t) => t.shippingSessionId.equals(sessionId))
            ..orderBy([(t) => OrderingTerm.asc(t.sequence)]))
          .get();

  Stream<List<SessionCheckpointsTableData>> watchCheckpointsForSession(
    String sessionId,
  ) =>
      (select(sessionCheckpointsTable)
            ..where((t) => t.shippingSessionId.equals(sessionId))
            ..orderBy([(t) => OrderingTerm.asc(t.sequence)]))
          .watch();

  Future<SessionCheckpointsTableData?> getCheckpointById(String id) => (select(
    sessionCheckpointsTable,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<SessionCheckpointsTableData?> getCheckpointBySequence(
    String sessionId,
    int sequence,
  ) =>
      (select(sessionCheckpointsTable)..where(
            (t) =>
                t.shippingSessionId.equals(sessionId) &
                t.sequence.equals(sequence),
          ))
          .getSingleOrNull();

  Future<int> insertCheckpoint(
    Insertable<SessionCheckpointsTableData> checkpoint,
  ) => into(sessionCheckpointsTable).insert(checkpoint);

  Future<int> upsertCheckpoint(
    Insertable<SessionCheckpointsTableData> checkpoint,
  ) => into(sessionCheckpointsTable).insertOnConflictUpdate(checkpoint);

  Future<int> setPendingCompletion(String id, bool isPending) =>
      (update(sessionCheckpointsTable)..where((t) => t.id.equals(id))).write(
        SessionCheckpointsTableCompanion(isPendingCompletion: Value(isPending)),
      );
}
