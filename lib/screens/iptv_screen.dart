import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_paywall_sheet.dart';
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

  Future<void> _openAddPlaylistScreen() async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!mounted) return;
    final addedId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        fullscreenDialog: true,
        builder: (_) => const AddIptvPlaylistScreen(),
      ),
    );
    if (addedId != null && mounted) {
      setState(() {
        _selectedPlaylistId = addedId;
        _selectedGroup = 'All';
      });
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('IPTV Playlist'),
        actions: [
          IconButton(
            tooltip: 'Add Playlist',
            icon: const Icon(Icons.add_rounded, size: 28),
            onPressed: _openAddPlaylistScreen,
          ),
        ],
      ),
      body: playlists.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(Icons.live_tv_rounded,
                          size: 42, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'No Playlists Yet',
                      style:
                          TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add an IPTV playlist using an M3U or M3U8 URL,\nor Load from Device.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13.5,
                          height: 1.4),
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
                        onPressed: _openAddPlaylistScreen,
                        child: const Text(
                          'Add Playlist',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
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
                              onSelected: (_) =>
                                  setState(() => _selectedGroup = g),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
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
                                  color: AppColors.textSecondary,
                                  fontSize: 12)),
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

class AddIptvPlaylistScreen extends StatefulWidget {
  const AddIptvPlaylistScreen({super.key});

  @override
  State<AddIptvPlaylistScreen> createState() => _AddIptvPlaylistScreenState();
}

class _AddIptvPlaylistScreenState extends State<AddIptvPlaylistScreen> {
  final _urlCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _urlCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitUrl() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paste an M3U/M3U8 playlist URL first.')),
      );
      return;
    }
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      final pl = await lib.importIptvFromUrl(url, name: _nameCtrl.text);
      if (mounted) Navigator.of(context).pop(pl.id);
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('IPTV import error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickFile() async {
    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['m3u', 'm3u8'],
    );
    if (picked == null || picked.path == null || !mounted) return;
    setState(() => _loading = true);
    try {
      final pl = await lib.importIptvFromFile(
        File(picked.path!),
        name: _nameCtrl.text,
      );
      if (mounted) Navigator.of(context).pop(pl.id);
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('M3U parse error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leadingWidth: 78,
        leading: TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(fontSize: 16)),
        ),
        title: const Text('Add Playlist'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _submitUrl,
            child: const Text(
              'Add',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading) const LinearProgressIndicator(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Paste a playlist URL',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Playlist name (optional)',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Paste a subscription link, config file, or M3U / M3U8 URL.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 22),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: ListTile(
              leading: const Icon(Icons.drive_folder_upload_rounded,
                  color: AppColors.textPrimary),
              title: const Text('Load From Device'),
              trailing: const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted),
              onTap: _loading ? null : _pickFile,
            ),
          ),
          const SizedBox(height: 22),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'PlayAll does not provide, host, or endorse any content. Add only playlists you own or have the legal right to access.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: AppColors.textSecondary, fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
