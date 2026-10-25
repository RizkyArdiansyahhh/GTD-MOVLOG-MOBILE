import 'package:drift/drift.dart';

@TableIndex(
  name: 'outbox_status_next_retry_idx',
  columns: {#status, #nextRetryAt},
)
@TableIndex(name: 'outbox_dependency_id_idx', columns: {#dependencyId})
class OutboxOperationsTable extends Table {
  @override
  String get tableName => 'outbox_operations';

  TextColumn get id => text()();
  TextColumn get operationType => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  TextColumn get endpointPath => text()();
  TextColumn get httpMethod => text()();
  TextColumn get payloadJson => text().nullable()();
  TextColumn get filePath => text().nullable()();
  TextColumn get idempotencyKey => text()();
  TextColumn get dependencyId => text().nullable().references(
    OutboxOperationsTable,
    #id,
    onDelete: KeyAction.setNull,
    onUpdate: KeyAction.cascade,
  )();
  TextColumn get status => text().withDefault(const Constant('PENDING'))();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  TextColumn get nextRetryAt => text().nullable()();
  TextColumn get lastErrorCode => text().nullable()();
  TextColumn get lastErrorMessage => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {idempotencyKey},
  ];
}
