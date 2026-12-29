import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/core/theme/app_icons.dart';
import 'package:gtd_mobile_app/core/theme/app_theme.dart';
import 'package:gtd_mobile_app/features/reports/presentation/screens/report_camera_screen.dart';

Widget _wrapWithApp(Widget widget) {
  return ProviderScope(
    child: MaterialApp(theme: AppTheme.lightTheme, home: widget),
  );
}

void main() {
  group('ReportCameraScreen Widget Tests', () {
    testWidgets(
      'Renders camera screen title, viewfinder guide, and shutter capture button',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithApp(
            const ReportCameraScreen(
              assignmentId: 'asg-001',
              activityId: 'act-001-1',
            ),
          ),
        );

        expect(find.text('Ambil Gambar'), findsOneWidget);
        expect(find.text('Arahkan ke Objek Bukti'), findsOneWidget);
        expect(find.byIcon(AppIcons.camera), findsOneWidget);
      },
    );
  });
}
