import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/pbm_trip_entity.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/pbm_trip_manager_widget.dart';

class _FakePbmReportRepo extends MockReportRepository {
  List<PbmTripEntity> _trips = [];

  @override
  Future<PbmTripsOverviewEntity> getPbmTrips({
    required String sessionId,
    required String checkpointId,
  }) async {
    return PbmTripsOverviewEntity(ciqpCleared: true, trips: _trips);
  }

  @override
  Future<PbmTripEntity> createPbmTrip({
    required String sessionId,
    required String checkpointId,
    String? clientEventId,
    String? notes,
  }) async {
    final trip = PbmTripEntity.fromJson({
      'id': '01ma7hr8sbwjfw0svvqk9eq59z',
      'session_checkpoint_id': checkpointId,
      'trip_no': 1,
      'status': 'in_progress',
      'departed_at': null,
      'departed_lat': null,
      'departed_lng': null,
      'departed_by': null,
      'departed_by_name': null,
      'arrived_at': null,
      'arrived_lat': null,
      'arrived_lng': null,
      'arrived_by': null,
      'arrived_by_name': null,
      'onboard_at': null,
      'onboard_lat': null,
      'onboard_lng': null,
      'onboard_by': null,
      'onboard_by_name': null,
      'notes': null,
      'void_reason': null,
      'voided_by': null,
      'voided_by_name': null,
      'voided_at': null,
      'created_at': '2026-12-19T16:21:55.000000Z',
    });
    _trips = [trip];
    return trip;
  }
}

void main() {
  testWidgets('PbmTripManagerWidget creates and renders Perjalanan #1', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reportRepositoryProvider.overrideWithValue(_FakePbmReportRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: PbmTripManagerWidget(sessionId: 's1', checkpointId: 'c1'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Perjalanan Baru'), findsOneWidget);
    await tester.tap(find.text('Perjalanan Baru'));
    await tester.pumpAndSettle();

    expect(find.text('Perjalanan #1'), findsOneWidget);
    expect(find.text('1. PBM ke Anchorage Point'), findsOneWidget);
  });
}
