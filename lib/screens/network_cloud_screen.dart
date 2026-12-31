import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/network_media_service.dart';
import '../theme/app_theme.dart';
import 'video_player_screen.dart';

class NetworkCloudScreen extends StatefulWidget {
  final int initialTab;

  const NetworkCloudScreen({super.key, this.initialTab = 0});

  @override
  State<NetworkCloudScreen> createState() => _NetworkCloudScreenState();
}

class _NetworkCloudScreenState extends State<NetworkCloudScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  static const _uuid = Uuid();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _addNetworkDialog({NetworkProtocol? preset}) async {
    NetworkProtocol protocol = preset ?? NetworkProtocol.smb;
    final nameCtrl = TextEditingController();
    final hostCtrl = TextEditingController();
    final portCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final tokenCtrl = TextEditingController();
    final pathCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Add Network / Media Server'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<NetworkProtocol>(
                  initialValue: protocol,
                  decoration: const InputDecoration(labelText: 'Protocol / Server'),
                  items: NetworkProtocol.values
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text(p.name.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModal(() => protocol = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(hintText: 'Display Name (e.g. Home NAS)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hostCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Host / IP (e.g. 192.168.1.50 or http://nas.local)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: portCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(hintText: 'Port (optional)'),
                ),
                const SizedBox(height: 10),
                if (protocol == NetworkProtocol.plex ||
                    protocol == NetworkProtocol.emby ||
                    protocol == NetworkProtocol.jellyfin)
                  TextField(
                    controller: tokenCtrl,
                    decoration: const InputDecoration(hintText: 'API Token / X-Plex-Token'),
                  )
                else ...[
                  TextField(
                    controller: userCtrl,
                    decoration: const InputDecoration(hintText: 'Username (optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(hintText: 'Password (optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pathCtrl,
                    decoration: const InputDecoration(hintText: 'Share Path (e.g. /Movies/film.mkv)'),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && hostCtrl.text.trim().isNotEmpty && mounted) {
      await context.read<LibraryProvider>().addNetworkSource(
            NetworkSource(
              id: _uuid.v4(),
              name: nameCtrl.text.trim().isEmpty
                  ? '${protocol.name.toUpperCase()} Server'
                  : nameCtrl.text.trim(),
              protocol: protocol,
              host: hostCtrl.text.trim(),
              port: int.tryParse(portCtrl.text.trim()) ?? 0,
              username: userCtrl.text.trim(),
              password: passCtrl.text,
              token: tokenCtrl.text.trim(),
              basePath: pathCtrl.text.trim(),
            ),
          );
    }
  }

  Future<void> _addCloudDialog({CloudProviderType? preset}) async {
    CloudProviderType provider = preset ?? CloudProviderType.dropbox;
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final tokenCtrl = TextEditingController();
    final urlCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text('Add Cloud Connection'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<CloudProviderType>(
                  initialValue: provider,
                  decoration: const InputDecoration(labelText: 'Cloud Service'),
                  items: CloudProviderType.values
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text(p.name.toUpperCase()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModal(() => provider = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(hintText: 'Connection Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(hintText: 'Account Email (optional)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: urlCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Direct Cloud Share / WebDAV URL (optional)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: tokenCtrl,
                  decoration: const InputDecoration(hintText: 'Access Token (optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Connect'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && mounted) {
      await context.read<LibraryProvider>().addCloudConnection(
            CloudConnection(
              id: _uuid.v4(),
              name: nameCtrl.text.trim().isEmpty
                  ? provider.name.toUpperCase()
                  : nameCtrl.text.trim(),
              provider: provider,
              accountEmail: emailCtrl.text.trim(),
              endpointUrl: urlCtrl.text.trim(),
              accessToken: tokenCtrl.text.trim(),
              connectedAt: DateTime.now(),
            ),
          );
    }
  }

  Future<void> _browseCloudConnection(CloudConnection conn) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final entries = await NetworkMediaService.browseCloud(conn);
      if (!mounted) return;
      Navigator.pop(context);

      showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(conn.name,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No playable video/audio files found in this cloud folder.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      itemBuilder: (_, idx) {
                        final entry = entries[idx];
                        return ListTile(
                          leading: Icon(
                            entry.mediaType == MediaType.audio
                                ? Icons.music_note_rounded
                                : Icons.movie_rounded,
                            color: AppColors.primaryBlue,
                          ),
                          title: Text(entry.name),
                          subtitle: Text(entry.subtitle),
                          onTap: () async {
                            final lib = context.read<LibraryProvider>();
                            final playerProv = context.read<PlayerProvider>();
                            final nav = Navigator.of(context);
                            Navigator.pop(ctx);
                            final item = await lib.addStreamUrl(
                              url: entry.url,
                              title: entry.name,
                              type: entry.mediaType,
                              sourceType: MediaSourceType.cloud,
                            );
                            if (!mounted) return;
                            await playerProv.playMedia(item);
                            if (!mounted) return;
                            nav.push(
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
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cloud error: $e')),
      );
    }
  }

  Future<void> _browseNetworkSource(NetworkSource source) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final entries = await NetworkMediaService.browseSource(source);
      if (!mounted) return;
      Navigator.pop(context);

      showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(source.name,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Connected. No playable media files returned at this path.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: entries.length,
                      itemBuilder: (_, idx) {
                        final entry = entries[idx];
                        return ListTile(
                          leading: Icon(
                            entry.mediaType == MediaType.audio
                                ? Icons.music_note_rounded
                                : Icons.movie_rounded,
                            color: AppColors.primaryBlue,
                          ),
                          title: Text(entry.name),
                          subtitle: Text(entry.subtitle),
                          onTap: () async {
                            final lib = context.read<LibraryProvider>();
                            final playerProv = context.read<PlayerProvider>();
                            final nav = Navigator.of(context);
                            Navigator.pop(ctx);
                            final item = await lib.addStreamUrl(
                              url: entry.url,
                              title: entry.name,
                              type: entry.mediaType,
                              sourceType: MediaSourceType.network,
                            );
                            if (!mounted) return;
                            await playerProv.playMedia(item);
                            if (!mounted) return;
                            nav.push(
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
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connection error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Network & Cloud'),
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: const [
            Tab(text: 'Media Servers & NAS'),
            Tab(text: 'Cloud Storage'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          // Tab 1: Network & Media Servers
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Quick Connect',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _protoChip('Plex', NetworkProtocol.plex),
                  _protoChip('Emby', NetworkProtocol.emby),
                  _protoChip('Jellyfin', NetworkProtocol.jellyfin),
                  _protoChip('SMB', NetworkProtocol.smb),
                  _protoChip('FTP', NetworkProtocol.ftp),
                  _protoChip('SFTP', NetworkProtocol.sftp),
                  _protoChip('NFS', NetworkProtocol.nfs),
                  _protoChip('NAS', NetworkProtocol.nas),
                  _protoChip('WebDAV', NetworkProtocol.webdav),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text(
                    'Saved Connections',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _addNetworkDialog(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Server'),
                  ),
                ],
              ),
              if (lib.networkSources.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Connect Plex, Emby, Jellyfin, SMB, FTP, SFTP, NFS, NAS, or WebDAV servers.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                ...lib.networkSources.map(
                  (src) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.dns_rounded, color: AppColors.teal),
                      title: Text(src.name),
                      subtitle: Text(src.displayAddress,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => lib.deleteNetworkSource(src.id),
                      ),
                      onTap: () => _browseNetworkSource(src),
                    ),
                  ),
                ),
            ],
          ),

          // Tab 2: Cloud Storage
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Supported Cloud Services',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _cloudChip('Dropbox', CloudProviderType.dropbox),
                  _cloudChip('Box', CloudProviderType.box),
                  _cloudChip('Google Drive', CloudProviderType.googleDrive),
                  _cloudChip('OneDrive', CloudProviderType.oneDrive),
                  _cloudChip('WebDAV', CloudProviderType.webdav),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text(
                    'Connected Accounts',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _addCloudDialog(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add Cloud'),
                  ),
                ],
              ),
              if (lib.cloudConnections.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Tap any cloud provider above to connect and stream media directly.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                ...lib.cloudConnections.map(
                  (c) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.cloud_done_rounded,
                          color: AppColors.primaryBlue),
                      title: Text(c.name),
                      subtitle: Text(
                        c.accountEmail?.isNotEmpty == true
                            ? c.accountEmail!
                            : c.provider.name.toUpperCase(),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => lib.deleteCloudConnection(c.id),
                      ),
                      onTap: () => _browseCloudConnection(c),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _protoChip(String label, NetworkProtocol proto) {
    return ActionChip(
      avatar: const Icon(Icons.add_rounded, size: 16),
      label: Text(label),
      onPressed: () => _addNetworkDialog(preset: proto),
    );
  }

  Widget _cloudChip(String label, CloudProviderType type) {
    return ActionChip(
      avatar: const Icon(Icons.cloud_outlined, size: 16),
      label: Text(label),
      onPressed: () => _addCloudDialog(preset: type),
    );
  }
}
