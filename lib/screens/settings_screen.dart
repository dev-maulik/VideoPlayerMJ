import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/pin_lock_dialog.dart';
import '../widgets/premium_paywall_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _pushPage(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final settingsProv = context.watch<SettingsProvider>();
    final settings = settingsProv.settings;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 16),
              child: Text(
                'Settings',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
              ),
            ),

            // Gold Premium Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.goldDark.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.goldBorder, width: 1),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium_rounded,
                      color: AppColors.gold, size: 38),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.isPremium ? 'Premium Active' : 'Premium',
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          settings.isPremium
                              ? 'Plan: ${settings.selectedPlan ?? "Pro"}'
                              : 'Unlock premium features for powerful video experience',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.gold,
                      foregroundColor: Colors.black,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                    onPressed: () => PremiumPaywallSheet.show(context),
                    child: Text(
                      settings.isPremium ? 'Manage' : 'Upgrade',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Group 1: Security, Privacy, Notifications, Languages
            _SettingsGroup(
              children: [
                _SettingsRow(
                  icon: Icons.lock_rounded,
                  iconBg: AppColors.primaryBlue,
                  title: 'Security',
                  trailingText: settingsProv.hasPin ? 'PIN On' : 'Off',
                  onTap: () => _pushPage(context, const _SecuritySettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.security_rounded,
                  iconBg: AppColors.green,
                  title: 'Privacy',
                  onTap: () => _pushPage(context, const _PrivacySettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.notifications_active_rounded,
                  iconBg: AppColors.red,
                  title: 'Notifications',
                  trailingText: settings.notificationsEnabled ? 'On' : 'Off',
                  onTap: () => _pushPage(context, const _NotificationSettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.language_rounded,
                  iconBg: const Color(0xFF2AC99D),
                  title: 'Languages',
                  trailingText: settings.language,
                  onTap: () => _pushPage(context, const _LanguageSettingsPage()),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Group 2: Playback, Gesture, ShortCuts
            _SettingsGroup(
              children: [
                _SettingsRow(
                  icon: Icons.play_circle_fill_rounded,
                  iconBg: AppColors.indigo,
                  title: 'Playback',
                  onTap: () => _pushPage(context, const _PlaybackSettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.touch_app_rounded,
                  iconBg: AppColors.orange,
                  title: 'Gesture',
                  onTap: () => _pushPage(context, const _GestureSettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.tune_rounded,
                  iconBg: AppColors.cyan,
                  title: 'ShortCuts',
                  onTap: () => _pushPage(context, const _ShortcutsSettingsPage()),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Group 3: Audio, Subtitle
            _SettingsGroup(
              children: [
                _SettingsRow(
                  icon: Icons.volume_up_rounded,
                  iconBg: AppColors.pink,
                  title: 'Audio',
                  onTap: () => _pushPage(context, const _AudioSettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.closed_caption_rounded,
                  iconBg: AppColors.primaryBlue,
                  title: 'Subtitle',
                  onTap: () => _pushPage(context, const _SubtitleSettingsPage()),
                  showDivider: false,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Group 4: Reset All Settings
            _SettingsGroup(
              children: [
                _SettingsRow(
                  icon: Icons.settings_backup_restore_rounded,
                  iconBg: const Color(0xFF8E8E93),
                  title: 'Reset All Settings',
                  showDivider: false,
                  onTap: () => _confirmReset(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Group 5: Help & Support, Rate Us, Share App
            _SettingsGroup(
              children: [
                _SettingsRow(
                  icon: Icons.support_rounded,
                  iconBg: AppColors.red,
                  title: 'Help & Support',
                  onTap: () => _pushPage(context, const _HelpSettingsPage()),
                ),
                _SettingsRow(
                  icon: Icons.star_rounded,
                  iconBg: const Color(0xFFFFCC00),
                  title: 'Rate Us',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Thanks for rating PlayAll Player!')),
                    );
                  },
                ),
                _SettingsRow(
                  icon: Icons.ios_share_rounded,
                  iconBg: AppColors.green,
                  title: 'Share App',
                  showDivider: false,
                  onTap: () {
                    SharePlus.instance.share(
                      ShareParams(
                        text:
                            'Check out PlayAll — Video & Music Player All in One!',
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final prov = context.read<SettingsProvider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Settings?'),
        content: const Text(
          'This restores playback, gesture, shortcut, audio, and subtitle preferences to defaults.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await prov.resetAllSettings();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All settings restored to defaults')),
        );
      }
    }
  }
}

class _SecuritySettingsPage extends StatelessWidget {
  const _SecuritySettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Security')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              SwitchListTile(
                title: const Text('Require Passcode on Launch'),
                subtitle: const Text('Lock PlayAll on startup'),
                value: prov.settings.appLockEnabled,
                onChanged: (val) async {
                  if (val && !prov.hasPin) {
                    final pin = await PinLockDialog.showSetup(context);
                    if (pin != null) await prov.setPin(pin);
                  } else {
                    await prov.update(
                        prov.settings.copyWith(appLockEnabled: val));
                  }
                },
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Use Face ID / Touch ID'),
                value: prov.settings.faceIdEnabled,
                onChanged: (val) => prov.update(
                  prov.settings.copyWith(faceIdEnabled: val),
                ),
              ),
              const Divider(indent: 16),
              ListTile(
                leading: const Icon(Icons.password_rounded),
                title: Text(prov.hasPin ? 'Change Passcode' : 'Set Passcode'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final pin = await PinLockDialog.showSetup(context);
                  if (pin != null) await prov.setPin(pin);
                },
              ),
              if (prov.hasPin) ...[
                const Divider(indent: 16),
                ListTile(
                  leading: const Icon(Icons.lock_open_rounded,
                      color: AppColors.red),
                  title: const Text('Remove Passcode',
                      style: TextStyle(color: AppColors.red)),
                  onTap: prov.clearPin,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PrivacySettingsPage extends StatelessWidget {
  const _PrivacySettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    final lib = context.read<LibraryProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              SwitchListTile(
                title: const Text('Incognito Playback'),
                subtitle: const Text(
                    'Do not record watch history or resume timestamps'),
                value: prov.settings.incognitoHistory,
                onChanged: (v) =>
                    prov.update(prov.settings.copyWith(incognitoHistory: v)),
              ),
              const Divider(indent: 16),
              ListTile(
                leading: const Icon(Icons.cleaning_services_rounded),
                title: const Text('Clear Watch History & Positions'),
                onTap: () async {
                  await lib.clearWatchHistory();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Watch history cleared')),
                    );
                  }
                },
              ),
              const Divider(indent: 16),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => launchUrl(
                  Uri.parse(AppConfig.privacyPolicyUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationSettingsPage extends StatelessWidget {
  const _NotificationSettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              SwitchListTile(
                title: const Text('Automated Playback Reminders'),
                subtitle: const Text(
                    'Schedules local reminders from PlayAll to resume watching'),
                value: prov.settings.notificationsEnabled,
                onChanged: (val) async {
                  if (val) {
                    final granted =
                        await NotificationService.requestPermissionAndSchedule();
                    await prov.update(prov.settings
                        .copyWith(notificationsEnabled: granted));
                  } else {
                    await prov.setNotificationsEnabled(false);
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LanguageSettingsPage extends StatelessWidget {
  const _LanguageSettingsPage();

  @override
  Widget build(BuildContext context) {
    const langs = [
      'English',
      'Hindi',
      'Spanish',
      'French',
      'German',
      'Arabic',
      'Japanese'
    ];
    final prov = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Languages')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: langs.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (ctx, idx) {
          final l = langs[idx];
          return ListTile(
            title: Text(l),
            trailing: prov.settings.language == l
                ? const Icon(Icons.check_rounded, color: AppColors.primaryBlue)
                : null,
            onTap: () {
              prov.update(prov.settings.copyWith(language: l));
              Navigator.pop(ctx);
            },
          );
        },
      ),
    );
  }
}

class _PlaybackSettingsPage extends StatelessWidget {
  const _PlaybackSettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    final s = prov.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Playback')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              ListTile(
                title: const Text('Skip Duration'),
                trailing: DropdownButton<int>(
                  value: s.skipDurationSeconds,
                  items: const [5, 10, 15, 30]
                      .map((sec) =>
                          DropdownMenuItem(value: sec, child: Text('${sec}s')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      prov.update(s.copyWith(skipDurationSeconds: v));
                    }
                  },
                ),
              ),
              const Divider(indent: 16),
              ListTile(
                title: const Text('Default Speed'),
                trailing: DropdownButton<double>(
                  value: s.defaultSpeed,
                  items: const [0.75, 1.0, 1.25, 1.5, 2.0]
                      .map((sp) =>
                          DropdownMenuItem(value: sp, child: Text('${sp}x')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) prov.update(s.copyWith(defaultSpeed: v));
                  },
                ),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Resume Playback'),
                value: s.resumePlayback,
                onChanged: (v) => prov.update(s.copyWith(resumePlayback: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Background Audio Playback'),
                value: s.backgroundAudioPlayback,
                onChanged: (v) =>
                    prov.update(s.copyWith(backgroundAudioPlayback: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Auto-Play Next Video/Track'),
                value: s.autoPlayNext,
                onChanged: (v) => prov.update(s.copyWith(autoPlayNext: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GestureSettingsPage extends StatelessWidget {
  const _GestureSettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    final s = prov.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Gesture')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              SwitchListTile(
                title: const Text('Swipe Volume & Brightness'),
                subtitle: const Text('Left side brightness, right side volume'),
                value: s.swipeBrightnessVolume,
                onChanged: (v) =>
                    prov.update(s.copyWith(swipeBrightnessVolume: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Two-Finger Tap to Play / Pause'),
                value: s.twoFingerTapPlayPause,
                onChanged: (v) =>
                    prov.update(s.copyWith(twoFingerTapPlayPause: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Long Press for 2X Speed'),
                value: s.longPress2xSpeed,
                onChanged: (v) => prov.update(s.copyWith(longPress2xSpeed: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Double Tap to Skip'),
                value: s.doubleTapToSkip,
                onChanged: (v) => prov.update(s.copyWith(doubleTapToSkip: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Pinch to Adjust Screen Ratio'),
                value: s.pinchToZoomRatio,
                onChanged: (v) => prov.update(s.copyWith(pinchToZoomRatio: v)),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Pinch Inward to Close Player'),
                value: s.pinchToClose,
                onChanged: (v) => prov.update(s.copyWith(pinchToClose: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShortcutsSettingsPage extends StatelessWidget {
  const _ShortcutsSettingsPage();

  @override
  Widget build(BuildContext context) {
    const options = [
      ('ab_loop', 'A-B Loop'),
      ('bookmark', 'Bookmarks'),
      ('screenshot', 'Screenshot'),
      ('speed', 'Playback Speed'),
      ('subtitles', 'Subtitles'),
      ('audio_track', 'Multi-Track Audio'),
    ];
    final prov = context.watch<SettingsProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('ShortCuts')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: options
                .map((opt) => SwitchListTile(
                      title: Text(opt.$2),
                      value: prov.settings.enabledShortcuts.contains(opt.$1),
                      onChanged: (_) => prov.toggleShortcut(opt.$1),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _AudioSettingsPage extends StatelessWidget {
  const _AudioSettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    final s = prov.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Audio')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              ListTile(
                title: const Text('Equalizer Preset'),
                trailing: DropdownButton<String>(
                  value: s.equalizerPreset,
                  items: const ['Flat', 'Bass Boost', 'Vocal', 'Treble']
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      prov.update(s.copyWith(equalizerPreset: v));
                      context.read<PlayerProvider>().applyEqualizerPreset(v);
                    }
                  },
                ),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Volume Boost (up to 150%)'),
                value: s.volumeBoost,
                onChanged: (v) => prov.update(s.copyWith(volumeBoost: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubtitleSettingsPage extends StatelessWidget {
  const _SubtitleSettingsPage();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SettingsProvider>();
    final s = prov.settings;
    return Scaffold(
      appBar: AppBar(title: const Text('Subtitle')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsGroup(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    const Text('Font Size'),
                    Expanded(
                      child: Slider(
                        min: 12,
                        max: 34,
                        value: s.subtitleFontSize,
                        onChanged: (v) =>
                            prov.update(s.copyWith(subtitleFontSize: v)),
                      ),
                    ),
                    Text('${s.subtitleFontSize.round()}px'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                child: Row(
                  children: [
                    const Text('Background Opacity'),
                    Expanded(
                      child: Slider(
                        min: 0,
                        max: 0.9,
                        value: s.subtitleBgOpacity,
                        onChanged: (v) =>
                            prov.update(s.copyWith(subtitleBgOpacity: v)),
                      ),
                    ),
                    Text('${(s.subtitleBgOpacity * 100).round()}%'),
                  ],
                ),
              ),
              const Divider(indent: 16),
              SwitchListTile(
                title: const Text('Auto-Load Matching Subtitles'),
                value: s.autoLoadSubtitles,
                onChanged: (v) => prov.update(s.copyWith(autoLoadSubtitles: v)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HelpSettingsPage extends StatelessWidget {
  const _HelpSettingsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Player Gestures',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                SizedBox(height: 10),
                Text(
                  '• Swipe vertically left/right: Brightness & Volume\n'
                  '• Two-finger tap: Play / Pause\n'
                  '• Long press: 2X Playback Speed\n'
                  '• Double tap left/right: Skip backward / forward\n'
                  '• Pinch: Adjust screen ratio or close',
                  style: TextStyle(color: AppColors.textSecondary, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SettingsGroup(
            children: [
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Terms of Use (EULA)'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => launchUrl(
                  Uri.parse(AppConfig.termsOfUseUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              const Divider(indent: 16),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                onTap: () => launchUrl(
                  Uri.parse(AppConfig.privacyPolicyUrl),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;

  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 0.6),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;
  final bool showDivider;

  const _SettingsRow({
    required this.icon,
    required this.iconBg,
    required this.title,
    this.trailingText,
    required this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: Colors.white, size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(width: 6),
                ],
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.textMuted, size: 20),
              ],
            ),
          ),
        ),
        if (showDivider) const Divider(indent: 64, height: 1),
      ],
    );
  }
}
