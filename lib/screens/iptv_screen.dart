import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_theme.dart';
import 'video_player_screen.dart';

class IptvScreen extends StatefulWidget {
  const IptvScreen({super.key});

  @override
  State<IptvScreen> createState() => _IptvScreenState();
}

class _IptvScreenState extends State<IptvScreen> {
  String? _selectedPlaylistId;
  String _selectedGroup = 'All';
  String _search = '';
  bool _loading = false;

  Future<void> _addPlaylistUrl() async {
    final urlCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add M3U / M3U8 URL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'https://example.com/playlist.m3u8',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(hintText: 'Playlist Name (optional)'),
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
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (ok != true || urlCtrl.text.trim().isEmpty || !mounted) return;

    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      final pl = await lib.importIptvFromUrl(urlCtrl.text.trim(), name: nameCtrl.text);
      if (mounted) {
        setState(() {
          _selectedPlaylistId = pl.id;
          _selectedGroup = 'All';
        });
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('IPTV import error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addPlaylistFile() async {
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['m3u', 'm3u8'],
    );
    if (picked == null || picked.path == null) return;

    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final pl = await lib.importIptvFromFile(File(picked.path!));
      if (mounted) {
        setState(() {
          _selectedPlaylistId = pl.id;
          _selectedGroup = 'All';
        });
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Could not parse M3U file: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _playChannel(IptvChannel channel) {
    final item = MediaItem(
      id: channel.id,
      title: channel.name,
      pathOrUrl: channel.streamUrl,
      type: MediaType.stream,
      sourceType: MediaSourceType.iptv,
      addedAt: DateTime.now(),
    );
    context.read<PlayerProvider>().playMedia(item);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => VideoPlayerScreen(item: item)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();
    final playlists = lib.iptvPlaylists;
    final activePlaylist = playlists.isEmpty
        ? null
        : playlists.firstWhere(
            (p) => p.id == _selectedPlaylistId,
            orElse: () => playlists.first,
          );

    final groups = <String>{'All'};
    if (activePlaylist != null) {
      for (final ch in activePlaylist.channels) {
        groups.add(ch.group);
      }
    }

    final channels = (activePlaylist?.channels ?? []).where((c) {
      final matchesGroup = _selectedGroup == 'All' || c.group == _selectedGroup;
      final matchesSearch =
          _search.isEmpty || c.name.toLowerCase().contains(_search.toLowerCase());
      return matchesGroup && matchesSearch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('IPTV Player'),
        actions: [
          IconButton(
            tooltip: 'Import M3U File',
            icon: const Icon(Icons.upload_file_rounded),
            onPressed: _addPlaylistFile,
          ),
          IconButton(
            tooltip: 'Import M3U URL',
            icon: const Icon(Icons.add_link_rounded),
            onPressed: _addPlaylistUrl,
          ),
        ],
      ),
      body: Column(
        children: [
          // Required legal disclaimer from prompt
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 0.7),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 18, color: AppColors.textSecondary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'This app does not provide, host, or endorse any content. Add only playlists you own or have the legal right to access.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          if (_loading) const LinearProgressIndicator(),

          if (playlists.isNotEmpty) ...[
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: playlists.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final pl = playlists[idx];
                  final selected = pl.id == activePlaylist?.id;
                  return InputChip(
                    selected: selected,
                    label: Text('${pl.name} (${pl.channels.length})'),
                    onPressed: () => setState(() {
                      _selectedPlaylistId = pl.id;
                      _selectedGroup = 'All';
                    }),
                    onDeleted: () => lib.deleteIptvPlaylist(pl.id),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search channels...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: groups
                    .map(
                      (g) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(g),
                          selected: _selectedGroup == g,
                          onSelected: (_) => setState(() => _selectedGroup = g),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],

          Expanded(
            child: playlists.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.live_tv_rounded,
                              size: 56, color: AppColors.green),
                          const SizedBox(height: 12),
                          const Text(
                            'No IPTV Playlists Added',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Import your own M3U or M3U8 playlist via URL or local file.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: _addPlaylistUrl,
                                icon: const Icon(Icons.link_rounded),
                                label: const Text('Add M3U URL'),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                onPressed: _addPlaylistFile,
                                icon: const Icon(Icons.folder_open_rounded),
                                label: const Text('Open File'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: channels.length,
                    itemBuilder: (_, idx) {
                      final ch = channels[idx];
                      return Card(
                        child: ListTile(
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.tv_rounded,
                                color: AppColors.green),
                          ),
                          title: Text(ch.name,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(ch.group,
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12)),
                          trailing: const Icon(Icons.play_arrow_rounded,
                              color: AppColors.primaryBlue),
                          onTap: () => _playChannel(ch),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
