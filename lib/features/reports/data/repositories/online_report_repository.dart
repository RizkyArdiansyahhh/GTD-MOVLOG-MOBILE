import 'dart:convert';
import 'dart:io';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/activity_report.dart';
import '../../domain/entities/discharge_progress_log_entity.dart';
import '../../domain/entities/packing_list_item.dart';
import '../../domain/entities/template_snapshot.dart';
import '../../domain/repositories/report_repository.dart';

/// Direct Laravel API implementation of [ReportRepository] for Online-Only Mode.
///
/// Sends all report drafts, photos, completions, and discharge progress directly
/// to PostgreSQL via the Sanctum REST API with zero SQLite reads or outbox queues.
class OnlineReportRepository implements ReportRepository {
  OnlineReportRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Tracks latest authoritative `version` per report key in memory for OCC checks.
  final Map<String, int> _knownVersions = {};

  /// Non-blocking server warnings returned by the latest [saveReportDraft] call
  /// (e.g. `exceeds_previous_step` when cumulative quantity at Step N > Step N-1).
  List<Map<String, dynamic>> lastWarnings = const [];

  /// Retry-safe attempt caches preserving X-Idempotency-Key and timestamps on network/5xx failures.
  final Map<String, ({String sig, String key, String eventAt, int baseVersion})>
      _pendingDraftAttempts = {};
  final Map<String, ({String eventId, String capturedAt})>
      _pendingPhotoAttempts = {};
  final Map<String, ({String key, int baseVersion})>
      _pendingCompletionAttempts = {};
  final Map<String, ({String key, String clientEventId, String eventAt})>
      _pendingDischargeAttempts = {};

  bool _isRetryableFailure(ApiException e) =>
      e.isNetworkError ||
      e.statusCode == null ||
      e.statusCode == 408 ||
      e.statusCode == 429 ||
      e.statusCode! >= 500;

  String _versionKey(String checkpointId, String movementId, bool isGeneral) =>
      isGeneral ? '$checkpointId:GENERAL' : '$checkpointId:$movementId';

  bool _isGeneralContext(String movementId, String? reportId, String? checkpointId) {
    return movementId.isEmpty ||
        movementId == 'general' ||
        (checkpointId != null && movementId == checkpointId) ||
        (reportId != null && reportId.contains('-GENERAL'));
  }

  /// Fetches the general checkpoint report live from the Laravel API.
  Future<ActivityReport?> fetchGeneralReport({
    required String sessionId,
    required String checkpointId,
  }) async {
    return getReportByCheckpointAndMovement(
      checkpointId,
      'general',
      sessionId: sessionId,
    );
  }

  /// Fetches live discharge progress logs for a movement from the Laravel API.
  Future<List<DischargeProgressLogEntity>> fetchDischargeProgressLogs({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    final res = await _apiClient.get<Map<String, dynamic>>(
      '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/discharge-progress',
    );

    if (!res.success || res.data == null) {
      throw ApiException(
        message: res.message.isNotEmpty
            ? res.message
            : 'Gagal memuat log progress bongkar dari server.',
      );
    }

    final rawLogs = res.data!['logs'];
    if (rawLogs is! List) return const [];

    return rawLogs.whereType<Map>().map((item) {
      final raw = Map<String, dynamic>.from(item);
      final createdBy = raw['created_by'] is Map
          ? (raw['created_by']['name']?.toString() ??
              raw['created_by']['id']?.toString())
          : raw['created_by']?.toString();

      return DischargeProgressLogEntity(
        id: raw['id']?.toString() ?? '',
        shippingSessionId: sessionId,
        movementId: movementId,
        reportId: raw['report_id']?.toString() ?? '',
        quantity: (raw['quantity'] as num?)?.toDouble() ?? 0.0,
        eventAt: raw['event_at']?.toString() ?? DateTime.now().toUtc().toIso8601String(),
        notes: raw['notes']?.toString(),
        clientEventId: raw['client_event_id']?.toString(),
        createdBy: createdBy,
        isPendingSync: false,
        syncedAt: raw['updated_at']?.toString(),
      );
    }).toList();
  }

  @override
  Future<ActivityReport> getReportDraft(
    String assignmentId,
    String activityId,
  ) async {
    final sessionRes = await _apiClient.get<Map<String, dynamic>>(
      '/sessions/$assignmentId',
    );
    if (!sessionRes.success || sessionRes.data == null) {
      throw ApiException(
        message: sessionRes.message.isNotEmpty
            ? sessionRes.message
            : 'Gagal memuat sesi pengiriman.',
      );
    }

    final session = sessionRes.data!;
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

    final rawCheckpoints = (session['checkpoints'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    Map<String, dynamic>? checkpointMap;
    if (extractedCheckpointId != null) {
      checkpointMap = rawCheckpoints.cast<Map<String, dynamic>?>().firstWhere(
            (c) => c?['id']?.toString() == extractedCheckpointId,
            orElse: () => null,
          );
    }
    checkpointMap ??= rawCheckpoints.cast<Map<String, dynamic>?>().firstWhere(
          (c) => c?['id']?.toString() == activityId,
          orElse: () => null,
        );
    checkpointMap ??= rawCheckpoints.cast<Map<String, dynamic>?>().firstWhere(
          (c) => c?['status']?.toString() == 'in_progress',
          orElse: () =>
              rawCheckpoints.isNotEmpty ? rawCheckpoints.first : null,
        );

    final checkpointId =
        checkpointMap?['id']?.toString() ?? extractedCheckpointId ?? activityId;
    final movementId = isGeneral ? 'general' : activityId;

    TemplateSnapshot? template;
    final rawSnap = checkpointMap?['template_snapshot'];
    if (rawSnap is String && rawSnap.isNotEmpty) {
      template = TemplateSnapshot.fromJsonString(rawSnap);
    } else if (rawSnap is Map) {
      template = TemplateSnapshot.fromJsonString(jsonEncode(rawSnap));
    }

    final fetched = await getReportByCheckpointAndMovement(
      checkpointId,
      movementId,
      sessionId: assignmentId,
      assignmentNumber: session['assignment_no']?.toString(),
      location: (session['destination'] ?? session['origin'] ?? '').toString(),
      activityTitle: isGeneral
          ? 'Laporan Umum ${checkpointMap?['name']?.toString() ?? 'Tahap'}'
          : (checkpointMap?['name']?.toString() ?? 'Laporan Aktivitas'),
      templateSnapshot: template,
    );

    if (fetched != null) return fetched;

    return ActivityReport(
      assignmentId: assignmentId,
      activityId: activityId,
      activityTitle: isGeneral
          ? 'Laporan Umum ${checkpointMap?['name']?.toString() ?? 'Tahap'}'
          : (checkpointMap?['name']?.toString() ?? 'Laporan Aktivitas'),
      assignmentNumber: session['assignment_no']?.toString() ?? assignmentId,
      location: (session['destination'] ?? session['origin'] ?? '').toString(),
      reportDate: DateTime.now().toLocal().toString().split(' ')[0],
      templateSnapshot: template,
      checkpointId: checkpointId,
      movementId: isGeneral ? '' : movementId,
      status: 'in_progress',
    );
  }

  @override
  Future<ActivityReport?> getReportByCheckpointAndMovement(
    String checkpointId,
    String movementId, {
    String? sessionId,
    String? assignmentNumber,
    String? location,
    String? activityTitle,
    TemplateSnapshot? templateSnapshot,
  }) async {
    if (sessionId == null || sessionId.isEmpty) {
      throw ApiException(
        message: 'Session ID diperlukan untuk mengambil laporan dari server.',
      );
    }

    final isGeneral = _isGeneralContext(movementId, null, checkpointId);
    final path = isGeneral
        ? '/sessions/$sessionId/checkpoints/$checkpointId/general-report'
        : '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report';

    final response = await _apiClient.get<Map<String, dynamic>>(path);
    if (!response.success || response.data == null) {
      return null;
    }

    return _mapReportJson(
      response.data!,
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: isGeneral ? '' : movementId,
      isGeneral: isGeneral,
      assignmentNumber: assignmentNumber,
      location: location,
      activityTitle: activityTitle,
      templateSnapshot: templateSnapshot,
    );
  }

  @override
  Stream<ActivityReport?> watchReportDraft(
    String assignmentId,
    String activityId,
  ) =>
      Stream.fromFuture(getReportDraft(assignmentId, activityId));

  @override
  Stream<ActivityReport?> watchGeneralReport(String checkpointId) {
    return Stream.value(null);
  }

  @override
  Future<bool> submitReport(ActivityReport report) async {
    final sessionId = report.assignmentId;
    final checkpointId = report.checkpointId ?? report.activityId;
    final movementId = report.movementId ?? report.activityId;
    final reportId = report.reportId ?? report.activityId;

    await saveReportDraft(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
      reportId: reportId,
      fieldValues: report.fieldValues,
      notes: report.notes,
      latitude: report.latitude,
      longitude: report.longitude,
    );

    for (final path in report.photoPaths) {
      if (path.isNotEmpty &&
          !path.startsWith('http://') &&
          !path.startsWith('https://')) {
        await savePhotoMetadata(
          sessionId: sessionId,
          checkpointId: checkpointId,
          movementId: movementId,
          reportId: reportId,
          fieldKey: 'foto_kondisi_kargo',
          localFilePath: path,
          latitude: report.latitude,
          longitude: report.longitude,
          allowMultiple: true,
        );
      }
    }

    await requestReportCompletion(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
      reportId: reportId,
    );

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
  }) async {
    final isGeneral = _isGeneralContext(movementId, reportId, checkpointId);
    final effectiveMovementId = isGeneral ? 'general' : movementId;
    final key = _versionKey(checkpointId, effectiveMovementId, isGeneral);

    double? parsedMovedQuantity;
    final rawQty = fieldValues['moved_quantity'] ?? fieldValues['quantity'];
    if (rawQty != null) {
      parsedMovedQuantity =
          double.tryParse(rawQty.toString().replaceAll(',', '').trim());
    }

    final sortedKeys = fieldValues.keys.toList()..sort();
    final canonicalFields = {for (final k in sortedKeys) k: fieldValues[k]};
    final draftSig = jsonEncode({
      'fields': canonicalFields,
      'notes': notes,
      'lat': latitude,
      'lng': longitude,
      'actionKey': actionKey,
      'movedQty': parsedMovedQuantity,
    });

    final existingAttempt = _pendingDraftAttempts[key];
    final attempt = (existingAttempt != null && existingAttempt.sig == draftSig)
        ? existingAttempt
        : (
            sig: draftSig,
            key: IdGenerator.generateUuid(),
            eventAt: DateTime.now().toUtc().toIso8601String(),
            baseVersion: _knownVersions[key] ?? 1,
          );
    _pendingDraftAttempts[key] = attempt;

    final payload = <String, dynamic>{
      'base_version': attempt.baseVersion,
      'fields': fieldValues,
      if (notes != null) 'description': notes,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (actionKey != null) 'action_key': actionKey,
      if (parsedMovedQuantity != null) 'moved_quantity': parsedMovedQuantity,
      'event_at': attempt.eventAt,
    };

    final endpointPath = isGeneral
        ? '/sessions/$sessionId/checkpoints/$checkpointId/general-report'
        : '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report';

    try {
      final res = await _apiClient.post<Map<String, dynamic>>(
        endpointPath,
        data: payload,
        idempotencyKey: attempt.key,
      );

      if (!res.success) {
        throw ApiException(
          message: res.message.isNotEmpty
              ? res.message
              : 'Gagal menyimpan laporan ke server.',
        );
      }

      _pendingDraftAttempts.remove(key);

      final nextVersion = (res.data?['version'] as num?)?.toInt();
      if (nextVersion != null) {
        _knownVersions[key] = nextVersion;
      }

      final rawWarnings = res.data?['warnings'];
      if (rawWarnings is List) {
        lastWarnings = rawWarnings
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        lastWarnings = const [];
      }
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingDraftAttempts.remove(key);
      }
      rethrow;
    }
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
    if (localFilePath.isEmpty ||
        localFilePath.startsWith('http://') ||
        localFilePath.startsWith('https://')) {
      return;
    }

    final file = File(localFilePath);
    if (!file.existsSync()) {
      throw ApiException(
        message: 'File foto tidak ditemukan di perangkat ($localFilePath).',
      );
    }

    final isGeneral = _isGeneralContext(movementId, reportId, checkpointId);
    final endpoint = isGeneral
        ? '/sessions/$sessionId/checkpoints/$checkpointId/general-report/photos'
        : '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report/photos';

    final photoSig =
        '$sessionId:$checkpointId:${isGeneral ? 'general' : movementId}:$fieldKey:$localFilePath';
    final attempt = _pendingPhotoAttempts.putIfAbsent(
      photoSig,
      () => (
        eventId: clientEventId ?? IdGenerator.generateUuid(),
        capturedAt: capturedAt ?? DateTime.now().toUtc().toIso8601String(),
      ),
    );

    try {
      final res = await _apiClient.postMultipart<Map<String, dynamic>>(
        endpoint,
        filePath: localFilePath,
        fieldKey: fieldKey,
        caption: caption,
        actionKey: actionKey,
        clientEventId: attempt.eventId,
        allowMultiple: allowMultiple,
        latitude: latitude,
        longitude: longitude,
        capturedAt: attempt.capturedAt,
        idempotencyKey: attempt.eventId,
      );

      if (!res.success) {
        throw ApiException(
          message: res.message.isNotEmpty
              ? res.message
              : 'Gagal mengunggah foto laporan.',
        );
      }

      _pendingPhotoAttempts.remove(photoSig);
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingPhotoAttempts.remove(photoSig);
      }
      rethrow;
    }
  }

  @override
  Future<void> requestReportCompletion({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required String reportId,
  }) async {
    final isGeneral = _isGeneralContext(movementId, reportId, checkpointId);
    final effectiveMovementId = isGeneral ? 'general' : movementId;
    final key = _versionKey(checkpointId, effectiveMovementId, isGeneral);

    // Fetch latest version right before first completion attempt
    if (!_pendingCompletionAttempts.containsKey(key) &&
        !_knownVersions.containsKey(key)) {
      await getReportByCheckpointAndMovement(
        checkpointId,
        effectiveMovementId,
        sessionId: sessionId,
      );
    }

    final attempt = _pendingCompletionAttempts.putIfAbsent(
      key,
      () => (
        key: IdGenerator.generateUuid(),
        baseVersion: _knownVersions[key] ?? 1,
      ),
    );

    final endpoint = isGeneral
        ? '/sessions/$sessionId/checkpoints/$checkpointId/general-report/complete'
        : '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/report/complete';

    try {
      final res = await _apiClient.post<Map<String, dynamic>>(
        endpoint,
        data: {'base_version': attempt.baseVersion},
        idempotencyKey: attempt.key,
      );

      if (!res.success) {
        throw ApiException(
          message: res.message.isNotEmpty
              ? res.message
              : 'Gagal menyelesaikan laporan.',
        );
      }

      _pendingCompletionAttempts.remove(key);

      final nextVersion = (res.data?['version'] as num?)?.toInt();
      if (nextVersion != null) {
        _knownVersions[key] = nextVersion;
      }

      final rawWarnings = res.data?['warnings'];
      if (rawWarnings is List) {
        lastWarnings = rawWarnings
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        lastWarnings = const [];
      }
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingCompletionAttempts.remove(key);
      }
      rethrow;
    }
  }

  @override
  Future<void> refreshReport({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    await getReportByCheckpointAndMovement(
      checkpointId,
      movementId,
      sessionId: sessionId,
    );
  }

  @override
  Future<void> refreshDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
  }) async {
    await fetchDischargeProgressLogs(
      sessionId: sessionId,
      checkpointId: checkpointId,
      movementId: movementId,
    );
  }

  @override
  Future<String?> checkVersionConflict({
    required String checkpointId,
    required String movementId,
  }) async =>
      null;

  @override
  Future<void> recordDischargeProgress({
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required double quantity,
    DateTime? eventAt,
    String? notes,
    String? clientEventId,
  }) async {
    final attemptSig = '$sessionId:$checkpointId:$movementId:$quantity:${notes ?? ''}';
    final attempt = _pendingDischargeAttempts.putIfAbsent(
      attemptSig,
      () {
        final uuid = IdGenerator.generateUuid();
        final resolvedClientEventId = (clientEventId != null && clientEventId.isNotEmpty)
            ? clientEventId
            : uuid;
        // X-Idempotency-Key must strictly conform to UUIDv4 or ULID for HandleIdempotency middleware.
        final idempotencyUuid = RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          caseSensitive: false,
        ).hasMatch(resolvedClientEventId) ||
                RegExp(r'^[0-7][0-9a-hjkmnp-tv-z]{25}$', caseSensitive: false)
                    .hasMatch(resolvedClientEventId)
            ? resolvedClientEventId
            : uuid;
        return (
          key: idempotencyUuid,
          clientEventId: resolvedClientEventId,
          eventAt: (eventAt?.toUtc() ?? DateTime.now().toUtc()).toIso8601String(),
        );
      },
    );

    try {
      final res = await _apiClient.post<Map<String, dynamic>>(
        '/sessions/$sessionId/checkpoints/$checkpointId/movements/$movementId/discharge-progress',
        data: {
          'quantity': quantity,
          'event_at': attempt.eventAt,
          if (notes != null) 'notes': notes,
          'client_event_id': attempt.clientEventId,
        },
        idempotencyKey: attempt.key,
      );

      if (!res.success) {
        throw ApiException(
          message: res.message.isNotEmpty
              ? res.message
              : 'Gagal mencatat progress bongkar.',
        );
      }

      _pendingDischargeAttempts.remove(attemptSig);
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingDischargeAttempts.remove(attemptSig);
      }
      rethrow;
    }
  }

  @override
  Stream<List<DischargeProgressLogEntity>> watchDischargeProgressLogs(
    String movementId,
  ) =>
      Stream.value(const []);

  @override
  Future<List<DischargeProgressLogEntity>> getDischargeProgressLogs(
    String movementId,
  ) async =>
      const [];

  @override
  Future<List<PackingListItem>> getPackingListItems(String sessionId) async {
    final res = await _apiClient.get<dynamic>(
      '/sessions/$sessionId/packing-list-items',
    );
    if (!res.success) {
      throw ApiException(
        message: res.message.isNotEmpty
            ? res.message
            : 'Gagal memuat daftar packing list dari server.',
      );
    }

    final rawData = res.data;
    List<dynamic>? itemsList;
    if (rawData is Map<String, dynamic>) {
      itemsList = rawData['data'] as List<dynamic>?;
    } else if (rawData is List<dynamic>) {
      itemsList = rawData;
    }

    if (itemsList == null) return const [];

    return itemsList
        .whereType<Map>()
        .map((item) => PackingListItem.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  ActivityReport _mapReportJson(
    Map<String, dynamic> rep, {
    required String sessionId,
    required String checkpointId,
    required String movementId,
    required bool isGeneral,
    String? assignmentNumber,
    String? location,
    String? activityTitle,
    TemplateSnapshot? templateSnapshot,
  }) {
    final reportId = rep['id']?.toString() ??
        (isGeneral ? 'REP-$checkpointId-GENERAL' : 'REP-$checkpointId-$movementId');
    final version = (rep['version'] as num?)?.toInt() ?? 1;
    final key = _versionKey(
      checkpointId,
      isGeneral ? 'general' : movementId,
      isGeneral,
    );
    _knownVersions[key] = version;

    final fieldMap = <String, dynamic>{};
    final rawValues = rep['values'];
    if (rawValues is Map) {
      rawValues.forEach((k, v) {
        fieldMap[k.toString()] = v;
      });
    }

    final photoEntities = <ReportPhotoEntity>[];
    final photoPaths = <String>[];
    final rawPhotos = rep['photos'];
    if (rawPhotos is List) {
      for (final p in rawPhotos.whereType<Map>()) {
        final photo = Map<String, dynamic>.from(p);
        final fieldKey = photo['field_key']?.toString() ?? '';
        final photoUrl = photo['photo_url']?.toString() ?? '';
        if (photoUrl.isNotEmpty) {
          photoPaths.add(photoUrl);
          if (fieldKey.isNotEmpty && !fieldMap.containsKey(fieldKey)) {
            fieldMap[fieldKey] = photoUrl;
          }
        }
        photoEntities.add(
          ReportPhotoEntity(
            id: photo['id']?.toString() ?? '',
            reportId: reportId,
            fieldKey: fieldKey,
            remoteUrl: photoUrl.isNotEmpty ? photoUrl : null,
            uploadStatus: 'synced',
            caption: photo['caption']?.toString(),
            syncedAt: photo['taken_at']?.toString(),
          ),
        );
      }
    }

    return ActivityReport(
      assignmentId: sessionId,
      activityId: isGeneral ? 'general' : movementId,
      activityTitle: activityTitle ??
          (isGeneral ? 'Laporan Umum Tahap' : 'Laporan Aktivitas'),
      assignmentNumber: assignmentNumber ?? sessionId,
      location: location ?? '',
      reportDate: rep['event_at']?.toString() ??
          DateTime.now().toLocal().toString().split(' ')[0],
      photoPaths: photoPaths,
      notes: rep['description']?.toString() ?? rep['notes']?.toString() ?? '',
      status: rep['status']?.toString() ?? 'in_progress',
      reportId: reportId,
      checkpointId: checkpointId,
      movementId: movementId,
      fieldValues: fieldMap,
      photos: photoEntities,
      latitude: (rep['latitude'] as num?)?.toDouble(),
      longitude: (rep['longitude'] as num?)?.toDouble(),
      isPendingSync: false,
      isPendingCompletion: false,
      syncedAt: rep['updated_at']?.toString(),
      templateSnapshot: templateSnapshot,
      version: version,
    );
  }
}
