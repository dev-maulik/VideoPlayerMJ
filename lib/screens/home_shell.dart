import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_bottom_nav.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/pin_lock_dialog.dart';
import 'browse_screen.dart';
import 'music_screen.dart';
import 'onboarding_screen.dart';
import 'playlist_screen.dart';
import 'settings_screen.dart';
import 'videos_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  bool _unlocked = false;
  bool _checkedLock = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    context.read<PlayerProvider>().handleAppLifecycleState(state);
  }

  static const _pages = [
    VideosScreen(),
    MusicScreen(),
    PlaylistScreen(),
    BrowseScreen(),
    SettingsScreen(),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settingsProv = context.watch<SettingsProvider>();
    if (!_checkedLock && settingsProv.isLoaded) {
      _checkedLock = true;
      if (settingsProv.settings.appLockEnabled && settingsProv.hasPin) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _promptUnlock());
      } else {
        _unlocked = true;
      }
    }
  }

  Future<void> _promptUnlock() async {
    final settingsProv = context.read<SettingsProvider>();
    if (settingsProv.settings.faceIdEnabled) {
      final bioOk = await NotificationService.authenticateBiometrics(
        reason: 'Unlock PlayAll',
      );
      if (bioOk && mounted) {
        setState(() => _unlocked = true);
        return;
      }
    }
    if (!mounted) return;
    final ok = await PinLockDialog.showVerify(
      context,
      verify: settingsProv.verifyPin,
      title: 'PlayAll Locked',
      subtitle: 'Enter your 4-digit PIN to continue',
      recoveryQuestion: settingsProv.settings.recoveryQuestion,
      verifyRecovery: settingsProv.verifyRecoveryAnswer,
    );
    if (mounted && ok) {
      setState(() => _unlocked = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsProv = context.watch<SettingsProvider>();
    if (!settingsProv.isLoaded) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!settingsProv.settings.hasCompletedOnboarding) {
      return const OnboardingScreen();
    }

    if (!_unlocked &&
        settingsProv.settings.appLockEnabled &&
        settingsProv.hasPin) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_rounded,
                  size: 56, color: AppColors.primaryBlue),
              const SizedBox(height: 14),
              const Text(
                'PlayAll is Locked',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _promptUnlock,
                child: const Text('Unlock with PIN'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          IndexedStack(
            index: _tabIndex,
            children: _pages,
          ),

          // Floating Audio Mini-Player + Glass Pill Bottom Nav
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AudioMiniPlayerBar(),
                GlassBottomNav(
                  currentIndex: _tabIndex,
                  onTap: (idx) => setState(() => _tabIndex = idx),
                ),
              ],
            ),
          ),

          // Draggable In-App Picture-in-Picture Floating Window
          const FloatingPipOverlay(),
        ],
      ),
    );
  }
}
