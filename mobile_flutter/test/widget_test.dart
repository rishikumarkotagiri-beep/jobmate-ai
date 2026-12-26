import 'package:flutter_test/flutter_test.dart';
import 'package:jobmate_ai/main.dart';
import 'package:jobmate_ai/models.dart';
import 'package:jobmate_ai/services/job_service.dart';
import 'package:jobmate_ai/services/resume_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Shows AuthScreen with Sign Up and Sign In when signed out',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const JobMateApp());
    await tester.pumpAndSettle();

    expect(find.text('JobMate AI'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Your Full Name'), findsOneWidget);
  });

  test('ResumeService extracts skills and ATS score without fake names', () {
    const starter = CandidateProfile(
      fullName: 'Rishi Kumar',
      email: 'rishi@example.com',
    );
    final res = ResumeService.analyze(
      current: starter,
      resumeText:
          'Summary: Flutter & Python developer with 2 years experience.\n'
          'Built mobile apps with Dart, Firebase, REST API, and SQL. Improved load time by 35%.\n'
          'Education: B.Tech CS. GitHub: github.com/rishi | rishi@example.com',
    );

    expect(res.updatedProfile.fullName, 'Rishi Kumar');
    expect(res.updatedProfile.skills, containsAll(['Flutter', 'Dart', 'Python', 'Firebase', 'SQL']));
    expect(res.updatedProfile.atsScore, greaterThanOrEqualTo(65));
  });

  test('JobService formats HTML descriptions and builds India/global search links', () {
    final text = JobService.formatHtmlDescription(
      '<h3>Requirements</h3><ul><li>Python &amp; SQL</li><li>REST APIs</li></ul><p>Remote role.</p>',
    );
    expect(text, contains('Requirements'));
    expect(text, contains('• Python & SQL'));
    expect(text, contains('Remote role.'));

    final links = JobService.buildBoardSearchLinks(
      role: 'QA Engineer',
      location: 'India',
    );
    expect(links.length, greaterThanOrEqualTo(6));
    expect(links.any((l) => l.name == 'Naukri'), isTrue);
    expect(links.any((l) => l.name == 'LinkedIn Jobs'), isTrue);
    expect(links.any((l) => l.name == 'Indeed India'), isTrue);
  });
}
