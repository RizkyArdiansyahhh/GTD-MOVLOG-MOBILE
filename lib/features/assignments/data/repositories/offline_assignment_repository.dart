import 'dart:convert';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';
import '../../domain/repositories/assignment_repository.dart';

/// Drift SQLite backed offline-first implementation of [AssignmentRepository].
class OfflineAssignmentRepository implements AssignmentRepository {
  OfflineAssignmentRepository(this._db, {ApiClient? apiClient})
    : _apiClient = apiClient;

  final AppDatabase _db;
  final ApiClient? _apiClient;

  @override
  Future<List<Assignment>> getAssignments() async {
    final sessions = await _db.shippingSessionsDao.getAllSessions();
    final assignments = <Assignment>[];

    final uniqueMap = <String, ShippingSessionsTableData>{};
    for (final session in sessions) {
      final key = session.assignmentNo.isNotEmpty
          ? session.assignmentNo
          : session.id;
      uniqueMap[key] = session;
    }

    for (final session in uniqueMap.values) {
      final checkpoints = await _db.sessionCheckpointsDao
          .getCheckpointsForSession(session.id);
      assignments.add(_mapToAssignment(session, checkpoints));
    }

    return assignments;
  }

  @override
  Future<Assignment> getAssignmentById(String id) async {
    var session = await _db.shippingSessionsDao.getSessionById(id);
    if (session == null) {
      // Fallback: match by assignmentNo
      final all = await _db.shippingSessionsDao.getAllSessions();
      session = all.cast<ShippingSessionsTableData?>().firstWhere(
        (s) => s?.assignmentNo == id,
        orElse: () => null,
      );
    }
    if (session == null) {
      throw Exception('Assignment not found: $id');
    }

    final checkpoints = await _db.sessionCheckpointsDao
        .getCheckpointsForSession(session.id);
    return _mapToAssignment(session, checkpoints);
  }

  @override
  Stream<List<Assignment>> watchAssignments() {
    return _db.shippingSessionsDao.watchAllSessions().asyncMap((
      sessions,
    ) async {
      final assignments = <Assignment>[];
      final uniqueMap = <String, ShippingSessionsTableData>{};
      for (final session in sessions) {
        if (session.assignmentNo.startsWith('E2E-') ||
            session.assignmentNo.startsWith('TEST-')) {
          continue;
        }
        final key = session.assignmentNo.isNotEmpty
            ? session.assignmentNo
            : session.id;
        uniqueMap[key] = session;
      }
      for (final session in uniqueMap.values) {
        final checkpoints = await _db.sessionCheckpointsDao
            .getCheckpointsForSession(session.id);
        assignments.add(_mapToAssignment(session, checkpoints));
      }
      return assignments;
    });
  }

  @override
  Stream<Assignment?> watchAssignmentById(String id) {
    return _db.shippingSessionsDao.watchSessionById(id).asyncMap((
      session,
    ) async {
      if (session == null) return null;
      final checkpoints = await _db.sessionCheckpointsDao
          .getCheckpointsForSession(session.id);
      return _mapToAssignment(session, checkpoints);
    });
  }

  @override
  Future<void> requestCheckpointCompletion({
    required String sessionId,
    required String checkpointId,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final outboxId = IdGenerator.generateUuid();
    final idempotencyKey = IdGenerator.generateUuid();

    await _db.transaction(() async {
      // 1. Set local intent is_pending_completion = true (Do NOT alter server lifecycle status)
      await _db.sessionCheckpointsDao.setPendingCompletion(checkpointId, true);

      // 2. Enqueue Outbox Operation
      await _db.outboxOperationsDao.insertOperation(
        OutboxOperationsTableCompanion(
          id: Value(outboxId),
          operationType: const Value('COMPLETE_CHECKPOINT'),
          entityType: const Value('checkpoint'),
          entityId: Value(checkpointId),
          endpointPath: Value(
            '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/complete',
          ),
          httpMethod: const Value('POST'),
          payloadJson: const Value('{}'),
          idempotencyKey: Value(idempotencyKey),
          status: const Value('PENDING'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Assignment _mapToAssignment(
    ShippingSessionsTableData session,
    List<SessionCheckpointsTableData> checkpoints,
  ) {
    final activities = checkpoints.map((chk) {
      return AssignmentActivity(
        id: chk.id,
        type: chk.sequence <= 2 ? 'tongkang' : 'truck',
        title: chk.name,
        quantityText:
            '${session.totalQuantity.toStringAsFixed(0)} ${session.unit}',
        estimatedTime: '',
        status: chk.status,
        canReport: chk.status != 'completed',
        checkpointId: chk.id,
        checkpointSequence: chk.sequence,
        isPendingCompletion: chk.isPendingCompletion,
        templateSnapshotJson: chk.templateSnapshot,
      );
    }).toList();

    return Assignment(
      id: session.id,
      assignmentNumber: session.assignmentNo,
      title:
          '${session.cargoName} (${session.totalQuantity.toStringAsFixed(0)} ${session.unit})',
      location: session.customerName,
      status: session.status,
      activities: activities,
      cargoName: session.cargoName,
      totalQuantity: session.totalQuantity,
      unit: session.unit,
      customerName: session.customerName,
      syncedAt: session.syncedAt,
    );
  }

  @override
  Future<void> refreshAssignments({bool pruneStaleSessions = false}) async {
    if (_apiClient == null) return;

    int currentPage = 1;
    int lastPage = 1;
    const int maxPagesGuard = 100;

    final fetchedServerIds = <String>{};
    bool reachedAuthoritativeLastPage = false;

    while (currentPage <= lastPage && currentPage <= maxPagesGuard) {
      final response = await _apiClient.get<List<dynamic>>(
        '/sessions',
        queryParameters: {'page': currentPage, 'per_page': 50},
      );

      if (!response.success || response.data == null) break;

      final now = DateTime.now().toUtc().toIso8601String();
      final serverSessions = response.data!;

      await _db.transaction(() async {
        for (final raw in serverSessions) {
          if (raw is! Map<String, dynamic>) continue;
          final sessionId = raw['id']?.toString() ?? '';
          if (sessionId.isEmpty) continue;

          fetchedServerIds.add(sessionId);
          final assignmentNo = raw['assignment_no']?.toString() ?? '';

          final totalQty = raw['total_quantity'] is num
              ? (raw['total_quantity'] as num).toDouble()
              : (num.tryParse(
                      raw['total_quantity']?.toString() ?? '',
                    )?.toDouble() ??
                    0.0);
          final customerName =
              (raw['destination'] ??
                      raw['origin'] ??
                      raw['customer_name'] ??
                      '')
                  .toString();

          final serverUpdatedAt = raw['updated_at']?.toString();

          // Purge old historical sessions with matching assignment_no but obsolete ULID
          if (assignmentNo.isNotEmpty) {
            final allExisting = await _db.shippingSessionsDao.getAllSessions();
            for (final ex in allExisting) {
              if (ex.assignmentNo == assignmentNo && ex.id != sessionId) {
                await _db.shippingSessionsDao.deleteSessionById(ex.id);
              }
            }
          }

          await _db.shippingSessionsDao.upsertSession(
            ShippingSessionsTableCompanion(
              id: Value(sessionId),
              assignmentNo: Value(assignmentNo),
              cargoName: Value(raw['cargo_name']?.toString() ?? ''),
              totalQuantity: Value(totalQty),
              unit: Value(raw['unit']?.toString() ?? ''),
              status: Value(raw['status']?.toString() ?? 'in_progress'),
              customerName: Value(customerName),
              syncedAt: Value(serverUpdatedAt ?? now),
            ),
          );
        }
      });

      // 2. Refresh checkpoints & movements for all fetched sessions on this page
      for (final raw in serverSessions) {
        if (raw is! Map<String, dynamic>) continue;
        final sessionId = raw['id']?.toString() ?? '';
        if (sessionId.isNotEmpty) {
          try {
            await refreshAssignmentById(sessionId);
          } catch (_) {
            // Best effort per session
          }
        }
      }

      final meta = response.meta;
      if (meta != null && meta['last_page'] != null) {
        lastPage = (meta['last_page'] as num).toInt();
        if (currentPage >= lastPage) {
          reachedAuthoritativeLastPage = true;
        }
      } else {
        break;
      }

      currentPage++;
    }

    if (pruneStaleSessions && reachedAuthoritativeLastPage) {
      final keepIds = <String>{
        ...fetchedServerIds,
        ...await _collectPendingSessionIds(),
      };
      await _db.shippingSessionsDao.clearAllStaleSessions(keepIds);
    }
  }

  Future<Set<String>> _collectPendingSessionIds() async {
    final protectedIds = await _db.shippingSessionsDao.getDirtySessionIds();
    final ops = await _db.outboxOperationsDao.getAllOperations();
    final sessionPathRegex = RegExp(r'/sessions/([^/]+)');
    for (final op in ops) {
      if (op.status == 'SYNCED') continue;
      if (op.entityType == 'session' && op.entityId.isNotEmpty) {
        protectedIds.add(op.entityId);
      }
      final match = sessionPathRegex.firstMatch(op.endpointPath);
      final sid = match?.group(1);
      if (sid != null && sid.isNotEmpty) {
        protectedIds.add(sid);
      }
    }
    return protectedIds;
  }

  @override
  Future<void> refreshAssignmentById(String id) async {
    if (_apiClient == null) return;

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/sessions/$id',
    );
    if (!response.success || response.data == null) return;

    final now = DateTime.now().toUtc().toIso8601String();
    final raw = response.data!;
    final sessionId = raw['id']?.toString() ?? id;

    final totalQty = raw['total_quantity'] is num
        ? (raw['total_quantity'] as num).toDouble()
        : (num.tryParse(raw['total_quantity']?.toString() ?? '')?.toDouble() ??
              0.0);
    final customerName =
        (raw['destination'] ?? raw['origin'] ?? raw['customer_name'] ?? '')
            .toString();

    final serverUpdatedAt = raw['updated_at']?.toString();

    await _db.transaction(() async {
      // 1. Upsert session
      await _db.shippingSessionsDao.upsertSession(
        ShippingSessionsTableCompanion(
          id: Value(sessionId),
          assignmentNo: Value(raw['assignment_no']?.toString() ?? ''),
          cargoName: Value(raw['cargo_name']?.toString() ?? ''),
          totalQuantity: Value(totalQty),
          unit: Value(raw['unit']?.toString() ?? ''),
          status: Value(raw['status']?.toString() ?? 'in_progress'),
          customerName: Value(customerName),
          syncedAt: Value(serverUpdatedAt ?? now),
        ),
      );

      // 2. Selectively merge checkpoints if present in response
      final checkpoints = raw['checkpoints'];
      if (checkpoints is List) {
        for (final chk in checkpoints) {
          if (chk is Map<String, dynamic>) {
            await _mergeCheckpoint(chk, sessionId, now);
            final chkId = chk['id']?.toString();
            if (chkId != null && chkId.isNotEmpty) {
              await _pullMovementsForCheckpoint(sessionId, chkId, now);
            }
          }
        }
      }
    });
  }

  Future<void> _pullMovementsForCheckpoint(
    String sessionId,
    String checkpointId,
    String now,
  ) async {
    if (_apiClient == null) return;
    try {
      final response = await _apiClient.get<List<dynamic>>(
        '/sessions/$sessionId/checkpoints/$checkpointId/movements',
      );
      if (!response.success || response.data == null) return;

      final serverMovements = response.data!;
      for (final raw in serverMovements) {
        if (raw is! Map<String, dynamic>) continue;
        final movementId = raw['id']?.toString() ?? '';
        if (movementId.isEmpty) continue;

        final localMov = await _db.movementsDao.getMovementById(movementId);
        final isPendingSync = localMov?.isPendingSync ?? false;
        if (isPendingSync) continue; // preserve dirty local edit

        await _db.movementsDao.upsertMovement(
          MovementsTableCompanion(
            id: Value(movementId),
            originCheckpointId: Value(
              raw['session_checkpoint_id']?.toString() ?? checkpointId,
            ),
            parentMovementId: Value(raw['parent_movement_id']?.toString()),
            movementName: Value(raw['movement_name']?.toString() ?? 'Movement'),
            movementType: Value(raw['movement_type']?.toString() ?? 'TONGKANG'),
            sequence: Value((raw['sequence'] as num?)?.toInt() ?? 0),
            status: Value(raw['status']?.toString() ?? 'in_progress'),
            isPendingSync: const Value(false),
            syncedAt: Value(now),
          ),
        );
      }
    } catch (_) {
      // Best-effort: ignore (e.g. 403 forbidden if not PIC)
    }
  }

  @override
  Future<void> refreshCheckpoint(String sessionId, String checkpointId) async {
    if (_apiClient == null) return;

    final response = await _apiClient.get<Map<String, dynamic>>(
      '/sessions/$sessionId/checkpoints/$checkpointId',
    );
    if (!response.success || response.data == null) return;

    final now = DateTime.now().toUtc().toIso8601String();
    final chk = response.data!;

    await _db.transaction(() async {
      await _mergeCheckpoint(chk, sessionId, now);
    });
  }

  Future<void> _mergeCheckpoint(
    Map<String, dynamic> chk,
    String sessionId,
    String now,
  ) async {
    final checkpointId = chk['id']?.toString() ?? '';
    if (checkpointId.isEmpty) return;

    // 1. If PIC user object is provided, ensure user exists in users table to satisfy foreign key
    String? picUserId;
    final picMap = chk['pic'];
    if (picMap is Map<String, dynamic>) {
      picUserId = picMap['id']?.toString();
      if (picUserId != null && picUserId.isNotEmpty) {
        await _db
            .into(_db.usersTable)
            .insertOnConflictUpdate(
              UsersTableCompanion(
                id: Value(picUserId),
                name: Value(picMap['name']?.toString() ?? 'PIC'),
                email: Value(picMap['email']?.toString() ?? ''),
                role: const Value('field_worker'),
                status: const Value('active'),
                syncedAt: Value(now),
              ),
            );
      }
    }

    // 2. Fetch existing checkpoint from local DB
    final localChk = await _db.sessionCheckpointsDao.getCheckpointById(
      checkpointId,
    );

    // 3. Inspect dirty state: is pending completion flag set or outbox row active?
    final pendingOutbox =
        await (_db.select(_db.outboxOperationsTable)..where(
              (t) =>
                  t.operationType.equals('COMPLETE_CHECKPOINT') &
                  t.entityId.equals(checkpointId) &
                  t.status.isIn(['PENDING', 'IN_FLIGHT', 'FAILED']),
            ))
            .get();

    final hasPendingCompletion =
        (localChk?.isPendingCompletion == true) || pendingOutbox.isNotEmpty;

    final serverStatus = chk['status']?.toString() ?? 'in_progress';
    String finalStatus;
    bool finalIsPendingCompletion;

    if (hasPendingCompletion) {
      if (serverStatus == 'completed') {
        // Server confirmed completed! Clear pending completion intent
        finalStatus = 'completed';
        finalIsPendingCompletion = false;
      } else {
        // Server is in_progress or other: PRESERVE local completion intent
        finalStatus = localChk?.status ?? 'in_progress';
        finalIsPendingCompletion = true;
      }
    } else {
      // Clean local checkpoint: update status from server
      finalStatus = serverStatus;
      finalIsPendingCompletion = false;
    }

    final templateSnapshot = chk['template_snapshot'] is Map
        ? jsonEncode(chk['template_snapshot'])
        : (chk['template_snapshot']?.toString() ??
              (localChk?.templateSnapshot ?? '{}'));

    await _db.sessionCheckpointsDao.upsertCheckpoint(
      SessionCheckpointsTableCompanion(
        id: Value(checkpointId),
        shippingSessionId: Value(sessionId),
        sequence: Value(
          (chk['sequence'] as num?)?.toInt() ?? (localChk?.sequence ?? 1),
        ),
        name: Value(
          chk['name']?.toString() ?? (localChk?.name ?? 'Checkpoint'),
        ),
        status: Value(finalStatus),
        picUserId: Value(picUserId ?? localChk?.picUserId),
        templateSnapshot: Value(templateSnapshot),
        isPendingCompletion: Value(finalIsPendingCompletion),
        syncedAt: Value(now),
      ),
    );
  }
}
