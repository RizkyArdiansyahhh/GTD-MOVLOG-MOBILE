import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/packing_list_items_table.dart';
import '../tables/quantity_logs_table.dart';

part 'packing_list_dao.g.dart';

@DriftAccessor(tables: [PackingListItemsTable, QuantityLogsTable])
class PackingListDao extends DatabaseAccessor<AppDatabase>
    with _$PackingListDaoMixin {
  PackingListDao(super.db);

  Future<List<PackingListItemsTableData>> getActiveItemsForSession(
    String sessionId,
  ) {
    return (select(packingListItemsTable)
          ..where(
            (t) =>
                t.shippingSessionId.equals(sessionId) &
                t.isActive.equals(true),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.lineNo)]))
        .get();
  }

  Future<void> upsertPackingListItems(
    List<PackingListItemsTableCompanion> items,
  ) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(packingListItemsTable, items);
    });
  }

  Future<List<QuantityLogsTableData>> getActiveLogsForCheckpoint(
    String sessionId,
    String checkpointId,
  ) {
    return (select(quantityLogsTable)
          ..where(
            (t) =>
                t.shippingSessionId.equals(sessionId) &
                t.sessionCheckpointId.equals(checkpointId) &
                t.voidedAt.isNull(),
          ))
        .get();
  }

  Future<List<QuantityLogsTableData>> getPendingLogsForCheckpoint(
    String sessionId,
    String checkpointId,
  ) {
    return (select(quantityLogsTable)
          ..where(
            (t) =>
                t.shippingSessionId.equals(sessionId) &
                t.sessionCheckpointId.equals(checkpointId) &
                t.voidedAt.isNull() &
                t.isPendingSync.equals(true),
          ))
        .get();
  }

  Future<void> insertQuantityLog(QuantityLogsTableCompanion entry) async {
    await into(quantityLogsTable).insert(
      entry,
      mode: InsertMode.insertOrIgnore,
    );
  }
}
