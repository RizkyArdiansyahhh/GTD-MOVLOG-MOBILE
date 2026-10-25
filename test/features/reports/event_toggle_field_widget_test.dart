import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/presentation/widgets/event_toggle_field_widget.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  group('EventToggleFieldWidget Tests', () {
    testWidgets('Renders label, toggle switch, and reacts to tap with valid device GPS', (
      WidgetTester tester,
    ) async {
      Map<String, dynamic>? emittedValue;

      await tester.pumpWidget(
        _wrap(
          EventToggleFieldWidget(
            fieldKey: 'berthing_confirmed',
            label: 'Konfirmasi Sandar Dermaga',
            currentLatitude: -1.2655,
            currentLongitude: 116.8312,
            onChanged: (val) {
              emittedValue = val;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Sandar Dermaga'), findsOneWidget);
      expect(find.text('Belum dikonfirmasi'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);

      // Toggle the switch with GPS present
      final switchFinder = find.byType(Switch);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(find.text('Terkonfirmasi dengan GPS'), findsOneWidget);
      expect(emittedValue, isNotNull);
      expect(emittedValue!['checked'], isTrue);
      expect(emittedValue!['status'], 'confirmed');
      expect(emittedValue!['latitude'], -1.2655);
      expect(emittedValue!['longitude'], 116.8312);
      expect(emittedValue!['event_at'], isNotNull);

      // GPS Badge should now be visible
      expect(find.textContaining('GPS: -1.2655, 116.8312'), findsOneWidget);
    });

    testWidgets('Toggling without device GPS fails to confirm and remains pending', (
      WidgetTester tester,
    ) async {
      Map<String, dynamic>? emittedValue;

      await tester.pumpWidget(
        _wrap(
          EventToggleFieldWidget(
            fieldKey: 'cast_off_confirmed',
            label: 'Konfirmasi Tolak Dermaga',
            currentLatitude: null,
            currentLongitude: null,
            onChanged: (val) {
              emittedValue = val;
            },
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Konfirmasi Tolak Dermaga'), findsOneWidget);
      expect(find.text('Belum dikonfirmasi'), findsOneWidget);

      // Toggle the switch without GPS available
      final switchFinder = find.byType(Switch);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      // Must NOT confirm, status must be pending_gps and checked false
      expect(find.text('GPS tidak tersedia (Pending)'), findsOneWidget);
      expect(find.textContaining('Lokasi GPS wajib aktif untuk konfirmasi event'), findsOneWidget);
      expect(emittedValue, isNotNull);
      expect(emittedValue!['checked'], isFalse);
      expect(emittedValue!['status'], 'pending_gps');
      expect(emittedValue!['latitude'], isNull);
      expect(emittedValue!['longitude'], isNull);
      expect(emittedValue!['event_at'], isNull);
    });

    testWidgets('Renders pre-checked state with initial JSON string value containing GPS', (
      WidgetTester tester,
    ) async {
      const initialJson =
          '{"checked":true,"status":"confirmed","latitude":-1.2655,"longitude":116.8312,"event_at":"2026-09-15T08:00:00Z"}';

      await tester.pumpWidget(
        _wrap(
          EventToggleFieldWidget(
            fieldKey: 'berthing_confirmed',
            label: 'Konfirmasi Sandar Dermaga',
            initialValue: initialJson,
            onChanged: (_) {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Terkonfirmasi dengan GPS'), findsOneWidget);
      expect(find.textContaining('GPS: -1.2655, 116.8312'), findsOneWidget);
    });
  });
}
