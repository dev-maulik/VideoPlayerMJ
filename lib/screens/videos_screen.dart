import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/import_media_sheet.dart';
import '../widgets/pin_lock_dialog.dart';
import '../widgets/premium_paywall_sheet.dart';
import 'hidden_vault_screen.dart';
import 'iptv_screen.dart';
import 'network_cloud_screen.dart';
import 'video_player_screen.dart';
import 'video_to_mp3_screen.dart';
import 'wifi_transfer_screen.dart';

class VideosScreen extends StatefulWidget {
  const VideosScreen({super.key});

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  String? _selectedFolderId;
  String _searchQuery = '';
  bool _searching = false;

  Future<void> _openHiddenVault() async {
    final settings = context.read<SettingsProvider>();
    if (!settings.hasPin) {
      final newPin = await PinLockDialog.showSetup(context);
      if (newPin == null) return;
      await settings.setPin(newPin);
    } else {
      final ok = await PinLockDialog.showVerify(
        context,
        verify: settings.verifyPin,
        title: 'Private Vault',
        subtitle: 'Enter your 4-digit PIN to view hidden videos',
      );
      if (!ok) return;
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const HiddenVaultScreen()),
    );
  }

  void _playVideo(MediaItem item, List<MediaItem> queue) {
    context.read<PlayerProvider>().playMedia(item, queue: queue);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => VideoPlayerScreen(item: item)),
    );
  }

  void _showVideoOptions(MediaItem item) {
    final lib = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.play_arrow_rounded, color: AppColors.primaryBlue),
              title: const Text('Play Video'),
              onTap: () {
                Navigator.pop(ctx);
                _playVideo(item, lib.visibleVideos);
              },
            ),
            ListTile(
              leading: Icon(
                item.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: AppColors.pink,
              ),
              title: Text(item.isFavorite ? 'Remove from Favorites' : 'Add to Favorites'),
              onTap: () {
                lib.toggleFavorite(item.id);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_rounded, color: AppColors.teal),
              title: const Text('Add to Playlist'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPlaylistDialog(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.drive_file_move_outline, color: AppColors.orange),
              title: const Text('Move to Folder'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFolderDialog(item);
              },
            ),
            ListTile(
              leading: const Icon(Icons.audiotrack_rounded, color: AppColors.primaryBlue),
              title: const Text('Convert to MP3'),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VideoToMp3Screen(initialVideo: item),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.visibility_off_rounded, color: AppColors.indigo),
              title: const Text('Hide in Private Vault'),
              onTap: () {
                lib.toggleHidden(item.id);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded, color: AppColors.red),
              title: const Text('Remove from Library', style: TextStyle(color: AppColors.red)),
              onTap: () {
                lib.deleteMediaItem(item.id);
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFolderDialog(MediaItem item) async {
    final lib = context.read<LibraryProvider>();
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Move to Folder'),
        children: lib.folders
            .map(
              (f) => SimpleDialogOption(
                onPressed: () {
                  lib.moveToFolder(item.id, f.id);
                  Navigator.pop(ctx);
                },
                child: Row(
                  children: [
                    Icon(Icons.folder_rounded, color: Color(f.colorValue)),
                    const SizedBox(width: 12),
                    Text(f.name),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Future<void> _pickPlaylistDialog(MediaItem item) async {
    final lib = context.read<LibraryProvider>();
    if (lib.playlists.isEmpty) {
      await lib.createPlaylist('My Video Playlist');
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Add to Playlist'),
        children: lib.playlists
            .map(
              (p) => SimpleDialogOption(
                onPressed: () {
                  lib.addToPlaylist(p.id, item.id);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added to ${p.name}')),
                  );
                },
                child: Row(
                  children: [
                    const Icon(Icons.playlist_play_rounded, color: AppColors.primaryBlue),
                    const SizedBox(width: 12),
                    Text(p.name),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final settings = context.watch<SettingsProvider>().settings;

    final allVideos = _selectedFolderId == null
        ? lib.visibleVideos
        : lib.videosInFolder(_selectedFolderId!);

    final videos = _searchQuery.trim().isEmpty
        ? allVideos
        : allVideos
            .where((v) => v.title.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: FloatingActionButton(
          heroTag: 'videos_add_fab',
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          onPressed: () => ImportMediaSheet.show(
            context,
            targetFolderId: _selectedFolderId,
          ),
          child: const Icon(Icons.add_rounded, size: 28),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            // Header: PlayAll + Search + PRO Badge
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
                child: Row(
                  children: [
                    const Text(
                      'PlayAll',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => setState(() {
                        _searching = !_searching;
                        if (!_searching) _searchQuery = '';
                      }),
                      icon: Icon(
                        _searching ? Icons.close_rounded : Icons.search_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => PremiumPaywallSheet.show(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          gradient: AppColors.proBadgeGradient,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.goldBorder, width: 0.9),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.workspace_premium_rounded,
                              size: 16,
                              color: AppColors.gold,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              settings.isPremium ? 'PRO ACTIVE' : 'PRO',
                              style: const TextStyle(
                                color: AppColors.gold,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_searching)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    decoration: const InputDecoration(
                      hintText: 'Search videos, MKV, streams...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
              ),

            // Quick Action Chips (Hide Videos | IPTV | Network | Wi-Fi | Cloud)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _QuickActionChip(
                      icon: Icons.security_rounded,
                      iconColor: AppColors.indigo,
                      label: 'Hide Videos',
                      onTap: _openHiddenVault,
                    ),
                    _QuickActionChip(
                      icon: Icons.live_tv_rounded,
                      iconColor: AppColors.green,
                      label: 'IPTV',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => const IptvScreen()),
                      ),
                    ),
                    _QuickActionChip(
                      icon: Icons.language_rounded,
                      iconColor: AppColors.teal,
                      label: 'Network',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NetworkCloudScreen(initialTab: 0),
                        ),
                      ),
                    ),
                    _QuickActionChip(
                      icon: Icons.wifi_rounded,
                      iconColor: AppColors.primaryBlue,
                      label: 'Wi-Fi Transfer',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WifiTransferScreen(),
                        ),
                      ),
                    ),
                    _QuickActionChip(
                      icon: Icons.cloud_outlined,
                      iconColor: AppColors.cyan,
                      label: 'Cloud',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NetworkCloudScreen(initialTab: 1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Collection Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _selectedFolderId = null),
                      child: Row(
                        children: [
                          Text(
                            _selectedFolderId == null
                                ? 'Collection'
                                : lib.folders
                                    .firstWhere(
                                      (f) => f.id == _selectedFolderId,
                                      orElse: () => lib.folders.first,
                                    )
                                    .name,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (_selectedFolderId != null)
                      TextButton(
                        onPressed: () => setState(() => _selectedFolderId = null),
                        child: const Text('All Videos'),
                      ),
                  ],
                ),
              ),
            ),

            // Folder Cards Row (matching screenshot Albums card)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 158,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  itemCount: lib.folders.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    if (idx == lib.folders.length) {
                      return GestureDetector(
                        onTap: () => ImportMediaSheet.show(context),
                        child: Container(
                          width: 132,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.border,
                              width: 0.8,
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.create_new_folder_outlined,
                                  size: 36, color: AppColors.textSecondary),
                              SizedBox(height: 10),
                              Text(
                                'Add / Folder',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final folder = lib.folders[idx];
                    final count = lib.countVideosInFolder(folder.id);
                    final isSelected = _selectedFolderId == folder.id;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _selectedFolderId = isSelected ? null : folder.id;
                      }),
                      child: Container(
                        width: 132,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : AppColors.border,
                            width: isSelected ? 1.5 : 0.7,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.folder_rounded,
                                  size: 72,
                                  color: Color(folder.colorValue),
                                ),
                                const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Icon(
                                    Icons.play_circle_filled_rounded,
                                    size: 24,
                                    color: Color(0xFF1A2E3B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              folder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$count ${count == 1 ? 'Video' : 'Videos'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Videos List Header
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 10),
                child: Row(
                  children: [
                    Text(
                      'Videos (${videos.length})',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () => ImportMediaSheet.show(
                        context,
                        targetFolderId: _selectedFolderId,
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Import'),
                    ),
                  ],
                ),
              ),
            ),

            if (videos.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 20, 32, 120),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.video_library_outlined,
                          size: 36,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'No Videos Yet',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Import MP4, MKV, AVI, MOV files from your device, transfer over Wi-Fi, or stream a URL.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => ImportMediaSheet.show(
                          context,
                          targetFolderId: _selectedFolderId,
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Import Videos'),
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                sliver: SliverList.separated(
                  itemCount: videos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = videos[index];
                    final progress = item.durationMs > 0
                        ? (item.positionMs / item.durationMs).clamp(0.0, 1.0)
                        : 0.0;

                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _playVideo(item, videos),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border, width: 0.6),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 82,
                              height: 56,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Icon(
                                    Icons.play_circle_filled_rounded,
                                    color: AppColors.primaryBlue,
                                    size: 30,
                                  ),
                                  if (item.extension.isNotEmpty)
                                    Positioned(
                                      bottom: 4,
                                      right: 4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.7),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          item.extension,
                                          style: const TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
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
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    [
                                      if (item.durationMs > 0)
                                        Formatters.formatMs(item.durationMs),
                                      if (item.fileSizeBytes > 0)
                                        Formatters.formatBytes(item.fileSizeBytes),
                                      item.sourceType.name.toUpperCase(),
                                    ].join(' • '),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (progress > 0.01) ...[
                                    const SizedBox(height: 6),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: LinearProgressIndicator(
                                        value: progress,
                                        minHeight: 3,
                                        backgroundColor: Colors.white12,
                                        valueColor: const AlwaysStoppedAnimation<Color>(
                                          AppColors.primaryBlue,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => _showVideoOptions(item),
                              icon: const Icon(
                                Icons.more_vert_rounded,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.border, width: 0.7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: iconColor),
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
