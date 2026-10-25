import 'package:flutter_test/flutter_test.dart';
import 'package:gtd_mobile_app/main.dart';

void main() {
  testWidgets('App initialization smoke test', (WidgetTester tester) async {
    // Build root app and trigger initial frame.
    await tester.pumpWidget(const GTDLogisticsApp());
    await tester.pump();

    // Verify initial splash screen renders Global Trans Djaya title
    expect(find.text('Global Trans Djaya'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
