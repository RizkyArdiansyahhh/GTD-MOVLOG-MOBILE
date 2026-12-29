import 'dart:convert';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/id_generator.dart';
import '../../domain/entities/assignment.dart';
import '../../domain/entities/assignment_activity.dart';
import '../../domain/repositories/assignment_repository.dart';

/// Direct Laravel API implementation of [AssignmentRepository] for Online-Only Mode.
///
/// Fetches live PostgreSQL data via Sanctum REST API on every read and sends
/// checkpoint completion commands directly to the server without SQLite/outbox.
class OnlineAssignmentRepository implements AssignmentRepository {
  OnlineAssignmentRepository(this._apiClient);

  final ApiClient _apiClient;
  final Map<String, String> _pendingCompletionKeys = {};

  bool _isRetryableFailure(ApiException e) =>
      e.isNetworkError ||
      e.statusCode == null ||
      e.statusCode == 408 ||
      e.statusCode == 429 ||
      e.statusCode! >= 500;

  @override
  Future<List<Assignment>> getAssignments() async {
    int currentPage = 1;
    int lastPage = 1;
    const int maxPagesGuard = 100;
    final assignments = <Assignment>[];

    while (currentPage <= lastPage && currentPage <= maxPagesGuard) {
      final response = await _apiClient.get<List<dynamic>>(
        '/sessions',
        queryParameters: {'page': currentPage, 'per_page': 50},
      );

      if (!response.success || response.data == null) {
        throw ApiException(
          message: response.message.isNotEmpty
              ? response.message
              : 'Gagal memuat daftar pengiriman dari server.',
        );
      }

      for (final raw in response.data!) {
        if (raw is Map<String, dynamic>) {
          assignments.add(_mapSessionJson(raw));
        } else if (raw is Map) {
          assignments.add(_mapSessionJson(Map<String, dynamic>.from(raw)));
        }
      }

      final meta = response.meta;
      if (meta != null && meta['last_page'] != null) {
        lastPage = (meta['last_page'] as num).toInt();
      } else {
        break;
      }

      currentPage++;
    }

    return assignments;
  }

  @override
  Future<Assignment> getAssignmentById(String id) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      '/sessions/$id',
    );

    if (!response.success || response.data == null) {
      throw ApiException(
        message: response.message.isNotEmpty
            ? response.message
            : 'Detail sesi pengiriman tidak ditemukan.',
      );
    }

    return _mapSessionJson(response.data!);
  }

  @override
  Stream<List<Assignment>> watchAssignments() =>
      Stream.fromFuture(getAssignments());

  @override
  Stream<Assignment?> watchAssignmentById(String id) =>
      Stream.fromFuture(getAssignmentById(id));

  @override
  Future<void> requestCheckpointCompletion({
    required String sessionId,
    required String checkpointId,
  }) async {
    final attemptKey = '$sessionId:$checkpointId';
    final idempotencyKey = _pendingCompletionKeys.putIfAbsent(
      attemptKey,
      IdGenerator.generateUuid,
    );

    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/sessions/$sessionId/checkpoints/$checkpointId/complete',
        data: const {},
        idempotencyKey: idempotencyKey,
      );

      if (!response.success) {
        throw ApiException(
          message: response.message.isNotEmpty
              ? response.message
              : 'Gagal menyelesaikan tahap checkpoint.',
        );
      }

      _pendingCompletionKeys.remove(attemptKey);
    } on ApiException catch (e) {
      if (!_isRetryableFailure(e)) {
        _pendingCompletionKeys.remove(attemptKey);
      }
      rethrow;
    }
  }

  @override
  Future<void> refreshAssignments({bool pruneStaleSessions = false}) async {
    await getAssignments();
  }

  @override
  Future<void> refreshAssignmentById(String id) async {
    await getAssignmentById(id);
  }

  @override
  Future<void> refreshCheckpoint(String sessionId, String checkpointId) async {
    await _apiClient.get<Map<String, dynamic>>(
      '/sessions/$sessionId/checkpoints/$checkpointId',
    );
  }

  Assignment _mapSessionJson(Map<String, dynamic> raw) {
    final id = raw['id']?.toString() ?? '';
    final assignmentNo = raw['assignment_no']?.toString() ?? '';
    final cargoName = raw['cargo_name']?.toString() ?? '';
    final totalQty = raw['total_quantity'] is num
        ? (raw['total_quantity'] as num).toDouble()
        : num.tryParse(raw['total_quantity']?.toString() ?? '')?.toDouble();
    final unit = raw['unit']?.toString() ?? '';
    final origin = raw['origin']?.toString();
    final destination = raw['destination']?.toString();
    final customerName =
        (destination ?? origin ?? raw['customer_name'] ?? '').toString();
    final status = raw['status']?.toString() ?? 'in_progress';
    final updatedAt = raw['updated_at']?.toString();

    final activities = <AssignmentActivity>[];
    final rawCheckpoints = raw['checkpoints'];
    if (rawCheckpoints is List) {
      final sorted = rawCheckpoints
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList()
        ..sort((a, b) {
          final seqA = (a['sequence'] as num?)?.toInt() ?? 0;
          final seqB = (b['sequence'] as num?)?.toInt() ?? 0;
          return seqA.compareTo(seqB);
        });

      for (final chk in sorted) {
        final chkId = chk['id']?.toString() ?? '';
        final seq = (chk['sequence'] as num?)?.toInt() ?? 1;
        final chkStatus = chk['status']?.toString() ?? 'pending';
        final rawSnap = chk['template_snapshot'];
        String? snapJson;
        if (rawSnap is String && rawSnap.isNotEmpty) {
          snapJson = rawSnap;
        } else if (rawSnap is Map) {
          snapJson = jsonEncode(rawSnap);
        }

        final qtyLabel = totalQty != null
            ? '${totalQty.toStringAsFixed(0)} $unit'.trim()
            : unit;

        final picUserIds = <String>{};
        final picNames = <String, String>{};
        final primaryPic = chk['pic'];
        if (primaryPic is Map && primaryPic['id'] != null) {
          final pid = primaryPic['id'].toString();
          picUserIds.add(pid);
          final pname = primaryPic['name']?.toString().trim();
          if (pname != null && pname.isNotEmpty) {
            picNames[pid] = pname;
          }
        }
        final multiPics = chk['pics'];
        if (multiPics is List) {
          for (final p in multiPics.whereType<Map>()) {
            final uid = p['user_id']?.toString();
            if (uid != null && uid.isNotEmpty) {
              picUserIds.add(uid);
              final uname = (p['name'] ?? (p['user'] is Map ? p['user']['name'] : null))
                  ?.toString()
                  .trim();
              if (uname != null && uname.isNotEmpty) {
                picNames[uid] = uname;
              }
            }
          }
        }

        activities.add(
          AssignmentActivity(
            id: chkId,
            checkpointId: chkId,
            checkpointSequence: seq,
            type: seq <= 2 ? 'tongkang' : 'truck',
            title: chk['name']?.toString() ?? 'Tahap $seq',
            quantityText: qtyLabel,
            estimatedTime: '',
            status: chkStatus,
            canReport: chkStatus != 'completed',
            isPendingCompletion: false,
            templateSnapshotJson: snapJson,
            assignedPicUserIds: picUserIds.toList(),
            assignedPicNames: picNames.isEmpty ? null : picNames,
          ),
        );
      }
    }

    final qtyFormatted = (totalQty ?? 0).toStringAsFixed(0);
    final title = cargoName.isNotEmpty
        ? '$cargoName ($qtyFormatted $unit)'.trim()
        : assignmentNo;

    return Assignment(
      id: id,
      assignmentNumber: assignmentNo,
      title: title,
      location: customerName,
      status: status,
      activities: activities,
      cargoName: cargoName,
      totalQuantity: totalQty,
      unit: unit,
      customerName: customerName,
      origin: origin,
      destination: destination,
      syncedAt: updatedAt,
    );
  }
}
