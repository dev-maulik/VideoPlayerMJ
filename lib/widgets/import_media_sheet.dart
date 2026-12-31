import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../screens/network_cloud_screen.dart';
import '../screens/wifi_transfer_screen.dart';
import '../theme/app_theme.dart';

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

  Future<void> _pickFiles(BuildContext context) async {
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    final count = await lib.importFromFilePicker(
      forceType: forceType,
      folderId: targetFolderId,
    );
    if (count > 0) {
      messenger.showSnackBar(
        SnackBar(content: Text('Imported $count file(s) to library')),
      );
    }
  }

  Future<void> _showNewFolderDialog(BuildContext context) async {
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

  Future<void> _showUrlStreamDialog(BuildContext context) async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final lib = context.read<LibraryProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Stream / Import URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                hintText: 'https://example.com/video.mp4 or .m3u8',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(hintText: 'Title (optional)'),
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
            child: const Text('Add Stream'),
          ),
        ],
      ),
    );

    if (confirmed == true && urlCtrl.text.trim().isNotEmpty) {
      await lib.addStreamUrl(
        url: urlCtrl.text.trim(),
        title: titleCtrl.text.trim(),
      );
      if (context.mounted) Navigator.of(context).pop();
    }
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
                  label: 'Import from\nPhotos',
                  onTap: () => _pickFiles(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TopImportCard(
                  icon: Icons.folder_rounded,
                  iconColor: AppColors.primaryBlue,
                  label: 'Add From\nDevice Files',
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

          // Two-column tiles: New Folder | Cable Imports
          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.create_new_folder_rounded,
                  iconColor: AppColors.orange,
                  label: 'New Folder',
                  onTap: () => _showNewFolderDialog(context),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ActionTile(
                  icon: Icons.usb_rounded,
                  iconColor: AppColors.textPrimary,
                  label: 'Cable Imports',
                  onTap: () => _pickFiles(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: _ActionTile(
                  icon: Icons.link_rounded,
                  iconColor: AppColors.teal,
                  label: 'Stream URL',
                  onTap: () => _showUrlStreamDialog(context),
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
            onTap: () {
              Navigator.of(context).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NetworkCloudScreen(initialTab: 1),
                ),
              );
            },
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
                    child: const Icon(Icons.add_rounded, color: Color(0xFF1E293B)),
                  ),
                  const SizedBox(width: 14),
                  const Text(
                    'Add Cloud Connection',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textPrimary,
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
