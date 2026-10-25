import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/movements_table.dart';

part 'movements_dao.g.dart';

@DriftAccessor(tables: [MovementsTable])
class MovementsDao extends DatabaseAccessor<AppDatabase>
    with _$MovementsDaoMixin {
  MovementsDao(super.db);

  Future<List<MovementsTableData>> getMovementsByOriginCheckpoint(
    String originCheckpointId,
  ) =>
      (select(movementsTable)
            ..where((t) => t.originCheckpointId.equals(originCheckpointId))
            ..orderBy([(t) => OrderingTerm.asc(t.sequence)]))
          .get();

  Stream<List<MovementsTableData>> watchMovementsByOriginCheckpoint(
    String originCheckpointId,
  ) =>
      (select(movementsTable)
            ..where((t) => t.originCheckpointId.equals(originCheckpointId))
            ..orderBy([(t) => OrderingTerm.asc(t.sequence)]))
          .watch();

  Future<MovementsTableData?> getMovementById(String id) =>
      (select(movementsTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<MovementsTableData?> watchMovementById(String id) => (select(
    movementsTable,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<int> insertMovement(Insertable<MovementsTableData> movement) =>
      into(movementsTable).insert(movement);

  Future<int> upsertMovement(Insertable<MovementsTableData> movement) =>
      into(movementsTable).insertOnConflictUpdate(movement);

  Future<int> updateMovementName(String id, String newName) =>
      (update(movementsTable)..where((t) => t.id.equals(id))).write(
        MovementsTableCompanion(movementName: Value(newName)),
      );

  Future<int> setPendingSync(String id, bool isPending) =>
      (update(movementsTable)..where((t) => t.id.equals(id))).write(
        MovementsTableCompanion(isPendingSync: Value(isPending)),
      );

  Future<int> deleteMovementById(String id) =>
      (delete(movementsTable)..where((t) => t.id.equals(id))).go();
}
