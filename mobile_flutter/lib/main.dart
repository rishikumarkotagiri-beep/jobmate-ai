import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const JobMateApp());
}

class Palette {
  static const bg = Color(0xFFF6F5F0);
  static const surface = Color(0xFFFFFFFF);
  static const muted = Color(0xFFEFEDE6);
  static const ink = Color(0xFF13201B);
  static const inkSecondary = Color(0xFF4E5D56);
  static const inkMuted = Color(0xFF707E77);
  static const border = Color(0xFFE4E1D8);
  static const primary = Color(0xFF0D6A56);
  static const primarySoft = Color(0xFFE6F2EE);
  static const amber = Color(0xFFB86F09);
  static const amberSoft = Color(0xFFFDF2E1);
  static const danger = Color(0xFFB53A30);
  static const dangerSoft = Color(0xFFFBEAE8);
  static const info = Color(0xFF1C5F8A);
  static const infoSoft = Color(0xFFE8F2F9);
}

class JobListing {
  final String id;
  final String title;
  final String company;
  final String companyType;
  final String location;
  final bool remote;
  final double salMin;
  final double salMax;
  final String salaryLabel;
  final double expMin;
  final double expMax;
  final String source;
  final bool apiSupported;
  final List<String> requiredSkills;
  final List<String> niceToHave;
  final int growthRating;
  final String description;
  final List<String> questions;
  final List<String> suspiciousSignals;

  const JobListing({
    required this.id,
    required this.title,
    required this.company,
    required this.companyType,
    required this.location,
    required this.remote,
    required this.salMin,
    required this.salMax,
    required this.salaryLabel,
    required this.expMin,
    required this.expMax,
    required this.source,
    required this.apiSupported,
    required this.requiredSkills,
    required this.niceToHave,
    required this.growthRating,
    required this.description,
    required this.questions,
    this.suspiciousSignals = const [],
  });

  bool get isSuspicious => suspiciousSignals.isNotEmpty;
}

class ScoredJob {
  final JobListing job;
  final int total;
  final int skillsPts;
  final int expPts;
  final int salPts;
  final int locPts;
  final int growthPts;
  final List<String> matched;
  final List<String> missingReq;
  final String eligibility;

  const ScoredJob({
    required this.job,
    required this.total,
    required this.skillsPts,
    required this.expPts,
    required this.salPts,
    required this.locPts,
    required this.growthPts,
    required this.matched,
    required this.missingReq,
    required this.eligibility,
  });
}

class TrackedApplication {
  final String id;
  final String jobId;
  final String title;
  final String company;
  final int matchScore;
  final String salaryLabel;
  String status;
  String? confirmationId;
  String note;

  TrackedApplication({
    required this.id,
    required this.jobId,
    required this.title,
    required this.company,
    required this.matchScore,
    required this.salaryLabel,
    required this.status,
    this.confirmationId,
    required this.note,
  });
}

class ChatMsg {
  final bool isUser;
  final String text;
  const ChatMsg(this.isUser, this.text);
}

const kSkillCatalog = <String>[
  'Playwright',
  'Selenium',
  'Python',
  'Pytest',
  'API Testing',
  'Postman',
  'SQL',
  'CI/CD',
  'Git',
  'JIRA',
  'Docker',
  'Kubernetes',
  'k6',
  'JMeter',
  'TypeScript',
  'React',
  'Java',
  'Grafana',
  'Allure',
];

const kDemoJobs = <JobListing>[
  JobListing(
    id: 'job-qa-auto-01',
    title: 'QA Automation Engineer',
    company: 'KitePay Technologies',
    companyType: 'Product company',
    location: 'Bengaluru / Hybrid',
    remote: true,
    salMin: 13.0,
    salMax: 15.5,
    salaryLabel: '₹14 LPA (est.)',
    expMin: 1.5,
    expMax: 4.0,
    source: 'Authorized Career Feed',
    apiSupported: true,
    requiredSkills: [
      'Playwright',
      'Python',
      'Pytest',
      'API Testing',
      'CI/CD',
      'SQL',
      'Git',
    ],
    niceToHave: ['Docker', 'k6', 'Allure'],
    growthRating: 92,
    description:
        'Own end-to-end UI and API quality for our payments checkout platform using Playwright, Pytest, CI/CD, and SQL checks.',
    questions: [
      'How many years of Playwright or Selenium experience do you have?',
      'What is your notice period in days?',
      'Are you authorized to work in India?',
    ],
  ),
  JobListing(
    id: 'job-perf-05',
    title: 'Quality Engineer — API & Perf',
    company: 'PulseGrid Health',
    companyType: 'Product company',
    location: 'Remote (India)',
    remote: true,
    salMin: 14.0,
    salMax: 17.0,
    salaryLabel: '₹15.5 LPA (est.)',
    expMin: 2.0,
    expMax: 4.0,
    source: 'Authorized Career Feed',
    apiSupported: true,
    requiredSkills: ['API Testing', 'Python', 'SQL', 'CI/CD', 'Postman'],
    niceToHave: ['k6', 'JMeter', 'Grafana', 'Docker'],
    growthRating: 90,
    description:
        'Safeguard high-throughput healthcare APIs by pairing Python/Pytest checks with load benchmarks and observability dashboards.',
    questions: [
      'What is your notice period in days?',
      'Are you authorized to work in India?',
    ],
  ),
  JobListing(
    id: 'job-py-qa-03',
    title: 'Python Automation QA',
    company: 'Northstar Enterprise',
    companyType: 'Enterprise software',
    location: 'Hyderabad / Remote',
    remote: true,
    salMin: 12.0,
    salMax: 14.5,
    salaryLabel: '₹13 LPA (est.)',
    expMin: 1.5,
    expMax: 3.5,
    source: 'Partner ATS API',
    apiSupported: true,
    requiredSkills: ['Python', 'Pytest', 'API Testing', 'Postman', 'SQL', 'JIRA'],
    niceToHave: ['Docker'],
    growthRating: 84,
    description:
        'Automate backend microservices testing using Python/Pytest, Postman collections, and SQL validation scripts.',
    questions: ['What is your notice period in days?'],
  ),
  JobListing(
    id: 'job-sdet-02',
    title: 'SDET Engineer',
    company: 'Veridian Cloud',
    companyType: 'Technology company',
    location: 'Remote (India)',
    remote: true,
    salMin: 15.0,
    salMax: 18.0,
    salaryLabel: '₹16 LPA (est.)',
    expMin: 2.0,
    expMax: 4.0,
    source: 'Partner ATS API',
    apiSupported: true,
    requiredSkills: [
      'Python',
      'Playwright',
      'Selenium',
      'API Testing',
      'CI/CD',
      'Git',
      'Docker',
    ],
    niceToHave: ['Kubernetes', 'TypeScript'],
    growthRating: 95,
    description:
        'Build automated contract, API, and browser tests across multi-tenant SaaS services in our core developer productivity team.',
    questions: [
      'What is your expected CTC?',
      'Have you built production Kubernetes operator tests before?',
    ],
  ),
  JobListing(
    id: 'job-ste-04',
    title: 'Software Test Engineer',
    company: 'Meridian Global Services',
    companyType: 'Global services',
    location: 'Pune / Hybrid',
    remote: false,
    salMin: 10.5,
    salMax: 13.0,
    salaryLabel: '₹12 LPA (est.)',
    expMin: 1.0,
    expMax: 3.0,
    source: 'External Portal (Manual Review)',
    apiSupported: false,
    requiredSkills: ['Selenium', 'Postman', 'SQL', 'JIRA', 'Git'],
    niceToHave: ['Java'],
    growthRating: 72,
    description:
        'Execute functional, regression, and Selenium WebDriver automation cycles for enterprise banking portals.',
    questions: ['Are you open to hybrid work in Pune?'],
  ),
  JobListing(
    id: 'job-scam-08',
    title: 'Urgent WFH QA — Pay ₹2,500 Deposit',
    company: 'QuickCash Staffing Pvt Ltd',
    companyType: 'Unverified agency',
    location: 'Remote',
    remote: true,
    salMin: 18.0,
    salMax: 24.0,
    salaryLabel: '₹21 LPA (unverified)',
    expMin: 0.0,
    expMax: 5.0,
    source: 'Unverified Aggregator',
    apiSupported: false,
    requiredSkills: ['Selenium', 'SQL'],
    niceToHave: [],
    growthRating: 20,
    description:
        'Guaranteed joining with no interview. Transfer refundable registration deposit of ₹2,500 via Telegram to unlock laptop dispatch.',
    questions: ['Share WhatsApp number and deposit receipt.'],
    suspiciousSignals: [
      'Requests refundable registration deposit',
      'Promises guaranteed offer without interview',
      'Routes candidates to Telegram/WhatsApp',
    ],
  ),
];

class JobMateApp extends StatelessWidget {
  const JobMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: Palette.primary,
      primary: Palette.primary,
      surface: Palette.surface,
      error: Palette.danger,
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'JobMate AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: Palette.bg,
        cardTheme: CardThemeData(
          color: Palette.surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Palette.border),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Palette.surface,
          surfaceTintColor: Colors.transparent,
          foregroundColor: Palette.ink,
          elevation: 0,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Palette.surface,
          indicatorColor: Palette.primarySoft,
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? Palette.primary
                  : Palette.inkMuted,
            ),
          ),
        ),
      ),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  // Profile state (Agent 1)
  final TextEditingController _roleCtrl = TextEditingController(
    text: 'QA Engineer',
  );
  final TextEditingController _salMinCtrl = TextEditingController(text: '12');
  final TextEditingController _salMaxCtrl = TextEditingController(text: '16');
  final TextEditingController _resumeCtrl = TextEditingController(
    text:
        'Aarav Sharma | QA Engineer | Bengaluru, India | aarav.sharma@example.com\n'
        'Summary: QA Engineer with 2 years of experience in UI, API, and regression automation '
        'using Playwright, Selenium, Python, Pytest, Postman, SQL, Git, JIRA, and CI/CD.\n'
        'Experience: Built 180+ Playwright & Pytest end-to-end tests, reduced regression cycles by 42%, '
        'validated REST APIs via Postman and SQL checks.\n'
        'Education: B.Tech in Computer Science (2024) | Notice Period: 30 days | Remote or India.',
  );

  int _atsScore = 81;
  List<String> _skills = [
    'Selenium',
    'Playwright',
    'Python',
    'Pytest',
    'API Testing',
    'Postman',
    'SQL',
    'CI/CD',
    'Git',
    'JIRA',
  ];

  // Filter & Auto-Apply policy (Agents 2, 3, 5)
  double _minJobFilter = 0;
  String _policyMode = 'approval';
  double _autoThreshold = 85;
  int _dailyCap = 5;
  bool _blockScams = true;
  bool _holdMissing = true;
  List<String> _batchLog = [];

  // Copilot (Unified AI)
  final TextEditingController _chatCtrl = TextEditingController();
  final List<ChatMsg> _messages = [
    const ChatMsg(
      false,
      "Hi Aarav — I'm JobMate AI. I analyzed your QA Engineer profile (ATS 81/100), dropped 1 duplicate listing, and blocked QuickCash Staffing's ₹2,500 deposit scam. Ask me how to improve your resume, pick eligible roles, or win a stronger ₹ LPA offer.",
    ),
  ];

  // Interview Coach (Agent 6)
  final TextEditingController _ivCtrl = TextEditingController();
  int? _ivScore;
  String? _ivFeedback;

  // Tracker & Follow-ups (Agent 8)
  final List<TrackedApplication> _apps = [
    TrackedApplication(
      id: 'app-1',
      jobId: 'job-py-qa-03',
      title: 'Python Automation QA',
      company: 'Northstar Enterprise',
      matchScore: 94,
      salaryLabel: '₹13 LPA (est.)',
      status: 'Interview',
      confirmationId: 'JBM-DEMO-9041',
      note: 'Technical round scheduled — practice in Intel tab.',
    ),
    TrackedApplication(
      id: 'app-2',
      jobId: 'job-ste-04',
      title: 'Software Test Engineer',
      company: 'Meridian Global Services',
      matchScore: 90,
      salaryLabel: '₹12 LPA (est.)',
      status: 'Needs Approval',
      note: 'Held: external portal requires manual review.',
    ),
  ];

  final List<String> _followups = [];
  final List<String> _activity = [
    'Agent 1 · Resume analyzed (ATS 81/100, 10 skills)',
    'Agent 2 · 1 duplicate dropped · 1 scam flagged',
    'Agent 3 · Ranked KitePay #1 (95%)',
  ];

  @override
  void dispose() {
    _roleCtrl.dispose();
    _salMinCtrl.dispose();
    _salMaxCtrl.dispose();
    _resumeCtrl.dispose();
    _chatCtrl.dispose();
    _ivCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontSize: 13)),
        backgroundColor: Palette.ink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _log(String entry) {
    setState(() {
      _activity.insert(0, entry);
      if (_activity.length > 20) _activity.removeLast();
    });
  }

  List<ScoredJob> _computeRankedJobs() {
    final candLower = {for (final s in _skills) s.toLowerCase()};
    final cMin = double.tryParse(_salMinCtrl.text) ?? 12;
    final cMax = double.tryParse(_salMaxCtrl.text) ?? 16;

    final list = kDemoJobs.map((job) {
      final matchedReq = job.requiredSkills
          .where((s) => candLower.contains(s.toLowerCase()))
          .toList();
      final missingReq = job.requiredSkills
          .where((s) => !candLower.contains(s.toLowerCase()))
          .toList();
      final matchedNice = job.niceToHave
          .where((s) => candLower.contains(s.toLowerCase()))
          .toList();

      final reqRatio = job.requiredSkills.isEmpty
          ? 1.0
          : matchedReq.length / job.requiredSkills.length;
      final niceBonus = job.niceToHave.isEmpty
          ? 0.0
          : min(1.0, matchedNice.length / job.niceToHave.length);
      final skillsPts = (45 * min(1.0, reqRatio * 0.92 + niceBonus * 0.15))
          .round();
      final expPts = (2.0 >= job.expMin && 2.0 <= job.expMax) ? 20 : 12;
      final salPts = (job.salMax >= cMin && job.salMin <= cMax) ? 15 : 9;
      final locPts = job.remote ? 10 : 7;
      final growthPts = ((job.growthRating / 100.0) * 10).round();

      var total = (skillsPts + expPts + salPts + locPts + growthPts).clamp(
        0,
        100,
      );
      if (job.isSuspicious) total = min(total, 18);

      final elig = job.isSuspicious
          ? 'Blocked (Suspicious)'
          : total >= 85
          ? 'Strong Match'
          : total >= 70
          ? 'Eligible — Review'
          : 'Stretch Role';

      return ScoredJob(
        job: job,
        total: total,
        skillsPts: skillsPts,
        expPts: expPts,
        salPts: salPts,
        locPts: locPts,
        growthPts: growthPts,
        matched: [...matchedReq, ...matchedNice],
        missingReq: missingReq,
        eligibility: elig,
      );
    }).toList();

    list.sort((a, b) {
      if (a.job.isSuspicious != b.job.isSuspicious) {
        return a.job.isSuspicious ? 1 : -1;
      }
      return b.total.compareTo(a.total);
    });
    return list;
  }

  int get _appliedToday => _apps
      .where((a) => a.confirmationId != null && a.id != 'app-1')
      .length;

  void _analyzeResume() {
    final lower = _resumeCtrl.text.toLowerCase();
    final found = kSkillCatalog
        .where((s) => lower.contains(s.toLowerCase()))
        .toList();
    final hasLinks = lower.contains('github') || lower.contains('linkedin');
    final hasMetrics = RegExp(r'\d+%|\d+\+').hasMatch(lower);
    final newSkills = found.isNotEmpty ? found : _skills;
    final score =
        (35 + min(35, newSkills.length * 3) + (hasMetrics ? 15 : 4) + (hasLinks ? 15 : 0))
            .clamp(30, 100)
            .toInt();

    setState(() {
      _skills = newSkills;
      _atsScore = score;
    });
    _log(
      'Agent 1 · Resume re-scored: ATS $score/100 · ${newSkills.length} verified skills',
    );
    _toast('ATS $score/100 · ${newSkills.length} skills extracted');
  }

  String _copilotReply(String q) {
    final l = q.toLowerCase();
    final ranked = _computeRankedJobs();
    final top = ranked.where((r) => !r.job.isSuspicious).take(3).toList();
    if (l.contains('resume') || l.contains('ats') || l.contains('improve')) {
      return 'Your ATS score is $_atsScore/100 with ${_skills.length} verified skills.\n\n'
          '1. Add a GitHub Playwright/Pytest CI repo link.\n'
          '2. Quantify 2+ more outcomes (% faster, flake rate drop).\n'
          '3. Build proof in Docker & k6 before adding them (never fabricate).\n\n'
          'Question: What was the highest-impact bug or bottleneck you caught last quarter?';
    }
    if (l.contains('job') || l.contains('apply') || l.contains('eligible')) {
      final bullets = top
          .map((r) => '• ${r.job.title} @ ${r.job.company} (${r.total}%)')
          .join('\n');
      return 'Top eligible matches (mode: $_policyMode, threshold: ${_autoThreshold.round()}%):\n$bullets\n\n'
          'QuickCash Staffing is blocked for requesting a ₹2,500 deposit.';
    }
    if (l.contains('offer') || l.contains('salary') || l.contains('lpa')) {
      return 'Your target (₹${_salMinCtrl.text}–${_salMaxCtrl.text} LPA) aligns with product-company SDET bands (demo median ₹14 LPA, top quartile ₹18 LPA).\n\n'
          'Line up 2+ product-company interviews together and lead with measurable regression wins.';
    }
    if (l.contains('interview') || l.contains('mock')) {
      return 'Focus on flaky test elimination in CI/CD, API validation beyond HTTP 200 (schema, SQL, auth), and one STAR story with metrics. Try the Intel tab to score a draft answer!';
    }
    return "I'm JobMate AI (on-device demo engine). Ask me to improve your resume, rank eligible jobs, check auto-apply rules, practice interviews, or plan your ₹ LPA offer strategy.";
  }

  void _sendChat(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    setState(() {
      _messages.add(ChatMsg(true, clean));
      _messages.add(ChatMsg(false, _copilotReply(clean)));
      _chatCtrl.clear();
    });
    _log('Copilot · Guided user on "$clean"');
  }

  String _genReceipt() {
    const chars = 'ABCDEF0123456789';
    final rand = Random();
    final code = List.generate(6, (_) => chars[rand.nextInt(chars.length)])
        .join();
    return 'JBM-DEMO-$code';
  }

  void _submitJob(ScoredJob sj, {bool approved = false}) {
    final job = sj.job;
    if (_blockScams && job.isSuspicious) {
      _log('Agent 5 · BLOCKED ${job.company} (deposit scam)');
      _toast('Blocked: suspicious deposit request detected.');
      return;
    }
    final existingIdx = _apps.indexWhere((a) => a.jobId == job.id);
    if (existingIdx != -1 && _apps[existingIdx].confirmationId != null) {
      _toast(
        'Duplicate prevented (${_apps[existingIdx].confirmationId})',
      );
      return;
    }
    if (_appliedToday >= _dailyCap) {
      _toast('Daily cap ($_dailyCap/day) reached — queued for tomorrow.');
      return;
    }
    final needsAnswer = job.questions.any(
      (q) =>
          q.toLowerCase().contains('kubernetes') ||
          q.toLowerCase().contains('pune'),
    );
    if (!approved && needsAnswer && _holdMissing) {
      _toast('Held for your truthful answer to screening questions.');
      _openKitSheet(sj);
      return;
    }
    if (!approved && _policyMode == 'approval') {
      _openKitSheet(sj);
      return;
    }

    final receipt = _genReceipt();
    setState(() {
      if (existingIdx != -1) {
        _apps[existingIdx].status = 'Applied';
        _apps[existingIdx].confirmationId = receipt;
        _apps[existingIdx].note = 'Simulated authorized submission logged.';
      } else {
        _apps.insert(
          0,
          TrackedApplication(
            id: 'app-${DateTime.now().millisecondsSinceEpoch}',
            jobId: job.id,
            title: job.title,
            company: job.company,
            matchScore: sj.total,
            salaryLabel: job.salaryLabel,
            status: 'Applied',
            confirmationId: receipt,
            note: 'Simulated authorized submission logged.',
          ),
        );
      }
    });
    _log('Agent 5 · Submitted ${job.company} ($receipt)');
    _toast('Submitted (simulated) · $receipt');
  }

  void _runBatch() {
    final ranked = _computeRankedJobs();
    final logOut = <String>[];
    var countToday = _appliedToday;

    for (final sj in ranked) {
      final job = sj.job;
      if (_blockScams && job.isSuspicious) {
        logOut.add('BLOCKED · ${job.company}: deposit scam flagged.');
        continue;
      }
      final existingIdx = _apps.indexWhere((a) => a.jobId == job.id);
      if (existingIdx != -1 && _apps[existingIdx].confirmationId != null) {
        logOut.add('SKIPPED · ${job.company}: duplicate prevented.');
        continue;
      }
      final needsAnswer = job.questions.any(
        (q) =>
            q.toLowerCase().contains('kubernetes') ||
            q.toLowerCase().contains('pune'),
      );
      if (needsAnswer && _holdMissing) {
        logOut.add('HELD · ${job.company}: needs your truthful answer.');
        continue;
      }
      if (_policyMode == 'approval') {
        logOut.add('REVIEW · ${job.company}: Approval Mode active.');
        continue;
      }
      if (!job.apiSupported) {
        logOut.add('MANUAL · ${job.company}: external portal kit ready.');
        continue;
      }
      if (sj.total < _autoThreshold) {
        logOut.add(
          'HELD · ${job.company}: ${sj.total}% < ${_autoThreshold.round()}%.',
        );
        continue;
      }
      if (countToday >= _dailyCap) {
        logOut.add('CAPPED · ${job.company}: daily limit reached.');
        continue;
      }
      final receipt = _genReceipt();
      countToday++;
      _apps.insert(
        0,
        TrackedApplication(
          id: 'app-${job.id}-$countToday',
          jobId: job.id,
          title: job.title,
          company: job.company,
          matchScore: sj.total,
          salaryLabel: job.salaryLabel,
          status: 'Applied',
          confirmationId: receipt,
          note: 'Auto-queued under threshold policy (simulated).',
        ),
      );
      logOut.add('SUBMITTED · ${job.company} ($receipt)');
    }

    setState(() {
      _batchLog = logOut;
      _tab = 3;
    });
    _log('Agent 5 · Batch check complete ($_policyMode)');
    _toast('Batch evaluation finished');
  }

  void _openKitSheet(ScoredJob sj) {
    final answerCtrl = TextEditingController();
    final matchedTop = sj.matched.take(5).join(', ');
    final needsExtra = sj.job.questions.any(
      (q) =>
          q.toLowerCase().contains('kubernetes') ||
          q.toLowerCase().contains('pune'),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          18,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '${sj.job.title} · ${sj.job.company}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Text(
                'Agent 4 — Truthful Application Kit',
                style: TextStyle(fontSize: 12, color: Palette.inkSecondary),
              ),
              const SizedBox(height: 12),
              _infoBox(
                'Tailored Summary',
                '${_roleCtrl.text} with 2 years verified experience in $matchedTop. Aligned to ${sj.job.company} — never claims unverified skills.',
              ),
              const SizedBox(height: 10),
              _infoBox(
                'Cover Letter Draft',
                'Hi ${sj.job.company} Hiring Team,\n\nI am applying for ${sj.job.title}. My verified background spans $matchedTop, including building 180+ Playwright & Pytest tests that cut regression cycles by 42%.\n\nBest regards,\nAarav Sharma',
              ),
              if (needsExtra) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: answerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Verify your answer (no auto-fabrication)',
                    hintText: 'Share your truthful answer...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Palette.primary,
                      ),
                      onPressed: () {
                        if (needsExtra && answerCtrl.text.trim().isEmpty) {
                          _toast('Enter a truthful answer first.');
                          return;
                        }
                        Navigator.pop(ctx);
                        _submitJob(sj, approved: true);
                      },
                      child: const Text('Approve & Submit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBox(String title, String body) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Palette.bg,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Palette.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(body, style: const TextStyle(fontSize: 12.5, height: 1.4)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ranked = _computeRankedJobs();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Palette.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'JM',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JobMate AI',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  'Job Buddy · Demo Workspace',
                  style: TextStyle(fontSize: 11, color: Palette.inkMuted),
                ),
              ],
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: Palette.primarySoft,
                foregroundColor: Palette.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _runBatch,
              child: const Text(
                'Auto-Check',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: Palette.border),
        ),
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _buildOverviewTab(ranked),
          _buildResumeTab(),
          _buildJobsTab(ranked),
          _buildApplyTrackerTab(),
          _buildCoachIntelTab(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Palette.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome),
              label: 'Coach',
            ),
            NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description),
              label: 'Resume',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline),
              selectedIcon: Icon(Icons.work),
              label: 'Jobs',
            ),
            NavigationDestination(
              icon: Icon(Icons.verified_user_outlined),
              selectedIcon: Icon(Icons.verified_user),
              label: 'Apply',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_outlined),
              selectedIcon: Icon(Icons.insights),
              label: 'Intel',
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text, Color bg, Color fg) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
    ),
  );

  Widget _kpiCard(String label, String value, String sub) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: Palette.inkMuted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
          Text(
            sub,
            style: const TextStyle(fontSize: 11.5, color: Palette.inkSecondary),
          ),
        ],
      ),
    ),
  );

  Widget _buildOverviewTab(List<ScoredJob> ranked) {
    final strong = ranked
        .where((r) => !r.job.isSuspicious && r.total >= 85)
        .length;
    final active = _apps
        .where((a) => {'Applied', 'Interview', 'Offer'}.contains(a.status))
        .length;
    final pending = _apps.where((a) => a.status == 'Needs Approval').length;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            color: Palette.amberSoft,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Palette.amber.withValues(alpha: 0.25)),
          ),
          child: const Text(
            'Demo data only — listings, ₹ LPA salaries & JBM-DEMO receipts are illustrative. Never bypasses LinkedIn, Naukri, or Indeed restrictions.',
            style: TextStyle(fontSize: 12, color: Color(0xFF7C4A03)),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
          children: [
            _kpiCard(
              'ATS Readiness',
              '$_atsScore/100',
              '${_skills.length} verified skills',
            ),
            _kpiCard('Strong Matches', '$strong', '1 scam blocked'),
            _kpiCard('Active Pipeline', '$active', '$pending awaiting approval'),
            _kpiCard(
              'Daily Cap',
              '$_appliedToday/$_dailyCap',
              _policyMode == 'approval'
                  ? 'Approval Mode'
                  : 'Auto ≥${_autoThreshold.round()}%',
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'JobMate AI Copilot',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Full guidance grounded in your resume, jobs, and guardrails.',
                  style: TextStyle(fontSize: 12, color: Palette.inkSecondary),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final chip in const [
                      'Improve my resume',
                      'Eligible jobs',
                      'Best offer strategy',
                      'Interview prep',
                    ])
                      ActionChip(
                        label: Text(
                          chip,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        backgroundColor: Palette.bg,
                        side: const BorderSide(color: Palette.border),
                        onPressed: () => _sendChat(chip),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ..._messages.map(
                  (m) => Align(
                    alignment: m.isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      constraints: const BoxConstraints(maxWidth: 310),
                      decoration: BoxDecoration(
                        color: m.isUser ? Palette.primary : Palette.bg,
                        borderRadius: BorderRadius.circular(10),
                        border: m.isUser
                            ? null
                            : Border.all(color: Palette.border),
                      ),
                      child: Text(
                        m.text,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: m.isUser ? Colors.white : Palette.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _chatCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Ask about resume, jobs, salary...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: _sendChat,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: Palette.primary,
                      ),
                      onPressed: () => _sendChat(_chatCtrl.text),
                      child: const Text('Ask'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live Multi-Agent Activity',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ..._activity.take(6).map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 3,
                          height: 16,
                          margin: const EdgeInsets.only(top: 2, right: 8),
                          color: Palette.primary,
                        ),
                        Expanded(
                          child: Text(
                            a,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResumeTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Agent 1 — Resume Intelligence',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _badge(
                      'ATS $_atsScore/100',
                      Palette.primarySoft,
                      Palette.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: _atsScore / 100,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                  color: Palette.primary,
                  backgroundColor: Palette.muted,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _roleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Target Role',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _salMinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min ₹ LPA',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _salMaxCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max ₹ LPA',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _resumeCtrl,
                  maxLines: 7,
                  decoration: const InputDecoration(
                    labelText: 'Resume Text',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Palette.primary,
                    ),
                    onPressed: _analyzeResume,
                    child: const Text('Analyze Resume & Re-score Jobs'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Extracted Verified Skills',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _skills
                      .map(
                        (s) => _badge(
                          '✓ $s',
                          Palette.primarySoft,
                          Palette.primary,
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Questions AI Asks You to Improve',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  '• What is your strongest measurable outcome (% faster, bugs prevented)?\n'
                  '• Do you have a public GitHub Playwright/Pytest repo link to attach?\n'
                  '• Which track matters most: QA Automation, SDET, or API QA?',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Palette.inkSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildJobsTab(List<ScoredJob> ranked) {
    final visible = ranked.where((r) => r.total >= _minJobFilter).toList();
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _badge('7 scanned', Palette.infoSoft, Palette.info),
                    _badge('1 dup dropped', Palette.muted, Palette.inkSecondary),
                    _badge('1 scam blocked', Palette.dangerSoft, Palette.danger),
                  ],
                ),
                Row(
                  children: [
                    Text(
                      'Min match: ${_minJobFilter.round()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: _minJobFilter,
                        min: 0,
                        max: 95,
                        divisions: 19,
                        activeColor: Palette.primary,
                        onChanged: (v) => setState(() => _minJobFilter = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        ...visible.map((sj) {
          final j = sj.job;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: j.isSuspicious ? Palette.danger : Palette.border,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _badge(
                                    j.isSuspicious
                                        ? 'Blocked: Suspicious'
                                        : j.apiSupported
                                        ? 'Authorized Feed'
                                        : 'Manual Portal',
                                    j.isSuspicious
                                        ? Palette.dangerSoft
                                        : j.apiSupported
                                        ? Palette.primarySoft
                                        : Palette.amberSoft,
                                    j.isSuspicious
                                        ? Palette.danger
                                        : j.apiSupported
                                        ? Palette.primary
                                        : Palette.amber,
                                  ),
                                  _badge(
                                    j.companyType,
                                    Palette.muted,
                                    Palette.inkSecondary,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                j.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${j.company} · ${j.location} · ${j.salaryLabel}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Palette.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${sj.total}%',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: j.isSuspicious
                                    ? Palette.danger
                                    : Palette.primary,
                              ),
                            ),
                            Text(
                              sj.eligibility,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: Palette.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      j.description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Palette.inkSecondary,
                        height: 1.35,
                      ),
                    ),
                    if (j.isSuspicious) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Palette.dangerSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Safety signals: ${j.suspiciousSignals.join(" · ")}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Palette.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: 8),
                      Text(
                        'Skills ${sj.skillsPts}/45 · Exp ${sj.expPts}/20 · Salary ${sj.salPts}/15 · Loc ${sj.locPts}/10 · Growth ${sj.growthPts}/10',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Palette.inkMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        ...sj.matched.map(
                          (s) => _badge(
                            '✓ $s',
                            Palette.primarySoft,
                            Palette.primary,
                          ),
                        ),
                        ...sj.missingReq.map(
                          (s) => _badge(
                            'Gap: $s',
                            Palette.amberSoft,
                            Palette.amber,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!j.isSuspicious)
                          OutlinedButton(
                            onPressed: () => _openKitSheet(sj),
                            child: const Text(
                              'Review Kit',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: j.isSuspicious
                                ? Palette.danger
                                : Palette.primary,
                          ),
                          onPressed: () => _submitJob(sj),
                          child: Text(
                            j.isSuspicious
                                ? 'Test Block'
                                : 'Apply / Queue',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildApplyTrackerTab() {
    const statuses = [
      'Shortlisted',
      'Draft Ready',
      'Needs Approval',
      'Applied',
      'Interview',
      'Offer',
      'Declined',
    ];
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Agent 5 — Guardrails',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    _badge(
                      'Truthful Lock',
                      Palette.primarySoft,
                      Palette.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _policyMode,
                  decoration: const InputDecoration(
                    labelText: 'Submission Mode',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'approval',
                      child: Text('Approval Mode (review every app)'),
                    ),
                    DropdownMenuItem(
                      value: 'threshold_auto',
                      child: Text('Threshold Auto-Apply (ATS API only)'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _policyMode = v);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'Min match: ${_autoThreshold.round()}%',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    Expanded(
                      child: Slider(
                        value: _autoThreshold,
                        min: 50,
                        max: 98,
                        activeColor: Palette.primary,
                        onChanged: (v) => setState(() => _autoThreshold = v),
                      ),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text(
                    'Block suspicious fee/chat listings',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: _blockScams,
                  onChanged: (v) => setState(() => _blockScams = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: const Text(
                    'Hold unverified questions for my input',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: _holdMissing,
                  onChanged: (v) => setState(() => _holdMissing = v),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      'Daily cap: $_dailyCap/day',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        if (_dailyCap > 1) setState(() => _dailyCap--);
                      },
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    IconButton(
                      onPressed: () {
                        if (_dailyCap < 25) setState(() => _dailyCap++);
                      },
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                  ],
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Palette.primary,
                    ),
                    onPressed: _runBatch,
                    child: const Text('Run Batch Evaluation'),
                  ),
                ),
                if (_batchLog.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _infoBox('Latest Batch Results', _batchLog.join('\n')),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Agent 8 — Application Tracker',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ..._apps.map(
          (a) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${a.title} · ${a.company}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        _badge(
                          '${a.matchScore}%',
                          Palette.primarySoft,
                          Palette.primary,
                        ),
                      ],
                    ),
                    Text(
                      '${a.salaryLabel} · Receipt: ${a.confirmationId ?? "—"}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Palette.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: statuses.contains(a.status)
                                ? a.status
                                : 'Needs Approval',
                            decoration: const InputDecoration(
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                            items: statuses
                                .map(
                                  (st) => DropdownMenuItem(
                                    value: st,
                                    child: Text(
                                      st,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => a.status = v);
                                _toast('Moved ${a.company} → $v');
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () {
                            final draft =
                                'Hi ${a.company} Team,\n\nChecking in on my ${a.title} application${a.confirmationId != null ? " (ref: ${a.confirmationId})" : ""}. Happy to share Playwright/Pytest & API testing results.\n\nBest,\nAarav Sharma';
                            setState(() => _followups.insert(0, draft));
                            _log('Agent 8 · Drafted follow-up for ${a.company}');
                            _toast('Follow-up drafted below');
                          },
                          child: const Text(
                            'Follow-up',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_followups.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Text(
            'Drafted Recruiter Follow-ups',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          ..._followups.map(
            (f) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f, style: const TextStyle(fontSize: 12.5)),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: f));
                          _toast('Copied to clipboard');
                        },
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Copy Message'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCoachIntelTab() {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Agent 6 — Mock Interview Coach',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                _infoBox(
                  'Mock Question',
                  'How do you prevent flaky end-to-end tests in Playwright or Selenium inside CI/CD?',
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ivCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText:
                        'Mention locators, auto-wait, isolation, trace, retry, and metrics...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.primary,
                  ),
                  onPressed: () {
                    final ans = _ivCtrl.text.toLowerCase();
                    if (ans.trim().isEmpty) {
                      _toast('Write a draft answer first.');
                      return;
                    }
                    final hits = [
                      'locator',
                      'auto-wait',
                      'retry',
                      'isolation',
                      'trace',
                      'mock',
                      '%',
                    ].where((k) => ans.contains(k)).toList();
                    final sc = (40 + hits.length * 9 + (ans.length > 80 ? 12 : 0))
                        .clamp(20, 100);
                    setState(() {
                      _ivScore = sc;
                      _ivFeedback =
                          'Matched signals: ${hits.isEmpty ? "none yet" : hits.join(", ")}.\n'
                          'Tip: Context → Tool Choice → Tradeoff → Measurable Outcome.';
                    });
                    _log('Agent 6 · Scored mock answer ($sc/100)');
                  },
                  child: const Text('Evaluate Answer'),
                ),
                if (_ivScore != null) ...[
                  const SizedBox(height: 10),
                  _infoBox(
                    'Score: $_ivScore/100 · ${_ivScore! >= 82 ? "Offer-Ready" : "Solid — Polish Metrics"}',
                    _ivFeedback ?? '',
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Agent 7 — Salary Benchmark (Demo ₹ LPA)',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                _barRow('Your target range', '₹12–16 LPA', 0.78, Palette.primary),
                _barRow('Matched median', '₹14.0 LPA', 0.70, Palette.amber),
                _barRow('Top product SDET', '₹18.0 LPA', 0.95, Palette.primary),
                const SizedBox(height: 8),
                const Text(
                  'Top skill gaps: Docker, k6 / Load Testing, TypeScript, Kubernetes.',
                  style: TextStyle(fontSize: 12, color: Palette.inkSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Monetization & 4-Phase Roadmap',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Plans: Free (5 apps/mo) · Starter ₹199/mo · Pro ₹499/mo · Premium ₹999/mo.\n\n'
                  'Additional revenue: University career-service subscriptions, recruitment partnerships, premium interview coaching, corporate hiring tools.\n\n'
                  'Ethics: Never sells candidate data or charges employers for undisclosed preferential placement.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Palette.inkSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _badge('Phase 1: MVP', Palette.primarySoft, Palette.primary),
                    _badge('Phase 2: AI Auto', Palette.infoSoft, Palette.info),
                    _badge('Phase 3: Agentic AI', Palette.amberSoft, Palette.amber),
                    _badge('Phase 4: Global', Palette.muted, Palette.inkSecondary),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _barRow(String label, String value, double pct, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 12.5)),
            Text(
              value,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: pct,
          minHeight: 8,
          borderRadius: BorderRadius.circular(99),
          color: color,
          backgroundColor: Palette.muted,
        ),
      ],
    ),
  );
}
