import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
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
  String _searchQuery = '';
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<LibraryProvider>().syncPhotosLibrary();
      }
    });
  }

  Future<void> _openHiddenVault() async {
    final settingsProv = context.read<SettingsProvider>();
    if (!settingsProv.hasPin) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const VaultIntroScreen()),
      );
      return;
    }

    if (settingsProv.settings.faceIdEnabled) {
      final bioOk = await NotificationService.authenticateBiometrics(
        reason: 'Unlock PlayAll Private Vault',
      );
      if (bioOk && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const HiddenVaultScreen()),
        );
        return;
      }
    }

    if (!mounted) return;
    final ok = await PinLockDialog.showVerify(
      context,
      verify: settingsProv.verifyPin,
      title: 'Private Vault',
      subtitle: 'Enter your passcode to view hidden videos',
      recoveryQuestion: settingsProv.settings.recoveryQuestion,
      verifyRecovery: settingsProv.verifyRecoveryAnswer,
    );
    if (!ok || !mounted) return;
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

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final settings = context.watch<SettingsProvider>().settings;

    final videos = _searchQuery.trim().isEmpty
        ? lib.visibleVideos
        : lib.visibleVideos
            .where((v) =>
                v.title.toLowerCase().contains(_searchQuery.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: GestureDetector(
          onTap: () => ImportMediaSheet.show(context),
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: AppColors.musicFabGradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppColors.orange.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => lib.syncPhotosLibrary(),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          gradient: AppColors.proBadgeGradient,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: AppColors.goldBorder, width: 0.9),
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

            // Quick Action Chips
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
                      onTap: () async {
                        if (!await PremiumPaywallSheet.requirePremium(context)) return;
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                              builder: (_) => const IptvScreen()),
                        );
                      },
                    ),
                    _QuickActionChip(
                      icon: Icons.language_rounded,
                      iconColor: AppColors.teal,
                      label: 'Network',
                      onTap: () async {
                        if (!await PremiumPaywallSheet.requirePremium(context)) return;
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const NetworkCloudScreen(initialTab: 0),
                          ),
                        );
                      },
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
                      onTap: () async {
                        if (!await PremiumPaywallSheet.requirePremium(context)) return;
                        if (!context.mounted) return;
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                const NetworkCloudScreen(initialTab: 1),
                          ),
                        );
                      },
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
                    const Text(
                      'Collection',
                      style: TextStyle(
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
            ),

            // Folder Cards Row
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
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                FolderVideosScreen(folder: folder),
                          ),
                        );
                      },
                      child: Container(
                        width: 132,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border:
                              Border.all(color: AppColors.border, width: 0.7),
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

            if (lib.photosPermissionStatus == 'denied')
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border, width: 0.7),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.photo_library_outlined,
                            color: AppColors.primaryBlue),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Allow Photos access to show your iPhone videos automatically.',
                            style: TextStyle(
                                fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ),
                        TextButton(
                          onPressed: () => lib.syncPhotosLibrary(),
                          child: const Text('Allow'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            if (videos.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 24, 32, 120),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Add videos from Photos, Files, or Wi-Fi Transfer\nto start watching.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      CustomPaint(
                        size: const Size(120, 120),
                        painter: _CurvedArrowPainter(),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 10),
                  child: Text(
                    'All Videos (${videos.length})',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: videos.length,
                  itemBuilder: (context, idx) {
                    final item = videos[idx];
                    return _VideoGridCard(
                      item: item,
                      onTap: () => _playVideo(item, videos),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

class FolderVideosScreen extends StatefulWidget {
  final MediaFolder folder;

  const FolderVideosScreen({super.key, required this.folder});

  @override
  State<FolderVideosScreen> createState() => _FolderVideosScreenState();
}

class _FolderVideosScreenState extends State<FolderVideosScreen> {
  String _filter = 'All';
  String _search = '';
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    var items = lib.videosInFolder(widget.folder.id);
    if (_filter == 'Favorites') {
      items = items.where((i) => i.isFavorite).toList();
    } else if (_filter == 'Recent') {
      items = items.where((i) => i.lastPlayedAt != null).toList()
        ..sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
    }
    if (_search.trim().isNotEmpty) {
      items = items
          .where((i) => i.title.toLowerCase().contains(_search.toLowerCase()))
          .toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.folder.name),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _search = '';
            }),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () =>
                ImportMediaSheet.show(context, targetFolderId: widget.folder.id),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_searching)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search inside folder...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['All', 'Recent', 'Favorites'].map((f) {
                final active = _filter == f;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: active,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: items.isEmpty
                ? const Center(
                    child: Text('No videos in this folder yet.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.15,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, idx) {
                      final item = items[idx];
                      return _VideoGridCard(
                        item: item,
                        onTap: () {
                          context
                              .read<PlayerProvider>()
                              .playMedia(item, queue: items);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => VideoPlayerScreen(item: item),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _VideoGridCard extends StatelessWidget {
  final MediaItem item;
  final VoidCallback onTap;

  const _VideoGridCard({required this.item, required this.onTap});

  void _showMenu(BuildContext context) {
    final lib = context.read<LibraryProvider>();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                item.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: AppColors.pink,
              ),
              title: Text(
                  item.isFavorite ? 'Remove Favorite' : 'Add to Favorites'),
              onTap: () {
                lib.toggleFavorite(item.id);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.audiotrack_rounded, color: AppColors.primaryBlue),
              title: const Text('Extract Audio'),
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
              leading:
                  const Icon(Icons.visibility_off_rounded, color: AppColors.indigo),
              title: const Text('Hide in Private Vault'),
              onTap: () {
                lib.toggleHidden(item.id);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.red),
              title: const Text('Delete', style: TextStyle(color: AppColors.red)),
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

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border, width: 0.6),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (item.thumbnailPath != null &&
                        item.thumbnailPath!.isNotEmpty &&
                        File(item.thumbnailPath!).existsSync())
                      Image.file(
                        File(item.thumbnailPath!),
                        fit: BoxFit.cover,
                      )
                    else
                      const Center(
                        child: Icon(
                          Icons.play_circle_filled_rounded,
                          size: 38,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                    if (item.thumbnailPath != null &&
                        item.thumbnailPath!.isNotEmpty)
                      Center(
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            size: 22,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.durationMs > 0
                              ? Formatters.formatMs(item.durationMs)
                              : (item.extension.isEmpty
                                  ? 'VIDEO'
                                  : item.extension),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      Formatters.formatBytes(item.fileSizeBytes),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showMenu(context),
                child: const Icon(Icons.more_vert_rounded,
                    size: 18, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CurvedArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.textMuted
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.3, 0)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.55,
        size.width * 0.55,
        size.height * 0.45,
        size.width * 0.45,
        size.height * 0.35,
      )
      ..cubicTo(
        size.width * 0.32,
        size.height * 0.28,
        size.width * 0.38,
        size.height * 0.72,
        size.width * 0.88,
        size.height * 0.88,
      );
    canvas.drawPath(path, paint);

    // Arrowhead
    final tip = Offset(size.width * 0.88, size.height * 0.88);
    canvas.drawLine(tip, tip + const Offset(-10, -2), paint);
    canvas.drawLine(tip, tip + const Offset(-3, -10), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
