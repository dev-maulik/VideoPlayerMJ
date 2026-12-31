import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/import_media_sheet.dart';
import 'music_player_screen.dart';

class MusicScreen extends StatefulWidget {
  const MusicScreen({super.key});

  @override
  State<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends State<MusicScreen> {
  int _subTab = 0; // 0: Songs, 1: Albums, 2: Artist
  bool _searching = false;
  String _query = '';
  bool _sortAscending = true;

  void _playTrack(MediaItem track, List<MediaItem> queue) {
    context.read<PlayerProvider>().playMedia(track, queue: queue);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const MusicPlayerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final playerProv = context.watch<PlayerProvider>();
    var tracks = List<MediaItem>.from(lib.musicTracks);
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      tracks = tracks
          .where((t) =>
              t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q) ||
              t.album.toLowerCase().contains(q))
          .toList();
    }
    tracks.sort((a, b) => _sortAscending
        ? a.title.toLowerCase().compareTo(b.title.toLowerCase())
        : b.title.toLowerCase().compareTo(a.title.toLowerCase()));

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          bottom: playerProv.currentItem?.type == MediaType.audio ? 156 : 84,
        ),
        child: GestureDetector(
          onTap: () => ImportMediaSheet.show(
            context,
            forceType: MediaType.audio,
          ),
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
        child: Column(
          children: [
            // Top bar matching screenshot
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 14, 6),
              child: Row(
                children: [
                  const SizedBox(width: 48),
                  const Expanded(
                    child: Text(
                      'Music',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => setState(() {
                      _searching = !_searching;
                      if (!_searching) _query = '';
                    }),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        color: AppColors.surfaceElevated,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _searching ? Icons.close_rounded : Icons.search_rounded,
                        size: 18,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_horiz_rounded,
                      color: AppColors.primaryBlue,
                    ),
                    onSelected: (value) async {
                      if (value == 'sort') {
                        setState(() => _sortAscending = !_sortAscending);
                      } else if (value == 'import') {
                        await lib.importFromFilePicker(forceType: MediaType.audio);
                      } else if (value == 'shuffle' && tracks.isNotEmpty) {
                        final shuffled = List<MediaItem>.from(tracks)..shuffle();
                        _playTrack(shuffled.first, shuffled);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'import', child: Text('Import Audio Files')),
                      PopupMenuItem(value: 'shuffle', child: Text('Shuffle All')),
                      PopupMenuItem(value: 'sort', child: Text('Toggle A-Z Sort')),
                    ],
                  ),
                ],
              ),
            ),

            if (_searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: const InputDecoration(
                    hintText: 'Search songs, artists, albums...',
                    prefixIcon: Icon(Icons.search_rounded),
                  ),
                ),
              ),

            // Songs | Albums | Artist Tabs
            Row(
              children: [
                _tabButton('Songs', 0),
                _tabButton('Albums', 1),
                _tabButton('Artist', 2),
              ],
            ),
            const Divider(height: 1),

            Expanded(
              child: tracks.isEmpty
                  ? _buildEmptyState(lib)
                  : _subTab == 0
                      ? _buildSongsList(tracks, playerProv)
                      : _buildGroupedList(
                          tracks,
                          byArtist: _subTab == 2,
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton(String label, int index) {
    final active = _subTab == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _subTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? AppColors.primaryBlue : Colors.transparent,
                width: 2.5,
              ),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(LibraryProvider lib) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 100),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.music_note_rounded,
                size: 36,
                color: AppColors.primaryBlue,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'No Music Tracks',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Import MP3, FLAC, WAV, AAC, or OGG files for background music playback.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              onPressed: () => lib.importFromFilePicker(forceType: MediaType.audio),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Music'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongsList(List<MediaItem> tracks, PlayerProvider playerProv) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 160),
      itemCount: tracks.length,
      itemBuilder: (context, idx) {
        final item = tracks[idx];
        final isPlaying = playerProv.currentItem?.id == item.id;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          onTap: () => _playTrack(item, tracks),
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isPlaying
                  ? AppColors.primaryBlue.withValues(alpha: 0.2)
                  : AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isPlaying ? Icons.graphic_eq_rounded : Icons.music_note_rounded,
              color: isPlaying ? AppColors.primaryBlue : AppColors.textMuted,
              size: 26,
            ),
          ),
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: isPlaying ? AppColors.primaryBlue : AppColors.textPrimary,
            ),
          ),
          subtitle: Text(
            [
              item.artist,
              if (item.durationMs > 0) Formatters.formatMs(item.durationMs),
            ].join(' • '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.more_horiz_rounded, color: AppColors.textSecondary),
            onPressed: () {
              final lib = context.read<LibraryProvider>();
              showModalBottomSheet<void>(
                context: context,
                builder: (ctx) => SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.play_arrow_rounded),
                        title: const Text('Play'),
                        onTap: () {
                          Navigator.pop(ctx);
                          _playTrack(item, tracks);
                        },
                      ),
                      ListTile(
                        leading: Icon(
                          item.isFavorite ? Icons.favorite : Icons.favorite_border,
                          color: AppColors.pink,
                        ),
                        title: Text(item.isFavorite ? 'Unfavorite' : 'Favorite'),
                        onTap: () {
                          lib.toggleFavorite(item.id);
                          Navigator.pop(ctx);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.delete_outline, color: AppColors.red),
                        title: const Text('Remove', style: TextStyle(color: AppColors.red)),
                        onTap: () {
                          lib.deleteMediaItem(item.id);
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildGroupedList(List<MediaItem> tracks, {required bool byArtist}) {
    final map = <String, List<MediaItem>>{};
    for (final t in tracks) {
      final key = byArtist ? t.artist : t.album;
      map.putIfAbsent(key, () => []).add(t);
    }
    final keys = map.keys.toList()..sort();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 160),
      itemCount: keys.length,
      itemBuilder: (context, idx) {
        final key = keys[idx];
        final groupTracks = map[key]!;
        return ListTile(
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              byArtist ? Icons.person_rounded : Icons.album_rounded,
              color: AppColors.primaryBlue,
            ),
          ),
          title: Text(key, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            '${groupTracks.length} ${groupTracks.length == 1 ? 'Song' : 'Songs'}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          trailing: const Icon(Icons.play_circle_outline_rounded,
              color: AppColors.textSecondary),
          onTap: () => _playTrack(groupTracks.first, groupTracks),
        );
      },
    );
  }
}
