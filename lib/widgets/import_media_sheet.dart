import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../screens/browse_screen.dart';
import '../screens/network_cloud_screen.dart';
import '../screens/wifi_transfer_screen.dart';
import '../theme/app_theme.dart';
import 'premium_paywall_sheet.dart';

class ImportMediaSheet extends StatelessWidget {
  final String? targetFolderId;
  final MediaType? forceType;

  const ImportMediaSheet({
    super.key,
    this.targetFolderId,
    this.forceType,
  });

  static Future<void> show(
    BuildContext context, {
    String? targetFolderId,
    MediaType? forceType,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1A1C21),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => ImportMediaSheet(
        targetFolderId: targetFolderId,
        forceType: forceType,
      ),
    );
  }

  bool get _isAudioMode => forceType == MediaType.audio;

  Future<void> _pickFromPhotos(BuildContext context) async {
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    if (_isAudioMode) {
      final count = await lib.importAudioFromPhotosVideo();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? 'Extracted $count audio track(s) from Photos'
                : 'No audio tracks extracted.',
          ),
        ),
      );
      return;
    }
    final count = await lib.importFromPhotos(folderId: targetFolderId);
    if (count > 0) {
      messenger.showSnackBar(
        SnackBar(content: Text('Imported $count video(s) from Photos')),
      );
    }
  }

  Future<void> _pickFiles(BuildContext context) async {
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final count = await lib.importFromFilePicker(
      forceType: forceType ?? MediaType.video,
      folderId: targetFolderId,
    );
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          count > 0
              ? 'Imported $count ${_isAudioMode ? 'audio track(s)' : 'video(s)'}'
              : 'No matching media files selected.',
        ),
      ),
    );
  }

  Future<void> _handleCableImports(BuildContext context) async {
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final found = await lib.scanCableImports(
      forceType: forceType,
      folderId: targetFolderId,
    );
    if (found > 0) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Imported $found file(s) from Cable / Finder Sharing'),
        ),
      );
    } else {
      final picked = await lib.importFromFilePicker(
        forceType: forceType,
        folderId: targetFolderId,
      );
      if (picked == 0) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Copy files to PlayAll in Finder / iTunes File Sharing, or pick from iOS Files.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _showNewFolderDialog(BuildContext context) async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!context.mounted) return;
    final controller = TextEditingController();
    final lib = context.read<LibraryProvider>();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Folder name (e.g. Movies)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await lib.createFolder(name);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _openCloudConnections(BuildContext context) async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!context.mounted) return;
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const NetworkCloudScreen(initialTab: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Top 3 square import cards
          Row(
            children: [
              Expanded(
                child: _TopImportCard(
                  icon: Icons.photo_library_rounded,
                  iconColor: const Color(0xFFFF6B6B),
                  label: _isAudioMode
                      ? 'Audio from\nPhotos Video'
                      : 'Import from\nPhotos',
                  onTap: () => _pickFromPhotos(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TopImportCard(
                  icon: Icons.folder_rounded,
                  iconColor: AppColors.primaryBlue,
                  label: _isAudioMode
                      ? 'Import\nAudio Files'
                      : 'Add From\niOS Files',
                  onTap: () => _pickFiles(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TopImportCard(
                  icon: Icons.laptop_mac_rounded,
                  iconColor: const Color(0xFF93C5FD),
                  label: 'File Transfer\n(Wi-Fi)',
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const WifiTransferScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Two-column tiles
          Row(
            children: [
              if (!_isAudioMode) ...[
                Expanded(
                  child: _ActionTile(
                    icon: Icons.create_new_folder_rounded,
                    iconColor: AppColors.orange,
                    label: 'New Folder',
                    onTap: () => _showNewFolderDialog(context),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: _ActionTile(
                  icon: Icons.usb_rounded,
                  iconColor: AppColors.textPrimary,
                  label: 'Cable Imports',
                  onTap: () => _handleCableImports(context),
                ),
              ),
              if (_isAudioMode) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.link_rounded,
                    iconColor: AppColors.teal,
                    label: 'Stream Audio URL',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const OpenNetworkStreamScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
          if (!_isAudioMode) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.link_rounded,
                    iconColor: AppColors.teal,
                    label: 'Stream URL',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const OpenNetworkStreamScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.info_outline_rounded,
                    iconColor: const Color(0xFF64748B),
                    label: 'Other Apps',
                    onTap: () => _pickFiles(context),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 22),
          const Text(
            'IMPORT FROM CLOUD STORAGE',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),

          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openCloudConnections(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCEBFF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child:
                        const Icon(Icons.add_rounded, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Add Cloud Connection',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.goldDark,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.goldBorder),
                    ),
                    child: const Text(
                      'PRO',
                      style: TextStyle(
                        color: AppColors.gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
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

class _TopImportCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _TopImportCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        height: 112,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 38, color: iconColor),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.2,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
