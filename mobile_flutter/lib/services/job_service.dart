import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'resume_service.dart';

class JobFetchResult {
  final List<JobListing> jobs;
  final List<String> sourcesUsed;
  final int duplicatesRemoved;
  final int suspiciousFlagged;
  final bool usedOfflineCache;
  final String? errorMessage;

  const JobFetchResult({
    required this.jobs,
    required this.sourcesUsed,
    required this.duplicatesRemoved,
    required this.suspiciousFlagged,
    required this.usedOfflineCache,
    this.errorMessage,
  });
}

class JobService {
  static String _stripHtml(String input) {
    final decoded = input
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&nbsp;', ' ');
    return decoded
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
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
        if (out.length >= 10) break;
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

  /// Fetches real, live public job listings from Remotive & Arbeitnow matching the user's query.
  static Future<JobFetchResult> fetchLiveJobs({
    required String query,
    List<JobListing> fallbackCache = const [],
  }) async {
    final cleanQuery = query.trim();
    final collected = <JobListing>[];
    final sourcesUsed = <String>[];
    String? lastError;

    // 1. Remotive Public API (remote jobs, no API key required)
    try {
      final uri = Uri.parse(
        cleanQuery.isEmpty
            ? 'https://remotive.com/api/remote-jobs?limit=25'
            : 'https://remotive.com/api/remote-jobs?search=${Uri.encodeQueryComponent(cleanQuery)}&limit=25',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final rawJobs = (json['jobs'] as List<dynamic>? ?? []);
        for (final item in rawJobs) {
          final m = item as Map<String, dynamic>;
          final title = (m['title'] ?? '').toString().trim();
          final company = (m['company_name'] ?? '').toString().trim();
          if (title.isEmpty || company.isEmpty) continue;
          final rawDesc = (m['description'] ?? '').toString();
          final desc = _stripHtml(rawDesc);
          final sal = (m['salary'] ?? '').toString().trim();
          final loc = (m['candidate_required_location'] ?? 'Remote').toString().trim();
          final pubDate = (m['publication_date'] ?? '').toString();
          final shortDate = pubDate.length >= 10 ? pubDate.substring(0, 10) : '';

          collected.add(
            JobListing(
              id: 'rem-${m['id']}',
              title: title,
              company: company,
              location: loc.isEmpty ? 'Remote' : loc,
              remote: true,
              salaryLabel: sal.isEmpty ? 'Salary not disclosed' : sal,
              source: 'Remotive Live',
              applyUrl: (m['url'] ?? '').toString(),
              description: desc.length > 420 ? '${desc.substring(0, 420)}...' : desc,
              postedAt: shortDate,
              tags: _extractTags('$title $desc', m['tags'] as List<dynamic>?),
              suspiciousSignals: _detectSuspicious(title, desc),
            ),
          );
        }
        if (rawJobs.isNotEmpty) sourcesUsed.add('Remotive');
      }
    } catch (e) {
      lastError = 'Remotive feed unreachable';
    }

    // 2. Arbeitnow Public API (global + remote jobs, no API key required)
    try {
      final uri = Uri.parse('https://www.arbeitnow.com/api/job-board-api');
      final resp = await http.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final json = jsonDecode(resp.body) as Map<String, dynamic>;
        final rawJobs = (json['data'] as List<dynamic>? ?? []);
        final queryTokens = cleanQuery
            .toLowerCase()
            .split(RegExp(r'\s+'))
            .where((t) => t.length >= 2)
            .toList();

        int added = 0;
        for (final item in rawJobs) {
          final m = item as Map<String, dynamic>;
          final title = (m['title'] ?? '').toString().trim();
          final company = (m['company_name'] ?? '').toString().trim();
          final rawDesc = (m['description'] ?? '').toString();
          final desc = _stripHtml(rawDesc);
          final haystack = '$title $company ${(m['tags'] ?? []).toString()} $desc'.toLowerCase();

          if (queryTokens.isNotEmpty &&
              !queryTokens.any((tok) => haystack.contains(tok))) {
            continue;
          }

          collected.add(
            JobListing(
              id: 'arb-${m['slug']}',
              title: title,
              company: company,
              location: (m['location'] ?? 'Remote').toString(),
              remote: m['remote'] == true,
              salaryLabel: 'Salary not disclosed',
              source: 'Arbeitnow Live',
              applyUrl: (m['url'] ?? '').toString(),
              description: desc.length > 420 ? '${desc.substring(0, 420)}...' : desc,
              postedAt: '',
              tags: _extractTags('$title $desc', m['tags'] as List<dynamic>?),
              suspiciousSignals: _detectSuspicious(title, desc),
            ),
          );
          added++;
          if (added >= 20) break;
        }
        if (added > 0) sourcesUsed.add('Arbeitnow');
      }
    } catch (_) {
      lastError ??= 'Arbeitnow feed unreachable';
    }

    if (collected.isEmpty && fallbackCache.isNotEmpty) {
      return JobFetchResult(
        jobs: fallbackCache,
        sourcesUsed: const ['Cached'],
        duplicatesRemoved: 0,
        suspiciousFlagged: fallbackCache.where((j) => j.isSuspicious).length,
        usedOfflineCache: true,
        errorMessage: 'Showing cached jobs — tap Refresh when online.',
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
      sourcesUsed: sourcesUsed,
      duplicatesRemoved: dups,
      suspiciousFlagged: unique.where((j) => j.isSuspicious).length,
      usedOfflineCache: false,
      errorMessage: unique.isEmpty ? (lastError ?? 'No live listings found for "$cleanQuery". Try a broader role like "Software", "Python", "Design", or "QA".') : null,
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
        .where((t) => t.length >= 2 && !{'and', 'for', 'the', 'with'}.contains(t))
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

      final jobHaystack = '${job.title} ${job.description} ${job.tags.join(" ")}'.toLowerCase();
      final matched = <String>[];
      final gaps = <String>[];

      for (final tag in job.tags) {
        if (userSkillsLower.contains(tag.toLowerCase())) {
          matched.add(tag);
        } else if (gaps.length < 4) {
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

      final total = (titleScore + skillScore + locScore).round().clamp(20, 99);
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
