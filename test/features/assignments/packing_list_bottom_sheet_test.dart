import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/assignments/presentation/widgets/packing_list_bottom_sheet.dart';
import 'package:gtd_mobile_app/features/reports/data/repositories/mock_report_repository.dart';
import 'package:gtd_mobile_app/features/reports/domain/entities/packing_list_item.dart';
import 'package:gtd_mobile_app/features/reports/presentation/providers/report_providers.dart';

class _CustomMockReportRepository extends MockReportRepository {
  _CustomMockReportRepository({this.items = const []});

  final List<PackingListItem> items;

  @override
  Future<List<PackingListItem>> getPackingListItems(String sessionId) async {
    return items;
  }
}

void main() {
  group('PackingListBottomSheet Tests', () {
    testWidgets('renders packing list items when repository returns data', (
      tester,
    ) async {
      final mockItems = [
        const PackingListItem(
          id: 'DOC-PL-1',
          label: 'Excavator CAT 320 Main Unit #1 (1 UNIT)',
          rawName: 'Excavator CAT 320 Main Unit #1',
          quantity: 1.0,
          unit: 'UNIT',
        ),
        const PackingListItem(
          id: 'DOC-PL-2',
          label: 'Wire Rope 24mm (500 MTR)',
          rawName: 'Wire Rope 24mm',
          quantity: 500.0,
          unit: 'MTR',
        ),
      ];

      final repo = _CustomMockReportRepository(items: mockItems);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [reportRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    PackingListBottomSheet.show(
                      context,
                      sessionId: 'session-test-123',
                      assignmentNumber: 'ASN-001',
                      stageSequence: 1,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      // Open bottom sheet
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Check header and subtitle
      expect(find.text('Packing List Kargo'), findsOneWidget);
      expect(find.text('Tahap 1 • Sesi ASN-001'), findsOneWidget);

      // Check summary bar
      expect(find.text('DAFTAR BARANG'), findsOneWidget);
      expect(find.text('2 item terdaftar'), findsOneWidget);

      // Check list items
      expect(find.text('Excavator CAT 320 Main Unit #1'), findsOneWidget);
      expect(find.text('1 UNIT'), findsOneWidget);
      expect(find.text('Wire Rope 24mm'), findsOneWidget);
      expect(find.text('500 MTR'), findsOneWidget);
    });

    testWidgets(
      'renders fallback to primary session cargo when list is empty',
      (tester) async {
        final repo = _CustomMockReportRepository(items: const []);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [reportRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      PackingListBottomSheet.show(
                        context,
                        sessionId: 'session-test-456',
                        assignmentNumber: 'ASN-002',
                        cargoName: 'Batubara Curah',
                        totalQuantity: 50000.0,
                        unit: 'MT',
                        stageSequence: 2,
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        );

        // Open bottom sheet
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Check fallback cargo is displayed
        expect(find.text('Packing List Kargo'), findsOneWidget);
        expect(find.text('Batubara Curah'), findsOneWidget);
        expect(find.text('50000 MT'), findsOneWidget);
        expect(find.text('1 item terdaftar'), findsOneWidget);
      },
    );
  });
}
