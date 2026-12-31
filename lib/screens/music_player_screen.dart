import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class MusicPlayerScreen extends StatelessWidget {
  const MusicPlayerScreen({super.key});

  void _showSleepTimerSheet(BuildContext context) {
    final playerProv = context.read<PlayerProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Sleep Timer',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            for (final min in [15, 30, 45, 60])
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text('$min minutes'),
                onTap: () {
                  playerProv.setSleepTimer(Duration(minutes: min));
                  Navigator.pop(ctx);
                },
              ),
            ListTile(
              leading: const Icon(Icons.timer_off_outlined),
              title: const Text('Turn Off Timer'),
              onTap: () {
                playerProv.setSleepTimer(null);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showQueueSheet(BuildContext context) {
    final playerProv = context.read<PlayerProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Up Next (${playerProv.queue.length})',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: playerProv.queue.length,
                  itemBuilder: (_, idx) {
                    final item = playerProv.queue[idx];
                    final current = idx == playerProv.queueIndex;
                    return ListTile(
                      leading: Icon(
                        current
                            ? Icons.graphic_eq_rounded
                            : Icons.music_note_rounded,
                        color: current
                            ? AppColors.primaryBlue
                            : AppColors.textSecondary,
                      ),
                      title: Text(item.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(item.artist),
                      onTap: () {
                        playerProv.playMedia(item, queue: playerProv.queue);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final playerProv = context.watch<PlayerProvider>();
    final lib = context.watch<LibraryProvider>();
    final settingsProv = context.watch<SettingsProvider>();
    final item = playerProv.currentItem;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Music Player')),
        body: const Center(child: Text('No track selected')),
      );
    }

    final liveItem = lib.allItems.where((i) => i.id == item.id).firstOrNull ?? item;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Now Playing'),
        actions: [
          IconButton(
            tooltip: 'Queue',
            icon: const Icon(Icons.queue_music_rounded),
            onPressed: () => _showQueueSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
          child: Column(
            children: [
              const Spacer(),
              // Artwork Card
              Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.2),
                      blurRadius: 36,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.music_note_rounded,
                  size: 110,
                  color: AppColors.primaryBlue,
                ),
              ),
              const Spacer(),

              // Track title + Favorite
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          liveItem.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${liveItem.artist} • ${liveItem.album}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      liveItem.isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: liveItem.isFavorite
                          ? AppColors.pink
                          : AppColors.textSecondary,
                    ),
                    onPressed: () => lib.toggleFavorite(liveItem.id),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Seekbar
              Slider(
                min: 0,
                max: playerProv.duration.inMilliseconds > 0
                    ? playerProv.duration.inMilliseconds.toDouble()
                    : 1.0,
                value: playerProv.position.inMilliseconds.toDouble().clamp(
                      0.0,
                      playerProv.duration.inMilliseconds > 0
                          ? playerProv.duration.inMilliseconds.toDouble()
                          : 1.0,
                    ),
                onChanged: (v) =>
                    playerProv.seek(Duration(milliseconds: v.round())),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    Formatters.formatDuration(playerProv.position),
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                  Text(
                    Formatters.formatDuration(playerProv.duration),
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Transport Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.shuffle_rounded,
                      color: playerProv.shuffle
                          ? AppColors.primaryBlue
                          : AppColors.textSecondary,
                    ),
                    onPressed: playerProv.toggleShuffle,
                  ),
                  IconButton(
                    iconSize: 38,
                    icon: const Icon(Icons.skip_previous_rounded),
                    onPressed: playerProv.playPrevious,
                  ),
                  GestureDetector(
                    onTap: playerProv.togglePlayPause,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        playerProv.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 40,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    iconSize: 38,
                    icon: const Icon(Icons.skip_next_rounded),
                    onPressed: playerProv.playNext,
                  ),
                  IconButton(
                    icon: Icon(
                      playerProv.repeatMode == PlaybackRepeatMode.one
                          ? Icons.repeat_one_rounded
                          : Icons.repeat_rounded,
                      color: playerProv.repeatMode == PlaybackRepeatMode.off
                          ? AppColors.textSecondary
                          : AppColors.primaryBlue,
                    ),
                    onPressed: playerProv.cycleRepeatMode,
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Bottom Tools Row: Background status, Sleep timer, EQ
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _toolButton(
                    Icons.bedtime_outlined,
                    playerProv.sleepEndsAt != null ? 'Timer On' : 'Sleep',
                    () => _showSleepTimerSheet(context),
                  ),
                  _toolButton(
                    Icons.equalizer_rounded,
                    settingsProv.settings.equalizerPreset,
                    () {
                      const presets = ['Flat', 'Bass Boost', 'Vocal', 'Treble'];
                      final cur = settingsProv.settings.equalizerPreset;
                      final next = presets[(presets.indexOf(cur) + 1) % presets.length];
                      settingsProv.update(
                        settingsProv.settings.copyWith(equalizerPreset: next),
                      );
                      playerProv.applyEqualizerPreset(next);
                    },
                  ),
                  _toolButton(
                    Icons.speed_rounded,
                    '${playerProv.playbackRate}x',
                    () {
                      final next = playerProv.playbackRate == 1.0
                          ? 1.25
                          : (playerProv.playbackRate == 1.25 ? 1.5 : 1.0);
                      playerProv.setSpeed(next);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toolButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
