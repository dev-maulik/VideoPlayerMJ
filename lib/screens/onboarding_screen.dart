import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_paywall_sheet.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _showWalkthrough = false;
  bool _showNotificationStep = false;
  int _pageIndex = 0;
  final _pageCtrl = PageController();

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _onGetStarted() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => const PremiumPaywallSheet(delayCloseButton: true),
      ),
    );
    if (!mounted) return;
    setState(() => _showNotificationStep = true);
  }

  Future<void> _handleNotificationPrompt({required bool allow}) async {
    final settingsProv = context.read<SettingsProvider>();
    if (allow) {
      final granted = await NotificationService.requestPermissionAndSchedule();
      await settingsProv.update(
        settingsProv.settings.copyWith(notificationsEnabled: granted),
      );
    }
    await settingsProv.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    if (_showNotificationStep) {
      return _NotificationPermissionView(
        onAllow: () => _handleNotificationPrompt(allow: true),
        onSkip: () => _handleNotificationPrompt(allow: false),
      );
    }

    if (!_showWalkthrough) {
      return _WelcomeHeroView(
        onContinue: () => setState(() => _showWalkthrough = true),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _pageIndex = i),
                children: const [
                  _SlideImportStream(),
                  _SlideSmoothPlayback(),
                  _SlideYourMusic(),
                  _SlideCastToTv(),
                  _SlideLiveTv(),
                ],
              ),
            ),

            // 5 Page Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final active = i == _pageIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 9 : 7,
                  height: active ? 9 : 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? AppColors.primaryBlue : Colors.white24,
                  ),
                );
              }),
            ),
            const SizedBox(height: 22),

            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () {
                    if (_pageIndex < 4) {
                      _pageCtrl.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      );
                    } else {
                      _onGetStarted();
                    }
                  },
                  child: Text(
                    _pageIndex == 4 ? 'Get Started' : 'Next',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeHeroView extends StatelessWidget {
  final VoidCallback onContinue;

  const _WelcomeHeroView({required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Top atmospheric media hero gradient
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.of(context).size.height * 0.54,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF1A3A6E),
                    Color(0xFF1F2B47),
                    AppColors.background,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.play_circle_filled_rounded,
                    size: 132,
                    color: AppColors.primaryBlue.withValues(alpha: 0.25),
                  ),
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1E8BFF), Color(0xFF0055D4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryBlue.withValues(alpha: 0.45),
                          blurRadius: 32,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      size: 54,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_rounded,
                          color: AppColors.green, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Trusted by ',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 15),
                      ),
                      Text(
                        '2M+ Users',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border, width: 0.6),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Column(
                          children: [
                            Text(
                              'Top Rated by',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13),
                            ),
                            Text(
                              'Users',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: 28,
                          child: VerticalDivider(color: AppColors.border),
                        ),
                        Column(
                          children: [
                            Row(
                              children: [
                                Text(
                                  '4.7 ',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16),
                                ),
                                Icon(Icons.star_rounded,
                                    color: Color(0xFFFFCC00), size: 18),
                              ],
                            ),
                            Text(
                              '50k+ Reviews',
                              style: TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    'Welcome to PlayAll',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bolt_rounded,
                          color: AppColors.primaryBlue, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'Powerful Media Player',
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Play and manage your videos & music',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: onContinue,
                      child: const Text(
                        'Continue',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideImportStream extends StatelessWidget {
  const _SlideImportStream();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 12,
                  left: 36,
                  child: _sourceBadge(Icons.wifi_rounded, AppColors.cyan),
                ),
                Positioned(
                  top: 12,
                  right: 36,
                  child: _sourceBadge(Icons.cloud_done_rounded, AppColors.primaryBlue),
                ),
                Positioned(
                  left: 12,
                  child: _sourceBadge(Icons.cloud_rounded, AppColors.electricBlue),
                ),
                Positioned(
                  right: 12,
                  child: _sourceBadge(Icons.dns_rounded, AppColors.orange),
                ),
                Positioned(
                  bottom: 16,
                  left: 36,
                  child: _sourceBadge(Icons.language_rounded, AppColors.textSecondary),
                ),
                Positioned(
                  bottom: 16,
                  right: 36,
                  child: _sourceBadge(Icons.change_history_rounded, AppColors.premiumPurple),
                ),
                Container(
                  width: 112,
                  height: 92,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFCD34D), Color(0xFFF59E0B)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.orange.withValues(alpha: 0.3),
                        blurRadius: 30,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.download_rounded,
                      color: Color(0xFFB45309), size: 42),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Import & Stream',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Text(
            'Access and play videos & music from Cloud, WiFi, NAS, Plex, Jellyfin, Emby, and more.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sourceBadge(IconData icon, Color color) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Icon(icon, color: color, size: 26),
    );
  }
}

class _SlideSmoothPlayback extends StatelessWidget {
  const _SlideSmoothPlayback();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 210,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2B231F), Color(0xFF1A1E26)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                const Row(
                  children: [
                    Text(
                      'Ultra HD 4K Playback',
                      style: TextStyle(fontSize: 12, color: Colors.white70),
                    ),
                    Spacer(),
                    Icon(Icons.picture_in_picture_alt_rounded,
                        size: 16, color: Colors.white70),
                    SizedBox(width: 8),
                    Icon(Icons.closed_caption_rounded,
                        size: 16, color: Colors.white70),
                  ],
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _verticalBar(Icons.wb_sunny_outlined, 0.7),
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 32),
                    ),
                    _verticalBar(Icons.volume_up_rounded, 0.8),
                  ],
                ),
                const Spacer(),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    value: 0.42,
                    minHeight: 4,
                    backgroundColor: Colors.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MiniFeatureChip(Icons.replay_10_rounded, '10s Skip', AppColors.primaryBlue),
              _MiniFeatureChip(Icons.wb_sunny_outlined, 'Brightness', AppColors.orange),
              _MiniFeatureChip(Icons.volume_up_rounded, 'Volume', AppColors.premiumPurple),
              _MiniFeatureChip(Icons.closed_caption_rounded, 'Subtitles', AppColors.green),
            ],
          ),
          const SizedBox(height: 28),
          const Text(
            'Smooth Playback',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Text(
            'Enjoy videos with gestures, speed controls, subtitles, and more.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalBar(IconData icon, double fill) {
    return Container(
      width: 28,
      height: 92,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 14, color: Colors.white70),
          const SizedBox(height: 6),
          Expanded(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: fill,
                child: Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniFeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MiniFeatureChip(this.icon, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 54,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}

class _SlideYourMusic extends StatelessWidget {
  const _SlideYourMusic();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 260,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E8BFF), Color(0xFF0A4DA2)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.headphones_rounded,
                      size: 56, color: Colors.white),
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: const LinearProgressIndicator(
                    value: 0.35,
                    minHeight: 4,
                    backgroundColor: Colors.white12,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                  ),
                ),
                const SizedBox(height: 14),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Icon(Icons.shuffle_rounded, color: Colors.white54, size: 20),
                    Icon(Icons.skip_previous_rounded,
                        color: Colors.white70, size: 26),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white24,
                      child: Icon(Icons.play_arrow_rounded, color: Colors.white),
                    ),
                    Icon(Icons.skip_next_rounded,
                        color: Colors.white70, size: 26),
                    Icon(Icons.timer_outlined, color: Colors.white54, size: 20),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Your Music',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Text(
            'Play and organize your favorite songs, albums, and playlists anytime.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideCastToTv extends StatelessWidget {
  const _SlideCastToTv();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 165,
            width: 270,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24, width: 2),
            ),
            child: Stack(
              children: [
                const Center(
                  child: Icon(Icons.movie_rounded,
                      size: 62, color: Colors.white30),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 18,
                    child: Icon(Icons.cast_connected_rounded,
                        color: AppColors.green, size: 20),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Icon(Icons.wifi_rounded, color: AppColors.primaryBlue, size: 32),
          const SizedBox(height: 8),
          Container(
            width: 110,
            height: 58,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white24),
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white70),
          ),
          const SizedBox(height: 28),
          const Text(
            'Cast to TV',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Text(
            'Watch your videos on the big screen with AirPlay and Google Cast.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideLiveTv extends StatelessWidget {
  const _SlideLiveTv();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 8,
                  left: 14,
                  right: 40,
                  child: _tvCard('SPORTS', Icons.sports_football_rounded,
                      const Color(0xFF1D4ED8)),
                ),
                Positioned(
                  top: 76,
                  right: 12,
                  left: 90,
                  child: _tvCard(
                      'NEWS', Icons.newspaper_rounded, const Color(0xFFB91C1C)),
                ),
                Positioned(
                  bottom: 8,
                  left: 36,
                  right: 84,
                  child: _tvCard(
                      'MOVIES', Icons.theaters_rounded, const Color(0xFF0F766E)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            'Live TV Channels',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          const Text(
            'Add your M3U playlist and watch your favorite live TV channels.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tvCard(String label, IconData icon, Color color) {
    return Container(
      height: 102,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.65)],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 14),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              letterSpacing: 0.6,
            ),
          ),
          const Spacer(),
          Icon(icon, color: Colors.white70, size: 36),
        ],
      ),
    );
  }
}

class _NotificationPermissionView extends StatelessWidget {
  final VoidCallback onAllow;
  final VoidCallback onSkip;

  const _NotificationPermissionView({
    required this.onAllow,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  size: 48,
                  color: AppColors.primaryBlue,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Stay in Sync with\nSmart Notifications',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),
              const Text(
                'Get helpful reminders to resume your movies, organize playlists, and keep Wi-Fi transfers smooth.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: onAllow,
                  child: const Text(
                    'Enable Notifications',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: onSkip,
                child: const Text(
                  'Not Now',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
