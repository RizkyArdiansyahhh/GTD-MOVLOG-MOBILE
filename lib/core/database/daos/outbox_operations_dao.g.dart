// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'outbox_operations_dao.dart';

// ignore_for_file: type=lint
mixin _$OutboxOperationsDaoMixin on DatabaseAccessor<AppDatabase> {
  $OutboxOperationsTableTable get outboxOperationsTable =>
      attachedDatabase.outboxOperationsTable;
  OutboxOperationsDaoManager get managers => OutboxOperationsDaoManager(this);
}

class OutboxOperationsDaoManager {
  final _$OutboxOperationsDaoMixin _db;
  OutboxOperationsDaoManager(this._db);
  $$OutboxOperationsTableTableTableManager get outboxOperationsTable =>
      $$OutboxOperationsTableTableTableManager(
        _db.attachedDatabase,
        _db.outboxOperationsTable,
      );
}
