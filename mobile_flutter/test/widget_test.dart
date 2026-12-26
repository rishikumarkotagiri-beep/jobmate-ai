import 'package:flutter_test/flutter_test.dart';
import 'package:jobmate_ai/main.dart';

void main() {
  testWidgets('JobMate AI renders KPIs and navigates tabs', (tester) async {
    await tester.pumpWidget(const JobMateApp());
    expect(find.text('JobMate AI'), findsOneWidget);
    expect(find.text('ATS Readiness'), findsOneWidget);
    expect(find.text('81/100'), findsOneWidget);

    await tester.tap(find.text('Jobs'));
    await tester.pumpAndSettle();
    expect(find.text('QA Automation Engineer'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Blocked: Suspicious'), 400);
    expect(find.text('Blocked: Suspicious'), findsOneWidget);
  });
}
