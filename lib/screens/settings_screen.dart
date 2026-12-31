import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/library_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/pin_lock_dialog.dart';
import '../widgets/premium_paywall_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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

            // Group 1: Security, Privacy, Languages
            _SettingsGroup(
              children: [
                _SettingsRow(
                  icon: Icons.lock_rounded,
                  iconBg: AppColors.primaryBlue,
                  title: 'Security',
                  trailingText: settingsProv.hasPin ? 'PIN On' : 'Off',
                  onTap: () => _openSecuritySheet(context),
                ),
                _SettingsRow(
                  icon: Icons.security_rounded,
                  iconBg: AppColors.green,
                  title: 'Privacy',
                  onTap: () => _openPrivacySheet(context),
                ),
                _SettingsRow(
                  icon: Icons.language_rounded,
                  iconBg: const Color(0xFF2AC99D),
                  title: 'Languages',
                  trailingText: settings.language,
                  onTap: () => _openLanguageSheet(context),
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
                  onTap: () => _openPlaybackSheet(context),
                ),
                _SettingsRow(
                  icon: Icons.touch_app_rounded,
                  iconBg: AppColors.orange,
                  title: 'Gesture',
                  onTap: () => _openGestureSheet(context),
                ),
                _SettingsRow(
                  icon: Icons.tune_rounded,
                  iconBg: AppColors.cyan,
                  title: 'ShortCuts',
                  onTap: () => _openShortcutsSheet(context),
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
                  onTap: () => _openAudioSheet(context),
                ),
                _SettingsRow(
                  icon: Icons.closed_caption_rounded,
                  iconBg: AppColors.primaryBlue,
                  title: 'Subtitle',
                  onTap: () => _openSubtitleSheet(context),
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
                  onTap: () => _openHelpSheet(context),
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

  void _openSecuritySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Security & Passcode',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                SwitchListTile(
                  title: const Text('Require PIN on App Launch'),
                  subtitle:
                      const Text('Protects app & Private Vault with 4-digit PIN'),
                  value: prov.settings.appLockEnabled,
                  onChanged: (val) async {
                    if (val && !prov.hasPin) {
                      final pin = await PinLockDialog.showSetup(context);
                      if (pin != null) await prov.setPin(pin);
                    } else if (!val) {
                      await prov.update(
                          prov.settings.copyWith(appLockEnabled: false));
                    } else {
                      await prov.update(
                          prov.settings.copyWith(appLockEnabled: true));
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.password_rounded),
                  title: Text(prov.hasPin ? 'Change PIN' : 'Set 4-Digit PIN'),
                  onTap: () async {
                    final pin = await PinLockDialog.showSetup(context);
                    if (pin != null) await prov.setPin(pin);
                  },
                ),
                if (prov.hasPin)
                  ListTile(
                    leading: const Icon(Icons.lock_open_rounded,
                        color: AppColors.red),
                    title: const Text('Remove PIN',
                        style: TextStyle(color: AppColors.red)),
                    onTap: () async {
                      await prov.clearPin();
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openPrivacySheet(BuildContext context) {
    final lib = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Privacy',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Incognito Playback'),
                  subtitle: const Text('Do not save watch history or resume positions'),
                  value: prov.settings.incognitoHistory,
                  onChanged: (v) => prov.update(
                    prov.settings.copyWith(incognitoHistory: v),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded),
                  title: const Text('Clear Watch History & Positions'),
                  onTap: () async {
                    await lib.clearWatchHistory();
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Watch history cleared')),
                      );
                    }
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy Policy'),
                  onTap: () => launchUrl(
                    Uri.parse(
                        'https://chief-cheque-627.notion.site/Privacy-Policy-2cc6adfdb3748165bbe8d7157b25aaa0'),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openLanguageSheet(BuildContext context) {
    const langs = ['English', 'Hindi', 'Spanish', 'French', 'German', 'Arabic', 'Japanese'];
    final prov = context.read<SettingsProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: langs
              .map((l) => ListTile(
                    title: Text(l),
                    trailing: prov.settings.language == l
                        ? const Icon(Icons.check_rounded,
                            color: AppColors.primaryBlue)
                        : null,
                    onTap: () {
                      prov.update(prov.settings.copyWith(language: l));
                      Navigator.pop(ctx);
                    },
                  ))
              .toList(),
        ),
      ),
    );
  }

  void _openPlaybackSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) {
          final s = prov.settings;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Playback Settings',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Skip Duration'),
                      const Spacer(),
                      DropdownButton<int>(
                        value: s.skipDurationSeconds,
                        items: const [5, 10, 15, 30]
                            .map((sec) => DropdownMenuItem(
                                  value: sec,
                                  child: Text('${sec}s'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            prov.update(s.copyWith(skipDurationSeconds: v));
                          }
                        },
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      const Text('Default Speed'),
                      const Spacer(),
                      DropdownButton<double>(
                        value: s.defaultSpeed,
                        items: const [0.75, 1.0, 1.25, 1.5, 2.0]
                            .map((sp) => DropdownMenuItem(
                                  value: sp,
                                  child: Text('${sp}x'),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) prov.update(s.copyWith(defaultSpeed: v));
                        },
                      ),
                    ],
                  ),
                  SwitchListTile(
                    title: const Text('Resume Playback'),
                    value: s.resumePlayback,
                    onChanged: (v) =>
                        prov.update(s.copyWith(resumePlayback: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Background Audio Playback'),
                    value: s.backgroundAudioPlayback,
                    onChanged: (v) =>
                        prov.update(s.copyWith(backgroundAudioPlayback: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Auto-Play Next Video/Track'),
                    value: s.autoPlayNext,
                    onChanged: (v) => prov.update(s.copyWith(autoPlayNext: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openGestureSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) {
          final s = prov.settings;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Player Gestures',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: const Text('Swipe Volume & Brightness'),
                    subtitle: const Text('Left side brightness, right side volume'),
                    value: s.swipeBrightnessVolume,
                    onChanged: (v) =>
                        prov.update(s.copyWith(swipeBrightnessVolume: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Two-Finger Tap to Play / Pause'),
                    value: s.twoFingerTapPlayPause,
                    onChanged: (v) =>
                        prov.update(s.copyWith(twoFingerTapPlayPause: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Long Press for 2X Speed'),
                    value: s.longPress2xSpeed,
                    onChanged: (v) =>
                        prov.update(s.copyWith(longPress2xSpeed: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Double Tap to Skip'),
                    value: s.doubleTapToSkip,
                    onChanged: (v) =>
                        prov.update(s.copyWith(doubleTapToSkip: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Pinch to Adjust Screen Ratio'),
                    value: s.pinchToZoomRatio,
                    onChanged: (v) =>
                        prov.update(s.copyWith(pinchToZoomRatio: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Pinch Inward to Close Player'),
                    value: s.pinchToClose,
                    onChanged: (v) => prov.update(s.copyWith(pinchToClose: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openShortcutsSheet(BuildContext context) {
    const options = [
      ('ab_loop', 'A-B Loop'),
      ('bookmark', 'Bookmarks'),
      ('screenshot', 'Screenshot'),
      ('speed', 'Playback Speed'),
      ('subtitles', 'Subtitles'),
      ('audio_track', 'Multi-Track Audio'),
    ];
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Player Shortcut Actions',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                ...options.map((opt) {
                  final enabled =
                      prov.settings.enabledShortcuts.contains(opt.$1);
                  return SwitchListTile(
                    title: Text(opt.$2),
                    value: enabled,
                    onChanged: (_) => prov.toggleShortcut(opt.$1),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAudioSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) {
          final s = prov.settings;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Audio Settings',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Text('Equalizer Preset'),
                      const Spacer(),
                      DropdownButton<String>(
                        value: s.equalizerPreset,
                        items: const ['Flat', 'Bass Boost', 'Vocal', 'Treble']
                            .map((e) =>
                                DropdownMenuItem(value: e, child: Text(e)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            prov.update(s.copyWith(equalizerPreset: v));
                          }
                        },
                      ),
                    ],
                  ),
                  SwitchListTile(
                    title: const Text('Volume Boost (up to 150%)'),
                    value: s.volumeBoost,
                    onChanged: (v) => prov.update(s.copyWith(volumeBoost: v)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openSubtitleSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer<SettingsProvider>(
        builder: (context, prov, _) {
          final s = prov.settings;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Subtitle Appearance',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Row(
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
                  Row(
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
                  SwitchListTile(
                    title: const Text('Auto-Load Matching Subtitles'),
                    value: s.autoLoadSubtitles,
                    onChanged: (v) =>
                        prov.update(s.copyWith(autoLoadSubtitles: v)),
                  ),
                ],
              ),
            ),
          );
        },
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

  void _openHelpSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Help & Support',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              const Text(
                'Player Gestures:\n'
                '• Swipe vertically left/right: Brightness & Volume\n'
                '• Two-finger tap: Play / Pause\n'
                '• Long press: 2X Playback Speed\n'
                '• Double tap left/right: Skip backward / forward\n'
                '• Pinch: Adjust screen ratio or close',
                style: TextStyle(color: AppColors.textSecondary, height: 1.45),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Terms of Use (EULA)'),
                onTap: () => launchUrl(
                  Uri.parse(
                      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy'),
                onTap: () => launchUrl(
                  Uri.parse(
                      'https://chief-cheque-627.notion.site/Privacy-Policy-2cc6adfdb3748165bbe8d7157b25aaa0'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ],
          ),
        ),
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
        if (showDivider)
          const Divider(indent: 64, height: 1),
      ],
    );
  }
}
