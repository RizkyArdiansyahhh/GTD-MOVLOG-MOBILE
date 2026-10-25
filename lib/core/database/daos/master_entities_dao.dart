import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/master_entities_table.dart';

part 'master_entities_dao.g.dart';

@DriftAccessor(tables: [MasterEntitiesTable])
class MasterEntitiesDao extends DatabaseAccessor<AppDatabase>
    with _$MasterEntitiesDaoMixin {
  MasterEntitiesDao(super.db);

  Future<List<MasterEntitiesTableData>> getEntitiesByType(String type) {
    return (select(masterEntitiesTable)
          ..where((t) => t.type.equals(type) & t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  Future<void> upsertEntities(List<MasterEntitiesTableCompanion> entries) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(masterEntitiesTable, entries);
    });
  }

  Future<int> clearEntitiesByType(String type) {
    return (delete(masterEntitiesTable)..where((t) => t.type.equals(type)))
        .go();
  }
}
