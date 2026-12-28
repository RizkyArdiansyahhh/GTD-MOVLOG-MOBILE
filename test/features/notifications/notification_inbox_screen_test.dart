import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gtd_mobile_app/core/network/api_exception.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment.dart';
import 'package:gtd_mobile_app/features/assignments/domain/entities/assignment_activity.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/providers/assignment_providers.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/screens/assignment_detail_screen.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_session.dart';
import 'package:gtd_mobile_app/features/auth/domain/entities/auth_user.dart';
import 'package:gtd_mobile_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:gtd_mobile_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:gtd_mobile_app/features/notifications/domain/entities/app_notification.dart';
import 'package:gtd_mobile_app/features/notifications/domain/repositories/notification_repository.dart';
import 'package:gtd_mobile_app/features/notifications/presentation/providers/notification_providers.dart';
import 'package:gtd_mobile_app/features/notifications/presentation/screens/notification_detail_screen.dart';
import 'package:gtd_mobile_app/features/notifications/presentation/screens/notification_inbox_screen.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this.session);

  final AuthSession session;

  @override
  Future<AuthSession?> restoreSession() async => session;

  @override
  Future<AuthSession> login(
    String email,
    String password, {
    String? deviceName,
  }) async => session;

  @override
  Future<AuthUser> getCurrentUser() async => session.user;

  @override
  Future<void> logout() async {}
}

class _PaginatedFakeNotificationRepository implements NotificationRepository {
  final List<String?> requestedCursors = [];
  final List<bool> requestedUnreadOnly = [];
  final List<String> markedReadIds = [];
  int markAllCalls = 0;

  @override
  Future<NotificationPage> getNotifications({
    String? cursor,
    int limit = 20,
    bool unreadOnly = false,
  }) async {
    requestedCursors.add(cursor);
    requestedUnreadOnly.add(unreadOnly);

    if (unreadOnly) {
      return const NotificationPage(
        unreadCount: 1,
        hasMore: false,
        items: [
          AppNotification(
            id: 'n-1',
            eventCode: 'SESSION_ASSIGNED',
            type: 'session_assigned',
            title: 'Anda ditugaskan pada Tahap 2 (Pelabuhan) untuk sesi TRK-2026-001.',
            assignmentNo: 'TRK-2026-001',
            shippingSessionId: '42',
            checkpointSequence: 2,
            createdAtHuman: '1 menit lalu',
          ),
        ],
      );
    }

    if (cursor == null) {
      return NotificationPage(
        unreadCount: 1,
        nextCursor: 'cursor-page-2',
        hasMore: true,
        items: [
          const AppNotification(
            id: 'n-1',
            eventCode: 'SESSION_ASSIGNED',
            type: 'session_assigned',
            title: 'Anda ditugaskan pada Tahap 2 (Pelabuhan) untuk sesi TRK-2026-001.',
            assignmentNo: 'TRK-2026-001',
            shippingSessionId: '42',
            checkpointSequence: 2,
            createdAtHuman: '1 menit lalu',
          ),
          AppNotification(
            id: 'n-2',
            eventCode: 'SESSION_COMPLETED',
            type: 'session_completed',
            title: 'Sesi TRK-2026-000 telah selesai dan diterima di Site.',
            assignmentNo: 'TRK-2026-000',
            shippingSessionId: '41',
            readAt: DateTime(2026, 12, 27),
            createdAtHuman: '1 hari lalu',
          ),
        ],
      );
    }

    return NotificationPage(
      unreadCount: 1,
      nextCursor: null,
      hasMore: false,
      items: [
        AppNotification(
          id: 'n-3',
          eventCode: 'SESSION_UPDATED',
          type: 'session_updated',
          title: 'Tahap Kapal selesai. Sesi TRK-2026-099 berlanjut ke Pelabuhan.',
          assignmentNo: 'TRK-2026-099',
          shippingSessionId: '40',
          readAt: DateTime(2026, 12, 26),
          createdAtHuman: '2 hari lalu',
        ),
      ],
    );
  }

  @override
  Future<int> getUnreadCount() async => 1;

  @override
  Future<int> markAsRead(String notificationId) async {
    markedReadIds.add(notificationId);
    return 0;
  }

  @override
  Future<int> markAllAsRead() async {
    markAllCalls++;
    return 0;
  }

  @override
  Future<void> registerDevice({
    required String pushId,
    String pushIdType = 'fcm_token',
    required String platform,
    String? deviceName,
  }) async {}

  @override
  Future<void> revokeDevice({required String pushId}) async {}
}

void main() {
  const workerSession = AuthSession(
    token: 'tok-worker',
    tokenType: 'Bearer',
    user: AuthUser(
      id: '10',
      name: 'Budi',
      email: 'budi@gtd.co.id',
      roles: ['field-worker'],
      status: 'active',
    ),
  );

  const customerSession = AuthSession(
    token: 'tok-customer',
    tokenType: 'Bearer',
    user: AuthUser(
      id: '20',
      name: 'Customer PT A',
      email: 'cust@example.com',
      roles: ['customer'],
      status: 'active',
    ),
  );

  const sampleAssignment = Assignment(
    id: '42',
    assignmentNumber: 'TRK-2026-001',
    title: 'Batubara',
    location: 'Pelabuhan Dumai',
    origin: 'MV Nusantara',
    destination: 'Site Balikpapan',
    status: 'in_progress',
    activities: [
      AssignmentActivity(
        id: 'cp-1',
        type: 'unloading',
        title: 'Kapal',
        quantityText: '1,000 MT',
        estimatedTime: '10:00 WIB',
        status: 'completed',
        canReport: true,
        checkpointSequence: 1,
        assignedPicUserIds: ['10'],
      ),
      AssignmentActivity(
        id: 'cp-2',
        type: 'discharge',
        title: 'Pelabuhan',
        quantityText: '1,000 MT',
        estimatedTime: '14:00 WIB',
        status: 'in_progress',
        canReport: true,
        checkpointSequence: 2,
        assignedPicUserIds: ['10'],
      ),
    ],
  );

  group('NotificationInboxScreen & NotificationDetailScreen widget tests', () {
    testWidgets(
      'supports cursor pagination, Semua/Belum dibaca filter, opens memo detail on tap, and navigates via PIC action button',
      (tester) async {
        final repo = _PaginatedFakeNotificationRepository();
        String? navigatedPath;

        final router = GoRouter(
          initialLocation: '/notifications',
          routes: [
            GoRoute(
              path: '/notifications',
              builder: (_, _) => const NotificationInboxScreen(),
              routes: [
                GoRoute(
                  path: ':notificationId',
                  builder: (_, state) => NotificationDetailScreen(
                    notificationId:
                        state.pathParameters['notificationId'] ?? '',
                    initialNotification: state.extra is AppNotification
                        ? state.extra as AppNotification
                        : null,
                  ),
                ),
              ],
            ),
            GoRoute(
              path: '/assignments/:id',
              builder: (_, state) {
                navigatedPath = state.uri.toString();
                return Scaffold(body: Text('DETAIL:${state.uri}'));
              },
            ),
          ],
        );

        final container = ProviderContainer(
          overrides: [
            notificationRepositoryProvider.overrideWithValue(repo),
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepo(workerSession),
            ),
            assignmentDetailProvider('42').overrideWith(
              (ref) async => sampleAssignment,
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(globalAuthProvider.notifier).restoreSession();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        // Page 1 rendered with short heading + body
        expect(find.text('Penugasan Baru'), findsOneWidget);
        expect(
          find.text(
            'Anda ditugaskan pada Tahap 2 (Pelabuhan) untuk sesi TRK-2026-001.',
          ),
          findsOneWidget,
        );
        expect(find.text('Muat lebih banyak'), findsOneWidget);

        // Load page 2 via cursor
        await tester.tap(find.text('Muat lebih banyak'));
        await tester.pumpAndSettle();

        expect(repo.requestedCursors, [null, 'cursor-page-2']);
        expect(find.text('Pembaruan Tahap'), findsOneWidget);

        // No redundant standalone assignmentNo line when already inside body text
        expect(find.text('TRK-2026-001'), findsNothing);

        // Filter Belum dibaca
        await tester.tap(find.text('Belum dibaca'));
        await tester.pumpAndSettle();

        expect(repo.requestedUnreadOnly.last, isTrue);
        expect(find.text('Penugasan Baru'), findsOneWidget);
        expect(find.text('Pengiriman Selesai'), findsNothing);

        // Tap unread notification -> marks read and opens Detail Notifikasi (memo style)
        await tester.tap(
          find.text(
            'Anda ditugaskan pada Tahap 2 (Pelabuhan) untuk sesi TRK-2026-001.',
          ),
        );
        await tester.pumpAndSettle();

        expect(repo.markedReadIds, ['n-1']);
        expect(find.text('Detail Notifikasi'), findsOneWidget);
        expect(find.text('Ringkasan Penugasan'), findsOneWidget);
        expect(find.text('MV Nusantara → Site Balikpapan'), findsOneWidget);
        expect(find.text('Tahap 2 · Pelabuhan'), findsOneWidget);
        expect(find.text('Kerjakan Tahap 2'), findsOneWidget);

        // Tap PIC action CTA -> opens /assignments/42?step=2
        await tester.tap(find.text('Kerjakan Tahap 2'));
        await tester.pumpAndSettle();

        expect(navigatedPath, '/assignments/42?step=2');
      },
    );

    testWidgets(
      'NotificationDetailScreen hides PIC action button for customer role',
      (tester) async {
        const notif = AppNotification(
          id: 'n-cust',
          eventCode: 'SESSION_UPDATED',
          type: 'shipment_stage_updated',
          title: 'Kargo TRK-2026-001 selesai di Kapal, kini di Pelabuhan.',
          assignmentNo: 'TRK-2026-001',
          shippingSessionId: '42',
          checkpointSequence: 2,
          createdAtHuman: '5 menit lalu',
        );

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepo(customerSession),
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(globalAuthProvider.notifier).restoreSession();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: NotificationDetailScreen(
                notificationId: 'n-cust',
                initialNotification: notif,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Detail Notifikasi'), findsOneWidget);
        expect(find.text('Kerjakan Tahap 2'), findsNothing);
        expect(find.text('Buka & Kerjakan Tugas'), findsNothing);
      },
    );

    testWidgets(
      'NotificationDetailScreen shows 403 notice and hides CTA when session access denied',
      (tester) async {
        const notif = AppNotification(
          id: 'n-403',
          eventCode: 'SESSION_ASSIGNED',
          type: 'session_assigned',
          title: 'Anda ditugaskan pada sesi TRK-403.',
          assignmentNo: 'TRK-403',
          shippingSessionId: '403',
        );

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(
              _FakeAuthRepo(workerSession),
            ),
            assignmentDetailProvider('403').overrideWith(
              (ref) => Future<Assignment>.error(
                const ApiException(statusCode: 403, message: 'Forbidden'),
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        await container.read(globalAuthProvider.notifier).restoreSession();

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              home: NotificationDetailScreen(
                notificationId: 'n-403',
                initialNotification: notif,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Anda tidak punya akses ke sesi ini'), findsOneWidget);
        expect(find.text('Buka Penugasan'), findsNothing);
      },
    );

    testWidgets(
      'Tandai semua dibaca icon button calls markAllAsRead and clears badge',
      (tester) async {
        final repo = _PaginatedFakeNotificationRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              notificationRepositoryProvider.overrideWithValue(repo),
              authRepositoryProvider.overrideWithValue(
                _FakeAuthRepo(workerSession),
              ),
            ],
            child: const MaterialApp(home: NotificationInboxScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Tandai semua dibaca'), findsOneWidget);
        await tester.tap(find.byTooltip('Tandai semua dibaca'));
        await tester.pumpAndSettle();

        expect(repo.markAllCalls, 1);
        expect(find.byTooltip('Tandai semua dibaca'), findsNothing);
      },
    );
  });

  group('AssignmentDetailScreen 403/404 deep-link error handling', () {
    testWidgets(
      'shows 403 access denied message with Kembali ke Inbox button',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/assignments/999',
          routes: [
            GoRoute(
              path: '/assignments/:id',
              builder: (_, state) => AssignmentDetailScreen(
                assignmentId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
              path: '/notifications',
              builder: (_, _) => const Scaffold(body: Text('INBOX_SCREEN')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              assignmentDetailProvider('999').overrideWith(
                (ref) => Future<Assignment>.error(
                  const ApiException(
                    statusCode: 403,
                    message: 'Forbidden',
                  ),
                ),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Anda tidak punya akses ke sesi ini'), findsOneWidget);
        expect(find.text('Kembali ke Inbox'), findsOneWidget);

        await tester.tap(find.text('Kembali ke Inbox'));
        await tester.pumpAndSettle();
        expect(find.text('INBOX_SCREEN'), findsOneWidget);
      },
    );

    testWidgets(
      'shows 404 unavailable message with Kembali ke Inbox button',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/assignments/404',
          routes: [
            GoRoute(
              path: '/assignments/:id',
              builder: (_, state) => AssignmentDetailScreen(
                assignmentId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
              path: '/notifications',
              builder: (_, _) => const Scaffold(body: Text('INBOX_SCREEN')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              assignmentDetailProvider('404').overrideWith(
                (ref) => Future<Assignment>.error(
                  const ApiException(
                    statusCode: 404,
                    message: 'Not Found',
                  ),
                ),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sesi tidak tersedia'), findsOneWidget);
        expect(find.text('Kembali ke Inbox'), findsOneWidget);

        await tester.tap(find.text('Kembali ke Inbox'));
        await tester.pumpAndSettle();
        expect(find.text('INBOX_SCREEN'), findsOneWidget);
      },
    );
  });
}
