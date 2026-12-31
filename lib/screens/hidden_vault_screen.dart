import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'video_player_screen.dart';

class HiddenVaultScreen extends StatelessWidget {
  const HiddenVaultScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final hidden = lib.hiddenVideos;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Private Vault'),
      ),
      body: hidden.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.security_rounded, size: 54, color: AppColors.indigo),
                    SizedBox(height: 12),
                    Text(
                      'Your Private Vault is Empty',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Use the menu on any video to move it into your PIN-protected vault.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: hidden.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final item = hidden[idx];
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 0.6),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.lock_open_rounded, color: AppColors.indigo),
                    title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      Formatters.formatBytes(item.fileSizeBytes),
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                    trailing: TextButton(
                      onPressed: () => lib.toggleHidden(item.id),
                      child: const Text('Unhide'),
                    ),
                    onTap: () {
                      context.read<PlayerProvider>().playMedia(item, queue: hidden);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => VideoPlayerScreen(item: item),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}
