import 'package:flutter/material.dart';

import 'models.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/storage_service.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const JobMateApp());
}

class JobMateApp extends StatelessWidget {
  const JobMateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JobMate AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AppGate(),
    );
  }
}

class AppGate extends StatefulWidget {
  const AppGate({super.key});

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  final StorageService _storage = StorageService();
  bool _loading = true;
  bool _forceOnboarding = false;
  UserAccount? _account;
  CandidateProfile? _profile;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final account = await _storage.getActiveSession();
    CandidateProfile? profile;
    if (account != null) {
      profile = await _storage.loadProfile(account);
    }
    if (!mounted) return;
    setState(() {
      _account = account;
      _profile = profile;
      _loading = false;
    });
  }

  Future<void> _handleAuthenticated(UserAccount account, bool isNewUser) async {
    final profile = await _storage.loadProfile(account);
    if (!mounted) return;
    setState(() {
      _account = account;
      _profile = profile;
      _forceOnboarding = isNewUser || !profile.onboardingComplete;
    });
  }

  Future<void> _handleOnboardingDone(CandidateProfile updated) async {
    await _storage.saveProfile(updated);
    if (!mounted) return;
    setState(() {
      _profile = updated;
      _forceOnboarding = false;
    });
  }

  Future<void> _handleSignOut() async {
    await _storage.signOut();
    if (!mounted) return;
    setState(() {
      _account = null;
      _profile = null;
      _forceOnboarding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandLogo(size: 56),
              SizedBox(height: 16),
              CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2.4),
            ],
          ),
        ),
      );
    }

    if (_account == null || _profile == null) {
      return AuthScreen(
        storage: _storage,
        onAuthenticated: _handleAuthenticated,
      );
    }

    if (_forceOnboarding || !_profile!.onboardingComplete) {
      return OnboardingScreen(
        initialProfile: _profile!,
        onComplete: _handleOnboardingDone,
      );
    }

    return HomeShell(
      storage: _storage,
      account: _account!,
      initialProfile: _profile!,
      onSignOut: _handleSignOut,
      onEditOnboarding: () => setState(() => _forceOnboarding = true),
    );
  }
}
