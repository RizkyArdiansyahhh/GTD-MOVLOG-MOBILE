import 'dart:convert';
import 'dart:io';
import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import 'sync_types.dart';

/// Processor for executing and reconciling offline outbox operations with the Laravel API.
class OutboxProcessor {
  OutboxProcessor({required AppDatabase db, required ApiClient apiClient})
    : _db = db,
      _apiClient = apiClient;

  final AppDatabase _db;
  final ApiClient _apiClient;

  // Concurrency guard: single in-flight cycle future
  Future<SyncResult>? _ongoingCycle;

  static const List<int> _backoffDelaysSeconds = [2, 5, 15, 30, 60];
  static const int _maxRetries = 5;

  /// Resets residual IN_FLIGHT operations left after an application crash to PENDING.
  Future<int> recoverInFlightOperations() async {
    return _db.outboxOperationsDao.resetInFlightToPending();
  }

  /// Processes all ready PENDING outbox operations in dependency order.
  /// Concurrent invocations await the same execution cycle.
  Future<SyncResult> processOutbox() {
    if (_ongoingCycle != null) {
      return _ongoingCycle!;
    }

    final cycle = _executeSyncCycle();
    _ongoingCycle = cycle;
    cycle.whenComplete(() {
      _ongoingCycle = null;
    });

    return cycle;
  }

  Future<SyncResult> _executeSyncCycle() async {
    // 1. Crash recovery: return orphaned IN_FLIGHT operations to PENDING
    await recoverInFlightOperations();

    int processedCount = 0;
    int successCount = 0;
    int failedCount = 0;
    bool isAuthRequired = false;
    String? lastErrorMessage;

    final now = DateTime.now().toUtc();

    while (true) {
      // 2. Fetch all PENDING operations
      final allPending = await _db.outboxOperationsDao.getPendingOperations();
      if (allPending.isEmpty) {
        break;
      }

      // Filter out operations whose retry backoff time has not arrived yet
      final readyOperations = allPending.where((op) {
        if (op.nextRetryAt == null) return true;
        try {
          final nextRetry = DateTime.parse(op.nextRetryAt!).toUtc();
          return now.isAfter(nextRetry);
        } catch (_) {
          return true;
        }
      }).toList();

      if (readyOperations.isEmpty) {
        break;
      }

      // 3. Find next safe executable operation using logical dependency resolution
      final resolutionResult = await _findNextExecutableOperation(
        readyOperations,
        allPending,
      );
      failedCount += resolutionResult.cascadeFailedCount;

      final nextOp = resolutionResult.operation;
      if (nextOp == null) {
        // All remaining operations are blocked or waiting on other pending/in-flight ops
        break;
      }

      processedCount++;

      // 4. Mark operation IN_FLIGHT
      await _db.outboxOperationsDao.updateOperationStatus(
        nextOp.id,
        'IN_FLIGHT',
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );

      try {
        await _executeOperation(nextOp);
        successCount++;
      } on ApiException catch (e) {
        lastErrorMessage = e.message;

        if (e.isAuthError) {
          // 401 UNAUTHENTICATED: pause sync, preserve PENDING state, do not increment retry count
          isAuthRequired = true;
          await _db.outboxOperationsDao.updateOperationStatus(
            nextOp.id,
            'PENDING',
            lastErrorCode: 'UNAUTHENTICATED',
            lastErrorMessage: e.message,
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          );
          break; // Stop sync cycle until re-authenticated
        } else if (e.isForbidden || e.isNotFound || e.isConflict) {
          // Permanent authorization/domain failure: mark FAILED
          failedCount++;
          await _db.outboxOperationsDao.updateOperationStatus(
            nextOp.id,
            'FAILED',
            lastErrorCode:
                e.errorCode ??
                (e.isForbidden
                    ? 'FORBIDDEN'
                    : e.isNotFound
                    ? 'NOT_FOUND'
                    : 'CONFLICT'),
            lastErrorMessage: e.message,
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          );
        } else if (e.isValidationError) {
          // 422: Check for authoritative completion reconciliation
          final reconResult = await _tryAuthoritativeReconciliation(nextOp, e);
          if (reconResult == ReconciliationResult.completed) {
            successCount++;
            lastErrorMessage = null;
          } else if (reconResult == ReconciliationResult.retryableFailure) {
            // GET failed due to network / timeout / server error: keep PENDING, increment retry with backoff
            final newRetryCount = nextOp.retryCount + 1;
            if (newRetryCount >= _maxRetries) {
              failedCount++;
              await _db.outboxOperationsDao.updateOperationStatus(
                nextOp.id,
                'FAILED',
                lastErrorCode: 'MAX_RETRIES_EXCEEDED',
                lastErrorMessage:
                    'Reconciliation network retry exceeded: ${e.message}',
                updatedAt: DateTime.now().toUtc().toIso8601String(),
              );
            } else {
              final delaySec = _calculateBackoffDelay(
                newRetryCount,
                retryAfterSeconds: e.retryAfterSeconds,
              );
              final nextRetry = DateTime.now().toUtc().add(
                Duration(seconds: delaySec),
              );
              await _db.outboxOperationsDao.incrementRetry(
                nextOp.id,
                newRetryCount,
                nextRetry.toIso8601String(),
                errorCode: 'RECONCILIATION_RETRY',
                errorMessage:
                    'Reconciliation GET failed due to network, will retry: ${e.message}',
                updatedAt: DateTime.now().toUtc().toIso8601String(),
              );
            }
          } else {
            failedCount++;
            final isCompletedReport = e.errorCode == 'REPORT_ALREADY_COMPLETED' ||
                e.message.contains('COMPLETED tidak dapat diubah lagi');
            final determinedErrorCode = isCompletedReport
                ? 'REPORT_ALREADY_COMPLETED'
                : (e.errorCode ?? 'UNPROCESSABLE_ENTITY');

            await _db.outboxOperationsDao.updateOperationStatus(
              nextOp.id,
              'FAILED',
              lastErrorCode: determinedErrorCode,
              lastErrorMessage: e.message,
              updatedAt: DateTime.now().toUtc().toIso8601String(),
            );
          }
        } else {
          // 429, 5xx, or Network Timeout: Transient failures subject to bounded exponential backoff
          final newRetryCount = nextOp.retryCount + 1;
          if (newRetryCount >= _maxRetries) {
            failedCount++;
            await _db.outboxOperationsDao.updateOperationStatus(
              nextOp.id,
              'FAILED',
              lastErrorCode: e.errorCode ?? 'MAX_RETRIES_EXCEEDED',
              lastErrorMessage: e.message,
              updatedAt: DateTime.now().toUtc().toIso8601String(),
            );
          } else {
            final delaySec = _calculateBackoffDelay(
              newRetryCount,
              retryAfterSeconds: e.retryAfterSeconds,
            );
            final nextRetry = DateTime.now().toUtc().add(
              Duration(seconds: delaySec),
            );
            await _db.outboxOperationsDao.incrementRetry(
              nextOp.id,
              newRetryCount,
              nextRetry.toIso8601String(),
              errorCode: e.errorCode ?? 'TRANSIENT_ERROR',
              errorMessage: e.message,
              updatedAt: DateTime.now().toUtc().toIso8601String(),
            );
          }
        }
      } catch (e) {
        lastErrorMessage = e.toString();
        // Unhandled error: treat as transient network/client error
        final newRetryCount = nextOp.retryCount + 1;
        if (newRetryCount >= _maxRetries) {
          failedCount++;
          await _db.outboxOperationsDao.updateOperationStatus(
            nextOp.id,
            'FAILED',
            lastErrorCode: 'UNEXPECTED_ERROR',
            lastErrorMessage: e.toString(),
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          );
        } else {
          final delaySec = _calculateBackoffDelay(newRetryCount);
          final nextRetry = DateTime.now().toUtc().add(
            Duration(seconds: delaySec),
          );
          await _db.outboxOperationsDao.incrementRetry(
            nextOp.id,
            newRetryCount,
            nextRetry.toIso8601String(),
            errorCode: 'UNEXPECTED_ERROR',
            errorMessage: e.toString(),
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          );
        }
      }
    }

    return SyncResult(
      success: failedCount == 0 && !isAuthRequired && lastErrorMessage == null,
      processedCount: processedCount,
      successCount: successCount,
      failedCount: failedCount,
      isAuthRequired: isAuthRequired,
      errorMessage: lastErrorMessage,
    );
  }

  /// Logical Dependency Resolver:
  /// Evaluates explicit dependencyId, domain relationships, operation types,
  /// and entity IDs. Deterministic createdAt ASC is only used as a tie-breaker.
  Future<_ResolutionResult> _findNextExecutableOperation(
    List<OutboxOperationsTableData> readyOperations,
    List<OutboxOperationsTableData> allPending,
  ) async {
    int cascadeFailedCount = 0;

    for (final op in readyOperations) {
      // 1. Explicit dependencyId check
      if (op.dependencyId != null) {
        final parentPending = allPending.any((p) => p.id == op.dependencyId);
        if (parentPending) {
          continue; // Parent is not finished yet, wait
        }

        // Check parent operation in database
        final parentOp = await _db.outboxOperationsDao.getOperationById(
          op.dependencyId!,
        );
        if (parentOp == null || parentOp.status != 'SUCCESS') {
          // Parent missing or not SUCCESS (FAILED/BLOCKED) -> mark child FAILED with PARENT_DEPENDENCY_FAILED
          cascadeFailedCount++;
          await _db.outboxOperationsDao.updateOperationStatus(
            op.id,
            'FAILED',
            lastErrorCode: 'PARENT_DEPENDENCY_FAILED',
            lastErrorMessage: parentOp == null
                ? 'Prerequisite operation ${op.dependencyId} not found.'
                : 'Prerequisite operation ${parentOp.id} failed with status ${parentOp.status}.',
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          );
          continue;
        }
      }

      // 2. Inferred Domain Dependencies:
      // A. A report draft, photo, discharge log, or report completion requires its movement to exist on server
      if (op.operationType == 'SAVE_REPORT_DRAFT' ||
          op.operationType == 'UPLOAD_PHOTO' ||
          op.operationType == 'RECORD_DISCHARGE_PROGRESS' ||
          op.operationType == 'COMPLETE_REPORT') {
        final movementId = _extractMovementIdFromOperation(op);
        if (movementId != null) {
          final hasPendingMovementCreation = allPending.any(
            (p) =>
                p.operationType == 'CREATE_MOVEMENT' &&
                p.entityId == movementId,
          );
          if (hasPendingMovementCreation) {
            continue; // Movement must be created on server first!
          }

          // If movement creation exists in DB and failed, mark child FAILED
          final targetMovementId = movementId;
          final movementOps =
              await (_db.select(_db.outboxOperationsTable)
                    ..where(
                      (t) =>
                          t.operationType.equals('CREATE_MOVEMENT') &
                          t.entityId.equals(targetMovementId),
                    )
                    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
                  .get();

          if (movementOps.isNotEmpty && movementOps.first.status == 'FAILED') {
            cascadeFailedCount++;
            await _db.outboxOperationsDao.updateOperationStatus(
              op.id,
              'FAILED',
              lastErrorCode: 'PARENT_DEPENDENCY_FAILED',
              lastErrorMessage:
                  'Prerequisite movement creation ${movementOps.first.id} failed.',
              updatedAt: DateTime.now().toUtc().toIso8601String(),
            );
            continue;
          }
        }
      }

      // B. Photo upload and report completion require report draft dependencies
      if (op.operationType == 'UPLOAD_PHOTO' ||
          op.operationType == 'COMPLETE_REPORT') {
        String? reportId;
        if (op.operationType == 'COMPLETE_REPORT') {
          reportId = op.entityId;
        } else if (op.operationType == 'UPLOAD_PHOTO') {
          // Look up owning reportId from report_photos table for this photo slot
          final photoSlot = await (_db.select(
            _db.reportPhotosTable,
          )..where((t) => t.id.equals(op.entityId))).getSingleOrNull();
          reportId = photoSlot?.reportId;
        }

        if (reportId != null) {
          final targetReportId = reportId;
          // 1. Check if draft is in allPending (PENDING or IN_FLIGHT) -> WAIT
          final hasPendingDraft = allPending.any(
            (p) =>
                p.operationType == 'SAVE_REPORT_DRAFT' &&
                p.entityId == targetReportId,
          );
          if (hasPendingDraft) {
            continue; // Draft must be synced before photos or completion -> WAIT
          }

          // 2. Check draft history in DB for this report
          final drafts =
              await (_db.select(_db.outboxOperationsTable)
                    ..where(
                      (t) =>
                          t.operationType.equals('SAVE_REPORT_DRAFT') &
                          t.entityId.equals(targetReportId),
                    )
                    ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
                  .get();

          if (drafts.isNotEmpty && drafts.first.status != 'SUCCESS') {
            // Draft FAILED or BLOCKED -> mark photo/completion FAILED with PARENT_DEPENDENCY_FAILED
            cascadeFailedCount++;
            await _db.outboxOperationsDao.updateOperationStatus(
              op.id,
              'FAILED',
              lastErrorCode: 'PARENT_DEPENDENCY_FAILED',
              lastErrorMessage:
                  'Prerequisite report draft ${drafts.first.id} failed with status ${drafts.first.status}.',
              updatedAt: DateTime.now().toUtc().toIso8601String(),
            );
            continue;
          }
        }
      }

      // C. Checkpoint completion requires all reports and photos for this checkpoint to be synced first
      if (op.operationType == 'COMPLETE_CHECKPOINT') {
        final checkpointId = op.entityId;
        final hasPendingCheckpointActivities = allPending.any((p) {
          if (p.id == op.id) return false;
          final pCheckpointId = _extractCheckpointIdFromOperation(p);
          return pCheckpointId == checkpointId;
        });
        if (hasPendingCheckpointActivities) {
          continue; // Cannot complete checkpoint while reports/photos are still pending!
        }
      }

      // If all dependency checks pass, this operation is safe to execute!
      return _ResolutionResult(operation: op, cascadeFailedCount: cascadeFailedCount);
    }

    return _ResolutionResult(operation: null, cascadeFailedCount: cascadeFailedCount);
  }

  Future<void> _executeOperation(OutboxOperationsTableData op) async {
    switch (op.operationType) {
      case 'CREATE_MOVEMENT':
        await _executeCreateMovement(op);
        break;
      case 'UPDATE_MOVEMENT':
        await _executeUpdateMovement(op);
        break;
      case 'SAVE_REPORT_DRAFT':
        await _executeSaveReportDraft(op);
        break;
      case 'UPLOAD_PHOTO':
        await _executeUploadPhoto(op);
        break;
      case 'COMPLETE_REPORT':
        await _executeCompleteReport(op);
        break;
      case 'COMPLETE_CHECKPOINT':
        await _executeCompleteCheckpoint(op);
        break;
      case 'RECORD_DISCHARGE_PROGRESS':
        await _executeRecordDischargeProgress(op);
        break;
      default:
        throw ApiException(
          message: 'Unsupported outbox operation type: ${op.operationType}',
        );
    }
  }

  Future<void> _executeRecordDischargeProgress(OutboxOperationsTableData op) async {
    final payload = op.payloadJson != null ? jsonDecode(op.payloadJson!) : null;

    await _apiClient.post<Map<String, dynamic>>(
      op.endpointPath,
      data: payload,
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();

    await _db.transaction(() async {
      await (_db.update(_db.dischargeProgressLogsTable)
            ..where((t) => t.id.equals(op.entityId)))
          .write(
        DischargeProgressLogsTableCompanion(
          isPendingSync: const Value(false),
          syncedAt: Value(now),
        ),
      );

      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });
  }

  Future<void> _executeCreateMovement(OutboxOperationsTableData op) async {
    final payload = op.payloadJson != null ? jsonDecode(op.payloadJson!) : null;

    await _apiClient.post<Map<String, dynamic>>(
      op.endpointPath,
      data: payload,
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();

    await _db.transaction(() async {
      // Reconcile movement in SQLite while strictly preserving client ULID
      await (_db.update(
        _db.movementsTable,
      )..where((t) => t.id.equals(op.entityId))).write(
        MovementsTableCompanion(
          isPendingSync: const Value(false),
          syncedAt: Value(now),
        ),
      );

      // Mark Outbox SUCCESS
      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });
  }

  Future<void> _executeUpdateMovement(OutboxOperationsTableData op) async {
    final payload = op.payloadJson != null ? jsonDecode(op.payloadJson!) : null;

    await _apiClient.patch<Map<String, dynamic>>(
      op.endpointPath,
      data: payload,
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();

    await _db.transaction(() async {
      await (_db.update(
        _db.movementsTable,
      )..where((t) => t.id.equals(op.entityId))).write(
        MovementsTableCompanion(
          isPendingSync: const Value(false),
          syncedAt: Value(now),
        ),
      );
      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });
  }

  Future<void> _executeSaveReportDraft(OutboxOperationsTableData op) async {
    final payload = op.payloadJson != null ? jsonDecode(op.payloadJson!) : null;

    final response = await _apiClient.post<Map<String, dynamic>>(
      op.endpointPath,
      data: payload,
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();
    final serverVersion = response.data?['data']?['version'] as int? ??
        response.data?['version'] as int?;

    await _db.transaction(() async {
      // Check if local report has newer dirty edits queued
      final report = await _db.reportsDao.getReportById(op.entityId);
      final hasNewerPendingDraft =
          await (_db.select(_db.outboxOperationsTable)..where(
                (t) =>
                    t.entityId.equals(op.entityId) &
                    t.operationType.equals('SAVE_REPORT_DRAFT') &
                    t.status.equals('PENDING'),
              ))
              .getSingleOrNull();

      if (hasNewerPendingDraft == null && report != null) {
        // Clear is_pending_sync only if no newer local draft is waiting, and advance version to serverVersion
        await (_db.update(
          _db.reportsTable,
        )..where((t) => t.id.equals(op.entityId))).write(
          ReportsTableCompanion(
            isPendingSync: const Value(false),
            syncedAt: Value(now),
            version: serverVersion != null ? Value(serverVersion) : const Value.absent(),
          ),
        );
      }

      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });
  }

  Future<void> _executeUploadPhoto(OutboxOperationsTableData op) async {
    if (op.filePath == null) {
      throw const ApiException(
        message: 'Photo outbox operation has null file path.',
      );
    }

    final localFile = File(op.filePath!);
    if (!localFile.existsSync()) {
      throw ApiException(
        message: 'Local photo file not found at: ${op.filePath}',
      );
    }

    final payloadMap = op.payloadJson != null
        ? jsonDecode(op.payloadJson!) as Map<String, dynamic>
        : <String, dynamic>{};
    final fieldKey = payloadMap['field_key']?.toString() ?? 'foto_ciqp';
    final caption = payloadMap['caption']?.toString();
    final actionKey = payloadMap['action_key']?.toString();
    final clientEventId = payloadMap['client_event_id']?.toString() ?? op.idempotencyKey;
    final allowMultiple = payloadMap['allow_multiple'] as bool? ?? false;
    final latitude = (payloadMap['latitude'] as num?)?.toDouble();
    final longitude = (payloadMap['longitude'] as num?)?.toDouble();
    final capturedAt = payloadMap['captured_at']?.toString();

    // 1. Perform HTTP multipart upload
    final response = await _apiClient.postMultipart<Map<String, dynamic>>(
      op.endpointPath,
      filePath: op.filePath!,
      fieldKey: fieldKey,
      caption: caption,
      actionKey: actionKey,
      clientEventId: clientEventId,
      allowMultiple: allowMultiple,
      latitude: latitude,
      longitude: longitude,
      capturedAt: capturedAt,
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();
    final photoData = response.data;
    final remoteUrl = photoData?['photo_url']?.toString();

    // 2. Atomic SQLite transaction: persist remote identity & mark outbox SUCCESS
    await _db.transaction(() async {
      // Photo Retake Race Protection: Only update slot if active photo row ID matches op.entityId
      final currentSlotPhoto = await (_db.select(
        _db.reportPhotosTable,
      )..where((t) => t.id.equals(op.entityId))).getSingleOrNull();

      if (currentSlotPhoto != null) {
        await (_db.update(
          _db.reportPhotosTable,
        )..where((t) => t.id.equals(op.entityId))).write(
          ReportPhotosTableCompanion(
            remoteUrl: remoteUrl != null
                ? Value(remoteUrl)
                : const Value.absent(),
            uploadStatus: const Value('synced'),
            syncedAt: Value(now),
          ),
        );
      }

      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });

    // 3. ONLY AFTER COMMIT: Safely delete the local physical file
    try {
      if (localFile.existsSync()) {
        localFile.deleteSync();
      }
    } catch (_) {
      // File cleanup error should not fail the synchronized transaction
    }
  }

  Future<void> _executeCompleteReport(OutboxOperationsTableData op) async {
    final payload = op.payloadJson != null ? jsonDecode(op.payloadJson!) : null;

    final response = await _apiClient.post<Map<String, dynamic>>(
      op.endpointPath,
      data: payload ?? const {},
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();
    final serverVersion = response.data?['data']?['version'] as int? ??
        response.data?['version'] as int?;

    await _db.transaction(() async {
      // Authoritative update: server confirmed report completion
      await (_db.update(
        _db.reportsTable,
      )..where((t) => t.id.equals(op.entityId))).write(
        ReportsTableCompanion(
          status: const Value('completed'),
          isPendingCompletion: const Value(false),
          syncedAt: Value(now),
          version: serverVersion != null ? Value(serverVersion) : const Value.absent(),
        ),
      );

      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });
  }

  Future<void> _executeCompleteCheckpoint(OutboxOperationsTableData op) async {
    final response = await _apiClient.post<Map<String, dynamic>>(
      op.endpointPath,
      data: const {},
      idempotencyKey: op.idempotencyKey,
    );

    final now = DateTime.now().toUtc().toIso8601String();

    await _db.transaction(() async {
      // Authoritative update: server confirmed checkpoint completion
      await (_db.update(
        _db.sessionCheckpointsTable,
      )..where((t) => t.id.equals(op.entityId))).write(
        SessionCheckpointsTableCompanion(
          status: const Value('completed'),
          isPendingCompletion: const Value(false),
          syncedAt: Value(now),
        ),
      );

      // If shipping session status changed to delivered, reconcile
      final sessionStatus = response.data?['shipping_session']?['status']
          ?.toString();
      final checkpoint = await _db.sessionCheckpointsDao.getCheckpointById(
        op.entityId,
      );
      if (checkpoint != null && sessionStatus != null) {
        await (_db.update(
          _db.shippingSessionsTable,
        )..where((t) => t.id.equals(checkpoint.shippingSessionId))).write(
          ShippingSessionsTableCompanion(
            status: Value(sessionStatus),
            syncedAt: Value(now),
          ),
        );
      }

      await _db.outboxOperationsDao.updateOperationStatus(
        op.id,
        'SUCCESS',
        updatedAt: now,
      );
    });
  }

  /// Authoritative GET reconciliation on 422:
  /// Verifies whether the server has already reached COMPLETED state.
  Future<ReconciliationResult> _tryAuthoritativeReconciliation(
    OutboxOperationsTableData op,
    ApiException originalError,
  ) async {
    if (op.operationType == 'COMPLETE_REPORT') {
      try {
        final getPath = op.endpointPath.replaceAll('/complete', '');
        final response = await _apiClient.get<Map<String, dynamic>>(getPath);
        final reportStatus = response.data?['status']?.toString();

        if (reportStatus == 'completed') {
          final now = DateTime.now().toUtc().toIso8601String();
          await _db.transaction(() async {
            await (_db.update(
              _db.reportsTable,
            )..where((t) => t.id.equals(op.entityId))).write(
              ReportsTableCompanion(
                status: const Value('completed'),
                isPendingCompletion: const Value(false),
                syncedAt: Value(now),
              ),
            );
            await _db.outboxOperationsDao.updateOperationStatus(
              op.id,
              'SUCCESS',
              updatedAt: now,
            );
          });
          return ReconciliationResult.completed;
        }
        return ReconciliationResult.notCompleted;
      } on ApiException catch (e) {
        if (e.isNetworkError || e.isServerError || e.isRateLimited) {
          return ReconciliationResult.retryableFailure;
        }
        return ReconciliationResult.notCompleted;
      } catch (_) {
        return ReconciliationResult.retryableFailure;
      }
    } else if (op.operationType == 'COMPLETE_CHECKPOINT') {
      try {
        final getPath = op.endpointPath.replaceAll('/complete', '');
        final response = await _apiClient.get<Map<String, dynamic>>(getPath);
        final checkpointStatus = response.data?['status']?.toString();

        if (checkpointStatus == 'completed') {
          final now = DateTime.now().toUtc().toIso8601String();
          await _db.transaction(() async {
            await (_db.update(
              _db.sessionCheckpointsTable,
            )..where((t) => t.id.equals(op.entityId))).write(
              SessionCheckpointsTableCompanion(
                status: const Value('completed'),
                isPendingCompletion: const Value(false),
                syncedAt: Value(now),
              ),
            );
            await _db.outboxOperationsDao.updateOperationStatus(
              op.id,
              'SUCCESS',
              updatedAt: now,
            );
          });
          return ReconciliationResult.completed;
        }
        return ReconciliationResult.notCompleted;
      } on ApiException catch (e) {
        if (e.isNetworkError || e.isServerError || e.isRateLimited) {
          return ReconciliationResult.retryableFailure;
        }
        return ReconciliationResult.notCompleted;
      } catch (_) {
        return ReconciliationResult.retryableFailure;
      }
    }

    return ReconciliationResult.notCompleted;
  }

  int _calculateBackoffDelay(int retryCount, {int? retryAfterSeconds}) {
    if (retryAfterSeconds != null && retryAfterSeconds > 0) {
      return retryAfterSeconds;
    }
    final idx = (retryCount - 1).clamp(0, _backoffDelaysSeconds.length - 1);
    return _backoffDelaysSeconds[idx];
  }

  String? _extractMovementIdFromOperation(OutboxOperationsTableData op) {
    if (op.entityType == 'movement') return op.entityId;
    final segments = op.endpointPath.split('/');
    final idx = segments.indexOf('movements');
    if (idx != -1 && idx + 1 < segments.length) {
      return segments[idx + 1];
    }
    return null;
  }

  String? _extractCheckpointIdFromOperation(OutboxOperationsTableData op) {
    if (op.entityType == 'checkpoint') return op.entityId;
    final segments = op.endpointPath.split('/');
    final idx = segments.indexOf('checkpoints');
    if (idx != -1 && idx + 1 < segments.length) {
      return segments[idx + 1];
    }
    return null;
  }
}

class _ResolutionResult {
  const _ResolutionResult({
    required this.operation,
    required this.cascadeFailedCount,
  });

  final OutboxOperationsTableData? operation;
  final int cascadeFailedCount;
}

