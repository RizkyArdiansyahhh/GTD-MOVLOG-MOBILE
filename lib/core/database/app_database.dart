import 'package:drift/drift.dart';
import 'connection/connection.dart';
import 'daos/discharge_progress_logs_dao.dart';
import 'daos/master_entities_dao.dart';
import 'daos/movements_dao.dart';
import 'daos/outbox_operations_dao.dart';
import 'daos/packing_list_dao.dart';
import 'daos/report_photos_dao.dart';
import 'daos/report_values_dao.dart';
import 'daos/reports_dao.dart';
import 'daos/session_checkpoint_pics_dao.dart';
import 'daos/session_checkpoints_dao.dart';
import 'daos/shipping_sessions_dao.dart';
import 'tables/discharge_progress_logs_table.dart';
import 'tables/master_entities_table.dart';
import 'tables/movements_table.dart';
import 'tables/outbox_operations_table.dart';
import 'tables/packing_list_items_table.dart';
import 'tables/quantity_logs_table.dart';
import 'tables/report_photos_table.dart';
import 'tables/report_values_table.dart';
import 'tables/reports_table.dart';
import 'tables/session_checkpoint_pics_table.dart';
import 'tables/session_checkpoints_table.dart';
import 'tables/shipping_sessions_table.dart';
import 'tables/users_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    UsersTable,
    ShippingSessionsTable,
    SessionCheckpointsTable,
    SessionCheckpointPicsTable,
    MovementsTable,
    ReportsTable,
    ReportValuesTable,
    ReportPhotosTable,
    DischargeProgressLogsTable,
    OutboxOperationsTable,
    MasterEntitiesTable,
    PackingListItemsTable,
    QuantityLogsTable,
  ],
  daos: [
    ShippingSessionsDao,
    SessionCheckpointsDao,
    SessionCheckpointPicsDao,
    MovementsDao,
    ReportsDao,
    ReportValuesDao,
    ReportPhotosDao,
    DischargeProgressLogsDao,
    OutboxOperationsDao,
    MasterEntitiesDao,
    PackingListDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? openConnection());

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.createTable(sessionCheckpointPicsTable);
        await customStatement(
          'ALTER TABLE report_values ADD COLUMN action_key TEXT;',
        );
        await customStatement(
          'ALTER TABLE report_photos ADD COLUMN action_key TEXT;',
        );
        await customStatement(
          'ALTER TABLE report_photos ADD COLUMN latitude REAL;',
        );
        await customStatement(
          'ALTER TABLE report_photos ADD COLUMN longitude REAL;',
        );
        await customStatement(
          'ALTER TABLE report_photos ADD COLUMN captured_at TEXT;',
        );
        await customStatement(
          'ALTER TABLE report_photos ADD COLUMN client_event_id TEXT;',
        );
        await customStatement(
          'ALTER TABLE movements ADD COLUMN allocated_quantity REAL;',
        );
      }
      if (from < 3) {
        await m.createTable(dischargeProgressLogsTable);
      }
      if (from < 4) {
        await customStatement(
          'ALTER TABLE reports ADD COLUMN moved_quantity REAL;',
        );
        await customStatement(
          'ALTER TABLE movements ADD COLUMN moved_quantity REAL;',
        );
      }
      if (from < 5) {
        await m.createTable(masterEntitiesTable);
      }
      if (from < 6) {
        await customStatement(
          'ALTER TABLE reports ADD COLUMN version INTEGER NOT NULL DEFAULT 1;',
        );
      }
      if (from < 7) {
        await customStatement('PRAGMA foreign_keys = OFF;');
        await customStatement('ALTER TABLE reports RENAME TO _reports_old;');
        await m.createTable(reportsTable);
        await customStatement('''
          INSERT INTO reports (
            id, session_checkpoint_id, movement_id, status,
            latitude, longitude, moved_quantity, notes, event_at,
            is_pending_sync, is_pending_completion, synced_at, version, scope
          )
          SELECT 
            id, session_checkpoint_id, movement_id, status,
            latitude, longitude, moved_quantity, notes, event_at,
            is_pending_sync, is_pending_completion, synced_at, version, 'MOVEMENT'
          FROM _reports_old;
        ''');
        await customStatement('DROP TABLE _reports_old;');
        await customStatement('PRAGMA foreign_keys = ON;');
      }
      if (from < 8) {
        await m.createTable(packingListItemsTable);
        await m.createTable(quantityLogsTable);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );
}
