import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

class StorageService {
  static const _kAccountsKey = 'jm_accounts_v2';
  static const _kSessionEmailKey = 'jm_session_email_v2';

  static String _userKey(String email, String suffix) =>
      'jm_u_${base64Url.encode(utf8.encode(email.toLowerCase()))}_$suffix';

  static String _hashPassword(String password, String salt) {
    final digest = sha256.convert(utf8.encode('$salt::$password'));
    return digest.toString();
  }

  static String _randomSalt() {
    final rand = Random.secure();
    return List.generate(16, (_) => rand.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  Future<Map<String, UserAccount>> _loadAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAccountsKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (k, v) => MapEntry(k, UserAccount.fromJson(v as Map<String, dynamic>)),
    );
  }

  Future<void> _saveAccounts(Map<String, UserAccount> accounts) async {
    final prefs = await SharedPreferences.getInstance();
    final map = accounts.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString(_kAccountsKey, jsonEncode(map));
  }

  Future<UserAccount?> getActiveSession() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString(_kSessionEmailKey);
    if (email == null || email.isEmpty) return null;
    final accounts = await _loadAccounts();
    return accounts[email.toLowerCase()];
  }

  Future<({UserAccount? account, String? error})> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.length < 2) {
      return (account: null, error: 'Please enter your full name.');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      return (account: null, error: 'Please enter a valid email address.');
    }
    if (password.length < 6) {
      return (account: null, error: 'Password must be at least 6 characters.');
    }

    final accounts = await _loadAccounts();
    if (accounts.containsKey(cleanEmail)) {
      return (
        account: null,
        error: 'An account with this email already exists. Try signing in.'
      );
    }

    final salt = _randomSalt();
    final account = UserAccount(
      email: cleanEmail,
      fullName: cleanName,
      salt: salt,
      passwordHash: _hashPassword(password, salt),
      createdAt: DateTime.now().toIso8601String(),
    );
    accounts[cleanEmail] = account;
    await _saveAccounts(accounts);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionEmailKey, cleanEmail);

    final starterProfile = CandidateProfile(
      fullName: cleanName,
      email: cleanEmail,
      onboardingComplete: false,
      updatedAt: DateTime.now().toIso8601String(),
    );
    await saveProfile(starterProfile);
    return (account: account, error: null);
  }

  Future<({UserAccount? account, String? error})> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      return (account: null, error: 'Enter both email and password.');
    }
    final accounts = await _loadAccounts();
    final existing = accounts[cleanEmail];
    if (existing == null) {
      return (
        account: null,
        error: 'No account found for this email. Create an account first.'
      );
    }
    final candidateHash = _hashPassword(password, existing.salt);
    if (candidateHash != existing.passwordHash) {
      return (account: null, error: 'Incorrect password. Please try again.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionEmailKey, cleanEmail);
    return (account: existing, error: null);
  }

  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionEmailKey);
  }

  Future<CandidateProfile> loadProfile(UserAccount account) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey(account.email, 'profile'));
    if (raw == null || raw.isEmpty) {
      return CandidateProfile(
        fullName: account.fullName,
        email: account.email,
      );
    }
    return CandidateProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveProfile(CandidateProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _userKey(profile.email, 'profile'),
      jsonEncode(profile.toJson()),
    );
  }

  Future<List<TrackedApplication>> loadApplications(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey(email, 'apps'));
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => TrackedApplication.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveApplications(
    String email,
    List<TrackedApplication> apps,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _userKey(email, 'apps'),
      jsonEncode(apps.map((a) => a.toJson()).toList()),
    );
  }

  Future<List<JobListing>> loadCachedJobs(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey(email, 'jobs'));
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => JobListing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveCachedJobs(String email, List<JobListing> jobs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _userKey(email, 'jobs'),
      jsonEncode(jobs.map((j) => j.toJson()).toList()),
    );
  }

  Future<List<String>> loadFollowups(String email) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_userKey(email, 'followups')) ?? [];
  }

  Future<void> saveFollowups(String email, List<String> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_userKey(email, 'followups'), items);
  }
}
