import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/shipping_sessions_table.dart';

part 'shipping_sessions_dao.g.dart';

@DriftAccessor(tables: [ShippingSessionsTable])
class ShippingSessionsDao extends DatabaseAccessor<AppDatabase>
    with _$ShippingSessionsDaoMixin {
  ShippingSessionsDao(super.db);

  Future<List<ShippingSessionsTableData>> getAllSessions() =>
      select(shippingSessionsTable).get();

  Stream<List<ShippingSessionsTableData>> watchAllSessions() =>
      select(shippingSessionsTable).watch();

  Future<ShippingSessionsTableData?> getSessionById(String id) => (select(
    shippingSessionsTable,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<ShippingSessionsTableData?> watchSessionById(String id) => (select(
    shippingSessionsTable,
  )..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<int> insertSession(Insertable<ShippingSessionsTableData> session) =>
      into(shippingSessionsTable).insert(session);

  Future<int> upsertSession(Insertable<ShippingSessionsTableData> session) =>
      into(shippingSessionsTable).insertOnConflictUpdate(session);

  Future<int> deleteSessionById(String id) async {
    await customStatement('PRAGMA foreign_keys = OFF;');
    try {
      await customStatement(
        'DELETE FROM report_photos WHERE report_id IN (SELECT id FROM reports WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id = ?));',
        [id],
      );
      await customStatement(
        'DELETE FROM report_values WHERE report_id IN (SELECT id FROM reports WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id = ?));',
        [id],
      );
      await customStatement(
        'DELETE FROM reports WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id = ?);',
        [id],
      );
      await customStatement(
        'DELETE FROM movements WHERE origin_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id = ?);',
        [id],
      );
      await customStatement(
        'DELETE FROM session_checkpoints WHERE shipping_session_id = ?;',
        [id],
      );
      return await (delete(
        shippingSessionsTable,
      )..where((t) => t.id.equals(id))).go();
    } finally {
      await customStatement('PRAGMA foreign_keys = ON;');
    }
  }

  Future<void> clearAllStaleSessions(Set<String> keepIds) async {
    await customStatement('PRAGMA foreign_keys = OFF;');
    try {
      if (keepIds.isNotEmpty) {
        final placeholders = List.filled(keepIds.length, '?').join(',');
        final args = keepIds.toList();
        await customStatement(
          'DELETE FROM report_photos WHERE report_id IN (SELECT id FROM reports WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id NOT IN ($placeholders)));',
          args,
        );
        await customStatement(
          'DELETE FROM report_values WHERE report_id IN (SELECT id FROM reports WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id NOT IN ($placeholders)));',
          args,
        );
        await customStatement(
          'DELETE FROM reports WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id NOT IN ($placeholders));',
          args,
        );
        await customStatement(
          'DELETE FROM movements WHERE origin_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id NOT IN ($placeholders));',
          args,
        );
        await customStatement(
          'DELETE FROM session_checkpoints WHERE shipping_session_id NOT IN ($placeholders);',
          args,
        );
        await customStatement(
          'DELETE FROM shipping_sessions WHERE id NOT IN ($placeholders);',
          args,
        );
      }
      await customStatement(
        "DELETE FROM shipping_sessions WHERE assignment_no LIKE 'E2E-%' OR assignment_no LIKE 'TEST-%';",
      );
    } finally {
      await customStatement('PRAGMA foreign_keys = ON;');
    }
  }
}
