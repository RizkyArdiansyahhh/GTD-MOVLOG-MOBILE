import 'dart:async';
import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/outbox_operations_table.dart';

part 'outbox_operations_dao.g.dart';

@DriftAccessor(tables: [OutboxOperationsTable])
class OutboxOperationsDao extends DatabaseAccessor<AppDatabase>
    with _$OutboxOperationsDaoMixin {
  OutboxOperationsDao(super.db);

  Future<List<OutboxOperationsTableData>> getAllOperations() => (select(
    outboxOperationsTable,
  )..orderBy([(t) => OrderingTerm.asc(t.createdAt)])).get();

  Future<List<OutboxOperationsTableData>> getPendingOperations() =>
      (select(outboxOperationsTable)
            ..where((t) => t.status.equals('PENDING'))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .get();

  Stream<List<OutboxOperationsTableData>> watchPendingOperations() =>
      (select(outboxOperationsTable)
            ..where((t) => t.status.equals('PENDING'))
            ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
          .watch();

  final _changeController = StreamController<void>.broadcast();

  void _notifyChange() {
    if (!_changeController.isClosed) {
      _changeController.add(null);
    }
  }

  Future<int> getPendingCount() async {
    final count = outboxOperationsTable.id.count();
    final query = selectOnly(outboxOperationsTable)
      ..addColumns([count])
      ..where(
        outboxOperationsTable.status.equals('PENDING') |
            outboxOperationsTable.status.equals('IN_FLIGHT'),
      );
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<int> getFailedCount() async {
    final count = outboxOperationsTable.id.count();
    final query = selectOnly(outboxOperationsTable)
      ..addColumns([count])
      ..where(outboxOperationsTable.status.equals('FAILED'));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Stream<int> watchPendingCount() async* {
    yield await getPendingCount();
    await for (final _ in _changeController.stream) {
      yield await getPendingCount();
    }
  }

  Stream<int> watchFailedCount() async* {
    yield await getFailedCount();
    await for (final _ in _changeController.stream) {
      yield await getFailedCount();
    }
  }

  Future<OutboxOperationsTableData?> getOperationById(String id) => (select(
    outboxOperationsTable,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<OutboxOperationsTableData?> getOperationByIdempotencyKey(String key) =>
      (select(
        outboxOperationsTable,
      )..where((t) => t.idempotencyKey.equals(key))).getSingleOrNull();

  Future<int> insertOperation(
    Insertable<OutboxOperationsTableData> operation,
  ) async {
    final result = await into(outboxOperationsTable).insert(operation);
    _notifyChange();
    return result;
  }

  Future<int> updateOperationStatus(
    String id,
    String status, {
    String? lastErrorCode,
    String? lastErrorMessage,
    String? updatedAt,
  }) async {
    final result =
        await (update(
          outboxOperationsTable,
        )..where((t) => t.id.equals(id))).write(
          OutboxOperationsTableCompanion(
            status: Value(status),
            lastErrorCode: Value(lastErrorCode),
            lastErrorMessage: Value(lastErrorMessage),
            updatedAt: updatedAt != null
                ? Value(updatedAt)
                : const Value.absent(),
          ),
        );
    _notifyChange();
    return result;
  }

  Future<int> incrementRetry(
    String id,
    int retryCount,
    String nextRetryAt, {
    String? errorCode,
    String? errorMessage,
    String? updatedAt,
  }) async {
    final result =
        await (update(
          outboxOperationsTable,
        )..where((t) => t.id.equals(id))).write(
          OutboxOperationsTableCompanion(
            status: const Value('PENDING'),
            retryCount: Value(retryCount),
            nextRetryAt: Value(nextRetryAt),
            lastErrorCode: Value(errorCode),
            lastErrorMessage: Value(errorMessage),
            updatedAt: updatedAt != null
                ? Value(updatedAt)
                : const Value.absent(),
          ),
        );
    _notifyChange();
    return result;
  }

  Future<int> resetInFlightToPending() async {
    final result =
        await (update(
          outboxOperationsTable,
        )..where((t) => t.status.equals('IN_FLIGHT'))).write(
          const OutboxOperationsTableCompanion(status: Value('PENDING')),
        );
    _notifyChange();
    return result;
  }

  Future<int> deleteOperation(String id) async {
    final result = await (delete(
      outboxOperationsTable,
    )..where((t) => t.id.equals(id))).go();
    _notifyChange();
    return result;
  }
}
