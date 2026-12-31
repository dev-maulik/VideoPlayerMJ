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
  int _section = 0; // 0: Playlists, 1: Bookmarks, 2: Favorites & Recent

  Future<void> _createPlaylistFlow() async {
    final ctrl = TextEditingController();
    final lib = context.read<LibraryProvider>();

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Playlist'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      final pl = await lib.createPlaylist(name);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PlaylistDetailScreen(playlistId: pl.id),
        ),
      );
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
                onPressed: _createPlaylistFlow,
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
                'Create a playlist, then choose songs and videos to add.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                onPressed: _createPlaylistFlow,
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
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 0.6),
          ),
          child: ListTile(
            leading: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.playlist_play_rounded,
                color: AppColors.primaryBlue,
                size: 28,
              ),
            ),
            title:
                Text(pl.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${items.length} item(s)',
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (items.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.play_arrow_rounded,
                        color: AppColors.primaryBlue),
                    onPressed: () => _openItem(items.first, items),
                  ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.textSecondary, size: 20),
                  onPressed: () => lib.deletePlaylist(pl.id),
                ),
              ],
            ),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistDetailScreen(playlistId: pl.id),
                ),
              );
            },
          ),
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
            leading:
                const Icon(Icons.bookmark_rounded, color: AppColors.primaryBlue),
            title: Text(bm.label,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              '${bm.mediaTitle} • ${Formatters.formatMs(bm.positionMs)}',
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline,
                  color: AppColors.textSecondary),
              onPressed: () => lib.deleteBookmark(bm.id),
            ),
            onTap: () async {
              final media =
                  lib.allItems.where((m) => m.id == bm.mediaId).firstOrNull;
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
                leading:
                    const Icon(Icons.favorite_rounded, color: AppColors.pink),
                title: Text(item.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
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
                title: Text(item.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: item.positionMs > 0
                    ? Text('Resume at ${Formatters.formatMs(item.positionMs)}',
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 12))
                    : null,
                onTap: () => _openItem(item, recents),
              )),
      ],
    );
  }
}

class PlaylistDetailScreen extends StatelessWidget {
  final String playlistId;

  const PlaylistDetailScreen({super.key, required this.playlistId});

  void _showAddChoiceMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add to Playlist',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.music_note_rounded,
                    color: AppColors.primaryBlue),
                title: const Text('Songs'),
                subtitle: const Text('Choose songs from your music library'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _MediaPickerScreen(
                        playlistId: playlistId,
                        mediaType: MediaType.audio,
                      ),
                    ),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.video_collection_rounded,
                    color: AppColors.primaryBlue),
                title: const Text('Videos'),
                subtitle: const Text('Choose videos from your library'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => _MediaPickerScreen(
                        playlistId: playlistId,
                        mediaType: MediaType.video,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final playlist =
        lib.playlists.where((p) => p.id == playlistId).firstOrNull;

    if (playlist == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Playlist')),
        body: const Center(child: Text('Playlist not found')),
      );
    }

    final items = lib.itemsForPlaylist(playlist);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(playlist.name),
        actions: [
          IconButton(
            tooltip: 'Add Songs or Videos',
            icon: const Icon(Icons.add_rounded, size: 28),
            onPressed: () => _showAddChoiceMenu(context),
          ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        Icons.queue_music_rounded,
                        size: 40,
                        color: AppColors.green,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Add songs and videos to start\nbuilding your playlist.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 190,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => _showAddChoiceMenu(context),
                        child: const Text(
                          'Add',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = items[idx];
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border, width: 0.6),
                  ),
                  child: ListTile(
                    leading: Icon(
                      item.type == MediaType.audio
                          ? Icons.music_note_rounded
                          : Icons.play_circle_filled_rounded,
                      color: AppColors.primaryBlue,
                    ),
                    title: Text(item.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(
                      item.type == MediaType.audio ? item.artist : item.extension,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      onPressed: () =>
                          lib.removeFromPlaylist(playlist.id, item.id),
                    ),
                    onTap: () {
                      context.read<PlayerProvider>().playMedia(item, queue: items);
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => item.type == MediaType.audio
                              ? const MusicPlayerScreen()
                              : VideoPlayerScreen(item: item),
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

class _MediaPickerScreen extends StatefulWidget {
  final String playlistId;
  final MediaType mediaType;

  const _MediaPickerScreen({
    required this.playlistId,
    required this.mediaType,
  });

  @override
  State<_MediaPickerScreen> createState() => _MediaPickerScreenState();
}

class _MediaPickerScreenState extends State<_MediaPickerScreen> {
  final Set<String> _selectedIds = {};

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final isAudio = widget.mediaType == MediaType.audio;
    final pool = isAudio ? lib.musicTracks : lib.visibleVideos;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAudio ? 'Choose Songs' : 'Choose Videos'),
        actions: [
          TextButton(
            onPressed: _selectedIds.isEmpty
                ? null
                : () async {
                    for (final id in _selectedIds) {
                      await lib.addToPlaylist(widget.playlistId, id);
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
            child: Text(
              'Add (${_selectedIds.length})',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: pool.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isAudio
                          ? Icons.music_note_rounded
                          : Icons.video_library_rounded,
                      size: 52,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isAudio
                          ? 'No Songs in Library Yet'
                          : 'No Videos in Library Yet',
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: () async {
                        await lib.importFromFilePicker(
                          forceType: isAudio ? MediaType.audio : MediaType.video,
                        );
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(isAudio ? 'Import Songs' : 'Import Videos'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              itemCount: pool.length,
              itemBuilder: (_, idx) {
                final item = pool[idx];
                final checked = _selectedIds.contains(item.id);
                return CheckboxListTile(
                  value: checked,
                  activeColor: AppColors.primaryBlue,
                  title: Text(item.title,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    isAudio ? item.artist : Formatters.formatBytes(item.fileSizeBytes),
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12),
                  ),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedIds.add(item.id);
                      } else {
                        _selectedIds.remove(item.id);
                      }
                    });
                  },
                );
              },
            ),
    );
  }
}
