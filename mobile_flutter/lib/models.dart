class UserAccount {
  final String email;
  final String fullName;
  final String salt;
  final String passwordHash;
  final String createdAt;

  const UserAccount({
    required this.email,
    required this.fullName,
    required this.salt,
    required this.passwordHash,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'email': email,
        'fullName': fullName,
        'salt': salt,
        'passwordHash': passwordHash,
        'createdAt': createdAt,
      };

  factory UserAccount.fromJson(Map<String, dynamic> j) => UserAccount(
        email: j['email'] as String,
        fullName: j['fullName'] as String,
        salt: j['salt'] as String,
        passwordHash: j['passwordHash'] as String,
        createdAt: (j['createdAt'] ?? '') as String,
      );
}

class CandidateProfile {
  final String fullName;
  final String email;
  final String phone;
  final String targetRole;
  final double experienceYears;
  final String expectedSalary;
  final String preferredLocation;
  final String noticePeriodDays;
  final List<String> skills;
  final String resumeFileName;
  final int resumeFileSizeKb;
  final String resumeText;
  final int atsScore;
  final int skillsPts;
  final int impactPts;
  final int structurePts;
  final int linksPts;
  final bool onboardingComplete;
  final String updatedAt;

  const CandidateProfile({
    required this.fullName,
    required this.email,
    this.phone = '',
    this.targetRole = '',
    this.experienceYears = 0,
    this.expectedSalary = '',
    this.preferredLocation = 'Remote / India',
    this.noticePeriodDays = '30',
    this.skills = const [],
    this.resumeFileName = '',
    this.resumeFileSizeKb = 0,
    this.resumeText = '',
    this.atsScore = 0,
    this.skillsPts = 0,
    this.impactPts = 0,
    this.structurePts = 0,
    this.linksPts = 0,
    this.onboardingComplete = false,
    this.updatedAt = '',
  });

  CandidateProfile copyWith({
    String? fullName,
    String? email,
    String? phone,
    String? targetRole,
    double? experienceYears,
    String? expectedSalary,
    String? preferredLocation,
    String? noticePeriodDays,
    List<String>? skills,
    String? resumeFileName,
    int? resumeFileSizeKb,
    String? resumeText,
    int? atsScore,
    int? skillsPts,
    int? impactPts,
    int? structurePts,
    int? linksPts,
    bool? onboardingComplete,
    String? updatedAt,
  }) {
    return CandidateProfile(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      targetRole: targetRole ?? this.targetRole,
      experienceYears: experienceYears ?? this.experienceYears,
      expectedSalary: expectedSalary ?? this.expectedSalary,
      preferredLocation: preferredLocation ?? this.preferredLocation,
      noticePeriodDays: noticePeriodDays ?? this.noticePeriodDays,
      skills: skills ?? this.skills,
      resumeFileName: resumeFileName ?? this.resumeFileName,
      resumeFileSizeKb: resumeFileSizeKb ?? this.resumeFileSizeKb,
      resumeText: resumeText ?? this.resumeText,
      atsScore: atsScore ?? this.atsScore,
      skillsPts: skillsPts ?? this.skillsPts,
      impactPts: impactPts ?? this.impactPts,
      structurePts: structurePts ?? this.structurePts,
      linksPts: linksPts ?? this.linksPts,
      onboardingComplete: onboardingComplete ?? this.onboardingComplete,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'targetRole': targetRole,
        'experienceYears': experienceYears,
        'expectedSalary': expectedSalary,
        'preferredLocation': preferredLocation,
        'noticePeriodDays': noticePeriodDays,
        'skills': skills,
        'resumeFileName': resumeFileName,
        'resumeFileSizeKb': resumeFileSizeKb,
        'resumeText': resumeText,
        'atsScore': atsScore,
        'skillsPts': skillsPts,
        'impactPts': impactPts,
        'structurePts': structurePts,
        'linksPts': linksPts,
        'onboardingComplete': onboardingComplete,
        'updatedAt': updatedAt,
      };

  factory CandidateProfile.fromJson(Map<String, dynamic> j) => CandidateProfile(
        fullName: (j['fullName'] ?? '') as String,
        email: (j['email'] ?? '') as String,
        phone: (j['phone'] ?? '') as String,
        targetRole: (j['targetRole'] ?? '') as String,
        experienceYears: ((j['experienceYears'] ?? 0) as num).toDouble(),
        expectedSalary: (j['expectedSalary'] ?? '') as String,
        preferredLocation: (j['preferredLocation'] ?? 'Remote / India') as String,
        noticePeriodDays: (j['noticePeriodDays'] ?? '30') as String,
        skills: ((j['skills'] ?? const []) as List).cast<String>(),
        resumeFileName: (j['resumeFileName'] ?? '') as String,
        resumeFileSizeKb: ((j['resumeFileSizeKb'] ?? 0) as num).toInt(),
        resumeText: (j['resumeText'] ?? '') as String,
        atsScore: ((j['atsScore'] ?? 0) as num).toInt(),
        skillsPts: ((j['skillsPts'] ?? 0) as num).toInt(),
        impactPts: ((j['impactPts'] ?? 0) as num).toInt(),
        structurePts: ((j['structurePts'] ?? 0) as num).toInt(),
        linksPts: ((j['linksPts'] ?? 0) as num).toInt(),
        onboardingComplete: (j['onboardingComplete'] ?? false) as bool,
        updatedAt: (j['updatedAt'] ?? '') as String,
      );
}

class JobListing {
  final String id;
  final String title;
  final String company;
  final String companyLogoUrl;
  final String location;
  final bool remote;
  final String salaryLabel;
  final String jobType;
  final String experienceLevel;
  final String category;
  final String excerpt;
  final String source;
  final String sourceUrl;
  final String applyUrl;
  final String description;
  final String postedAt;
  final List<String> tags;
  final List<String> suspiciousSignals;

  const JobListing({
    required this.id,
    required this.title,
    required this.company,
    this.companyLogoUrl = '',
    required this.location,
    required this.remote,
    required this.salaryLabel,
    this.jobType = '',
    this.experienceLevel = '',
    this.category = '',
    this.excerpt = '',
    required this.source,
    this.sourceUrl = '',
    required this.applyUrl,
    required this.description,
    required this.postedAt,
    required this.tags,
    this.suspiciousSignals = const [],
  });

  bool get isSuspicious => suspiciousSignals.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'company': company,
        'companyLogoUrl': companyLogoUrl,
        'location': location,
        'remote': remote,
        'salaryLabel': salaryLabel,
        'jobType': jobType,
        'experienceLevel': experienceLevel,
        'category': category,
        'excerpt': excerpt,
        'source': source,
        'sourceUrl': sourceUrl,
        'applyUrl': applyUrl,
        'description': description,
        'postedAt': postedAt,
        'tags': tags,
        'suspiciousSignals': suspiciousSignals,
      };

  factory JobListing.fromJson(Map<String, dynamic> j) => JobListing(
        id: j['id'] as String,
        title: j['title'] as String,
        company: j['company'] as String,
        companyLogoUrl: (j['companyLogoUrl'] ?? '') as String,
        location: (j['location'] ?? 'Remote') as String,
        remote: (j['remote'] ?? true) as bool,
        salaryLabel: (j['salaryLabel'] ?? 'Not disclosed') as String,
        jobType: (j['jobType'] ?? '') as String,
        experienceLevel: (j['experienceLevel'] ?? '') as String,
        category: (j['category'] ?? '') as String,
        excerpt: (j['excerpt'] ?? '') as String,
        source: (j['source'] ?? 'Public Feed') as String,
        sourceUrl: (j['sourceUrl'] ?? '') as String,
        applyUrl: (j['applyUrl'] ?? '') as String,
        description: (j['description'] ?? '') as String,
        postedAt: (j['postedAt'] ?? '') as String,
        tags: ((j['tags'] ?? const []) as List).cast<String>(),
        suspiciousSignals:
            ((j['suspiciousSignals'] ?? const []) as List).cast<String>(),
      );
}

class ScoredJob {
  final JobListing job;
  final int matchScore;
  final List<String> matchedSkills;
  final List<String> gapSkills;
  final String matchLabel;

  const ScoredJob({
    required this.job,
    required this.matchScore,
    required this.matchedSkills,
    required this.gapSkills,
    required this.matchLabel,
  });
}

class TrackedApplication {
  final String id;
  final String jobId;
  final String title;
  final String company;
  final String location;
  final String salaryLabel;
  final String applyUrl;
  final int matchScore;
  String status;
  String updatedAt;
  String note;

  TrackedApplication({
    required this.id,
    required this.jobId,
    required this.title,
    required this.company,
    required this.location,
    required this.salaryLabel,
    required this.applyUrl,
    required this.matchScore,
    required this.status,
    required this.updatedAt,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'jobId': jobId,
        'title': title,
        'company': company,
        'location': location,
        'salaryLabel': salaryLabel,
        'applyUrl': applyUrl,
        'matchScore': matchScore,
        'status': status,
        'updatedAt': updatedAt,
        'note': note,
      };

  factory TrackedApplication.fromJson(Map<String, dynamic> j) =>
      TrackedApplication(
        id: j['id'] as String,
        jobId: j['jobId'] as String,
        title: j['title'] as String,
        company: j['company'] as String,
        location: (j['location'] ?? '') as String,
        salaryLabel: (j['salaryLabel'] ?? '') as String,
        applyUrl: (j['applyUrl'] ?? '') as String,
        matchScore: ((j['matchScore'] ?? 0) as num).toInt(),
        status: (j['status'] ?? 'Saved') as String,
        updatedAt: (j['updatedAt'] ?? '') as String,
        note: (j['note'] ?? '') as String,
      );
}

class ChatMessage {
  final bool isUser;
  final String text;
  const ChatMessage(this.isUser, this.text);
}
