import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'resume_service.dart';

class JobFetchResult {
  final List<JobListing> jobs;
  final List<String> sourcesUsed;
  final int totalScanned;
  final int duplicatesRemoved;
  final int suspiciousFlagged;
  final bool usedOfflineCache;
  final String? errorMessage;

  const JobFetchResult({
    required this.jobs,
    required this.sourcesUsed,
    required this.totalScanned,
    required this.duplicatesRemoved,
    required this.suspiciousFlagged,
    required this.usedOfflineCache,
    this.errorMessage,
  });
}

class ExternalBoardLink {
  final String name;
  final String subtitle;
  final String url;
  const ExternalBoardLink({
    required this.name,
    required this.subtitle,
    required this.url,
  });
}

class JobService {
  static const _headers = {'User-Agent': 'JobMateAI/0.3.0 (Android)'};

  /// Converts rich HTML descriptions into clean readable structured text with bullets and paragraphs.
  static String formatHtmlDescription(String input) {
    if (input.trim().isEmpty) return '';
    var s = input
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'")
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&ndash;', '–')
        .replaceAll('&mdash;', '—')
        .replaceAll('&bull;', '•')
        .replaceAll('&rsquo;', '’')
        .replaceAll('&lsquo;', '‘')
        .replaceAll('&rdquo;', '”')
        .replaceAll('&ldquo;', '“');

    // Preserve structure before stripping tags
    s = s
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</div\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ')
        .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '')
        .replaceAll(RegExp(r'<h[1-6][^>]*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</h[1-6]\s*>', caseSensitive: false), '\n');

    s = s.replaceAll(RegExp(r'<[^>]+>'), ' ');
    // Clean excess horizontal whitespace while preserving newlines
    s = s
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .join('\n');
    s = s.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    // Cap absurdly huge payloads cleanly
    return s.length > 6000 ? '${s.substring(0, 6000).trim()}…' : s;
  }

  static String _buildExcerpt(String formatted, {String fallback = ''}) {
    final base = fallback.trim().isNotEmpty ? formatHtmlDescription(fallback) : formatted;
    final flat = base.replaceAll('\n', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (flat.length <= 160) return flat;
    return '${flat.substring(0, 157).trim()}…';
  }

  static String _formatJobType(dynamic raw) {
    if (raw == null) return '';
    if (raw is List) return raw.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).join(', ');
    final s = raw.toString().replaceAll('_', ' ').trim();
    if (s.isEmpty) return '';
    return s
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static String _formatSalaryRange(dynamic minSal, dynamic maxSal, dynamic currency) {
    final minN = minSal is num ? minSal : num.tryParse('${minSal ?? ''}');
    final maxN = maxSal is num ? maxSal : num.tryParse('${maxSal ?? ''}');
    if ((minN == null || minN <= 0) && (maxN == null || maxN <= 0)) return 'Salary not disclosed';
    final cur = (currency ?? 'USD').toString().trim();
    String fmt(num n) {
      if (n >= 1000) {
        final k = n / 1000;
        return k == k.roundToDouble() ? '${k.round()}k' : '${k.toStringAsFixed(1)}k';
      }
      return n.round().toString();
    }
    if (minN != null && minN > 0 && maxN != null && maxN > 0) {
      return '$cur ${fmt(minN)}–${fmt(maxN)} / yr';
    }
    final single = (minN != null && minN > 0) ? minN : maxN!;
    return '$cur ${fmt(single)} / yr';
  }

  static String _shortDate(dynamic raw) {
    final s = (raw ?? '').toString().trim();
    if (s.length >= 10 && RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(s)) {
      return s.substring(0, 10);
    }
    return '';
  }

  static List<String> _extractTags(String text, List<dynamic>? rawTags) {
    final out = <String>{};
    if (rawTags != null) {
      for (final t in rawTags) {
        final s = t.toString().trim();
        if (s.isNotEmpty && s.length <= 24) out.add(s);
      }
    }
    final lower = text.toLowerCase();
    for (final skill in ResumeService.skillCatalog) {
      final escaped = RegExp.escape(skill.toLowerCase());
      if (RegExp(r'(?<![a-z0-9])' + escaped + r'(?![a-z0-9])').hasMatch(lower)) {
        out.add(skill);
        if (out.length >= 12) break;
      }
    }
    return out.toList();
  }

  static List<String> _detectSuspicious(String title, String desc) {
    final lower = '$title $desc'.toLowerCase();
    final flags = <String>[];
    if (lower.contains('registration fee') ||
        lower.contains('security deposit') ||
        lower.contains('pay to apply') ||
        lower.contains('wire transfer')) {
      flags.add('Mentions upfront fee or deposit');
    }
    if (lower.contains('telegram') && lower.contains('guaranteed')) {
      flags.add('Off-platform chat + guaranteed offer claim');
    }
    return flags;
  }

  static bool _matchesQuery(JobListing job, List<String> tokens) {
    if (tokens.isEmpty) return true;
    final hay = '${job.title} ${job.company} ${job.category} ${job.tags.join(" ")} ${job.excerpt}'.toLowerCase();
    return tokens.any((t) => hay.contains(t));
  }

  static Future<List<JobListing>> _fetchRemotive(String query) async {
    final out = <JobListing>[];
    final uri = Uri.parse(
      query.isEmpty
          ? 'https://remotive.com/api/remote-jobs?limit=50'
          : 'https://remotive.com/api/remote-jobs?search=${Uri.encodeQueryComponent(query)}&limit=50',
    );
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return out;
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final raw = (data['jobs'] as List<dynamic>? ?? []);
    for (final item in raw) {
      final m = item as Map<String, dynamic>;
      final title = (m['title'] ?? '').toString().trim();
      final company = (m['company_name'] ?? '').toString().trim();
      if (title.isEmpty || company.isEmpty) continue;
      final fullDesc = formatHtmlDescription((m['description'] ?? '').toString());
      final sal = (m['salary'] ?? '').toString().trim();
      final loc = (m['candidate_required_location'] ?? 'Remote').toString().trim();
      final url = (m['url'] ?? '').toString();
      out.add(JobListing(
        id: 'rem-${m['id']}',
        title: title,
        company: company,
        companyLogoUrl: (m['company_logo'] ?? m['company_logo_url'] ?? '').toString(),
        location: loc.isEmpty ? 'Remote' : loc,
        remote: true,
        salaryLabel: sal.isEmpty ? 'Salary not disclosed' : sal,
        jobType: _formatJobType(m['job_type']),
        experienceLevel: '',
        category: (m['category'] ?? '').toString().trim(),
        excerpt: _buildExcerpt(fullDesc),
        source: 'Remotive',
        sourceUrl: url,
        applyUrl: url,
        description: fullDesc,
        postedAt: _shortDate(m['publication_date']),
        tags: _extractTags('$title $fullDesc', m['tags'] as List<dynamic>?),
        suspiciousSignals: _detectSuspicious(title, fullDesc),
      ));
    }
    return out;
  }

  static Future<List<JobListing>> _fetchHimalayas(List<String> tokens) async {
    final out = <JobListing>[];
    final uri = Uri.parse('https://himalayas.app/jobs/api?limit=50');
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return out;
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final raw = (data['jobs'] as List<dynamic>? ?? []);
    for (final item in raw) {
      final m = item as Map<String, dynamic>;
      final title = (m['title'] ?? '').toString().trim();
      final company = (m['companyName'] ?? '').toString().trim();
      if (title.isEmpty || company.isEmpty) continue;
      final fullDesc = formatHtmlDescription((m['description'] ?? '').toString());
      final locList = (m['locationRestrictions'] as List<dynamic>? ?? [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final seniorList = (m['seniority'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
      final cats = (m['categories'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
      final apply = (m['applicationLink'] ?? m['guid'] ?? '').toString();
      final job = JobListing(
        id: 'him-${m['guid'].hashCode}',
        title: title,
        company: company,
        companyLogoUrl: (m['companyLogo'] ?? '').toString(),
        location: locList.isEmpty ? 'Worldwide Remote' : 'Remote · ${locList.take(3).join(", ")}',
        remote: true,
        salaryLabel: _formatSalaryRange(m['minSalary'], m['maxSalary'], m['currency']),
        jobType: _formatJobType(m['employmentType']),
        experienceLevel: seniorList.join(', '),
        category: cats.isNotEmpty ? cats.first : '',
        excerpt: _buildExcerpt(fullDesc, fallback: (m['excerpt'] ?? '').toString()),
        source: 'Himalayas',
        sourceUrl: apply,
        applyUrl: apply,
        description: fullDesc,
        postedAt: _shortDate(m['pubDate']),
        tags: _extractTags('$title $fullDesc', cats),
        suspiciousSignals: _detectSuspicious(title, fullDesc),
      );
      if (tokens.isEmpty || _matchesQuery(job, tokens)) out.add(job);
    }
    return out;
  }

  static Future<List<JobListing>> _fetchJobicy(List<String> tokens) async {
    final out = <JobListing>[];
    final uri = Uri.parse('https://jobicy.com/api/v2/remote-jobs?count=50');
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return out;
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final raw = (data['jobs'] as List<dynamic>? ?? []);
    for (final item in raw) {
      final m = item as Map<String, dynamic>;
      final title = (m['jobTitle'] ?? '').toString().trim();
      final company = (m['companyName'] ?? '').toString().trim();
      if (title.isEmpty || company.isEmpty) continue;
      final fullDesc = formatHtmlDescription((m['jobDescription'] ?? '').toString());
      final industries = (m['jobIndustry'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
      final url = (m['url'] ?? '').toString();
      final geo = (m['jobGeo'] ?? 'Remote').toString().trim();
      final job = JobListing(
        id: 'jcy-${m['id']}',
        title: title,
        company: company,
        companyLogoUrl: (m['companyLogo'] ?? '').toString(),
        location: geo.isEmpty ? 'Remote' : geo,
        remote: true,
        salaryLabel: _formatSalaryRange(m['salaryMin'], m['salaryMax'], m['salaryCurrency']),
        jobType: _formatJobType(m['jobType']),
        experienceLevel: (m['jobLevel'] ?? '').toString().trim(),
        category: industries.isNotEmpty ? industries.first : '',
        excerpt: _buildExcerpt(fullDesc, fallback: (m['jobExcerpt'] ?? '').toString()),
        source: 'Jobicy',
        sourceUrl: url,
        applyUrl: url,
        description: fullDesc,
        postedAt: _shortDate(m['pubDate']),
        tags: _extractTags('$title $fullDesc', industries),
        suspiciousSignals: _detectSuspicious(title, fullDesc),
      );
      if (tokens.isEmpty || _matchesQuery(job, tokens)) out.add(job);
    }
    return out;
  }

  static Future<List<JobListing>> _fetchRemoteOk(List<String> tokens) async {
    final out = <JobListing>[];
    final uri = Uri.parse('https://remoteok.com/api');
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return out;
    final list = jsonDecode(resp.body) as List<dynamic>;
    for (var i = 1; i < list.length; i++) {
      final m = list[i] as Map<String, dynamic>;
      final title = (m['position'] ?? '').toString().trim();
      final company = (m['company'] ?? '').toString().trim();
      if (title.isEmpty || company.isEmpty) continue;
      final fullDesc = formatHtmlDescription((m['description'] ?? '').toString());
      final loc = (m['location'] ?? 'Remote').toString().trim();
      final sourceUrl = (m['url'] ?? '').toString();
      final applyUrl = (m['apply_url'] ?? sourceUrl).toString();
      final job = JobListing(
        id: 'rok-${m['id']}',
        title: title,
        company: company,
        companyLogoUrl: (m['company_logo'] ?? m['logo'] ?? '').toString(),
        location: loc.isEmpty ? 'Worldwide Remote' : loc,
        remote: true,
        salaryLabel: _formatSalaryRange(m['salary_min'], m['salary_max'], 'USD'),
        jobType: 'Remote',
        experienceLevel: '',
        category: '',
        excerpt: _buildExcerpt(fullDesc),
        source: 'Remote OK',
        sourceUrl: sourceUrl,
        applyUrl: applyUrl.isNotEmpty ? applyUrl : sourceUrl,
        description: fullDesc,
        postedAt: _shortDate(m['date']),
        tags: _extractTags('$title $fullDesc', m['tags'] as List<dynamic>?),
        suspiciousSignals: _detectSuspicious(title, fullDesc),
      );
      if (tokens.isEmpty || _matchesQuery(job, tokens)) out.add(job);
    }
    return out;
  }

  static Future<List<JobListing>> _fetchArbeitnow(List<String> tokens, {int page = 1}) async {
    final out = <JobListing>[];
    final uri = Uri.parse('https://www.arbeitnow.com/api/job-board-api?page=$page');
    final resp = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 12));
    if (resp.statusCode != 200) return out;
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final raw = (data['data'] as List<dynamic>? ?? []);
    for (final item in raw) {
      final m = item as Map<String, dynamic>;
      final title = (m['title'] ?? '').toString().trim();
      final company = (m['company_name'] ?? '').toString().trim();
      if (title.isEmpty || company.isEmpty) continue;
      final fullDesc = formatHtmlDescription((m['description'] ?? '').toString());
      final url = (m['url'] ?? '').toString();
      final jobTypes = (m['job_types'] as List<dynamic>? ?? []).map((e) => e.toString()).toList();
      final job = JobListing(
        id: 'arb-${m['slug']}',
        title: title,
        company: company,
        companyLogoUrl: '',
        location: (m['location'] ?? 'Remote').toString(),
        remote: m['remote'] == true,
        salaryLabel: 'Salary not disclosed',
        jobType: jobTypes.join(', '),
        experienceLevel: '',
        category: '',
        excerpt: _buildExcerpt(fullDesc),
        source: 'Arbeitnow',
        sourceUrl: url,
        applyUrl: url,
        description: fullDesc,
        postedAt: '',
        tags: _extractTags('$title $fullDesc', m['tags'] as List<dynamic>?),
        suspiciousSignals: _detectSuspicious(title, fullDesc),
      );
      if (tokens.isEmpty || _matchesQuery(job, tokens)) out.add(job);
    }
    return out;
  }

  /// Generates smart one-tap India + Global deep-search links for major authorized portals.
  static List<ExternalBoardLink> buildBoardSearchLinks({
    required String role,
    required String location,
  }) {
    final q = role.trim().isEmpty ? 'Software Engineer' : role.trim();
    final loc = location.trim().isEmpty ? 'India' : location.trim();
    final encQ = Uri.encodeQueryComponent(q);
    final encLoc = Uri.encodeQueryComponent(loc);
    final naukriSlug = q.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
    final internSlug = q.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');

    return [
      ExternalBoardLink(
        name: 'LinkedIn Jobs',
        subtitle: 'Live roles in $loc',
        url: 'https://www.linkedin.com/jobs/search/?keywords=$encQ&location=$encLoc',
      ),
      ExternalBoardLink(
        name: 'Naukri',
        subtitle: 'India top portal',
        url: 'https://www.naukri.com/$naukriSlug-jobs',
      ),
      ExternalBoardLink(
        name: 'Indeed India',
        subtitle: 'Direct & local postings',
        url: 'https://in.indeed.com/jobs?q=$encQ&l=$encLoc',
      ),
      ExternalBoardLink(
        name: 'Foundit',
        subtitle: 'India tech & corporate',
        url: 'https://www.foundit.in/srp/results?query=$encQ',
      ),
      ExternalBoardLink(
        name: 'Wellfound',
        subtitle: 'Startups & equity roles',
        url: 'https://wellfound.com/jobs',
      ),
      ExternalBoardLink(
        name: 'Internshala',
        subtitle: 'Freshers & internships',
        url: 'https://internshala.com/jobs/$internSlug-jobs/',
      ),
    ];
  }

  /// Fetches live public job postings across 5 authorized sources in parallel.
  static Future<JobFetchResult> fetchLiveJobs({
    required String query,
    List<JobListing> fallbackCache = const [],
  }) async {
    final cleanQuery = query.trim();
    final tokens = cleanQuery
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9+#]+'))
        .where((t) => t.length >= 2 && !{'and', 'for', 'the', 'with', 'job', 'jobs'}.contains(t))
        .toList();

    final collected = <JobListing>[];
    final sourcesUsed = <String>{};

    Future<List<JobListing>> safe(String sourceName, Future<List<JobListing>> fn) async {
      try {
        final items = await fn;
        if (items.isNotEmpty) sourcesUsed.add(sourceName);
        return items;
      } catch (_) {
        return const [];
      }
    }

    final batches = await Future.wait([
      safe('Remotive', _fetchRemotive(cleanQuery)),
      safe('Himalayas', _fetchHimalayas(tokens)),
      safe('Jobicy', _fetchJobicy(tokens)),
      safe('Remote OK', _fetchRemoteOk(tokens)),
      safe('Arbeitnow', _fetchArbeitnow(tokens, page: 1)),
      safe('Arbeitnow', _fetchArbeitnow(tokens, page: 2)),
    ]);

    for (final b in batches) {
      collected.addAll(b);
    }

    // If strict keyword returned very few results (< 8), widen seamlessly with unfiltered global live feed!
    if (collected.length < 8 && tokens.isNotEmpty) {
      final wideBatches = await Future.wait([
        safe('Himalayas', _fetchHimalayas(const [])),
        safe('Jobicy', _fetchJobicy(const [])),
        safe('Remote OK', _fetchRemoteOk(const [])),
      ]);
      for (final b in wideBatches) {
        collected.addAll(b);
      }
    }

    final totalScanned = collected.length;
    if (collected.isEmpty && fallbackCache.isNotEmpty) {
      return JobFetchResult(
        jobs: fallbackCache,
        sourcesUsed: const ['Cached'],
        totalScanned: fallbackCache.length,
        duplicatesRemoved: 0,
        suspiciousFlagged: fallbackCache.where((j) => j.isSuspicious).length,
        usedOfflineCache: true,
        errorMessage: 'Offline mode — showing cached listings. Tap Refresh when connected.',
      );
    }

    // Deduplicate across feeds
    final seen = <String>{};
    final unique = <JobListing>[];
    int dups = 0;
    for (final job in collected) {
      final key = '${job.company.toLowerCase()}|${job.title.toLowerCase()}';
      if (seen.contains(key)) {
        dups++;
        continue;
      }
      seen.add(key);
      unique.add(job);
    }

    return JobFetchResult(
      jobs: unique,
      sourcesUsed: sourcesUsed.toList(),
      totalScanned: totalScanned,
      duplicatesRemoved: dups,
      suspiciousFlagged: unique.where((j) => j.isSuspicious).length,
      usedOfflineCache: false,
      errorMessage: unique.isEmpty
          ? 'No live listings reachable right now. Try the LinkedIn / Naukri / Indeed buttons below or tap Refresh.'
          : null,
    );
  }

  /// Transparent 0–100 weighted matching against the user's real role, skills, and location.
  static List<ScoredJob> rankJobs(
    List<JobListing> jobs,
    CandidateProfile profile, {
    String extraSearch = '',
  }) {
    final userSkillsLower = {for (final s in profile.skills) s.toLowerCase()};
    final roleTokens = '${profile.targetRole} $extraSearch'
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9+#]+'))
        .where((t) => t.length >= 2 && !{'and', 'for', 'the', 'with', 'job', 'jobs'}.contains(t))
        .toSet();
    final prefLocLower = profile.preferredLocation.toLowerCase();

    final scored = jobs.map((job) {
      if (job.isSuspicious) {
        return ScoredJob(
          job: job,
          matchScore: 12,
          matchedSkills: const [],
          gapSkills: const [],
          matchLabel: 'Blocked',
        );
      }

      final jobHaystack =
          '${job.title} ${job.category} ${job.tags.join(" ")} ${job.excerpt}'.toLowerCase();
      final matched = <String>[];
      final gaps = <String>[];

      for (final tag in job.tags) {
        if (userSkillsLower.contains(tag.toLowerCase())) {
          matched.add(tag);
        } else if (gaps.length < 5) {
          gaps.add(tag);
        }
      }

      // 1) Title / Role alignment (45 pts)
      double titleScore = 22;
      if (roleTokens.isNotEmpty) {
        final titleLower = job.title.toLowerCase();
        final titleHits = roleTokens.where((t) => titleLower.contains(t)).length;
        final bodyHits = roleTokens.where((t) => jobHaystack.contains(t)).length;
        titleScore = min(
          45,
          (titleHits / roleTokens.length) * 35 + (bodyHits / roleTokens.length) * 14,
        );
      }

      // 2) Skill overlap (35 pts)
      double skillScore = userSkillsLower.isEmpty ? 15 : 10;
      if (userSkillsLower.isNotEmpty) {
        final denom = max(1, min(job.tags.length, 6));
        skillScore = min(35, (matched.length / denom) * 35);
      }

      // 3) Location / Remote compatibility (20 pts)
      double locScore = 10;
      final locLower = job.location.toLowerCase();
      if (job.remote &&
          (prefLocLower.contains('remote') ||
              prefLocLower.contains('anywhere') ||
              locLower.contains('worldwide') ||
              locLower.contains('india') ||
              prefLocLower.isEmpty)) {
        locScore = 20;
      } else if (prefLocLower.isNotEmpty &&
          prefLocLower
              .split(RegExp(r'[,/]+'))
              .any((p) => p.trim().isNotEmpty && locLower.contains(p.trim()))) {
        locScore = 20;
      } else if (job.remote) {
        locScore = 15;
      }

      final total = (titleScore + skillScore + locScore).round().clamp(18, 99);
      final label = total >= 82
          ? 'Strong Match'
          : total >= 65
              ? 'Good Match'
              : 'Worth Reviewing';

      return ScoredJob(
        job: job,
        matchScore: total,
        matchedSkills: matched,
        gapSkills: gaps,
        matchLabel: label,
      );
    }).toList();

    scored.sort((a, b) {
      if (a.job.isSuspicious != b.job.isSuspicious) {
        return a.job.isSuspicious ? 1 : -1;
      }
      return b.matchScore.compareTo(a.matchScore);
    });
    return scored;
  }
}
