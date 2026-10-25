// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shipping_sessions_dao.dart';

// ignore_for_file: type=lint
mixin _$ShippingSessionsDaoMixin on DatabaseAccessor<AppDatabase> {
  $ShippingSessionsTableTable get shippingSessionsTable =>
      attachedDatabase.shippingSessionsTable;
  ShippingSessionsDaoManager get managers => ShippingSessionsDaoManager(this);
}

class ShippingSessionsDaoManager {
  final _$ShippingSessionsDaoMixin _db;
  ShippingSessionsDaoManager(this._db);
  $$ShippingSessionsTableTableTableManager get shippingSessionsTable =>
      $$ShippingSessionsTableTableTableManager(
        _db.attachedDatabase,
        _db.shippingSessionsTable,
      );
}
