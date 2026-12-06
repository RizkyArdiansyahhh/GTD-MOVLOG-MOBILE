@Tags(['live_e2e'])
library;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/database/app_database.dart';
import 'package:gtd_mobile_app/core/network/api_client.dart';
import 'package:gtd_mobile_app/features/assignments/data/repositories/offline_assignment_repository.dart';
import 'package:gtd_mobile_app/features/auth/data/datasources/secure_token_storage.dart';
import 'package:gtd_mobile_app/features/auth/data/repositories/offline_auth_repository.dart';
import 'package:gtd_mobile_app/features/dashboard/data/repositories/offline_dashboard_repository.dart';
import 'package:gtd_mobile_app/features/profile/data/repositories/offline_profile_repository.dart';

void main() {
  const liveBaseUrl = String.fromEnvironment(
    'LIVE_API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8080/api/v1',
  );
  const testEmail = 'fieldworker@lms.local';
  const testPassword = 'Admin@1234';

  late AppDatabase db;
  late ApiClient liveApiClient;
  late InMemorySecureTokenStorage storage;
  late OfflineAuthRepository authRepo;
  late OfflineProfileRepository profileRepo;
  late OfflineDashboardRepository dashboardRepo;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    storage = InMemorySecureTokenStorage();
    liveApiClient = ApiClient(baseUrl: liveBaseUrl);
    authRepo = OfflineAuthRepository(
      apiClient: liveApiClient,
      storage: storage,
    );
    profileRepo = OfflineProfileRepository(
      apiClient: liveApiClient,
      storage: storage,
    );
    final assignmentRepo = OfflineAssignmentRepository(
      db,
      apiClient: liveApiClient,
    );
    dashboardRepo = OfflineDashboardRepository(
      db: db,
      apiClient: liveApiClient,
      assignmentRepository: assignmentRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('Live Docker Laravel Backend Integration: Dashboard & Profile', () {
    test(
      'Full End-to-End Live Sanctum Auth -> Live Profile Pull -> Live Dashboard Metrics -> Offline Fallback',
      () async {
        // 1. Authenticate with real Laravel Sanctum API
        final session = await authRepo.login(testEmail, testPassword);

        expect(session.token, isNotEmpty);
        expect(session.user.email, equals(testEmail));
        liveApiClient.setAuthToken(session.token);

        // 2. Fetch live profile via GET /api/v1/auth/me
        final liveProfile = await profileRepo.getProfile();

        expect(liveProfile.email, equals(testEmail));
        expect(liveProfile.fullName, equals('Budi Santoso'));
        expect(liveProfile.phone, equals('+62 812 3456 7890'));
        expect(liveProfile.role, equals('Field Worker'));
        expect(liveProfile.status, equals('active'));

        // Verify profile was cached in SecureTokenStorage
        final cachedUser = await storage.readUser();
        expect(cachedUser, isNotNull);
        expect(cachedUser!.name, equals('Budi Santoso'));

        // 3. Fetch live dashboard metrics via OfflineDashboardRepository
        final liveSummary = await dashboardRepo.getDashboardSummary();

        // Verify summary metrics derived from real sessions in Drift
        expect(liveSummary.totalShipments, greaterThanOrEqualTo(1));
        expect(
          liveSummary.assignedDeliveriesCount,
          equals(liveSummary.totalShipments),
        );

        // 4. Fetch live recent activities
        final recentActivities = await dashboardRepo.getRecentActivities();
        expect(recentActivities, isNotEmpty);
        expect(recentActivities.first.waybillNumber, isNotEmpty);
        expect(recentActivities.first.status, isNotEmpty);

        // 5. Test Offline Resilience: Sever network connection
        final offlineApiClient = ApiClient(
          baseUrl: 'http://127.0.0.1:59999/api/v1',
          initialToken: session.token,
        );
        final offlineProfileRepo = OfflineProfileRepository(
          apiClient: offlineApiClient,
          storage: storage,
        );
        final offlineDashboardRepo = OfflineDashboardRepository(
          db: db,
          apiClient: offlineApiClient,
          assignmentRepository: OfflineAssignmentRepository(
            db,
            apiClient: offlineApiClient,
          ),
        );

        // Profile offline fallback to SecureTokenStorage
        final cachedProfile = await offlineProfileRepo.getProfile();
        expect(cachedProfile.email, equals(testEmail));
        expect(cachedProfile.fullName, equals('Budi Santoso'));

        // Dashboard offline fallback to Drift SQLite cache
        final cachedSummary = await offlineDashboardRepo.getDashboardSummary();
        expect(
          cachedSummary.totalShipments,
          equals(liveSummary.totalShipments),
        );
        expect(
          cachedSummary.inTransitCount,
          equals(liveSummary.inTransitCount),
        );

        final cachedActivities = await offlineDashboardRepo
            .getRecentActivities();
        expect(cachedActivities.length, equals(recentActivities.length));
        expect(
          cachedActivities.first.waybillNumber,
          equals(recentActivities.first.waybillNumber),
        );
      },
    );
  });
}
