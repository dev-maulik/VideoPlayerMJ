import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../services/storage_service.dart';
import '../services/subtitle_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/premium_paywall_sheet.dart';

class VideoPlayerScreen extends StatefulWidget {
  final MediaItem item;

  const VideoPlayerScreen({super.key, required this.item});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  bool _showControls = true;
  bool _locked = false;
  bool _is2xBoost = false;
  double _preBoostSpeed = 1.0;

  Timer? _hideTimer;
  Timer? _hudTimer;
  String? _hudLabel;
  IconData? _hudIcon;

  // Two-finger tap tracking
  final Set<int> _activePointers = {};
  int _maxPointersDuringTouch = 0;

  // Pinch tracking
  double _lastScale = 1.0;
  bool _pinchHandled = false;

  @override
  void initState() {
    super.initState();
    _restartHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _hudTimer?.cancel();
    super.dispose();
  }

  void _restartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _showControls) {
        setState(() => _showControls = false);
      }
    });
  }

  void _showHud(IconData icon, String label) {
    _hudTimer?.cancel();
    setState(() {
      _hudIcon = icon;
      _hudLabel = label;
    });
    _hudTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() {
          _hudLabel = null;
          _hudIcon = null;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _restartHideTimer();
  }

  void _handleDoubleTap(TapDownDetails details, double width) {
    if (_locked) return;
    final settings = context.read<SettingsProvider>().settings;
    if (!settings.doubleTapToSkip) return;

    final playerProv = context.read<PlayerProvider>();
    final skipSec = settings.skipDurationSeconds;
    final isLeft = details.localPosition.dx < width / 2;
    if (isLeft) {
      playerProv.skipBySeconds(-skipSec);
      _showHud(Icons.replay_10_rounded, '-${skipSec}s');
    } else {
      playerProv.skipBySeconds(skipSec);
      _showHud(Icons.forward_10_rounded, '+${skipSec}s');
    }
  }

  void _handleVerticalDrag(DragUpdateDetails details, double width) {
    if (_locked) return;
    final settings = context.read<SettingsProvider>().settings;
    if (!settings.swipeBrightnessVolume) return;

    final playerProv = context.read<PlayerProvider>();
    final delta = -details.delta.dy / 220;
    final isLeft = details.localPosition.dx < width / 2;

    if (isLeft) {
      final next = (playerProv.brightness + delta).clamp(0.15, 1.0);
      playerProv.setBrightness(next);
      _showHud(Icons.brightness_6_rounded, '${(next * 100).round()}%');
    } else {
      final maxVol = settings.volumeBoost ? 150.0 : 100.0;
      final next = (playerProv.volume + delta * 100).clamp(0.0, maxVol);
      playerProv.setVolume(next);
      _showHud(
        next == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
        '${next.round()}%',
      );
    }
  }

  void _start2xBoost() {
    if (_locked) return;
    final settings = context.read<SettingsProvider>().settings;
    if (!settings.longPress2xSpeed) return;
    final playerProv = context.read<PlayerProvider>();
    _preBoostSpeed = playerProv.playbackRate;
    setState(() => _is2xBoost = true);
    playerProv.setSpeed(2.0);
  }

  void _end2xBoost() {
    if (!_is2xBoost) return;
    setState(() => _is2xBoost = false);
    context.read<PlayerProvider>().setSpeed(_preBoostSpeed);
  }

  Future<void> _takeScreenshot() async {
    final path = await context.read<PlayerProvider>().captureScreenshot();
    if (!mounted) return;
    if (path != null) {
      _showHud(Icons.camera_alt_rounded, 'Saved Screenshot');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Screenshot saved: $path')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Screenshot unavailable while stream initializes.')),
      );
    }
  }

  Future<void> _addBookmarkDialog() async {
    final playerProv = context.read<PlayerProvider>();
    final lib = context.read<LibraryProvider>();
    final current = playerProv.currentItem ?? widget.item;
    final posMs = playerProv.position.inMilliseconds;
    final ctrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Bookmark'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Timestamp: ${Formatters.formatMs(posMs)}',
              style: const TextStyle(color: AppColors.primaryBlue, fontSize: 13),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Bookmark note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await lib.addBookmark(
        mediaId: current.id,
        mediaTitle: current.title,
        positionMs: posMs,
        label: ctrl.text,
      );
      if (mounted) _showHud(Icons.bookmark_added_rounded, 'Bookmarked');
    }
  }

  void _showBookmarksSheet() {
    final playerProv = context.read<PlayerProvider>();
    final lib = context.read<LibraryProvider>();
    final current = playerProv.currentItem ?? widget.item;
    final list = lib.bookmarksForMedia(current.id);

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text(
                    'Video Bookmarks',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () async {
                      if (lib.bookmarks.length >= 3 &&
                          !await PremiumPaywallSheet.requirePremium(context)) {
                        return;
                      }
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      _addBookmarkDialog();
                    },
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Now'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text('No bookmarks for this video yet.',
                      style: TextStyle(color: AppColors.textSecondary)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: list.length,
                    itemBuilder: (_, idx) {
                      final bm = list[idx];
                      return ListTile(
                        leading: const Icon(Icons.bookmark_rounded,
                            color: AppColors.primaryBlue),
                        title: Text(bm.label),
                        subtitle: Text(Formatters.formatMs(bm.positionMs)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, size: 18),
                          onPressed: () {
                            lib.deleteBookmark(bm.id);
                            Navigator.pop(ctx);
                          },
                        ),
                        onTap: () {
                          playerProv.seek(Duration(milliseconds: bm.positionMs));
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

  void _showAbLoopSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer<PlayerProvider>(
        builder: (context, p, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'A-B Loop',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Point A: ${p.loopStart != null ? Formatters.formatDuration(p.loopStart!) : 'Not set'}   •   Point B: ${p.loopEnd != null ? Formatters.formatDuration(p.loopEnd!) : 'Not set'}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: p.setLoopA,
                        child: const Text('Set Point A'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: p.setLoopB,
                        child: const Text('Set Point B'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton(
                      onPressed: p.clearAbLoop,
                      child: const Text('Clear'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSpeedSheet() {
    const speeds = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0, 4.0];
    final playerProv = context.read<PlayerProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: speeds.map((s) {
              final active = (playerProv.playbackRate - s).abs() < 0.01;
              return ChoiceChip(
                label: Text('${s}x'),
                selected: active,
                onSelected: (_) {
                  playerProv.setSpeed(s);
                  Navigator.pop(ctx);
                },
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _showAudioTracksSheet() {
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
              const Text(
                'Audio Tracks',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              if (playerProv.audioTracks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Default audio track active.',
                      style: TextStyle(color: AppColors.textSecondary)),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView(
                    shrinkWrap: true,
                    children: playerProv.audioTracks.map((t) {
                      final selected = t.id == playerProv.activeAudioTrack.id;
                      final title = [
                        if (t.title != null && t.title!.isNotEmpty) t.title!,
                        if (t.language != null && t.language!.isNotEmpty)
                          t.language!.toUpperCase(),
                      ].join(' • ');
                      return ListTile(
                        leading: Icon(
                          selected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: AppColors.primaryBlue,
                        ),
                        title: Text(title.isEmpty ? 'Track ${t.id}' : title),
                        onTap: () {
                          playerProv.selectAudioTrack(t);
                          Navigator.pop(ctx);
                        },
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSubtitlesSheet() {
    final playerProv = context.read<PlayerProvider>();
    final settingsProv = context.read<SettingsProvider>();
    final searchCtrl = TextEditingController(
      text: (playerProv.currentItem ?? widget.item).title,
    );
    List<OnlineSubtitleResult> searchResults = [];
    bool searching = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Subtitles',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        final picked = await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: ['srt', 'vtt', 'ass', 'ssa'],
                        );
                        if (picked != null && picked.path != null) {
                          await playerProv.loadExternalSubtitle(picked.path!);
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                      icon: const Icon(Icons.folder_open_rounded, size: 18),
                      label: const Text('Load File'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Search subtitles online...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: searching
                          ? null
                          : () async {
                              if (!await PremiumPaywallSheet.requirePremium(
                                  context)) {
                                return;
                              }
                              setModalState(() => searching = true);
                              final res = await SubtitleService.searchSubtitles(
                                  searchCtrl.text);
                              setModalState(() {
                                searchResults = res;
                                searching = false;
                              });
                            },
                      child: searching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Search'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (searchResults.isNotEmpty) ...[
                  const Text('Search Results',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 150),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: searchResults.length,
                      itemBuilder: (_, idx) {
                        final r = searchResults[idx];
                        return ListTile(
                          dense: true,
                          title: Text(r.fileName,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${r.language} • ${r.sourceLabel}'),
                          trailing: const Icon(Icons.download_rounded),
                          onTap: () async {
                            final storage = context.read<StorageService>();
                            final messenger = ScaffoldMessenger.of(context);
                            try {
                              final localPath =
                                  await SubtitleService.downloadSubtitleToFile(
                                      r, storage);
                              await playerProv.loadExternalSubtitle(localPath);
                              if (ctx.mounted) Navigator.pop(ctx);
                            } catch (e) {
                              if (ctx.mounted) Navigator.pop(ctx);
                              messenger.showSnackBar(
                                SnackBar(
                                    content: Text('Subtitle download error: $e')),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                  const Divider(),
                ],
                const Text('Embedded Tracks',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 160),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      ListTile(
                        dense: true,
                        title: const Text('Off'),
                        onTap: () {
                          playerProv.selectSubtitleTrack(SubtitleTrack.no());
                          Navigator.pop(ctx);
                        },
                      ),
                      ...playerProv.subtitleTracks.map((t) {
                        final label = [
                          if (t.title != null && t.title!.isNotEmpty) t.title!,
                          if (t.language != null && t.language!.isNotEmpty)
                            t.language!.toUpperCase(),
                        ].join(' • ');
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            t.id == playerProv.activeSubtitleTrack.id
                                ? Icons.check_circle_rounded
                                : Icons.closed_caption_outlined,
                            color: AppColors.primaryBlue,
                          ),
                          title: Text(label.isEmpty ? 'Subtitle ${t.id}' : label),
                          onTap: () {
                            playerProv.selectSubtitleTrack(t);
                            Navigator.pop(ctx);
                          },
                        );
                      }),
                    ],
                  ),
                ),
                const Divider(),
                Row(
                  children: [
                    const Text('Font Size', style: TextStyle(fontSize: 13)),
                    Expanded(
                      child: Slider(
                        min: 12,
                        max: 34,
                        value: settingsProv.settings.subtitleFontSize,
                        onChanged: (v) => settingsProv.update(
                          settingsProv.settings.copyWith(subtitleFontSize: v),
                        ),
                      ),
                    ),
                    Text('${settingsProv.settings.subtitleFontSize.round()}px'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCastSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.cast_connected_rounded, color: AppColors.primaryBlue),
                  SizedBox(width: 10),
                  Text(
                    'Cast to TV / AirPlay',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Scanning local Wi-Fi for Chromecast, DLNA Smart TVs, and AirPlay receivers...',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.tv_rounded, color: AppColors.teal),
                title: const Text('Smart TV / Google Cast'),
                subtitle: const Text('Ensure TV and this device share the same Wi-Fi'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Cast discovery requires an active Smart TV / Chromecast on the same LAN.'),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.airplay_rounded, color: AppColors.primaryBlue),
                title: const Text('AirPlay Audio / Video'),
                subtitle: const Text('Choose an AirPlay receiver on your Wi-Fi'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (Platform.isIOS) {
                    const ch = MethodChannel('com.playall.videoplayer/ios_tools');
                    await ch.invokeMethod('showAirPlayPicker');
                  } else if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('AirPlay route picker is available on iOS devices.'),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxFit _fitForAspect(AspectRatioMode mode) {
    switch (mode) {
      case AspectRatioMode.fit:
        return BoxFit.contain;
      case AspectRatioMode.fill:
        return BoxFit.cover;
      case AspectRatioMode.stretch:
        return BoxFit.fill;
      case AspectRatioMode.ratio16x9:
      case AspectRatioMode.ratio4x3:
        return BoxFit.contain;
    }
  }

  @override
  Widget build(BuildContext context) {
    final playerProv = context.watch<PlayerProvider>();
    final settings = context.watch<SettingsProvider>().settings;
    final current = playerProv.currentItem ?? widget.item;
    final size = MediaQuery.of(context).size;

    final subtitleStyle = TextStyle(
      fontSize: settings.subtitleFontSize,
      color: Color(settings.subtitleColorValue),
      backgroundColor: Colors.black.withValues(alpha: settings.subtitleBgOpacity),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: Listener(
        onPointerDown: (e) {
          _activePointers.add(e.pointer);
          if (_activePointers.length > _maxPointersDuringTouch) {
            _maxPointersDuringTouch = _activePointers.length;
          }
        },
        onPointerUp: (e) {
          _activePointers.remove(e.pointer);
          if (_activePointers.isEmpty) {
            if (_maxPointersDuringTouch == 2 &&
                settings.twoFingerTapPlayPause &&
                !_locked) {
              playerProv.togglePlayPause();
              _showHud(
                playerProv.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                playerProv.isPlaying ? 'Paused' : 'Playing',
              );
            }
            _maxPointersDuringTouch = 0;
          }
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleControls,
          onDoubleTapDown: (d) => _handleDoubleTap(d, size.width),
          onVerticalDragUpdate: (d) => _handleVerticalDrag(d, size.width),
          onLongPressStart: (_) => _start2xBoost(),
          onLongPressEnd: (_) => _end2xBoost(),
          onScaleStart: (_) {
            _lastScale = 1.0;
            _pinchHandled = false;
          },
          onScaleUpdate: (details) {
            if (_locked || details.pointerCount < 2 || _pinchHandled) return;
            final delta = details.scale - _lastScale;
            if (delta.abs() > 0.22) {
              _pinchHandled = true;
              if (settings.pinchToClose && details.scale < 0.72) {
                Navigator.of(context).pop();
              } else if (settings.pinchToZoomRatio) {
                playerProv.cycleAspectRatio();
                _showHud(
                  Icons.aspect_ratio_rounded,
                  playerProv.aspectMode.name.toUpperCase(),
                );
              }
            }
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video Canvas
              Center(
                child: AspectRatio(
                  aspectRatio: playerProv.aspectMode == AspectRatioMode.ratio16x9
                      ? 16 / 9
                      : (playerProv.aspectMode == AspectRatioMode.ratio4x3
                          ? 4 / 3
                          : size.aspectRatio),
                  child: Video(
                    controller: playerProv.videoController,
                    fit: _fitForAspect(playerProv.aspectMode),
                    controls: NoVideoControls,
                    subtitleViewConfiguration: SubtitleViewConfiguration(
                      style: subtitleStyle,
                    ),
                  ),
                ),
              ),

              // Software Brightness Dimmer Overlay
              if (playerProv.brightness < 0.99)
                IgnorePointer(
                  child: Container(
                    color: Colors.black.withValues(
                      alpha: (1.0 - playerProv.brightness).clamp(0.0, 0.85),
                    ),
                  ),
                ),

              if (playerProv.isBuffering)
                const Center(
                  child: CircularProgressIndicator(color: AppColors.primaryBlue),
                ),

              // 2X Long-press indicator
              if (_is2xBoost)
                Positioned(
                  top: 64,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.fast_forward_rounded,
                              color: AppColors.primaryBlue, size: 18),
                          SizedBox(width: 6),
                          Text('2X Speed',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white)),
                        ],
                      ),
                    ),
                  ),
                ),

              // Gesture HUD Badge
              if (_hudLabel != null)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_hudIcon != null)
                          Icon(_hudIcon, color: Colors.white, size: 32),
                        const SizedBox(height: 6),
                        Text(
                          _hudLabel!,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15),
                        ),
                      ],
                    ),
                  ),
                ),

              // Controls Overlay
              if (_showControls)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.72),
                        Colors.transparent,
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top Bar
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                              Expanded(
                                child: Text(
                                  current.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (!_locked) ...[
                                IconButton(
                                  tooltip: 'Picture-in-Picture',
                                  icon: const Icon(
                                    Icons.picture_in_picture_alt_rounded,
                                    color: Colors.white,
                                  ),
                                  onPressed: () async {
                                    if (!await PremiumPaywallSheet.requirePremium(
                                        context)) {
                                      return;
                                    }
                                    if (!context.mounted) return;
                                    playerProv.toggleInAppPip(true);
                                    Navigator.of(context).pop();
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Cast to TV / AirPlay',
                                  icon: const Icon(Icons.cast_rounded,
                                      color: Colors.white),
                                  onPressed: () async {
                                    if (!await PremiumPaywallSheet.requirePremium(
                                        context)) {
                                      return;
                                    }
                                    if (!mounted) return;
                                    _showCastSheet();
                                  },
                                ),
                              ],
                              IconButton(
                                tooltip: _locked ? 'Unlock' : 'Lock Controls',
                                icon: Icon(
                                  _locked
                                      ? Icons.lock_rounded
                                      : Icons.lock_open_rounded,
                                  color: _locked
                                      ? AppColors.orange
                                      : Colors.white,
                                ),
                                onPressed: () =>
                                    setState(() => _locked = !_locked),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        if (!_locked) ...[
                          // Center Transport Controls
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                iconSize: 34,
                                color: Colors.white,
                                icon: const Icon(Icons.skip_previous_rounded),
                                onPressed: playerProv.playPrevious,
                              ),
                              const SizedBox(width: 14),
                              IconButton(
                                iconSize: 34,
                                color: Colors.white,
                                icon: const Icon(Icons.replay_10_rounded),
                                onPressed: () => playerProv
                                    .skipBySeconds(-settings.skipDurationSeconds),
                              ),
                              const SizedBox(width: 18),
                              GestureDetector(
                                onTap: playerProv.togglePlayPause,
                                child: Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    playerProv.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 38,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 18),
                              IconButton(
                                iconSize: 34,
                                color: Colors.white,
                                icon: const Icon(Icons.forward_10_rounded),
                                onPressed: () => playerProv
                                    .skipBySeconds(settings.skipDurationSeconds),
                              ),
                              const SizedBox(width: 14),
                              IconButton(
                                iconSize: 34,
                                color: Colors.white,
                                icon: const Icon(Icons.skip_next_rounded),
                                onPressed: playerProv.playNext,
                              ),
                            ],
                          ),

                          const Spacer(),

                          // A-B Loop Status Pill
                          if (playerProv.loopStart != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: ActionChip(
                                backgroundColor: AppColors.primaryBlue,
                                label: Text(
                                  playerProv.hasAbLoop
                                      ? 'Loop ${Formatters.formatDuration(playerProv.loopStart!)} → ${Formatters.formatDuration(playerProv.loopEnd!)} (Tap to clear)'
                                      : 'Point A set at ${Formatters.formatDuration(playerProv.loopStart!)}',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                                onPressed: playerProv.clearAbLoop,
                              ),
                            ),

                          // Seekbar
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                Text(
                                  Formatters.formatDuration(playerProv.position),
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                                Expanded(
                                  child: Slider(
                                    min: 0,
                                    max: playerProv.duration.inMilliseconds > 0
                                        ? playerProv.duration.inMilliseconds
                                            .toDouble()
                                        : 1.0,
                                    value: playerProv.position.inMilliseconds
                                        .toDouble()
                                        .clamp(
                                          0.0,
                                          playerProv.duration.inMilliseconds > 0
                                              ? playerProv.duration.inMilliseconds
                                                  .toDouble()
                                              : 1.0,
                                        ),
                                    onChanged: (v) => playerProv
                                        .seek(Duration(milliseconds: v.round())),
                                  ),
                                ),
                                Text(
                                  Formatters.formatDuration(playerProv.duration),
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 12),
                                ),
                              ],
                            ),
                          ),

                          // Shortcut Actions Row
                          SizedBox(
                            height: 54,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                              children: [
                                if (settings.enabledShortcuts.contains('ab_loop'))
                                  _shortcutBtn(
                                    Icons.repeat_rounded,
                                    'A-B Loop',
                                    _showAbLoopSheet,
                                    active: playerProv.hasAbLoop,
                                  ),
                                if (settings.enabledShortcuts.contains('bookmark'))
                                  _shortcutBtn(
                                    Icons.bookmark_border_rounded,
                                    'Bookmark',
                                    _showBookmarksSheet,
                                  ),
                                if (settings.enabledShortcuts
                                    .contains('screenshot'))
                                  _shortcutBtn(
                                    Icons.camera_alt_outlined,
                                    'Screenshot',
                                    _takeScreenshot,
                                  ),
                                if (settings.enabledShortcuts.contains('speed'))
                                  _shortcutBtn(
                                    Icons.speed_rounded,
                                    '${playerProv.playbackRate}x',
                                    _showSpeedSheet,
                                    active: playerProv.playbackRate != 1.0,
                                  ),
                                if (settings.enabledShortcuts
                                    .contains('subtitles'))
                                  _shortcutBtn(
                                    Icons.closed_caption_outlined,
                                    'Subtitles',
                                    _showSubtitlesSheet,
                                  ),
                                if (settings.enabledShortcuts
                                    .contains('audio_track'))
                                  _shortcutBtn(
                                    Icons.audiotrack_rounded,
                                    'Audio',
                                    _showAudioTracksSheet,
                                  ),
                                _shortcutBtn(
                                  Icons.aspect_ratio_rounded,
                                  playerProv.aspectMode.name.toUpperCase(),
                                  playerProv.cycleAspectRatio,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shortcutBtn(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool active = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? AppColors.primaryBlue.withValues(alpha: 0.35)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(icon,
                  size: 18,
                  color: active ? AppColors.primaryBlue : Colors.white),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
