import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../services/job_service.dart';
import '../services/resume_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';

class HomeShell extends StatefulWidget {
  final StorageService storage;
  final UserAccount account;
  final CandidateProfile initialProfile;
  final VoidCallback onSignOut;
  final VoidCallback onEditOnboarding;

  const HomeShell({
    super.key,
    required this.storage,
    required this.account,
    required this.initialProfile,
    required this.onSignOut,
    required this.onEditOnboarding,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _tab = 0;
  late CandidateProfile _profile;
  List<JobListing> _rawJobs = [];
  List<TrackedApplication> _apps = [];
  List<String> _followups = [];
  List<String> _sourcesUsed = [];
  int _totalScanned = 0;
  int _visibleJobLimit = 25;
  int _dupsRemoved = 0;
  int _scamsFlagged = 0;
  String? _feedMessage;
  String _lastRefreshed = 'Not synced yet';
  bool _refreshing = false;
  bool _uploadingResume = false;
  String _jobFilter = 'All';
  String _trackerFilter = 'All';

  late final AnimationController _spinCtrl;
  late final TextEditingController _searchCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _salaryCtrl;
  late final TextEditingController _locCtrl;
  late final TextEditingController _noticeCtrl;
  late final TextEditingController _resumeTextCtrl;
  final TextEditingController _chatCtrl = TextEditingController();
  final TextEditingController _ivCtrl = TextEditingController();

  final List<ChatMessage> _chat = [];
  List<String> _improvements = [];
  List<String> _coachingQuestions = [];
  int? _ivScore;
  String? _ivFeedback;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _spinCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _searchCtrl = TextEditingController(text: _profile.targetRole);
    _roleCtrl = TextEditingController(text: _profile.targetRole);
    _expCtrl = TextEditingController(
      text: _profile.experienceYears > 0 ? '${_profile.experienceYears}' : '',
    );
    _salaryCtrl = TextEditingController(text: _profile.expectedSalary);
    _locCtrl = TextEditingController(text: _profile.preferredLocation);
    _noticeCtrl = TextEditingController(text: _profile.noticePeriodDays);
    _resumeTextCtrl = TextEditingController(text: _profile.resumeText);

    _recomputeResumeInsights();
    _seedWelcomeChat();
    _bootstrapData();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    _searchCtrl.dispose();
    _roleCtrl.dispose();
    _expCtrl.dispose();
    _salaryCtrl.dispose();
    _locCtrl.dispose();
    _noticeCtrl.dispose();
    _resumeTextCtrl.dispose();
    _chatCtrl.dispose();
    _ivCtrl.dispose();
    super.dispose();
  }

  String get _firstName {
    final clean = _profile.fullName.trim();
    return clean.isEmpty ? 'there' : clean.split(RegExp(r'\s+')).first;
  }

  String get _initials {
    final parts = _profile.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  void _seedWelcomeChat() {
    final rolePart = _profile.targetRole.isEmpty
        ? 'your target role'
        : _profile.targetRole;
    final resumeNote = _profile.resumeFileName.isNotEmpty
        ? 'I loaded ${_profile.resumeFileName} (ATS ${_profile.atsScore}/100).'
        : _profile.resumeText.isNotEmpty
            ? 'Your resume ATS score is ${_profile.atsScore}/100.'
            : 'Upload your PDF/TXT resume in the Resume tab for personalized ATS coaching and sharper matches.';
    _chat.add(
      ChatMessage(
        false,
        'Hi $_firstName! I’m JobMate AI, tracking live public openings for $rolePart. $resumeNote Ask me how to improve your resume, stand out, or pick the best offer.',
      ),
    );
  }

  void _recomputeResumeInsights() {
    final analysis = ResumeService.analyze(
      current: _profile,
      resumeText: _profile.resumeText,
    );
    _improvements = analysis.improvements;
    _coachingQuestions = analysis.coachingQuestions;
  }

  Future<void> _bootstrapData() async {
    final apps = await widget.storage.loadApplications(widget.account.email);
    final followups = await widget.storage.loadFollowups(widget.account.email);
    final cached = await widget.storage.loadCachedJobs(widget.account.email);
    if (!mounted) return;
    setState(() {
      _apps = apps;
      _followups = followups;
      _rawJobs = cached;
    });
    await _refreshJobs(silentStart: cached.isNotEmpty);
  }

  Future<void> _refreshJobs({bool silentStart = false}) async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _feedMessage = null;
    });
    _spinCtrl.repeat();

    final query = _searchCtrl.text.trim().isNotEmpty
        ? _searchCtrl.text.trim()
        : _profile.targetRole.trim();

    final result = await JobService.fetchLiveJobs(
      query: query,
      fallbackCache: _rawJobs,
    );

    if (!result.usedOfflineCache && result.jobs.isNotEmpty) {
      await widget.storage.saveCachedJobs(widget.account.email, result.jobs);
    }

    if (!mounted) return;
    _spinCtrl.stop();
    _spinCtrl.reset();

    final now = TimeOfDay.now().format(context);
    setState(() {
      _refreshing = false;
      if (result.jobs.isNotEmpty) _rawJobs = result.jobs;
      _sourcesUsed = result.sourcesUsed;
      _totalScanned = result.totalScanned;
      _visibleJobLimit = 25;
      _dupsRemoved = result.duplicatesRemoved;
      _scamsFlagged = result.suspiciousFlagged;
      _feedMessage = result.errorMessage;
      _lastRefreshed = result.usedOfflineCache ? 'Cached · $now' : 'Live · $now';
    });

    if (!silentStart && result.jobs.isNotEmpty) {
      _toast('Refreshed ${result.jobs.length} live job(s) for "${query.isEmpty ? "all roles" : query}"');
    } else if (result.errorMessage != null && !silentStart) {
      _toast(result.errorMessage!);
    }
  }

  Future<void> _uploadResume() async {
    setState(() => _uploadingResume = true);
    final picked = await ResumeService.pickAndExtractResume();
    if (!mounted) return;

    if (picked.error != null) {
      setState(() => _uploadingResume = false);
      _toast(picked.error!);
      return;
    }
    if (picked.text == null) {
      setState(() => _uploadingResume = false);
      return;
    }

    final analysis = ResumeService.analyze(
      current: _profile.copyWith(targetRole: _roleCtrl.text.trim()),
      resumeText: picked.text!,
      fileName: picked.fileName,
      fileSizeKb: picked.sizeKb,
    );
    await widget.storage.saveProfile(analysis.updatedProfile);
    if (!mounted) return;
    setState(() {
      _uploadingResume = false;
      _profile = analysis.updatedProfile;
      _resumeTextCtrl.text = _profile.resumeText;
      if (_roleCtrl.text.trim().isEmpty && _profile.targetRole.isNotEmpty) {
        _roleCtrl.text = _profile.targetRole;
        _searchCtrl.text = _profile.targetRole;
      }
      _improvements = analysis.improvements;
      _coachingQuestions = analysis.coachingQuestions;
    });
    _toast('Uploaded ${picked.fileName} · ATS ${_profile.atsScore}/100');
  }

  Future<void> _saveResumeAndPreferences() async {
    final newRole = _roleCtrl.text.trim();
    final updatedBase = _profile.copyWith(
      targetRole: newRole,
      experienceYears: double.tryParse(_expCtrl.text.trim()) ?? _profile.experienceYears,
      expectedSalary: _salaryCtrl.text.trim(),
      preferredLocation: _locCtrl.text.trim().isEmpty ? 'Remote / India' : _locCtrl.text.trim(),
      noticePeriodDays: _noticeCtrl.text.trim(),
    );
    final analysis = ResumeService.analyze(
      current: updatedBase,
      resumeText: _resumeTextCtrl.text,
    );
    await widget.storage.saveProfile(analysis.updatedProfile);
    if (!mounted) return;
    setState(() {
      _profile = analysis.updatedProfile;
      _searchCtrl.text = _profile.targetRole;
      _improvements = analysis.improvements;
      _coachingQuestions = analysis.coachingQuestions;
    });
    _toast(analysis.statusMessage);
    await _refreshJobs(silentStart: true);
  }

  List<ScoredJob> _rankedJobs() => JobService.rankJobs(
        _rawJobs,
        _profile,
        extraSearch: _searchCtrl.text.trim(),
      );

  List<MapEntry<String, int>> _topSkillGaps(List<ScoredJob> ranked) {
    final counts = <String, int>{};
    for (final sj in ranked) {
      if (sj.job.isSuspicious) continue;
      for (final g in sj.gapSkills) {
        counts[g] = (counts[g] ?? 0) + 1;
      }
    }
    final list = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list.take(6).toList();
  }

  Future<void> _openUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http'))) {
      _toast('No valid official link provided for this job.');
      return;
    }
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok) _toast('Could not open browser for this link.');
    } catch (_) {
      _toast('Could not open browser for this link.');
    }
  }

  Future<void> _upsertApp(ScoredJob sj, String status, {String note = ''}) async {
    final idx = _apps.indexWhere((a) => a.jobId == sj.job.id);
    final nowDate = DateTime.now().toIso8601String().substring(0, 10);
    setState(() {
      if (idx != -1) {
        _apps[idx].status = status;
        _apps[idx].updatedAt = nowDate;
        if (note.isNotEmpty) _apps[idx].note = note;
      } else {
        _apps.insert(
          0,
          TrackedApplication(
            id: 'app-${DateTime.now().millisecondsSinceEpoch}',
            jobId: sj.job.id,
            title: sj.job.title,
            company: sj.job.company,
            location: sj.job.location,
            salaryLabel: sj.job.salaryLabel,
            applyUrl: sj.job.applyUrl,
            matchScore: sj.matchScore,
            status: status,
            updatedAt: nowDate,
            note: note,
          ),
        );
      }
    });
    await widget.storage.saveApplications(widget.account.email, _apps);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontSize: 13)),
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _copilotAnswer(String prompt) {
    final l = prompt.toLowerCase();
    final ranked = _rankedJobs();
    final top = ranked.where((r) => !r.job.isSuspicious).take(3).toList();
    final gaps = _topSkillGaps(ranked).take(3).map((e) => e.key).toList();

    if (l.contains('resume') || l.contains('ats') || l.contains('improve')) {
      final tips = _improvements.take(3).map((t) => '• $t').join('\n');
      return 'ATS Audit for $_firstName (${_profile.atsScore}/100):\n\n$tips\n\nNext question to strengthen your resume: What measurable result did you deliver in your best project?';
    }
    if (l.contains('job') || l.contains('match') || l.contains('apply')) {
      if (top.isEmpty) {
        return 'No live jobs are cached yet. Tap the Refresh button in the top bar to fetch live openings for "${_profile.targetRole}".';
      }
      final lines = top
          .map((r) => '• ${r.job.title} @ ${r.job.company} (${r.matchScore}%)')
          .join('\n');
      return 'Your top live matches for ${_profile.targetRole}:\n\n$lines\n\nTap any job in the Jobs tab to copy a tailored cover letter and apply on the official company site.';
    }
    if (l.contains('skill') || l.contains('gap') || l.contains('offer') || l.contains('salary')) {
      final gapText = gaps.isEmpty
          ? 'Refresh live jobs to analyze demand gaps for your role.'
          : 'Most requested missing skills across your live matches: ${gaps.join(", ")}.';
      return '$gapText\n\nOffer tip: Always apply to 2–3 strong matches in the same week, quantify impact in every bullet, and compare offers on base pay, growth, and team quality.';
    }
    if (l.contains('interview') || l.contains('mock') || l.contains('prep')) {
      return 'Open the Coach tab to practice a ${_profile.targetRole.isEmpty ? "role-specific" : _profile.targetRole} question with instant rubric scoring. Lead with Situation → Action → Tool/Tradeoff → Measurable Result.';
    }
    return 'I’m tracking ${_profile.targetRole.isEmpty ? "your career search" : _profile.targetRole} with ${_profile.skills.length} skill(s) and ${ranked.length} live listing(s). Ask me to audit your resume, pick best matches, list skill gaps, or prepare for interviews.';
  }

  void _sendChat(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return;
    setState(() {
      _chat.add(ChatMessage(true, text));
      _chat.add(ChatMessage(false, _copilotAnswer(text)));
      _chatCtrl.clear();
    });
  }

  Widget _companyAvatar(JobListing j, {double size = 42}) {
    final monogram = j.company.trim().isEmpty
        ? '?'
        : j.company.trim()[0].toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        monogram,
        style: TextStyle(
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
          color: AppColors.primary,
        ),
      ),
    );
    if (j.companyLogoUrl.isEmpty || !j.companyLogoUrl.startsWith('http')) {
      return fallback;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: Image.network(
        j.companyLogoUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  Widget _factChip(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: AppColors.primary),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );

  void _openJobSheet(ScoredJob sj) {
    final j = sj.job;
    final topSkills = (sj.matchedSkills.isNotEmpty ? sj.matchedSkills : _profile.skills)
        .take(5)
        .join(', ');
    final summary =
        '${_profile.targetRole.isEmpty ? "Candidate" : _profile.targetRole}'
        '${_profile.experienceYears > 0 ? " with ${_profile.experienceYears} years of experience" : ""}'
        '${topSkills.isNotEmpty ? " in $topSkills" : ""}. Interested in contributing to ${j.company} as ${j.title}.';
    final coverLetter =
        'Hi ${j.company} Hiring Team,\n\n'
        'I am excited to apply for the ${j.title} position. My background aligns closely with this role'
        '${topSkills.isNotEmpty ? " across $topSkills" : ""}.'
        '${sj.gapSkills.isNotEmpty ? " I am transparent about my current experience and eager to ramp quickly on ${sj.gapSkills.take(2).join(" and ")}." : ""}\n\n'
        'I would love the opportunity to discuss how I can add value to ${j.company}.\n\n'
        'Best regards,\n${_profile.fullName}\n${_profile.email}'
        '${_profile.phone.isNotEmpty ? "\n${_profile.phone}" : ""}';

    final facts = <Widget>[
      _factChip(Icons.location_on_outlined, j.location),
      if (j.jobType.isNotEmpty) _factChip(Icons.schedule_rounded, j.jobType),
      if (j.experienceLevel.isNotEmpty)
        _factChip(Icons.trending_up_rounded, j.experienceLevel),
      if (j.category.isNotEmpty) _factChip(Icons.category_outlined, j.category),
      if (j.postedAt.isNotEmpty)
        _factChip(Icons.calendar_today_outlined, 'Posted ${j.postedAt}'),
      _factChip(Icons.public_rounded, 'Via ${j.source}'),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        maxChildSize: 0.96,
        minChildSize: 0.5,
        builder: (_, scrollCtrl) => ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _companyAvatar(j, size: 50),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        j.title,
                        style: const TextStyle(fontSize: 18.5, fontWeight: FontWeight.w800, height: 1.2),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        j.company,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.inkSecondary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        j.salaryLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: j.salaryLabel.contains('not disclosed')
                              ? AppColors.inkMuted
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ScoreRing(score: sj.matchScore, size: 56, subtitle: 'match'),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 6, runSpacing: 6, children: facts),
            const SizedBox(height: 14),
            if (j.isSuspicious) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Safety warning: ${j.suspiciousSignals.join(" · ")}. Never pay registration fees to apply.',
                  style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (sj.matchedSkills.isNotEmpty || sj.gapSkills.isNotEmpty) ...[
              const Text(
                'Skill Fit',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ...sj.matchedSkills.map((s) => StatusPill(text: '✓ $s', bg: AppColors.primarySoft, fg: AppColors.primary)),
                  ...sj.gapSkills.map((s) => StatusPill(text: 'Gap: $s', bg: AppColors.amberSoft, fg: AppColors.amber)),
                ],
              ),
              const SizedBox(height: 14),
            ],
            _sectionBox(
              'Full Job Description',
              j.description.isEmpty ? 'Open the official listing for full details.' : j.description,
              selectable: true,
            ),
            const SizedBox(height: 12),
            _sectionBox('Tailored Resume Summary (Truthful)', summary, selectable: true),
            const SizedBox(height: 12),
            _sectionBox(
              'Custom Cover Letter',
              coverLetter,
              selectable: true,
              trailing: TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: coverLetter));
                  _toast('Cover letter copied!');
                },
                icon: const Icon(Icons.copy_rounded, size: 15),
                label: const Text('Copy', style: TextStyle(fontSize: 12)),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await _upsertApp(sj, 'Saved', note: 'Bookmarked with tailored kit.');
                      if (ctx.mounted) Navigator.pop(ctx);
                      _toast('Saved to Tracker');
                    },
                    icon: const Icon(Icons.bookmark_outline_rounded, size: 18),
                    label: const Text('Save'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: j.isSuspicious
                        ? null
                        : () async {
                            await _upsertApp(
                              sj,
                              'Applied',
                              note: 'Opened official application link.',
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            await _openUrl(j.applyUrl);
                          },
                    icon: const Icon(Icons.open_in_new_rounded, size: 17),
                    label: const Text('Apply on Official Site'),
                  ),
                ),
              ],
            ),
            if (j.sourceUrl.isNotEmpty && j.sourceUrl != j.applyUrl) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () => _openUrl(j.sourceUrl),
                  icon: const Icon(Icons.link_rounded, size: 16),
                  label: Text('View original post on ${j.source}', style: const TextStyle(fontSize: 12)),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              'Direct official link via ${j.source}. Logged automatically in your Tracker.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionBox(String title, String body, {Widget? trailing, bool selectable = false}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                ?trailing,
              ],
            ),
            const SizedBox(height: 6),
            selectable
                ? SelectableText(body, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkSecondary))
                : Text(body, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkSecondary)),
          ],
        ),
      );

  void _openProfileSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    _initials,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_profile.fullName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(_profile.email, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.tune_rounded),
              title: const Text('Edit Role & Preferences'),
              onTap: () {
                Navigator.pop(ctx);
                widget.onEditOnboarding();
              },
            ),
            ListTile(
              leading: const Icon(Icons.upload_file_rounded),
              title: const Text('Upload New Resume (PDF/TXT)'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _tab = 2);
                _uploadResume();
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh_rounded),
              title: const Text('Refresh Live Job Feeds'),
              onTap: () {
                Navigator.pop(ctx);
                _refreshJobs();
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.danger),
              title: const Text('Sign Out', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(ctx);
                widget.onSignOut();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ranked = _rankedJobs();
    final trackedActive = _apps
        .where((a) => {'Applied', 'Interview', 'Offer'}.contains(a.status))
        .length;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const BrandLogo(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('JobMate AI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                  Text(
                    _lastRefreshed,
                    style: const TextStyle(fontSize: 11, color: AppColors.inkMuted, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Live Jobs',
            onPressed: _refreshing ? null : () => _refreshJobs(),
            icon: RotationTransition(
              turns: _spinCtrl,
              child: const Icon(Icons.refresh_rounded),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: _openProfileSheet,
              child: CircleAvatar(
                radius: 17,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  _initials,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          _buildHomeTab(ranked, trackedActive),
          _buildJobsTab(ranked),
          _buildResumeTab(),
          _buildTrackerTab(),
          _buildCoachTab(ranked),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.work_outline_rounded), selectedIcon: Icon(Icons.work_rounded), label: 'Jobs'),
            NavigationDestination(icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description_rounded), label: 'Resume'),
            NavigationDestination(icon: Icon(Icons.checklist_rounded), selectedIcon: Icon(Icons.fact_check_rounded), label: 'Tracker'),
            NavigationDestination(icon: Icon(Icons.psychology_outlined), selectedIcon: Icon(Icons.psychology_rounded), label: 'Coach'),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeTab(List<ScoredJob> ranked, int trackedActive) {
    final topPreview = ranked.where((r) => !r.job.isSuspicious).take(3).toList();
    final strongCount = ranked.where((r) => !r.job.isSuspicious && r.matchScore >= 75).length;

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshJobs(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Greeting Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primaryDeep, AppColors.primary, AppColors.primaryBright],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDeep.withValues(alpha: 0.2),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, $_firstName',
                  style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_profile.targetRole.isEmpty ? "Set your target role" : _profile.targetRole} · ${_profile.preferredLocation}',
                  style: const TextStyle(color: Color(0xFFD2ECE3), fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDeep,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        ),
                        onPressed: _refreshing ? null : () => _refreshJobs(),
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: Text(_refreshing ? 'Refreshing...' : 'Refresh Jobs', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.45)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        ),
                        onPressed: () {
                          setState(() => _tab = 2);
                          _uploadResume();
                        },
                        icon: const Icon(Icons.upload_file_rounded, size: 17),
                        label: const Text('Upload CV', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Metric Strip
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                    child: Column(
                      children: [
                        ScoreRing(score: _profile.atsScore, size: 48, strokeWidth: 4.8),
                        const SizedBox(height: 6),
                        const Text('ATS Score', style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                    child: Column(
                      children: [
                        Text('$strongCount', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        const SizedBox(height: 2),
                        const Text('Top Matches', style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
                    child: Column(
                      children: [
                        Text('$trackedActive', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.info)),
                        const SizedBox(height: 2),
                        const Text('Applied', style: TextStyle(fontSize: 11.5, color: AppColors.inkSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // AI Copilot Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 19),
                      SizedBox(width: 7),
                      Text('JobMate AI Copilot', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final q in const ['Improve my resume', 'Top live jobs', 'Skill gaps', 'Interview tips'])
                        ActionChip(
                          label: Text(q, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                          backgroundColor: AppColors.bg,
                          side: const BorderSide(color: AppColors.border),
                          onPressed: () => _sendChat(q),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._chat.take(6).map((m) => Align(
                        alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(11),
                          constraints: const BoxConstraints(maxWidth: 310),
                          decoration: BoxDecoration(
                            color: m.isUser ? AppColors.primary : AppColors.bg,
                            borderRadius: BorderRadius.circular(13),
                            border: m.isUser ? null : Border.all(color: AppColors.border),
                          ),
                          child: Text(
                            m.text,
                            style: TextStyle(
                              fontSize: 12.6,
                              height: 1.4,
                              color: m.isUser ? Colors.white : AppColors.ink,
                            ),
                          ),
                        ),
                      )),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _chatCtrl,
                          onSubmitted: _sendChat,
                          decoration: const InputDecoration(hintText: 'Ask about your resume, jobs, or offers...'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                        onPressed: () => _sendChat(_chatCtrl.text),
                        icon: const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (topPreview.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Top Matches For You', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                TextButton(onPressed: () => setState(() => _tab = 1), child: const Text('See all')),
              ],
            ),
            ...topPreview.map((sj) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildJobCard(sj),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildJobsTab(List<ScoredJob> ranked) {
    final filtered = ranked.where((sj) {
      if (_jobFilter == 'Salary' &&
          sj.job.salaryLabel.toLowerCase().contains('not disclosed')) {
        return false;
      }
      if (_jobFilter == '80%+' && sj.matchScore < 80) return false;
      if (_jobFilter == 'Remote' && !sj.job.remote) return false;
      if (_jobFilter == 'Safe' && sj.job.isSuspicious) return false;
      return true;
    }).toList();

    final shown = filtered.take(_visibleJobLimit).toList();
    final remaining = filtered.length - shown.length;
    final boardLinks = JobService.buildBoardSearchLinks(
      role: _searchCtrl.text.trim().isNotEmpty
          ? _searchCtrl.text.trim()
          : _profile.targetRole,
      location: _profile.preferredLocation,
    );

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => _refreshJobs(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _refreshJobs(),
                  decoration: InputDecoration(
                    hintText: 'Search any role (e.g. Flutter, Python, Design)',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              _refreshJobs();
                            },
                            icon: const Icon(Icons.clear_rounded, size: 18),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13)),
                onPressed: _refreshing ? null : () => _refreshJobs(),
                child: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Summary Strip
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusPill(
                text: '${filtered.length} jobs live',
                bg: AppColors.primarySoft,
                fg: AppColors.primary,
                icon: Icons.bolt_rounded,
              ),
              if (_sourcesUsed.isNotEmpty)
                StatusPill(
                  text: _sourcesUsed.join(' · '),
                  bg: AppColors.infoSoft,
                  fg: AppColors.info,
                ),
              if (_totalScanned > filtered.length && _dupsRemoved > 0)
                StatusPill(
                  text: '$_dupsRemoved dups removed',
                  bg: AppColors.surfaceAlt,
                  fg: AppColors.inkSecondary,
                ),
              if (_scamsFlagged > 0)
                StatusPill(
                  text: '$_scamsFlagged flagged',
                  bg: AppColors.dangerSoft,
                  fg: AppColors.danger,
                ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in const ['All', 'Salary', '80%+', 'Remote', 'Safe'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        f == 'Salary' ? 'Has Salary' : f,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      selected: _jobFilter == f,
                      selectedColor: AppColors.primarySoft,
                      onSelected: (_) => setState(() {
                        _jobFilter = f;
                        _visibleJobLimit = 25;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // India & Global Deep-Search Links
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.explore_outlined, size: 17, color: AppColors.primary),
                      SizedBox(width: 6),
                      Text(
                        'Search More Boards (India & Global)',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Opens official searches pre-filled for "${_searchCtrl.text.trim().isNotEmpty ? _searchCtrl.text.trim() : (_profile.targetRole.isNotEmpty ? _profile.targetRole : "your role")}"',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: boardLinks
                        .map(
                          (b) => ActionChip(
                            avatar: const Icon(Icons.open_in_new_rounded, size: 13, color: AppColors.primary),
                            label: Text(b.name, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                            backgroundColor: AppColors.bg,
                            side: const BorderSide(color: AppColors.border),
                            onPressed: () => _openUrl(b.url),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),

          if (_feedMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: AppColors.amberSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_feedMessage!, style: const TextStyle(fontSize: 12.5, color: Color(0xFF7D4B00))),
            ),
          ],
          const SizedBox(height: 12),
          if (_refreshing && _rawJobs.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const Icon(Icons.search_off_rounded, size: 38, color: AppColors.inkMuted),
                    const SizedBox(height: 8),
                    const Text('No jobs match this filter', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 4),
                    const Text(
                      'Switch filter to "All", try a broader keyword, or tap LinkedIn / Naukri / Indeed above.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() => _jobFilter = 'All');
                        _refreshJobs();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: const Text('Refresh All 5 Feeds'),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            ...shown.map((sj) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildJobCard(sj),
                )),
            if (remaining > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 16),
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _visibleJobLimit += 25),
                  icon: const Icon(Icons.expand_more_rounded),
                  label: Text('Load More Jobs ($remaining remaining)'),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildJobCard(ScoredJob sj) {
    final j = sj.job;
    final tracked = _apps.where((a) => a.jobId == j.id).firstOrNull;
    final hasSalary = !j.salaryLabel.toLowerCase().contains('not disclosed');
    final metaBits = <String>[
      if (j.jobType.isNotEmpty) j.jobType,
      if (j.experienceLevel.isNotEmpty) j.experienceLevel,
      if (j.postedAt.isNotEmpty) j.postedAt,
    ];

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: j.isSuspicious ? AppColors.danger : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openJobSheet(sj),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _companyAvatar(j, size: 42),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(j.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, height: 1.2)),
                        const SizedBox(height: 2),
                        Text('${j.company} · ${j.location}', style: const TextStyle(fontSize: 12.2, color: AppColors.inkSecondary)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ScoreRing(
                    score: sj.matchScore,
                    size: 48,
                    strokeWidth: 4.5,
                    color: j.isSuspicious ? AppColors.danger : null,
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  StatusPill(
                    text: j.isSuspicious ? 'Suspicious' : j.source,
                    bg: j.isSuspicious ? AppColors.dangerSoft : AppColors.primarySoft,
                    fg: j.isSuspicious ? AppColors.danger : AppColors.primary,
                  ),
                  if (hasSalary)
                    StatusPill(
                      text: j.salaryLabel,
                      bg: AppColors.infoSoft,
                      fg: AppColors.info,
                    ),
                  if (tracked != null)
                    StatusPill(
                      text: tracked.status,
                      bg: AppColors.amberSoft,
                      fg: AppColors.amber,
                    ),
                  if (metaBits.isNotEmpty)
                    StatusPill(
                      text: metaBits.join(' · '),
                      bg: AppColors.surfaceAlt,
                      fg: AppColors.inkSecondary,
                    ),
                ],
              ),
              if (j.excerpt.isNotEmpty) ...[
                const SizedBox(height: 9),
                Text(
                  j.excerpt,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.4, height: 1.4, color: AppColors.inkSecondary),
                ),
              ],
              if (sj.matchedSkills.isNotEmpty || sj.gapSkills.isNotEmpty) ...[
                const SizedBox(height: 9),
                Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  children: [
                    ...sj.matchedSkills.take(4).map((s) => StatusPill(text: '✓ $s', bg: AppColors.primarySoft, fg: AppColors.primary)),
                    ...sj.gapSkills.take(3).map((s) => StatusPill(text: s, bg: AppColors.surfaceAlt, fg: AppColors.inkSecondary)),
                  ],
                ),
              ],
              const SizedBox(height: 11),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
                    onPressed: () async {
                      await _upsertApp(sj, 'Saved');
                      _toast('Saved ${j.company}');
                    },
                    icon: Icon(
                      tracked != null ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    label: Text(tracked != null ? 'Saved' : 'Save', style: const TextStyle(fontSize: 12)),
                  ),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8)),
                    onPressed: () => _openJobSheet(sj),
                    icon: const Icon(Icons.open_in_new_rounded, size: 14),
                    label: const Text('Full Details & Apply', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResumeTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Upload Hero Box
        InkWell(
          onTap: _uploadingResume ? null : _uploadResume,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _profile.resumeFileName.isNotEmpty ? AppColors.primary : AppColors.border,
                width: 1.4,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: _uploadingResume
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(strokeWidth: 2.3, color: AppColors.primary),
                        )
                      : const Icon(Icons.upload_file_rounded, color: AppColors.primary, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _profile.resumeFileName.isNotEmpty
                            ? _profile.resumeFileName
                            : 'Tap to Upload Resume (PDF, TXT, MD)',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _profile.resumeFileName.isNotEmpty
                            ? '${_profile.resumeFileSizeKb} KB · Tap to upload a newer version'
                            : 'Reads PDF text natively on your phone',
                        style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.inkMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // ATS Breakdown Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ScoreRing(score: _profile.atsScore, size: 72, strokeWidth: 6.5, subtitle: 'ATS'),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${_profile.fullName}’s ATS Audit', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 3),
                          Text(
                            '${_profile.skills.length} verified skills extracted from your resume.',
                            style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _scoreBar('Skills & Keywords', _profile.skillsPts, 35),
                _scoreBar('Quantified Impact', _profile.impactPts, 20),
                _scoreBar('Resume Sections', _profile.structurePts, 30),
                _scoreBar('Contact & Proof Links', _profile.linksPts, 15),
                if (_profile.skills.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _profile.skills
                        .map((s) => StatusPill(text: '✓ $s', bg: AppColors.primarySoft, fg: AppColors.primary))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Improvements & Questions
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('How to Make Your Resume Stronger', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                ..._improvements.map((tip) => Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.tips_and_updates_outlined, size: 16, color: AppColors.amber),
                          const SizedBox(width: 8),
                          Expanded(child: Text(tip, style: const TextStyle(fontSize: 12.8, height: 1.4))),
                        ],
                      ),
                    )),
                const Divider(height: 22),
                const Text('Questions AI Asks You', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                ..._coachingQuestions.map((q) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text('• $q', style: const TextStyle(fontSize: 12.5, color: AppColors.inkSecondary)),
                    )),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Editable Profile & Resume Text
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Edit Target Role & Resume Text', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(controller: _roleCtrl, decoration: const InputDecoration(labelText: 'Target Role')),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _expCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Exp (yrs)'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _salaryCtrl, decoration: const InputDecoration(labelText: 'Expected Salary'))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _locCtrl, decoration: const InputDecoration(labelText: 'Location'))),
                    const SizedBox(width: 10),
                    Expanded(child: TextField(controller: _noticeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Notice (days)'))),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _resumeTextCtrl,
                  maxLines: 7,
                  decoration: const InputDecoration(labelText: 'Resume Text', alignLabelWithHint: true),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _saveResumeAndPreferences,
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                  label: const Text('Save, Re-Analyze & Refresh Jobs'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _scoreBar(String label, int val, int maxVal) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary)),
                Text('$val/$maxVal', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: maxVal == 0 ? 0 : (val / maxVal).clamp(0.0, 1.0),
              minHeight: 7,
              borderRadius: BorderRadius.circular(99),
              color: val / maxVal >= 0.65 ? AppColors.primary : AppColors.amber,
              backgroundColor: AppColors.surfaceAlt,
            ),
          ],
        ),
      );

  Widget _buildTrackerTab() {
    const statuses = ['Saved', 'Applied', 'Interview', 'Offer', 'Declined'];
    final filtered = _trackerFilter == 'All'
        ? _apps
        : _apps.where((a) => a.status == _trackerFilter).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['All', ...statuses].map((f) {
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(f, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  selected: _trackerFilter == f,
                  selectedColor: AppColors.primarySoft,
                  onSelected: (_) => setState(() => _trackerFilter = f),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.inbox_outlined, size: 38, color: AppColors.inkMuted),
                  const SizedBox(height: 8),
                  const Text('Your tracker is clean', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 4),
                  const Text('Save or apply to jobs from the Jobs tab to track progress and draft recruiter follow-ups here.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary)),
                ],
              ),
            ),
          )
        else
          ...filtered.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                                  Text('${a.company} · ${a.location}', style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary)),
                                ],
                              ),
                            ),
                            StatusPill(text: '${a.matchScore}%', bg: AppColors.primarySoft, fg: AppColors.primary),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: statuses.contains(a.status) ? a.status : 'Saved',
                                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                                items: statuses.map((st) => DropdownMenuItem(value: st, child: Text(st, style: const TextStyle(fontSize: 12.5)))).toList(),
                                onChanged: (v) async {
                                  if (v == null) return;
                                  setState(() => a.status = v);
                                  await widget.storage.saveApplications(widget.account.email, _apps);
                                  _toast('Updated ${a.company} → $v');
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () async {
                                final msg =
                                    'Hi ${a.company} Hiring Team,\n\nChecking in on my application for ${a.title}. I remain very excited about the team and am happy to share examples of my work.\n\nBest regards,\n${_profile.fullName}\n${_profile.email}';
                                setState(() => _followups.insert(0, msg));
                                await widget.storage.saveFollowups(widget.account.email, _followups);
                                _toast('Follow-up drafted below');
                              },
                              child: const Text('Follow-up', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                        if (a.applyUrl.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: () => _openUrl(a.applyUrl),
                            icon: const Icon(Icons.open_in_new_rounded, size: 15),
                            label: const Text('Open Official Listing', style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              )),
        if (_followups.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text('Drafted Follow-up Messages', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ..._followups.map((f) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f, style: const TextStyle(fontSize: 12.6, height: 1.45)),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: f));
                            _toast('Copied follow-up message');
                          },
                          icon: const Icon(Icons.copy_rounded, size: 15),
                          label: const Text('Copy Message'),
                        ),
                      ],
                    ),
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildCoachTab(List<ScoredJob> ranked) {
    final gaps = _topSkillGaps(ranked);
    final roleLabel = _profile.targetRole.isEmpty ? 'your target role' : _profile.targetRole;
    final question = gaps.isNotEmpty
        ? 'Many $roleLabel openings ask for ${gaps.first.key}. How would you honestly ramp up on it while delivering impact in your first 30 days?'
        : 'Tell me about a challenging project in $roleLabel — what exact decision did you make and what measurable outcome did you achieve?';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.record_voice_over_rounded, color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text('Mock Interview Coach', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 10),
                _sectionBox('Practice Question', question),
                const SizedBox(height: 10),
                TextField(
                  controller: _ivCtrl,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Write your answer (context, action, tools, metric)...',
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    final ans = _ivCtrl.text.trim();
                    if (ans.isEmpty) return _toast('Write a draft answer first.');
                    final l = ans.toLowerCase();
                    final hasMetric = RegExp(r'\d+%|\d+\s*(days|weeks|users|hours|x|ms)').hasMatch(l);
                    final hasStructure = ['first', 'then', 'because', 'result', 'so ', 'impact'].any(l.contains);
                    final sc = (40 + (ans.length > 90 ? 22 : 10) + (hasMetric ? 20 : 6) + (hasStructure ? 18 : 6)).clamp(20, 100);
                    setState(() {
                      _ivScore = sc;
                      _ivFeedback = '${hasMetric ? "✓ Quantified result included." : "• Add a measurable outcome (%, users, time saved)."}\n'
                          '${hasStructure ? "✓ Clear reasoning structure." : "• Use Context → Action → Tradeoff → Result."}';
                    });
                  },
                  child: const Text('Evaluate Answer'),
                ),
                if (_ivScore != null) ...[
                  const SizedBox(height: 10),
                  _sectionBox('Score: $_ivScore/100', _ivFeedback ?? ''),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Live Market Skill Gaps', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('Based on ${ranked.length} live job listing(s) for $roleLabel.', style: const TextStyle(fontSize: 12, color: AppColors.inkSecondary)),
                const SizedBox(height: 10),
                if (gaps.isEmpty)
                  const Text('Refresh live jobs to see trending skill gaps for your role.', style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted))
                else
                  ...gaps.map((g) => _scoreBar(g.key, g.value, gaps.first.value)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Account & Settings Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Account & Ethics', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('${_profile.fullName} · ${_profile.email}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                const Text(
                  'Stored privately on this device with salted SHA-256 passwords. JobMate AI never sells candidate data, never fabricates qualifications, and never bypasses portal protections.',
                  style: TextStyle(fontSize: 12, color: AppColors.inkSecondary, height: 1.4),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: widget.onEditOnboarding,
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Edit Setup'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                        ),
                        onPressed: widget.onSignOut,
                        icon: const Icon(Icons.logout_rounded, size: 17),
                        label: const Text('Sign Out'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
