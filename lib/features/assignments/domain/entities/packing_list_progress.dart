/// Domain models for Packing List Progress and Allocation Summary across Step 1-4.
class PackingListProgress {
  const PackingListProgress({
    required this.sessionId,
    required this.checkpointId,
    required this.checkpointSequence,
    required this.stageLabel,
    required this.cargoType,
    required this.tolerancePercent,
    required this.overall,
    required this.items,
    required this.movements,
    required this.warnings,
    this.movementManifests = const {},
  });

  final String sessionId;
  final String checkpointId;
  final int checkpointSequence;
  final String stageLabel;
  final String cargoType;
  final double tolerancePercent;
  final PackingListOverallProgress overall;
  final List<PackingListProgressItem> items;
  final List<MovementProgressItem> movements;
  final List<ProgressWarning> warnings;

  /// Lightweight per-armada manifest inherited from paired previous step
  /// (Step 1 Tongkang -> Step 2, Step 3 Truck -> Step 4):
  /// movementId -> (packingListItemId -> MovementManifestItem)
  final Map<String, Map<String, MovementManifestItem>> movementManifests;

  Map<String, MovementManifestItem>? manifestForMovement(String movementId) {
    final map = movementManifests[movementId];
    return (map != null && map.isNotEmpty) ? map : null;
  }

  factory PackingListProgress.fromMap(Map<String, dynamic> map) {
    final rawManifests = map['movement_manifests'];
    final parsedManifests = <String, Map<String, MovementManifestItem>>{};
    if (rawManifests is Map) {
      rawManifests.forEach((movKey, itemMapVal) {
        if (itemMapVal is Map) {
          final inner = <String, MovementManifestItem>{};
          itemMapVal.forEach((itemKey, entryVal) {
            if (entryVal is Map) {
              inner[itemKey.toString()] = MovementManifestItem.fromMap(
                Map<String, dynamic>.from(entryVal),
              );
            }
          });
          if (inner.isNotEmpty) {
            parsedManifests[movKey.toString()] = inner;
          }
        }
      });
    }

    return PackingListProgress(
      sessionId: map['session_id']?.toString() ?? '',
      checkpointId: map['checkpoint_id']?.toString() ?? '',
      checkpointSequence: (map['checkpoint_sequence'] as num?)?.toInt() ?? 1,
      stageLabel: map['stage_label']?.toString() ?? 'Tahap',
      cargoType: map['cargo_type']?.toString() ?? 'COUNT',
      tolerancePercent: (map['tolerance_percent'] as num?)?.toDouble() ?? 0.5,
      overall: PackingListOverallProgress.fromMap(
        Map<String, dynamic>.from(map['overall'] as Map? ?? const {}),
      ),
      items: (map['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) =>
                PackingListProgressItem.fromMap(Map<String, dynamic>.from(e)),
          )
          .toList(),
      movements: (map['movements'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (e) => MovementProgressItem.fromMap(Map<String, dynamic>.from(e)),
          )
          .toList(),
      warnings: (map['warnings'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => ProgressWarning.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      movementManifests: parsedManifests,
    );
  }

  /// Combines server progress snapshot with unsynced local pending quantity deltas
  /// (e.g. from Outbox / pending local quantity_logs).
  PackingListProgress mergePendingDeltas(Map<String, double> pendingByItemId) {
    if (pendingByItemId.isEmpty) return this;

    final mergedItems = items.map((item) {
      final delta = pendingByItemId[item.id] ?? 0.0;
      if (delta <= 0) return item;
      final newDone = item.doneQuantity + delta;
      final newRem = (item.totalQuantity - newDone).clamp(0.0, double.infinity);
      final newPct = item.totalQuantity > 0
          ? double.parse(((newDone / item.totalQuantity) * 100).toStringAsFixed(2))
          : 0.0;
      final over100 = newPct > 100.0;
      final withinTol = newPct >= (100.0 - tolerancePercent) && !over100;
      final badge = over100
          ? 'Melebihi 100%'
          : (newPct >= 100.0
                ? 'Selesai'
                : (withinTol
                      ? 'Selesai (dalam toleransi)'
                      : (newPct > 0 ? 'Dalam Proses' : 'Belum Dimulai')));
      return item.copyWith(
        doneQuantity: newDone,
        remainingQuantity: newRem,
        percentage: newPct,
        isOver100: over100,
        isWithinTolerance: withinTol,
        statusBadge: badge,
      );
    }).toList();

    final active = mergedItems.where((i) => i.isActive).toList();
    final units = active.map((i) => i.unit.trim().toUpperCase()).toSet();
    PackingListOverallProgress newOverall = overall;
    if (active.isNotEmpty) {
      if (units.length == 1) {
        final sumTotal = active.fold<double>(0, (s, i) => s + i.totalQuantity);
        final sumDone = active.fold<double>(0, (s, i) => s + i.doneQuantity);
        final sumRem = (sumTotal - sumDone).clamp(0.0, double.infinity);
        final pct = sumTotal > 0
            ? double.parse(((sumDone / sumTotal) * 100).toStringAsFixed(2))
            : 0.0;
        final over = pct > 100.0;
        final tol = pct >= (100.0 - tolerancePercent) && !over;
        newOverall = PackingListOverallProgress(
          calculationMode: 'single_unit',
          totalQuantity: sumTotal,
          doneQuantity: sumDone,
          remainingQuantity: sumRem,
          unit: active.first.unit,
          percentage: pct,
          isOver100: over,
          isWithinTolerance: tol,
          statusBadge: over
              ? 'Melebihi 100%'
              : (pct >= 100.0
                    ? 'Selesai'
                    : (tol
                          ? 'Selesai (dalam toleransi)'
                          : (pct > 0 ? 'Dalam Proses' : 'Belum Dimulai'))),
        );
      } else {
        final avg = active.fold<double>(
              0,
              (s, i) => s + (i.percentage > 100 ? 100.0 : i.percentage),
            ) /
            active.length;
        final roundedAvg = double.parse(avg.toStringAsFixed(2));
        final anyOver = active.any((i) => i.isOver100);
        final tol = roundedAvg >= (100.0 - tolerancePercent) && !anyOver;
        newOverall = PackingListOverallProgress(
          calculationMode: 'mixed_unit_average',
          totalQuantity: null,
          doneQuantity: null,
          remainingQuantity: null,
          unit: null,
          percentage: roundedAvg,
          isOver100: anyOver,
          isWithinTolerance: tol,
          statusBadge: anyOver
              ? 'Melebihi 100%'
              : (roundedAvg >= 100.0
                    ? 'Selesai'
                    : (tol
                          ? 'Selesai (dalam toleransi)'
                          : (roundedAvg > 0
                                ? 'Dalam Proses'
                                : 'Belum Dimulai'))),
        );
      }
    }

    return PackingListProgress(
      sessionId: sessionId,
      checkpointId: checkpointId,
      checkpointSequence: checkpointSequence,
      stageLabel: stageLabel,
      cargoType: cargoType,
      tolerancePercent: tolerancePercent,
      overall: newOverall,
      items: mergedItems,
      movements: movements,
      warnings: warnings,
      movementManifests: movementManifests,
    );
  }
}

class MovementManifestItem {
  const MovementManifestItem({
    required this.loadedQuantity,
    required this.dischargedQuantity,
    required this.remainingQuantity,
  });

  final double loadedQuantity;
  final double dischargedQuantity;
  final double remainingQuantity;

  factory MovementManifestItem.fromMap(Map<String, dynamic> map) {
    return MovementManifestItem(
      loadedQuantity: (map['loaded_quantity'] as num?)?.toDouble() ?? 0.0,
      dischargedQuantity:
          (map['discharged_quantity'] as num?)?.toDouble() ?? 0.0,
      remainingQuantity: (map['remaining_quantity'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class PackingListOverallProgress {
  const PackingListOverallProgress({
    required this.calculationMode,
    this.totalQuantity,
    this.doneQuantity,
    this.remainingQuantity,
    this.unit,
    required this.percentage,
    required this.isOver100,
    required this.isWithinTolerance,
    required this.statusBadge,
  });

  final String calculationMode;
  final double? totalQuantity;
  final double? doneQuantity;
  final double? remainingQuantity;
  final String? unit;
  final double percentage;
  final bool isOver100;
  final bool isWithinTolerance;
  final String statusBadge;

  factory PackingListOverallProgress.fromMap(Map<String, dynamic> map) {
    return PackingListOverallProgress(
      calculationMode: map['calculation_mode']?.toString() ?? 'empty',
      totalQuantity: (map['total_quantity'] as num?)?.toDouble(),
      doneQuantity: (map['done_quantity'] as num?)?.toDouble(),
      remainingQuantity: (map['remaining_quantity'] as num?)?.toDouble(),
      unit: map['unit']?.toString(),
      percentage: (map['percentage'] as num?)?.toDouble() ?? 0.0,
      isOver100: map['is_over_100'] == true,
      isWithinTolerance: map['is_within_tolerance'] == true,
      statusBadge: map['status_badge']?.toString() ?? 'Belum Dimulai',
    );
  }
}

class PackingListProgressItem {
  const PackingListProgressItem({
    required this.id,
    required this.lineNo,
    required this.itemName,
    this.marksNumber,
    required this.measureType,
    required this.unit,
    required this.isActive,
    required this.totalQuantity,
    required this.doneQuantity,
    this.inProgressQuantity = 0.0,
    required this.remainingQuantity,
    double? availableQuantity,
    required this.percentage,
    required this.isOver100,
    required this.isWithinTolerance,
    required this.statusBadge,
    required this.exceedsPreviousStep,
    this.previousStepDone,
  }) : availableQuantity = availableQuantity ?? remainingQuantity;

  final String id;
  final int lineNo;
  final String itemName;
  final String? marksNumber;
  final String measureType;
  final String unit;
  final bool isActive;
  final double totalQuantity;
  final double doneQuantity;
  final double inProgressQuantity;
  final double remainingQuantity;
  final double availableQuantity;
  final double percentage;
  final bool isOver100;
  final bool isWithinTolerance;
  final String statusBadge;
  final bool exceedsPreviousStep;
  final double? previousStepDone;

  bool get hasMarksNumber =>
      marksNumber != null && marksNumber!.trim().isNotEmpty;

  String get displayTitle => hasMarksNumber ? marksNumber!.trim() : itemName;

  String? get displaySubtitle =>
      hasMarksNumber && itemName.trim().isNotEmpty ? itemName.trim() : null;

  factory PackingListProgressItem.fromMap(Map<String, dynamic> map) {
    final rawMarks = map['marks_number']?.toString().trim();
    return PackingListProgressItem(
      id: map['id']?.toString() ?? '',
      lineNo: (map['line_no'] as num?)?.toInt() ?? 1,
      itemName: map['item_name']?.toString() ?? '',
      marksNumber: (rawMarks != null && rawMarks.isNotEmpty) ? rawMarks : null,
      measureType: map['measure_type']?.toString() ?? 'COUNT',
      unit: map['unit']?.toString() ?? 'UNIT',
      isActive: map['is_active'] != false,
      totalQuantity: (map['total_quantity'] as num?)?.toDouble() ?? 0.0,
      doneQuantity: (map['done_quantity'] as num?)?.toDouble() ?? 0.0,
      inProgressQuantity:
          (map['in_progress_quantity'] as num?)?.toDouble() ?? 0.0,
      remainingQuantity: (map['remaining_quantity'] as num?)?.toDouble() ?? 0.0,
      availableQuantity: (map['available_quantity'] as num?)?.toDouble(),
      percentage: (map['percentage'] as num?)?.toDouble() ?? 0.0,
      isOver100: map['is_over_100'] == true,
      isWithinTolerance: map['is_within_tolerance'] == true,
      statusBadge: map['status_badge']?.toString() ?? 'Belum Dimulai',
      exceedsPreviousStep: map['exceeds_previous_step'] == true,
      previousStepDone: (map['previous_step_done'] as num?)?.toDouble(),
    );
  }

  PackingListProgressItem copyWith({
    double? doneQuantity,
    double? remainingQuantity,
    double? percentage,
    bool? isOver100,
    bool? isWithinTolerance,
    String? statusBadge,
  }) {
    return PackingListProgressItem(
      id: id,
      lineNo: lineNo,
      itemName: itemName,
      marksNumber: marksNumber,
      measureType: measureType,
      unit: unit,
      isActive: isActive,
      totalQuantity: totalQuantity,
      doneQuantity: doneQuantity ?? this.doneQuantity,
      inProgressQuantity: inProgressQuantity,
      remainingQuantity: remainingQuantity ?? this.remainingQuantity,
      availableQuantity: remainingQuantity != null
          ? (remainingQuantity - inProgressQuantity).clamp(0.0, double.infinity)
          : availableQuantity,
      percentage: percentage ?? this.percentage,
      isOver100: isOver100 ?? this.isOver100,
      isWithinTolerance: isWithinTolerance ?? this.isWithinTolerance,
      statusBadge: statusBadge ?? this.statusBadge,
      exceedsPreviousStep: exceedsPreviousStep,
      previousStepDone: previousStepDone,
    );
  }
}

class MovementProgressItem {
  const MovementProgressItem({
    required this.id,
    required this.movementName,
    required this.movementType,
    required this.status,
    this.parentMovementId,
    this.parentMovementName,
    this.allocatedQuantity,
    required this.allocatedUnit,
    required this.reportedQuantity,
    required this.unit,
    this.progressPercent,
    this.parentAllocatedQuantity,
    this.parentTrucksReportedQuantity,
    this.parentProgressPercent,
    required this.allocationLocked,
  });

  final String id;
  final String movementName;
  final String movementType;
  final String status;
  final String? parentMovementId;
  final String? parentMovementName;
  final double? allocatedQuantity;
  final String allocatedUnit;
  final double reportedQuantity;
  final String unit;
  final double? progressPercent;
  final double? parentAllocatedQuantity;
  final double? parentTrucksReportedQuantity;
  final double? parentProgressPercent;
  final bool allocationLocked;

  factory MovementProgressItem.fromMap(Map<String, dynamic> map) {
    return MovementProgressItem(
      id: map['id']?.toString() ?? '',
      movementName: map['movement_name']?.toString() ?? '',
      movementType: map['movement_type']?.toString() ?? '',
      status: map['status']?.toString() ?? 'in_progress',
      parentMovementId: map['parent_movement_id']?.toString(),
      parentMovementName: map['parent_movement_name']?.toString(),
      allocatedQuantity: (map['allocated_quantity'] as num?)?.toDouble(),
      allocatedUnit: map['allocated_unit']?.toString() ?? 'UNIT',
      reportedQuantity: (map['reported_quantity'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit']?.toString() ?? 'UNIT',
      progressPercent: (map['progress_percent'] as num?)?.toDouble(),
      parentAllocatedQuantity:
          (map['parent_allocated_quantity'] as num?)?.toDouble(),
      parentTrucksReportedQuantity:
          (map['parent_trucks_reported_quantity'] as num?)?.toDouble(),
      parentProgressPercent:
          (map['parent_progress_percent'] as num?)?.toDouble(),
      allocationLocked: map['allocation_locked'] == true,
    );
  }
}

class ProgressWarning {
  const ProgressWarning({
    required this.code,
    required this.message,
    this.itemName,
  });

  final String code;
  final String message;
  final String? itemName;

  factory ProgressWarning.fromMap(Map<String, dynamic> map) {
    return ProgressWarning(
      code: map['code']?.toString() ?? 'warning',
      message: map['message']?.toString() ?? '',
      itemName: map['item_name']?.toString(),
    );
  }
}

class AllocationSummaryItem {
  const AllocationSummaryItem({
    required this.id,
    required this.lineNo,
    required this.itemName,
    this.marksNumber,
    required this.totalQuantity,
    required this.unit,
    required this.measureType,
    this.step2Discharged = 0.0,
    this.step3Loaded = 0.0,
    double? remainingToLoad,
  }) : remainingToLoad = remainingToLoad ?? totalQuantity;

  final String id;
  final int lineNo;
  final String itemName;
  final String? marksNumber;
  final double totalQuantity;
  final String unit;
  final String measureType;
  final double step2Discharged;
  final double step3Loaded;
  final double remainingToLoad;

  bool get hasMarksNumber =>
      marksNumber != null && marksNumber!.trim().isNotEmpty;

  String get displayTitle => hasMarksNumber ? marksNumber!.trim() : itemName;

  String? get displaySubtitle =>
      hasMarksNumber && itemName.trim().isNotEmpty ? itemName.trim() : null;

  factory AllocationSummaryItem.fromMap(Map<String, dynamic> map) {
    final total = (map['total_quantity'] as num?)?.toDouble() ?? 0.0;
    final rawMarks = map['marks_number']?.toString().trim();
    return AllocationSummaryItem(
      id: map['id']?.toString() ?? '',
      lineNo: (map['line_no'] as num?)?.toInt() ?? 1,
      itemName: map['item_name']?.toString() ?? '',
      marksNumber: (rawMarks != null && rawMarks.isNotEmpty) ? rawMarks : null,
      totalQuantity: total,
      unit: map['unit']?.toString() ?? 'UNIT',
      measureType: map['measure_type']?.toString() ?? 'COUNT',
      step2Discharged: (map['step2_discharged'] as num?)?.toDouble() ?? 0.0,
      step3Loaded: (map['step3_loaded'] as num?)?.toDouble() ?? 0.0,
      remainingToLoad:
          (map['remaining_to_load'] as num?)?.toDouble() ?? total,
    );
  }
}

class AllocationSummary {
  const AllocationSummary({
    required this.sessionId,
    required this.cargoType,
    required this.unit,
    required this.isMixedUnit,
    required this.totalPackingList,
    required this.allocatedQuantity,
    required this.remainingUnallocated,
    this.checkpointSequence = 1,
    this.totalRemainingToLoad,
    this.items = const [],
  });

  final String sessionId;
  final String cargoType;
  final String unit;
  final bool isMixedUnit;
  final double totalPackingList;
  final double allocatedQuantity;
  final double remainingUnallocated;
  final int checkpointSequence;
  final double? totalRemainingToLoad;
  final List<AllocationSummaryItem> items;

  factory AllocationSummary.fromMap(Map<String, dynamic> map) {
    final rawItems = map['items'] is List ? (map['items'] as List) : const [];
    return AllocationSummary(
      sessionId: map['session_id']?.toString() ?? '',
      cargoType: map['cargo_type']?.toString() ?? 'COUNT',
      unit: map['unit']?.toString() ?? 'UNIT',
      isMixedUnit: map['is_mixed_unit'] == true,
      totalPackingList: (map['total_packing_list'] as num?)?.toDouble() ?? 0.0,
      allocatedQuantity: (map['allocated_quantity'] as num?)?.toDouble() ?? 0.0,
      remainingUnallocated:
          (map['remaining_unallocated'] as num?)?.toDouble() ?? 0.0,
      checkpointSequence: (map['checkpoint_sequence'] as num?)?.toInt() ?? 1,
      totalRemainingToLoad:
          (map['total_remaining_to_load'] as num?)?.toDouble(),
      items: rawItems
          .whereType<Map>()
          .map((e) => AllocationSummaryItem.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
