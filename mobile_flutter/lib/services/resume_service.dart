import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../models.dart';

class ResumeAnalysis {
  final CandidateProfile updatedProfile;
  final List<String> improvements;
  final List<String> coachingQuestions;
  final String statusMessage;

  const ResumeAnalysis({
    required this.updatedProfile,
    required this.improvements,
    required this.coachingQuestions,
    required this.statusMessage,
  });
}

class ResumeService {
  static const List<String> skillCatalog = [
    // Software & Mobile
    'Flutter', 'Dart', 'Kotlin', 'Java', 'Swift', 'Android', 'iOS',
    'Python', 'JavaScript', 'TypeScript', 'React', 'Next.js', 'Angular',
    'Vue', 'Node.js', 'FastAPI', 'Django', 'Flask', 'Spring Boot', 'Go',
    'Rust', 'C++', 'C#', '.NET', 'HTML', 'CSS', 'REST API', 'GraphQL',
    // Data, Cloud & AI
    'SQL', 'PostgreSQL', 'MySQL', 'MongoDB', 'Redis', 'Firebase',
    'AWS', 'Google Cloud', 'Azure', 'Docker', 'Kubernetes', 'Terraform',
    'CI/CD', 'Git', 'GitHub Actions', 'Linux',
    'Machine Learning', 'Deep Learning', 'NLP', 'TensorFlow', 'PyTorch',
    'Pandas', 'NumPy', 'Power BI', 'Tableau', 'Excel',
    // QA & Testing
    'Playwright', 'Selenium', 'Cypress', 'Pytest', 'Appium', 'Postman',
    'API Testing', 'k6', 'JMeter', 'JIRA', 'Agile',
    // Product, Design & Business
    'Figma', 'UI/UX', 'Product Management', 'SEO', 'Digital Marketing',
    'Analytics', 'Sales', 'CRM', 'Financial Modeling', 'Communication',
    'Project Management',
  ];

  /// Opens native Android file picker for PDF / TXT / MD resume and extracts readable text.
  static Future<({String? fileName, int sizeKb, String? text, String? error})>
      pickAndExtractResume() async {
    try {
      final PlatformFile? file = await FilePicker.pickFile(
        dialogTitle: 'Select your resume (PDF, TXT, or MD)',
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'txt', 'md'],
      );
      if (file == null) {
        return (fileName: null, sizeKb: 0, text: null, error: null);
      }

      final Uint8List bytes = await file.readAsBytes();
      final sizeKb = max(1, (bytes.length / 1024).round());
      final name = file.name;
      final lower = name.toLowerCase();

      String extracted = '';
      if (lower.endsWith('.pdf')) {
        final PdfDocument doc = PdfDocument(inputBytes: bytes);
        try {
          extracted = PdfTextExtractor(doc).extractText().trim();
        } finally {
          doc.dispose();
        }
        if (extracted.isEmpty) {
          return (
            fileName: name,
            sizeKb: sizeKb,
            text: null,
            error:
                'This PDF appears to be a scanned image with no selectable text. Export as a text-based PDF or paste the text below.',
          );
        }
      } else {
        extracted = utf8.decode(bytes, allowMalformed: true).trim();
      }

      if (extracted.length < 20) {
        return (
          fileName: name,
          sizeKb: sizeKb,
          text: null,
          error: 'Could not extract enough text from $name. Try pasting it below.',
        );
      }

      return (fileName: name, sizeKb: sizeKb, text: extracted, error: null);
    } catch (e) {
      return (
        fileName: null,
        sizeKb: 0,
        text: null,
        error: 'Could not read file: $e',
      );
    }
  }

  static ResumeAnalysis analyze({
    required CandidateProfile current,
    required String resumeText,
    String? fileName,
    int? fileSizeKb,
  }) {
    final text = resumeText.trim();
    final lower = text.toLowerCase();

    // Extract verified skills across industries
    final foundSkills = <String>[];
    for (final skill in skillCatalog) {
      final escaped = RegExp.escape(skill.toLowerCase());
      final pattern = RegExp(r'(?<![a-z0-9])' + escaped + r'(?![a-z0-9])');
      if (pattern.hasMatch(lower)) {
        foundSkills.add(skill);
      }
    }

    // Contact extraction (keeps the user's real identity — never invents a fake name)
    final phoneMatch = RegExp(r'(\+?\d[\d\s\-]{8,15}\d)').firstMatch(text);
    final expMatch = RegExp(r'(\d+(?:\.\d+)?)\s*\+?\s*(?:years?|yrs?)').firstMatch(lower);
    final noticeMatch = RegExp(r'notice(?:\s*period)?[:\s]*(\d+)\s*days?').firstMatch(lower);

    final metrics = RegExp(r'\b\d+(?:\.\d+)?%|\b\d+\+\s*\w*').allMatches(lower).length;
    final hasSummary = lower.contains('summary') ||
        lower.contains('objective') ||
        lower.contains('profile') ||
        lower.contains('about');
    final hasExperience = lower.contains('experience') ||
        lower.contains('intern') ||
        lower.contains('engineer') ||
        lower.contains('developer') ||
        lower.contains('analyst') ||
        lower.contains('designer') ||
        lower.contains('manager');
    final hasEducation = lower.contains('education') ||
        lower.contains('b.tech') ||
        lower.contains('b.e') ||
        lower.contains('bachelor') ||
        lower.contains('master') ||
        lower.contains('degree') ||
        lower.contains('university') ||
        lower.contains('college');
    final hasLinks = lower.contains('github.com') ||
        lower.contains('linkedin.com') ||
        lower.contains('portfolio') ||
        lower.contains('behance.net');
    final hasEmail = RegExp(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}').hasMatch(text);

    // Infer target role only if user hasn't explicitly chosen one
    String inferredRole = current.targetRole.trim();
    if (inferredRole.isEmpty) {
      if (foundSkills.contains('Flutter') || foundSkills.contains('Android') || foundSkills.contains('Kotlin')) {
        inferredRole = 'Flutter / Android Developer';
      } else if (foundSkills.contains('Playwright') || foundSkills.contains('Selenium')) {
        inferredRole = 'QA Automation Engineer';
      } else if (foundSkills.contains('React') || foundSkills.contains('JavaScript')) {
        inferredRole = 'Frontend Developer';
      } else if (foundSkills.contains('Machine Learning') || foundSkills.contains('PyTorch')) {
        inferredRole = 'ML / AI Engineer';
      } else if (foundSkills.contains('Figma') || foundSkills.contains('UI/UX')) {
        inferredRole = 'UI/UX Designer';
      } else if (foundSkills.contains('Power BI') || foundSkills.contains('Tableau') || foundSkills.contains('Pandas')) {
        inferredRole = 'Data Analyst';
      } else if (foundSkills.contains('Python') || foundSkills.contains('FastAPI') || foundSkills.contains('Java')) {
        inferredRole = 'Software Engineer';
      }
    }

    final skillsList = foundSkills.isNotEmpty
        ? foundSkills
        : current.skills;

    final skillsPts = text.isEmpty ? 0 : min(35, skillsList.length * 4);
    final impactPts = text.isEmpty ? 0 : min(20, metrics * 6 + (text.length > 350 ? 6 : 2));
    final structurePts = text.isEmpty
        ? 0
        : (hasSummary ? 10 : 0) + (hasExperience ? 10 : 0) + (hasEducation ? 10 : 0);
    final linksPts = text.isEmpty
        ? 0
        : (hasEmail ? 6 : 0) + (phoneMatch != null ? 4 : 0) + (hasLinks ? 5 : 0);
    final ats = text.isEmpty ? 0 : (skillsPts + impactPts + structurePts + linksPts).clamp(15, 100);

    final improvements = <String>[];
    if (text.isEmpty) {
      improvements.add('Upload your PDF/TXT resume or paste your resume text to unlock ATS scoring and tailored matches.');
    } else {
      if (!hasLinks) {
        improvements.add('Add your LinkedIn, GitHub, or portfolio link so recruiters can verify your work immediately.');
      }
      if (metrics < 2) {
        improvements.add('Quantify at least 2 achievements with numbers (e.g., "% faster", "users reached", "revenue/cost impact").');
      }
      if (!hasSummary) {
        improvements.add('Add a crisp 2-line Summary naming your target role, core skills, and strongest outcome.');
      }
      if (skillsList.length < 5) {
        improvements.add('List your concrete tools, languages, or platforms in a dedicated Skills section for ATS matching.');
      }
      if (!hasEducation) {
        improvements.add('Include your Education section (degree, institution, graduation year).');
      }
    }

    final questions = <String>[
      'What is one measurable result you are proudest of in your recent project or role?',
      'Which role title and location do you want JobMate AI to prioritize first?',
      'Are there any skills you are learning right now that you want on your growth roadmap?',
    ];

    final updated = current.copyWith(
      phone: phoneMatch?.group(1)?.trim() ?? current.phone,
      targetRole: inferredRole,
      experienceYears: expMatch != null
          ? (double.tryParse(expMatch.group(1)!) ?? current.experienceYears)
          : current.experienceYears,
      noticePeriodDays: noticeMatch?.group(1) ?? current.noticePeriodDays,
      skills: skillsList,
      resumeFileName: fileName ?? current.resumeFileName,
      resumeFileSizeKb: fileSizeKb ?? current.resumeFileSizeKb,
      resumeText: text,
      atsScore: ats,
      skillsPts: skillsPts,
      impactPts: impactPts,
      structurePts: structurePts,
      linksPts: linksPts,
      updatedAt: DateTime.now().toIso8601String(),
    );

    return ResumeAnalysis(
      updatedProfile: updated,
      improvements: improvements,
      coachingQuestions: questions,
      statusMessage: text.isEmpty
          ? 'Profile updated.'
          : 'ATS $ats/100 · ${skillsList.length} verified skill(s) extracted',
    );
  }
}
