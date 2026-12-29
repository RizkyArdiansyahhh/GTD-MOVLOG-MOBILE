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

  /// Returns all local session IDs that currently hold unsynced local changes.
  Future<Set<String>> getDirtySessionIds() async {
    final rows = await customSelect('''
      SELECT DISTINCT shipping_session_id AS sid
      FROM session_checkpoints
      WHERE is_pending_completion = 1
      UNION
      SELECT DISTINCT sc.shipping_session_id AS sid
      FROM movements m
      INNER JOIN session_checkpoints sc ON sc.id = m.origin_checkpoint_id
      WHERE m.is_pending_sync = 1
      UNION
      SELECT DISTINCT sc.shipping_session_id AS sid
      FROM reports r
      INNER JOIN session_checkpoints sc ON sc.id = r.session_checkpoint_id
      WHERE r.is_pending_sync = 1 OR r.is_pending_completion = 1
      UNION
      SELECT DISTINCT sc.shipping_session_id AS sid
      FROM report_photos rp
      INNER JOIN reports r ON r.id = rp.report_id
      INNER JOIN session_checkpoints sc ON sc.id = r.session_checkpoint_id
      WHERE rp.upload_status != 'synced'
      UNION
      SELECT DISTINCT shipping_session_id AS sid
      FROM discharge_progress_logs
      WHERE is_pending_sync = 1
    ''').get();

    return rows
        .map((r) => r.readNullable<String>('sid'))
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<void> clearAllStaleSessions(Set<String> keepIds) async {
    await customStatement('PRAGMA foreign_keys = OFF;');
    try {
      if (keepIds.isNotEmpty) {
        final placeholders = List.filled(keepIds.length, '?').join(',');
        final args = keepIds.toList();
        await customStatement(
          'DELETE FROM discharge_progress_logs WHERE shipping_session_id NOT IN ($placeholders);',
          args,
        );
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
          'DELETE FROM session_checkpoint_pics WHERE session_checkpoint_id IN (SELECT id FROM session_checkpoints WHERE shipping_session_id NOT IN ($placeholders));',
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
      } else {
        await customStatement('DELETE FROM discharge_progress_logs;');
        await customStatement('DELETE FROM report_photos;');
        await customStatement('DELETE FROM report_values;');
        await customStatement('DELETE FROM reports;');
        await customStatement('DELETE FROM movements;');
        await customStatement('DELETE FROM session_checkpoint_pics;');
        await customStatement('DELETE FROM session_checkpoints;');
        await customStatement('DELETE FROM shipping_sessions;');
      }
      await customStatement(
        "DELETE FROM shipping_sessions WHERE assignment_no LIKE 'E2E-%' OR assignment_no LIKE 'TEST-%';",
      );
    } finally {
      await customStatement('PRAGMA foreign_keys = ON;');
    }
  }
}
