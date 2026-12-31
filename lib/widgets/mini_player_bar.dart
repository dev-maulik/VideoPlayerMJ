import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/player_provider.dart';
import '../screens/music_player_screen.dart';
import '../screens/video_player_screen.dart';
import '../theme/app_theme.dart';

class AudioMiniPlayerBar extends StatelessWidget {
  const AudioMiniPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, playerProv, _) {
        final item = playerProv.currentItem;
        if (item == null || item.type != MediaType.audio) {
          return const SizedBox.shrink();
        }
        final progress = playerProv.duration.inMilliseconds > 0
            ? (playerProv.position.inMilliseconds /
                    playerProv.duration.inMilliseconds)
                .clamp(0.0, 1.0)
            : 0.0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const MusicPlayerScreen(),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border, width: 0.8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.music_note_rounded,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                item.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: playerProv.togglePlayPause,
                          icon: Icon(
                            playerProv.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        IconButton(
                          onPressed: playerProv.playNext,
                          icon: const Icon(
                            Icons.skip_next_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        IconButton(
                          onPressed: playerProv.stopPlayback,
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(18),
                    ),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 2.5,
                      backgroundColor: Colors.white10,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryBlue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class FloatingPipOverlay extends StatefulWidget {
  const FloatingPipOverlay({super.key});

  @override
  State<FloatingPipOverlay> createState() => _FloatingPipOverlayState();
}

class _FloatingPipOverlayState extends State<FloatingPipOverlay> {
  Offset _offset = const Offset(16, 90);

  @override
  Widget build(BuildContext context) {
    return Consumer<PlayerProvider>(
      builder: (context, playerProv, _) {
        final item = playerProv.currentItem;
        if (!playerProv.isInAppPip ||
            item == null ||
            item.type == MediaType.audio) {
          return const SizedBox.shrink();
        }
        final size = MediaQuery.of(context).size;
        const pipWidth = 220.0;
        const pipHeight = 132.0;

        return Positioned(
          left: _offset.dx.clamp(8.0, (size.width - pipWidth - 8).clamp(8.0, 2000)),
          top: _offset.dy.clamp(40.0, (size.height - pipHeight - 100).clamp(40.0, 2000)),
          child: GestureDetector(
            onPanUpdate: (details) {
              setState(() {
                _offset += details.delta;
              });
            },
            onTap: () {
              playerProv.toggleInAppPip(false);
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => VideoPlayerScreen(item: item),
                ),
              );
            },
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: pipWidth,
                height: pipHeight,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white24, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: Video(
                        controller: playerProv.videoController,
                        controls: NoVideoControls,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Row(
                        children: [
                          _pipBtn(
                            icon: Icons.open_in_full_rounded,
                            onTap: () {
                              playerProv.toggleInAppPip(false);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => VideoPlayerScreen(item: item),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                          _pipBtn(
                            icon: Icons.close_rounded,
                            onTap: playerProv.stopPlayback,
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 4,
                      left: 6,
                      right: 6,
                      child: Row(
                        children: [
                          _pipBtn(
                            icon: playerProv.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            onTap: playerProv.togglePlayPause,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                shadows: [
                                  Shadow(color: Colors.black, blurRadius: 4),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pipBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 15, color: Colors.white),
      ),
    );
  }
}
