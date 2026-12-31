import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'music_player_screen.dart';
import 'video_player_screen.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key});

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  int _section = 0; // 0: Playlists, 1: Bookmarks, 2: History & Favorites

  Future<void> _createPlaylistDialog() async {
    final ctrl = TextEditingController();
    MediaType kind = MediaType.video;
    final lib = context.read<LibraryProvider>();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('New Playlist'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Playlist name'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<MediaType>(
                segments: const [
                  ButtonSegment(value: MediaType.video, label: Text('Video')),
                  ButtonSegment(value: MediaType.audio, label: Text('Music')),
                ],
                selected: {kind},
                onSelectionChanged: (sel) => setStateDialog(() => kind = sel.first),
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
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (created == true && ctrl.text.trim().isNotEmpty) {
      await lib.createPlaylist(ctrl.text.trim(), kind: kind);
    }
  }

  void _openItem(MediaItem item, List<MediaItem> queue) {
    final playerProv = context.read<PlayerProvider>();
    playerProv.playMedia(item, queue: queue);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => item.type == MediaType.audio
            ? const MusicPlayerScreen()
            : VideoPlayerScreen(item: item),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: _section == 0
          ? Padding(
              padding: const EdgeInsets.only(bottom: 84),
              child: FloatingActionButton(
                heroTag: 'playlist_add_fab',
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                onPressed: _createPlaylistDialog,
                child: const Icon(Icons.add_rounded, size: 28),
              ),
            )
          : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 12, 18, 12),
              child: Text(
                'Playlist',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _segPill('Playlists', 0),
                  const SizedBox(width: 8),
                  _segPill('Bookmarks', 1),
                  const SizedBox(width: 8),
                  _segPill('Favorites & Recent', 2),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _section == 0
                  ? _buildPlaylists(lib)
                  : _section == 1
                      ? _buildBookmarks(lib)
                      : _buildFavoritesAndHistory(lib),
            ),
          ],
        ),
      ),
    );
  }

  Widget _segPill(String label, int idx) {
    final active = _section == idx;
    return GestureDetector(
      onTap: () => setState(() => _section = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryBlue : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.primaryBlue : AppColors.border,
            width: 0.7,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildPlaylists(LibraryProvider lib) {
    if (lib.playlists.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 0, 32, 100),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.playlist_play_rounded,
                  size: 56, color: AppColors.primaryBlue),
              const SizedBox(height: 12),
              const Text(
                'No Custom Playlists',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              const Text(
                'Create video or music playlists to organize your queue.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: _createPlaylistDialog,
                child: const Text('Create Playlist'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      itemCount: lib.playlists.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final pl = lib.playlists[idx];
        final items = lib.itemsForPlaylist(pl);
        return ExpansionTile(
          collapsedBackgroundColor: AppColors.surface,
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border, width: 0.6),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.border, width: 0.6),
          ),
          leading: Icon(
            pl.kind == MediaType.audio
                ? Icons.queue_music_rounded
                : Icons.video_library_rounded,
            color: AppColors.primaryBlue,
          ),
          title: Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            '${items.length} item(s) • ${pl.kind.name.toUpperCase()}',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (items.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.play_arrow_rounded, color: AppColors.primaryBlue),
                  onPressed: () => _openItem(items.first, items),
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary, size: 20),
                onPressed: () => lib.deletePlaylist(pl.id),
              ),
            ],
          ),
          children: items.isEmpty
              ? [
                  const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Add videos or songs from their menu to fill this playlist.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ),
                ]
              : items
                  .map(
                    (item) => ListTile(
                      title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline, size: 18),
                        onPressed: () => lib.removeFromPlaylist(pl.id, item.id),
                      ),
                      onTap: () => _openItem(item, items),
                    ),
                  )
                  .toList(),
        );
      },
    );
  }

  Widget _buildBookmarks(LibraryProvider lib) {
    if (lib.bookmarks.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(32, 0, 32, 100),
          child: Text(
            'No bookmarks saved yet.\nTap the Bookmark icon inside the video player to save favorite moments!',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      itemCount: lib.bookmarks.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final bm = lib.bookmarks[idx];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 0.6),
          ),
          child: ListTile(
            leading: const Icon(Icons.bookmark_rounded, color: AppColors.primaryBlue),
            title: Text(bm.label, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${bm.mediaTitle} • ${Formatters.formatMs(bm.positionMs)}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary),
              onPressed: () => lib.deleteBookmark(bm.id),
            ),
            onTap: () async {
              final media = lib.allItems.where((m) => m.id == bm.mediaId).firstOrNull;
              if (media == null) return;
              final playerProv = context.read<PlayerProvider>();
              await playerProv.playMedia(media);
              await playerProv.seek(Duration(milliseconds: bm.positionMs));
              if (!context.mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => VideoPlayerScreen(item: media),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFavoritesAndHistory(LibraryProvider lib) {
    final favs = lib.favoriteItems;
    final recents = lib.recentItems;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
      children: [
        const Text(
          'Favorites',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (favs.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 18),
            child: Text('No favorite media yet.',
                style: TextStyle(color: AppColors.textSecondary)),
          )
        else
          ...favs.map((item) => ListTile(
                leading: const Icon(Icons.favorite_rounded, color: AppColors.pink),
                title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => _openItem(item, favs),
              )),
        const SizedBox(height: 12),
        const Text(
          'Recently Played',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (recents.isEmpty)
          const Text('No watch history yet.',
              style: TextStyle(color: AppColors.textSecondary))
        else
          ...recents.map((item) => ListTile(
                leading: const Icon(Icons.history_rounded, color: AppColors.teal),
                title: Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: item.positionMs > 0
                    ? Text('Resume at ${Formatters.formatMs(item.positionMs)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))
                    : null,
                onTap: () => _openItem(item, recents),
              )),
      ],
    );
  }
}
