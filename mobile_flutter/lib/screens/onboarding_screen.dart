import 'package:flutter/material.dart';

import '../models.dart';
import '../services/resume_service.dart';
import '../theme.dart';

class OnboardingScreen extends StatefulWidget {
  final CandidateProfile initialProfile;
  final Future<void> Function(CandidateProfile profile) onComplete;

  const OnboardingScreen({
    super.key,
    required this.initialProfile,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late CandidateProfile _profile;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _expCtrl;
  late final TextEditingController _salaryCtrl;
  late final TextEditingController _locCtrl;
  late final TextEditingController _skillsCtrl;
  bool _uploading = false;
  bool _saving = false;
  String? _status;

  static const _popularRoles = [
    'Software Engineer',
    'Flutter Developer',
    'Frontend Developer',
    'Backend Developer',
    'QA Engineer',
    'Data Analyst',
    'UI/UX Designer',
    'Product Manager',
    'Digital Marketing',
  ];

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile;
    _roleCtrl = TextEditingController(text: _profile.targetRole);
    _expCtrl = TextEditingController(
      text: _profile.experienceYears > 0 ? '${_profile.experienceYears}' : '',
    );
    _salaryCtrl = TextEditingController(text: _profile.expectedSalary);
    _locCtrl = TextEditingController(text: _profile.preferredLocation);
    _skillsCtrl = TextEditingController(text: _profile.skills.join(', '));
  }

  @override
  void dispose() {
    _roleCtrl.dispose();
    _expCtrl.dispose();
    _salaryCtrl.dispose();
    _locCtrl.dispose();
    _skillsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickResume() async {
    setState(() {
      _uploading = true;
      _status = null;
    });
    final picked = await ResumeService.pickAndExtractResume();
    if (!mounted) return;
    if (picked.error != null) {
      setState(() {
        _uploading = false;
        _status = picked.error;
      });
      return;
    }
    if (picked.text == null) {
      setState(() => _uploading = false);
      return;
    }
    final analysis = ResumeService.analyze(
      current: _profile.copyWith(targetRole: _roleCtrl.text.trim()),
      resumeText: picked.text!,
      fileName: picked.fileName,
      fileSizeKb: picked.sizeKb,
    );
    setState(() {
      _uploading = false;
      _profile = analysis.updatedProfile;
      if (_roleCtrl.text.trim().isEmpty && _profile.targetRole.isNotEmpty) {
        _roleCtrl.text = _profile.targetRole;
      }
      if (_expCtrl.text.trim().isEmpty && _profile.experienceYears > 0) {
        _expCtrl.text = _profile.experienceYears.toString();
      }
      _skillsCtrl.text = _profile.skills.join(', ');
      _status = 'Parsed ${picked.fileName} (${picked.sizeKb} KB) · ATS ${_profile.atsScore}/100';
    });
  }

  Future<void> _finish() async {
    final role = _roleCtrl.text.trim();
    if (role.isEmpty) {
      setState(() => _status = 'Please enter or select your target role so we fetch the right jobs.');
      return;
    }
    setState(() => _saving = true);
    final parsedSkills = _skillsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final updated = _profile.copyWith(
      targetRole: role,
      experienceYears: double.tryParse(_expCtrl.text.trim()) ?? _profile.experienceYears,
      expectedSalary: _salaryCtrl.text.trim(),
      preferredLocation: _locCtrl.text.trim().isEmpty ? 'Remote / India' : _locCtrl.text.trim(),
      skills: parsedSkills,
      onboardingComplete: true,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await widget.onComplete(updated);
  }

  @override
  Widget build(BuildContext context) {
    final firstName = _profile.fullName.trim().split(' ').first;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Personalize Your Search', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Welcome, $firstName 👋',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.5),
              ),
              const SizedBox(height: 4),
              const Text(
                'Upload your resume or tell us what roles you actually want. JobMate AI will never show unrelated jobs or another person’s profile.',
                style: TextStyle(fontSize: 13.5, color: AppColors.inkSecondary, height: 1.4),
              ),
              const SizedBox(height: 16),

              // Real Resume Upload Card
              InkWell(
                onTap: _uploading ? null : _pickResume,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _profile.resumeFileName.isNotEmpty
                        ? AppColors.primarySoft
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: _profile.resumeFileName.isNotEmpty
                          ? AppColors.primary
                          : AppColors.border,
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: _profile.resumeFileName.isNotEmpty
                              ? AppColors.primary
                              : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: _uploading
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primary),
                              )
                            : Icon(
                                _profile.resumeFileName.isNotEmpty
                                    ? Icons.check_circle_outline_rounded
                                    : Icons.upload_file_rounded,
                                color: _profile.resumeFileName.isNotEmpty
                                    ? Colors.white
                                    : AppColors.primary,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _profile.resumeFileName.isNotEmpty
                                  ? _profile.resumeFileName
                                  : 'Upload Resume (PDF, TXT, MD)',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _profile.resumeFileName.isNotEmpty
                                  ? 'Tap to replace · ATS ${_profile.atsScore}/100 · ${_profile.skills.length} skills found'
                                  : 'Auto-extracts skills, experience & ATS score',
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
              if (_status != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _status!.startsWith('Parsed')
                        ? AppColors.primarySoft
                        : AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _status!,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _status!.startsWith('Parsed')
                          ? AppColors.primary
                          : const Color(0xFF7D4B00),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Your Job Preferences',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _roleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Target Role *',
                          hintText: 'e.g. Flutter Developer, Software Engineer, Designer',
                          prefixIcon: Icon(Icons.work_outline_rounded, size: 20),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _popularRoles.map((role) {
                          final selected = _roleCtrl.text.trim().toLowerCase() == role.toLowerCase();
                          return ChoiceChip(
                            label: Text(role, style: const TextStyle(fontSize: 11.5)),
                            selected: selected,
                            selectedColor: AppColors.primarySoft,
                            onSelected: (_) => setState(() => _roleCtrl.text = role),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _expCtrl,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Experience (yrs)',
                                hintText: 'e.g. 2',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _salaryCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Expected Salary',
                                hintText: 'e.g. ₹10–15 LPA',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _locCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Preferred Location',
                          hintText: 'e.g. Remote, India, Bengaluru, Hyderabad',
                          prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _skillsCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Your Skills (comma-separated)',
                          hintText: 'e.g. Flutter, Python, SQL, Figma',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: _saving ? null : _finish,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(_saving ? 'Setting up...' : 'Find My Matching Jobs'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
