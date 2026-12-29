import 'dart:convert';
import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/activity_report.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
import '../../domain/entities/discharge_session_entity.dart';
import '../../domain/entities/pbm_trip_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../../domain/entities/template_snapshot.dart';
import '../../domain/repositories/report_repository.dart';

/// Drift SQLite backed offline-first implementation of [ReportRepository].
class OfflineReportRepository implements ReportRepository {
  OfflineReportRepository(this._db, {ApiClient? apiClient})
    : _apiClient = apiClient;

  final AppDatabase _db;
  final ApiClient? _apiClient;
  final Set<String> _inFlightReportRefreshes = {};
  final Set<String> _inFlightDischargeRefreshes = {};

  @override
  Future<ActivityReport> getReportDraft(
    String assignmentId,
    String activityId,
  ) async {
    // 1. Resolve session
    final session = await _db.shippingSessionsDao.getSessionById(assignmentId);

    final isGeneral = activityId.contains('-GENERAL') ||
        activityId == 'general' ||
        activityId.startsWith('checkpoint_');

    String? extractedCheckpointId;
    if (activityId.contains('-GENERAL')) {
      final parts = activityId.split('-');
      if (parts.length >= 3) {
        extractedCheckpointId = parts.sublist(1, parts.length - 1).join('-');
      }
    }

    // 2. Try finding movement (only if not general)
    final movement = isGeneral ? null : await _db.movementsDao.getMovementById(activityId);

    // 3. Try finding checkpoint
    SessionCheckpointsTableData? checkpoint;
    if (extractedCheckpointId != null) {
      checkpoint = await _db.sessionCheckpointsDao.getCheckpointById(
        extractedCheckpointId,
      );
    }
    if (checkpoint == null && movement != null) {
      checkpoint = await _db.sessionCheckpointsDao.getCheckpointById(
        movement.originCheckpointId,
      );
    }
    checkpoint ??= await _db.sessionCheckpointsDao.getCheckpointById(
      activityId,
    );
    if (checkpoint == null) {
      final chks = await _db.sessionCheckpointsDao.getCheckpointsForSession(
        assignmentId,
      );
      if (chks.isNotEmpty) {
        checkpoint = chks.firstWhere(
          (c) => c.status == 'in_progress',
          orElse: () => chks.first,
        );
      }
    }

    final seq = checkpoint?.sequence ?? 1;

    // 4. Resolve templateSnapshot (server-provided or fallback)
    TemplateSnapshot? template;
    if (checkpoint?.templateSnapshot != null &&
        checkpoint!.templateSnapshot.isNotEmpty) {
      template = TemplateSnapshot.fromJsonString(checkpoint.templateSnapshot);
    }
    if (template == null || template.fields.isEmpty) {
      template = _getFallbackTemplate(seq);
    }

    final chkId = checkpoint?.id ?? activityId;
    final generalReportId = 'REP-$chkId-GENERAL';

    // 5. Look for existing report row
    ReportsTableData? reportRow;
    if (isGeneral) {
      reportRow = await _db.reportsDao.getGeneralReportForCheckpoint(chkId);
      reportRow ??= await _db.reportsDao.getReportById(generalReportId);
    } else {
      if (movement != null && checkpoint != null) {
        reportRow = await _db.reportsDao.getReportForCheckpointAndMovement(
          checkpoint.id,
          movement.id,
        );
      }
      reportRow ??= await _db.reportsDao.getReportById(activityId);
      reportRow ??= await (_db.select(
        _db.reportsTable,
      )..where((t) => t.movementId.equals(activityId))).getSingleOrNull();
      reportRow ??=
          await (_db.select(_db.reportsTable)
                ..where((t) => t.sessionCheckpointId.equals(activityId)))
              .getSingleOrNull();
    }

    if (reportRow == null) {
      final newReportId = isGeneral ? generalReportId : IdGenerator.generateUlid();
      final now = DateTime.now().toUtc().toIso8601String();
      final movId = isGeneral ? null : (movement?.id ?? activityId);

      await _db.reportsDao.insertReport(
        ReportsTableCompanion(
          id: Value(newReportId),
          sessionCheckpointId: Value(chkId),
          movementId: isGeneral ? const Value(null) : Value(movId),
          scope: isGeneral ? const Value('CHECKPOINT') : const Value('MOVEMENT'),
          status: const Value('in_progress'),
          eventAt: Value(now),
          isPendingSync: const Value(true),
        ),
      );

      return ActivityReport(
        assignmentId: assignmentId,
        activityId: activityId,
        activityTitle: isGeneral
            ? 'Laporan Umum ${checkpoint?.name ?? 'Tahap $seq'}'
            : (movement?.movementName ?? checkpoint?.name ?? 'Tahap $seq'),
        assignmentNumber: session?.assignmentNo ?? assignmentId,
        location: session?.customerName ?? '',
        reportDate: DateTime.now().toLocal().toString().split(' ')[0],
        templateSnapshot: template,
        reportId: newReportId,
        checkpointId: chkId,
        movementId: movId,
        status: 'in_progress',
      );
    }

    final fullReport = await _buildActivityReport(
      reportRow,
      assignmentId,
      activityId,
    );
    if (fullReport.templateSnapshot == null ||
        fullReport.templateSnapshot!.fields.isEmpty) {
      return fullReport.copyWith(templateSnapshot: template);
    }
    return fullReport;
  }

  @override
  Future<ActivityReport?> getReportByCheckpointAndMovement(
    String checkpointId,
    String movementId,
  ) async {
    final isGeneral = movementId.isEmpty ||
        movementId == 'general' ||
        movementId == checkpointId;
    final reportRow = isGeneral
        ? await _db.reportsDao.getGeneralReportForCheckpoint(checkpointId)
        : await _db.reportsDao.getReportForCheckpointAndMovement(
            checkpointId,
            movementId,
          );
    if (reportRow == null) return null;

    final checkpoint = await _db.sessionCheckpointsDao.getCheckpointById(
      checkpointId,
    );
    final sessionId = checkpoint?.shippingSessionId ?? '';
    return _buildActivityReport(reportRow, sessionId, checkpointId);
  }

  @override
  Stream<ActivityReport?> watchReportDraft(
    String assignmentId,
    String activityId,
  ) async* {
    final report = await getReportDraft(assignmentId, activityId);
    yield report;
  }

  @override
  Stream<ActivityReport?> watchGeneralReport(String checkpointId) {
    return _db.reportsDao.watchGeneralReportForCheckpoint(checkpointId).asyncMap(
      (reportRow) async {
        if (reportRow == null) return null;
        final checkpoint =
            await _db.sessionCheckpointsDao.getCheckpointById(checkpointId);
        final sessionId = checkpoint?.shippingSessionId ?? '';
        return _buildActivityReport(reportRow, sessionId, checkpointId);
      },
    );
  }

  @override
  Future<bool> submitReport(ActivityReport report) async {
    final reportId = report.reportId ?? report.activityId;
    final checkpointId = report.checkpointId ?? report.activityId;
    final movementId = report.movementId ?? report.activityId;
    final sessionId = report.assignmentId;

    await _db.transaction(() async {
      // 1. Save draft fields & notes
      await _saveDraftInternal(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
        reportId: reportId,
        fieldValues: report.fieldValues,
        notes: report.notes,
        latitude: report.latitude,
        longitude: report.longitude,
      );

      // 2. Request completion
      await _requestCompletionInternal(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
        reportId: reportId,
      );
    });

    return true;
  }

  @override
  Future<void> saveReportDraft({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
    Map<String, dynamic> fieldValues = const {},
    String? notes,
    double? latitude,
    double? longitude,
    String? actionKey,
    bool isDraft = false,
  }) async {
    await _db.transaction(() async {
      await _saveDraftInternal(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
        reportId: reportId,
        fieldValues: fieldValues,
        notes: notes,
        latitude: latitude,
        longitude: longitude,
        actionKey: actionKey,
      );
    });
  }

  @override
  Future<void> savePhotoMetadata({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
    required String fieldKey,
    required String localFilePath,
    String? caption,
    String? actionKey,
    String? clientEventId,
    double? latitude,
    double? longitude,
    String? capturedAt,
    bool allowMultiple = false,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final photoId = IdGenerator.generateUlid();
    final eventId = clientEventId ?? IdGenerator.generateUuid();

    final isGeneral = movementId.isEmpty ||
        movementId == 'general' ||
        movementId == checkpointId ||
        reportId.contains('-GENERAL');
    final actualReportId = isGeneral ? 'REP-$checkpointId-GENERAL' : reportId;
    final endpoint = isGeneral
        ? '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/general-report/photos'
        : '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report/photos';

    final payloadMap = <String, dynamic>{
      'field_key': fieldKey,
      if (caption != null) 'caption': caption,
      if (actionKey != null) 'action_key': actionKey,
      'client_event_id': eventId,
      'allow_multiple': allowMultiple,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (capturedAt != null) 'captured_at': capturedAt,
    };
    final payloadJson = jsonEncode(payloadMap);

    // Atomic transaction: Insert/Upsert Photo + Enqueue UPLOAD_PHOTO Outbox
    await _db.transaction(() async {
      if (allowMultiple) {
        // Multi-photo collection mode: Every photo is its own distinct entry
        await _db.reportPhotosDao.into(_db.reportPhotosTable).insert(
          ReportPhotosTableCompanion(
            id: Value(photoId),
            reportId: Value(actualReportId),
            fieldKey: Value(fieldKey),
            actionKey: Value(actionKey),
            localFilePath: Value(localFilePath),
            uploadStatus: const Value('pending'),
            caption: Value(caption),
            latitude: Value(latitude),
            longitude: Value(longitude),
            capturedAt: Value(capturedAt ?? now),
            clientEventId: Value(eventId),
          ),
        );

        await _db.outboxOperationsDao.insertOperation(
          OutboxOperationsTableCompanion(
            id: Value(IdGenerator.generateUuid()),
            operationType: const Value('UPLOAD_PHOTO'),
            entityType: const Value('photo'),
            entityId: Value(photoId),
            endpointPath: Value(endpoint),
            httpMethod: const Value('POST'),
            filePath: Value(localFilePath),
            payloadJson: Value(payloadJson),
            idempotencyKey: Value(eventId),
            status: const Value('PENDING'),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      } else {
        // Single slot legacy mode: Upsert slot and coalesce outbox
        final existingSlotPhoto =
            await _db.reportPhotosDao.getPhotoBySlot(actualReportId, fieldKey);
        final effectivePhotoId = existingSlotPhoto?.id ?? photoId;

        await _db.reportPhotosDao.into(_db.reportPhotosTable).insertOnConflictUpdate(
          ReportPhotosTableCompanion(
            id: Value(effectivePhotoId),
            reportId: Value(actualReportId),
            fieldKey: Value(fieldKey),
            actionKey: Value(actionKey),
            localFilePath: Value(localFilePath),
            uploadStatus: const Value('pending'),
            caption: Value(caption),
            latitude: Value(latitude),
            longitude: Value(longitude),
            capturedAt: Value(capturedAt ?? now),
            clientEventId: Value(eventId),
          ),
        );

        // Check if a PENDING UPLOAD_PHOTO operation exists for this exact slot (reportId + fieldKey)
        final allPendingUploads =
            await (_db.select(_db.outboxOperationsTable)..where(
                  (t) =>
                      t.operationType.equals('UPLOAD_PHOTO') &
                      t.status.equals('PENDING') &
                      t.endpointPath.equals(endpoint),
                ))
                .get();

        OutboxOperationsTableData? existingPendingOp;
        for (final op in allPendingUploads) {
          if (op.payloadJson != null) {
            try {
              final p = jsonDecode(op.payloadJson!) as Map<String, dynamic>;
              if (p['field_key'] == fieldKey) {
                existingPendingOp = op;
                break;
              }
            } catch (_) {}
          }
        }

        if (existingPendingOp != null) {
          // Coalesce: update file_path, payload_json, entity_id, updated_at
          await (_db.update(
            _db.outboxOperationsTable,
          )..where((t) => t.id.equals(existingPendingOp!.id))).write(
            OutboxOperationsTableCompanion(
              entityId: Value(effectivePhotoId),
              filePath: Value(localFilePath),
              payloadJson: Value(payloadJson),
              updatedAt: Value(now),
            ),
          );
        } else {
          await _db.outboxOperationsDao.insertOperation(
            OutboxOperationsTableCompanion(
              id: Value(IdGenerator.generateUuid()),
              operationType: const Value('UPLOAD_PHOTO'),
              entityType: const Value('photo'),
              entityId: Value(effectivePhotoId),
              endpointPath: Value(endpoint),
              httpMethod: const Value('POST'),
              filePath: Value(localFilePath),
              payloadJson: Value(payloadJson),
              idempotencyKey: Value(eventId),
              status: const Value('PENDING'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      }
    });
  }

  @override
  Future<void> requestReportCompletion({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  }) async {
    await _db.transaction(() async {
      await _requestCompletionInternal(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
        reportId: reportId,
      );
    });
  }

  Future<void> _saveDraftInternal({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
    Map<String, dynamic> fieldValues = const {},
    String? notes,
    double? latitude,
    double? longitude,
    String? actionKey,
    bool isDraft = false,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();

    final isGeneral = movementId.isEmpty ||
        movementId == 'general' ||
        movementId == checkpointId ||
        reportId.contains('-GENERAL');

    // 1. Ensure report row exists for this compound identity
    final existingReport = isGeneral
        ? await _db.reportsDao.getGeneralReportForCheckpoint(checkpointId)
        : await _db.reportsDao.getReportForCheckpointAndMovement(checkpointId, movementId);

    final actualReportId = isGeneral
        ? 'REP-$checkpointId-GENERAL'
        : (existingReport?.id ??
            (reportId.isNotEmpty ? reportId : IdGenerator.generateUlid()));

    // Parse moved_quantity if present in form values
    double? parsedMovedQuantity;
    final rawQty = fieldValues['moved_quantity'] ?? fieldValues['quantity'];
    if (rawQty != null) {
      final cleanStr = rawQty.toString().replaceAll(',', '').trim();
      parsedMovedQuantity = double.tryParse(cleanStr);
    }

    if (existingReport == null) {
      await _db.reportsDao.insertReport(
        ReportsTableCompanion(
          id: Value(actualReportId),
          sessionCheckpointId: Value(checkpointId),
          movementId: isGeneral ? const Value(null) : Value(movementId),
          scope: isGeneral ? const Value('CHECKPOINT') : const Value('MOVEMENT'),
          movedQuantity: parsedMovedQuantity != null
              ? Value(parsedMovedQuantity)
              : const Value.absent(),
          notes: notes != null ? Value(notes) : const Value.absent(),
          latitude: latitude != null ? Value(latitude) : const Value.absent(),
          longitude: longitude != null
              ? Value(longitude)
              : const Value.absent(),
          eventAt: Value(now),
          status: const Value('in_progress'),
          isPendingSync: const Value(true),
        ),
      );
    } else {
      await (_db.update(
        _db.reportsTable,
      )..where((t) => t.id.equals(actualReportId))).write(
        ReportsTableCompanion(
          movedQuantity: parsedMovedQuantity != null
              ? Value(parsedMovedQuantity)
              : const Value.absent(),
          notes: notes != null ? Value(notes) : const Value.absent(),
          latitude: latitude != null ? Value(latitude) : const Value.absent(),
          longitude: longitude != null
              ? Value(longitude)
              : const Value.absent(),
          eventAt: Value(now),
          isPendingSync: const Value(true),
        ),
      );
    }

    // Also update parent movement's moved_quantity directly (only for movement reports)
    if (!isGeneral && parsedMovedQuantity != null) {
      await (_db.update(_db.movementsTable)..where((t) => t.id.equals(movementId))).write(
        MovementsTableCompanion(
          movedQuantity: Value(parsedMovedQuantity),
        ),
      );
    }

    // 2. Batch upsert Report Values
    if (fieldValues.isNotEmpty) {
      final valueCompanions = fieldValues.entries.map((entry) {
        return ReportValuesTableCompanion(
          reportId: Value(actualReportId),
          fieldKey: Value(entry.key),
          actionKey: actionKey != null ? Value(actionKey) : const Value.absent(),
          fieldValue: Value(entry.value?.toString()),
        );
      }).toList();

      await _db.reportValuesDao.batchUpsertValues(valueCompanions);
    }

    // 3. Outbox Coalescing: check if PENDING SAVE_REPORT_DRAFT exists for this report
    final existingPending =
        await (_db.select(_db.outboxOperationsTable)..where(
              (t) =>
                  t.entityId.equals(actualReportId) &
                  t.operationType.equals('SAVE_REPORT_DRAFT') &
                  t.status.equals('PENDING'),
            ))
            .getSingleOrNull();

    final baseVersion = existingReport?.version ?? 1;

    final payloadMap = <String, dynamic>{
      'base_version': baseVersion,
      'fields': fieldValues,
      if (notes != null) 'description': notes,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (actionKey != null) 'action_key': actionKey,
      if (parsedMovedQuantity != null) 'moved_quantity': parsedMovedQuantity,
      'event_at': now,
    };
    final payloadJson = jsonEncode(payloadMap);

    final endpointPath = isGeneral
        ? '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/general-report'
        : '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report';

    if (existingPending != null) {
      // Coalesce: update payload and timestamp, preserve original idempotencyKey
      await (_db.update(
        _db.outboxOperationsTable,
      )..where((t) => t.id.equals(existingPending.id))).write(
        OutboxOperationsTableCompanion(
          payloadJson: Value(payloadJson),
          updatedAt: Value(now),
        ),
      );
    } else {
      // Create new outbox entry
      await _db.outboxOperationsDao.insertOperation(
        OutboxOperationsTableCompanion(
          id: Value(IdGenerator.generateUuid()),
          operationType: const Value('SAVE_REPORT_DRAFT'),
          entityType: const Value('report'),
          entityId: Value(actualReportId),
          endpointPath: Value(endpointPath),
          httpMethod: const Value('POST'),
          payloadJson: Value(payloadJson),
          idempotencyKey: Value(IdGenerator.generateUuid()),
          status: const Value('PENDING'),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
    }
  }

  Future<void> _requestCompletionInternal({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();

    final isGeneral = movementId.isEmpty ||
        movementId == 'general' ||
        movementId == checkpointId ||
        reportId.contains('-GENERAL');
    final actualReportId = isGeneral ? 'REP-$checkpointId-GENERAL' : reportId;
    final endpointPath = isGeneral
        ? '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/general-report/complete'
        : '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report/complete';

    // 1. Set local intent is_pending_completion = true (Do NOT falsely mark server-completed)
    await _db.reportsDao.setPendingCompletion(actualReportId, true);

    final localReport = await _db.reportsDao.getReportById(actualReportId);
    final baseVersion = localReport?.version ?? 1;

    // 2. Enqueue Outbox Operation
    await _db.outboxOperationsDao.insertOperation(
      OutboxOperationsTableCompanion(
        id: Value(IdGenerator.generateUuid()),
        operationType: const Value('COMPLETE_REPORT'),
        entityType: const Value('report'),
        entityId: Value(actualReportId),
        endpointPath: Value(endpointPath),
        httpMethod: const Value('POST'),
        payloadJson: Value(jsonEncode({'base_version': baseVersion})),
        idempotencyKey: Value(IdGenerator.generateUuid()),
        status: const Value('PENDING'),
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<ActivityReport> _buildActivityReport(
    ReportsTableData reportRow,
    String assignmentId,
    String activityId,
  ) async {
    final values = await _db.reportValuesDao.getValuesForReport(reportRow.id);
    final photos = await _db.reportPhotosDao.getPhotosForReport(reportRow.id);

    final fieldMap = <String, dynamic>{};
    for (final v in values) {
      fieldMap[v.fieldKey] = v.fieldValue;
    }

    final photoEntities = photos.map((p) {
      return ReportPhotoEntity(
        id: p.id,
        reportId: p.reportId,
        fieldKey: p.fieldKey,
        localFilePath: p.localFilePath,
        remoteUrl: p.remoteUrl,
        uploadStatus: p.uploadStatus,
        caption: p.caption,
        syncedAt: p.syncedAt,
      );
    }).toList();

    final photoPaths = photos
        .map((p) => p.localFilePath ?? p.remoteUrl ?? '')
        .where((s) => s.isNotEmpty)
        .toList();

    final checkpoint = await _db.sessionCheckpointsDao.getCheckpointById(
      reportRow.sessionCheckpointId,
    );
    final templateSnapshot = checkpoint != null
        ? TemplateSnapshot.fromJsonString(checkpoint.templateSnapshot)
        : null;

    final isGeneral = reportRow.scope == 'CHECKPOINT' || reportRow.movementId == null;
    final movement = (!isGeneral && reportRow.movementId != null)
        ? await _db.movementsDao.getMovementById(reportRow.movementId!)
        : null;

    final session = await _db.shippingSessionsDao.getSessionById(assignmentId);

    return ActivityReport(
      assignmentId: assignmentId,
      activityId: activityId,
      activityTitle: isGeneral
          ? 'Laporan Umum ${checkpoint?.name ?? 'Tahap'}'
          : (movement?.movementName ?? checkpoint?.name ?? 'Laporan Aktivitas'),
      assignmentNumber: session?.assignmentNo ?? assignmentId,
      location: session?.customerName ?? '',
      reportDate:
          reportRow.eventAt ??
          DateTime.now().toLocal().toString().split(' ')[0],
      photoPaths: photoPaths,
      notes: reportRow.notes ?? '',
      status: reportRow.status,
      reportId: reportRow.id,
      checkpointId: reportRow.sessionCheckpointId,
      movementId: reportRow.movementId ?? '',
      fieldValues: fieldMap,
      photos: photoEntities,
      latitude: reportRow.latitude,
      longitude: reportRow.longitude,
      isPendingSync: reportRow.isPendingSync,
      isPendingCompletion: reportRow.isPendingCompletion,
      syncedAt: reportRow.syncedAt,
      templateSnapshot: templateSnapshot,
      version: reportRow.version,
    );
  }

  @override
  Future<String?> checkVersionConflict({
    required String checkpointId,
    required String movementId,
  }) async {
    final isGeneral = movementId.isEmpty ||
        movementId == 'general' ||
        movementId == checkpointId;
    final localReport = isGeneral
        ? await _db.reportsDao.getGeneralReportForCheckpoint(checkpointId)
        : await _db.reportsDao.getReportForCheckpointAndMovement(
            checkpointId,
            movementId,
          );
    if (localReport == null) return null;

    final failedConflictOp = await (_db.select(_db.outboxOperationsTable)..where(
          (t) =>
              t.entityId.equals(localReport.id) &
              t.status.equals('FAILED') &
              t.lastErrorCode.equals('VERSION_CONFLICT'),
        ))
        .getSingleOrNull();

    if (failedConflictOp != null) {
      return failedConflictOp.lastErrorMessage ??
          'Laporan telah diperbarui di server oleh pengguna lain. Silakan periksa perubahan terbaru.';
    }
    return null;
  }

  @override
  Future<void> refreshReport({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    if (_apiClient == null) return;

    final isGeneral = movementId.isEmpty ||
        movementId == 'general' ||
        movementId == checkpointId;
    final key = '$sessionId/$checkpointId/$movementId';
    if (_inFlightReportRefreshes.contains(key)) return;
    _inFlightReportRefreshes.add(key);

    try {
      final ApiResponse<Map<String, dynamic>> response;
      try {
        final getPath = isGeneral
            ? '/sessions/$sessionId/checkpoints/$checkpointId/general-report'
            : '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report';
        final res = await _apiClient.get<Map<String, dynamic>>(getPath);
        if (!res.success || res.data == null) return;
        response = res;
      } catch (_) {
        // Network failure, connection timeout, offline, or 404: retain local SQLite cache
        return;
      }

      final now = DateTime.now().toUtc().toIso8601String();
      final rep = response.data!;
      final serverReportId = rep['id']?.toString();

      await _db.transaction(() async {
      // 1. Compound identity lookup
      var localReport = isGeneral
          ? await _db.reportsDao.getGeneralReportForCheckpoint(checkpointId)
          : await _db.reportsDao.getReportForCheckpointAndMovement(
              checkpointId,
              movementId,
            );

      final actualReportId = isGeneral
          ? 'REP-$checkpointId-GENERAL'
          : (localReport?.id ??
              (serverReportId != null && serverReportId.isNotEmpty
                  ? serverReportId
                  : IdGenerator.generateUlid()));

      // 2. Check dirty state for report draft:
      final activeDraftOutbox = localReport == null
          ? []
          : await (_db.select(_db.outboxOperationsTable)..where(
                  (t) =>
                      t.entityId.equals(localReport.id) &
                      t.operationType.equals('SAVE_REPORT_DRAFT') &
                      t.status.isIn(['PENDING', 'IN_FLIGHT', 'FAILED']),
                ))
                .get();

      final isReportDirty =
          (localReport?.isPendingSync == true) || activeDraftOutbox.isNotEmpty;

      // 3. Check dirty state for report completion:
      final activeCompletionOutbox = localReport == null
          ? []
          : await (_db.select(_db.outboxOperationsTable)..where(
                  (t) =>
                      t.entityId.equals(localReport.id) &
                      t.operationType.equals('COMPLETE_REPORT') &
                      t.status.isIn(['PENDING', 'IN_FLIGHT', 'FAILED']),
                ))
                .get();

      final hasPendingCompletion =
          (localReport?.isPendingCompletion == true) ||
          activeCompletionOutbox.isNotEmpty;

      final serverStatus = rep['status']?.toString() ?? 'in_progress';
      String finalStatus;
      bool finalIsPendingCompletion;

      if (hasPendingCompletion) {
        if (serverStatus == 'completed') {
          finalStatus = 'completed';
          finalIsPendingCompletion = false;
        } else {
          finalStatus = localReport?.status ?? 'in_progress';
          finalIsPendingCompletion = true;
        }
      } else {
        finalStatus = serverStatus;
        finalIsPendingCompletion = false;
      }

      // 4. Merge Report row
      final double? serverLat = rep['latitude'] != null
          ? (rep['latitude'] as num).toDouble()
          : null;
      final double? serverLng = rep['longitude'] != null
          ? (rep['longitude'] as num).toDouble()
          : null;

      final double? finalLat = isReportDirty
          ? localReport?.latitude
          : serverLat;
      final double? finalLng = isReportDirty
          ? localReport?.longitude
          : serverLng;
      final String? finalNotes = isReportDirty
          ? localReport?.notes
          : (rep['notes']?.toString() ?? localReport?.notes);
      final String? finalEventAt = isReportDirty
          ? localReport?.eventAt
          : (rep['event_at']?.toString() ?? localReport?.eventAt);
      final bool finalIsPendingSync = isReportDirty;
      final int serverVersion = rep['version'] != null
          ? (rep['version'] as num).toInt()
          : (localReport?.version ?? 1);
      final int finalVersion = isReportDirty ? (localReport?.version ?? 1) : serverVersion;
      final double? serverMovedQty = rep['moved_quantity'] != null
          ? (rep['moved_quantity'] as num).toDouble()
          : null;
      final double? finalMovedQty = isReportDirty
          ? localReport?.movedQuantity
          : serverMovedQty;

      await _db.reportsDao.upsertReport(
        ReportsTableCompanion(
          id: Value(actualReportId),
          sessionCheckpointId: Value(checkpointId),
          movementId: isGeneral ? const Value(null) : Value(movementId),
          scope: isGeneral ? const Value('CHECKPOINT') : const Value('MOVEMENT'),
          status: Value(finalStatus),
          latitude: Value(finalLat),
          longitude: Value(finalLng),
          notes: Value(finalNotes),
          eventAt: Value(finalEventAt),
          movedQuantity: Value(finalMovedQty),
          isPendingSync: Value(finalIsPendingSync),
          isPendingCompletion: Value(finalIsPendingCompletion),
          syncedAt: Value(now),
          version: Value(finalVersion),
        ),
      );

      // 5. Merge dynamic field values:
      final serverValues = rep['values'];
      if (!isReportDirty && serverValues is Map<String, dynamic>) {
        for (final entry in serverValues.entries) {
          final fieldKey = entry.key;
          final fieldValue = entry.value?.toString();

          await _db.reportValuesDao.upsertValue(
            ReportValuesTableCompanion(
              reportId: Value(actualReportId),
              fieldKey: Value(fieldKey),
              fieldValue: Value(fieldValue),
              syncedAt: Value(now),
            ),
          );
        }
      }

      // 6. Merge photos:
      final serverPhotos = rep['photos'];
      if (serverPhotos is List) {
        for (final p in serverPhotos) {
          if (p is! Map<String, dynamic>) continue;
          final fieldKey = p['field_key']?.toString() ?? '';
          if (fieldKey.isEmpty) continue;

          final localSlot = await _db.reportPhotosDao.getPhotoBySlot(
            actualReportId,
            fieldKey,
          );

          final isSlotDirty =
              localSlot != null &&
              (localSlot.uploadStatus == 'pending' ||
                  localSlot.localFilePath != null);

          final activePhotoOutbox = localSlot == null
              ? []
              : await (_db.select(_db.outboxOperationsTable)..where(
                      (t) =>
                          t.entityId.equals(localSlot.id) &
                          t.operationType.equals('UPLOAD_PHOTO') &
                          t.status.isIn(['PENDING', 'IN_FLIGHT', 'FAILED']),
                    ))
                    .get();

          if (isSlotDirty || activePhotoOutbox.isNotEmpty) {
            continue;
          }

          final photoId =
              localSlot?.id ??
              (p['id']?.toString().isNotEmpty == true
                  ? p['id'].toString()
                  : IdGenerator.generateUlid());

          await _db.reportPhotosDao.upsertPhoto(
            ReportPhotosTableCompanion(
              id: Value(photoId),
              reportId: Value(actualReportId),
              fieldKey: Value(fieldKey),
              localFilePath: const Value(null),
              remoteUrl: Value(p['photo_url']?.toString()),
              uploadStatus: const Value('synced'),
              caption: Value(p['caption']?.toString()),
              syncedAt: Value(now),
            ),
          );
        }
      }
    });

    if (!isGeneral) {
      // Also pull latest discharge progress logs from server
      await refreshDischargeProgress(
        sessionId: sessionId,
        checkpointId: checkpointId,
        movementId: movementId,
      );
    }
    } finally {
      _inFlightReportRefreshes.remove(key);
    }
  }

  @override
  Future<void> refreshDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    if (_apiClient == null) return;

    final key = '$sessionId/$checkpointId/$movementId';
    if (_inFlightDischargeRefreshes.contains(key)) return;
    _inFlightDischargeRefreshes.add(key);

    try {
      final ApiResponse<Map<String, dynamic>> response;
      try {
        final res = await _apiClient.get<Map<String, dynamic>>(
          '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/discharge-progress',
        );
        if (!res.success || res.data == null) return;
        response = res;
      } catch (_) {
        // Network failure, connection timeout, offline, or 404: retain local SQLite cache
        return;
      }

      final rawLogs = response.data!['logs'];
      if (rawLogs is! List) return;

      final now = DateTime.now().toUtc().toIso8601String();

      await _db.transaction(() async {
      // 1. Ensure report row exists for compound identity (checkpointId, movementId)
      var localReport = await _db.reportsDao.getReportForCheckpointAndMovement(
        checkpointId,
        movementId,
      );
      final actualReportId = localReport?.id ?? IdGenerator.generateUlid();
      if (localReport == null) {
        await _db.reportsDao.insertReport(
          ReportsTableCompanion(
            id: Value(actualReportId),
            sessionCheckpointId: Value(checkpointId),
            movementId: Value(movementId),
            eventAt: Value(now),
            status: const Value('in_progress'),
            isPendingSync: const Value(false),
            syncedAt: Value(now),
          ),
        );
      }

      // 2. Fetch all existing local logs for this movement to protect pending/dirty logs
      final localLogs =
          await _db.dischargeProgressLogsDao.getLogsForMovement(movementId);
      final localById = {for (final l in localLogs) l.id: l};
      final localByClientEventId = {
        for (final l in localLogs)
          if (l.clientEventId != null && l.clientEventId!.isNotEmpty)
            l.clientEventId!: l,
      };

      // Also check active outbox operations for RECORD_DISCHARGE_PROGRESS
      final pendingOutbox = await (_db.select(_db.outboxOperationsTable)
            ..where((t) =>
                t.operationType.equals('RECORD_DISCHARGE_PROGRESS') &
                t.status.isIn(['PENDING', 'IN_FLIGHT', 'FAILED'])))
          .get();
      final pendingOutboxEntityIds = pendingOutbox.map((o) => o.entityId).toSet();

      for (final raw in rawLogs) {
        if (raw is! Map<String, dynamic>) continue;
        final serverId = raw['id']?.toString();
        if (serverId == null || serverId.isEmpty) continue;

        final clientEventId = raw['client_event_id']?.toString();
        final double quantity = (raw['quantity'] as num?)?.toDouble() ?? 0.0;
        final eventAt = raw['event_at']?.toString() ?? now;
        final notes = raw['notes']?.toString();
        final createdBy = raw['created_by'] is Map
            ? (raw['created_by']['name']?.toString() ??
                raw['created_by']['id']?.toString())
            : raw['created_by']?.toString();

        // Match with local row by serverId or clientEventId
        final matchedLocal = localById[serverId] ??
            (clientEventId != null ? localByClientEventId[clientEventId] : null);

        if (matchedLocal != null) {
          final isLocalPending = matchedLocal.isPendingSync ||
              pendingOutboxEntityIds.contains(matchedLocal.id);

          // If local is pending sync and matches server client_event_id, server has confirmed it!
          if (isLocalPending &&
              clientEventId != null &&
              matchedLocal.clientEventId == clientEventId) {
            await _db.dischargeProgressLogsDao.upsertLog(
              DischargeProgressLogsTableCompanion(
                id: Value(matchedLocal.id),
                shippingSessionId: Value(sessionId),
                movementId: Value(movementId),
                reportId: Value(actualReportId),
                quantity: Value(quantity),
                eventAt: Value(eventAt),
                notes: notes != null ? Value(notes) : Value(matchedLocal.notes),
                clientEventId: Value(clientEventId),
                createdBy: createdBy != null
                    ? Value(createdBy)
                    : Value(matchedLocal.createdBy),
                isPendingSync: const Value(false),
                syncedAt: Value(now),
              ),
            );
          } else if (!isLocalPending) {
            // Local is not pending -> safe to update with latest server data
            await _db.dischargeProgressLogsDao.upsertLog(
              DischargeProgressLogsTableCompanion(
                id: Value(matchedLocal.id),
                shippingSessionId: Value(sessionId),
                movementId: Value(movementId),
                reportId: Value(actualReportId),
                quantity: Value(quantity),
                eventAt: Value(eventAt),
                notes: notes != null ? Value(notes) : Value(matchedLocal.notes),
                clientEventId:
                    Value(clientEventId ?? matchedLocal.clientEventId),
                createdBy: createdBy != null
                    ? Value(createdBy)
                    : Value(matchedLocal.createdBy),
                isPendingSync: const Value(false),
                syncedAt: Value(now),
              ),
            );
          }
          // If isLocalPending and client_event_id doesn't match server, preserve local pending!
        } else {
          // Completely new log from Web / other client -> insert clean into SQLite
          await _db.dischargeProgressLogsDao.upsertLog(
            DischargeProgressLogsTableCompanion(
              id: Value(serverId),
              shippingSessionId: Value(sessionId),
              movementId: Value(movementId),
              reportId: Value(actualReportId),
              quantity: Value(quantity),
              eventAt: Value(eventAt),
              notes: notes != null ? Value(notes) : const Value.absent(),
              clientEventId: clientEventId != null
                  ? Value(clientEventId)
                  : const Value.absent(),
              createdBy: createdBy != null
                  ? Value(createdBy)
                  : const Value.absent(),
              isPendingSync: const Value(false),
              syncedAt: Value(now),
            ),
          );
        }
      }
    });
    } finally {
      _inFlightDischargeRefreshes.remove(key);
    }
  }

  static TemplateSnapshot _getFallbackTemplate(int seq) {
    switch (seq) {
      case 1:
        return const TemplateSnapshot(
          templateName: 'Laporan STS (Bongkar MV ke Tongkang)',
          description: 'Bongkar muatan dari MV ke armada Tongkang / LCT.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'nama_mv',
              label: 'Nama Mother Vessel',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'nama_tongkang',
              label: 'Nama Tongkang',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'ciqp_status',
              label: 'Status CIQP',
              fieldType: 'select',
              options: ['CLEARED', 'IN_PROGRESS', 'PENDING', 'REJECTED'],
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_equipment_lct',
              label: 'Foto Equipment LCT',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_ciqp_approval',
              label: 'Foto CIQP Approval',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_lashing_tongkang',
              label: 'Foto Lashing Tongkang',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_barge_cast_off',
              label: 'Foto Barge Cast Off',
              required: true,
            ),
          ],
        );
      case 2:
        return const TemplateSnapshot(
          templateName: 'Laporan Transfer & Sandar (Pelindo)',
          description:
              'Kedatangan, sandar dermaga, dan penumpukan sementara cargo.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'dermaga_pelindo',
              label: 'Dermaga Pelindo',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'waktu_sandar',
              label: 'Waktu Sandar Tongkang',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'lokasi_storage',
              label: 'Lokasi Penumpukan Cargo',
              fieldType: 'text',
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_crane_sling_prep',
              label: 'Foto Kesiapan Crane / Sling',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_berthing_pelindo',
              label: 'Foto Sandar Dermaga Pelindo',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_discharge_port',
              label: 'Foto Pembongkaran Pelabuhan',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_cargo_temporary_storage',
              label: 'Foto Penumpukan Cargo',
              required: true,
            ),
          ],
        );
      case 3:
        return const TemplateSnapshot(
          templateName: 'Laporan Trucking (Transport Darat)',
          description:
              'Pemuatan ke truk darat dan perjalanan menuju site penyerahan.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'license_plate',
              label: 'Nomor Polisi Truk',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'driver_name',
              label: 'Nama Driver / Supir',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'packing_list_item',
              label: 'Item Packing List',
              fieldType: 'select',
              options: ['SESUAI_SURAT_JALAN', 'PARSIAL', 'SELISIH', 'RUSAK'],
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_depan',
              label: 'Foto Truk Depan & Plat Nomor',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_samping',
              label: 'Foto Truk Samping & Muatan',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_sim_supir',
              label: 'Foto SIM Pengemudi / Supir',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_stnk_truk',
              label: 'Foto STNK Truk',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'tire_photos',
              label: 'Foto Ban',
              required: false,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_lashing_truk',
              label: 'Foto Lashing Cargo di Truk',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_berangkat',
              label: 'Foto Truk Berangkat Pelabuhan',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_surat_jalan',
              label: 'Foto Surat Jalan Pengantaran',
              required: true,
            ),
          ],
        );
      case 4:
        return const TemplateSnapshot(
          templateName: 'Laporan Serah Terima POD (Site)',
          description:
              'Pembongkaran akhir di site dan penandatanganan berita acara POD.',
          fields: [
            TemplateFieldSnapshot(
              fieldKey: 'nama_penerima_site',
              label: 'Nama Penerima Site',
              fieldType: 'text',
              required: true,
            ),
            TemplateFieldSnapshot(
              fieldKey: 'kondisi_barang',
              label: 'Kondisi Barang POD',
              fieldType: 'select',
              options: ['LENGKAP_DAN_BAIK', 'RUSAK', 'KURANG', 'KEMASAN_SOBEK'],
              required: true,
            ),
          ],
          photoSlots: [
            PhotoSlotSnapshot(
              fieldKey: 'foto_truk_tiba_site',
              label: 'Foto Truk Tiba di Site',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_unlashing_cargo',
              label: 'Foto Buka Lashing Cargo',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_discharge_heavy_cargo',
              label: 'Foto Unloading Cargo Berat',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_posisi_akhir_site',
              label: 'Foto Posisi Akhir Cargo di Site',
              required: true,
            ),
            PhotoSlotSnapshot(
              fieldKey: 'foto_surat_jalan_ttd_cap',
              label: 'Foto Surat Jalan TTD & Cap',
              required: true,
            ),
          ],
        );
      default:
        return const TemplateSnapshot(
          templateName: 'Laporan Operasional Tahap',
          fields: [],
          photoSlots: [],
        );
    }
  }

  @override
  Future<void> recordDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required double quantity,
    DateTime? eventAt,
    String? notes,
    String? clientEventId,
    String? packingListItemId,
    String? unit,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final eventAtIso = (eventAt?.toUtc() ?? DateTime.now().toUtc()).toIso8601String();
    final logId = IdGenerator.generateUlid();
    final effectiveClientEventId = clientEventId ?? 'DP-$logId';

    await _db.transaction(() async {
      // 1. Ensure report row exists for this (checkpointId, movementId) compound identity
      final existingReport = await _db.reportsDao
          .getReportForCheckpointAndMovement(checkpointId, movementId);

      final reportId = existingReport?.id ?? IdGenerator.generateUlid();
      if (existingReport == null) {
        await _db.reportsDao.insertReport(
          ReportsTableCompanion(
            id: Value(reportId),
            sessionCheckpointId: Value(checkpointId),
            movementId: Value(movementId),
            eventAt: Value(now),
            status: const Value('in_progress'),
            isPendingSync: const Value(true),
          ),
        );
      }

      // 2. Insert into discharge_progress_logs
      await _db.dischargeProgressLogsDao.insertLog(
        DischargeProgressLogsTableCompanion(
          id: Value(logId),
          shippingSessionId: Value(sessionId),
          movementId: Value(movementId),
          reportId: Value(reportId),
          quantity: Value(quantity),
          eventAt: Value(eventAtIso),
          notes: notes != null ? Value(notes) : const Value.absent(),
          clientEventId: Value(effectiveClientEventId),
          isPendingSync: const Value(true),
        ),
      );

      // 3. Enqueue RECORD_DISCHARGE_PROGRESS in outbox_operations
      final endpoint =
          '/api/v1/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/discharge-progress';
      final payloadMap = <String, dynamic>{
        'quantity': quantity,
        'event_at': eventAtIso,
        if (notes != null) 'notes': notes,
        'client_event_id': effectiveClientEventId,
      };

      await _db.outboxOperationsDao.insertOperation(
        OutboxOperationsTableCompanion(
          id: Value(IdGenerator.generateUuid()),
          operationType: const Value('RECORD_DISCHARGE_PROGRESS'),
          entityType: const Value('discharge_progress_log'),
          entityId: Value(logId),
          endpointPath: Value(endpoint),
          httpMethod: const Value('POST'),
          payloadJson: Value(jsonEncode(payloadMap)),
          idempotencyKey: Value('DP-$effectiveClientEventId'),
          status: const Value('PENDING'),
          retryCount: const Value(0),
          createdAt: Value(now),
        ),
      );
    });
  }

  @override
  Stream<List<DischargeProgressLogEntity>> watchDischargeProgressLogs(
    String movementId,
  ) {
    return _db.dischargeProgressLogsDao
        .watchLogsForMovement(movementId)
        .map((rows) => rows.map(DischargeProgressLogEntity.fromDb).toList());
  }

  @override
  Future<List<DischargeProgressLogEntity>> getDischargeProgressLogs(
    String movementId,
  ) async {
    final rows =
        await _db.dischargeProgressLogsDao.getLogsForMovement(movementId);
    return rows.map(DischargeProgressLogEntity.fromDb).toList();
  }

  @override
  Future<List<PackingListItem>> getPackingListItems(
    String sessionId,
  ) async {
    // 1. If online and apiClient available, try live pull
    if (_apiClient != null) {
      try {
        final res = await _apiClient.get<dynamic>(
          '/api/v1/sessions/$sessionId/packing-list-items',
        );
        final rawData = res.data;
        List<dynamic>? itemsList;
        if (rawData is Map<String, dynamic>) {
          itemsList = rawData['data'] as List<dynamic>?;
        } else if (rawData is List<dynamic>) {
          itemsList = rawData;
        }
        if (itemsList != null) {
          return itemsList
              .map((item) =>
                  PackingListItem.fromMap(item as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {
        // Fall back to empty list on failure
      }
    }

    // No synthetic packing list fallback: return [] when no real packing list exists
    return const [];
  }

  // ── Per-Session Discharge Reports (Offline Drift/Outbox NOT implemented per Requirement H) ──
  // Risks if used offline without Drift/Outbox:
  // 1. Local session numbering (session_number) could collide across devices without server lock.
  // 2. Per-session OCC base_version & late photo upload require server state sync.
  // 3. Multi-item void/replace (replaced_by_log_id) requires Outbox dependency ordering.

  @override
  bool get supportsDischargeSessions => false;

  Never _unsupportedOfflineDischargeSessions() {
    throw UnsupportedError(
      'Laporan bongkar per sesi belum didukung di mode Offline (Drift/Outbox). Gunakan mode Online.',
    );
  }

  @override
  Future<DischargeSessionsOverviewEntity> getDischargeSessions({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<DischargeSessionActionResult> createDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    List<Map<String, dynamic>> items = const [],
    String? notes,
    String? clientEventId,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<DischargeSessionActionResult> updateDischargeSessionItems({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
    List<Map<String, dynamic>> addItems = const [],
    List<Map<String, dynamic>> replaceItems = const [],
    List<String> removeLogIds = const [],
    String? notes,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<DischargeSessionActionResult> closeDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<DischargeSessionActionResult> voidDischargeSession({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required int baseVersion,
    required String voidReason,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<String> finishBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<String> reopenBongkar({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reopenReason,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<DischargeSessionPhotoEntity> uploadDischargeSessionPhoto({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String dischargeSessionId,
    required String fieldKey,
    required String filePath,
    String? caption,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<PbmTripsOverviewEntity> getPbmTrips({
    required String sessionId,
    required String checkpointId,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<PbmTripEntity> createPbmTrip({
    required String sessionId,
    required String checkpointId,
    String? clientEventId,
    String? notes,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<PbmTripEntity> recordPbmMilestone({
    required String sessionId,
    required String checkpointId,
    required String tripId,
    required String milestone,
    required double latitude,
    required double longitude,
    DateTime? eventAt,
  }) async =>
      _unsupportedOfflineDischargeSessions();

  @override
  Future<PbmTripEntity> voidPbmTrip({
    required String sessionId,
    required String checkpointId,
    required String tripId,
    required String reason,
  }) async =>
      _unsupportedOfflineDischargeSessions();
}
