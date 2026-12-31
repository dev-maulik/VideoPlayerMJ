import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/network_media_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_paywall_sheet.dart';
import 'music_player_screen.dart';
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

  Future<void> _openAddConnections() async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AddConnectionsScreen()),
    );
  }

  Future<void> _openCloudBrowser(CloudConnection conn) async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RemoteBrowserScreen.cloud(
          connection: conn,
          title: conn.name,
        ),
      ),
    );
  }

  Future<void> _openNetworkBrowser(NetworkSource source) async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RemoteBrowserScreen.network(
          source: source,
          title: source.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Network & Cloud'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, size: 28),
            onPressed: _openAddConnections,
          ),
        ],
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
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (lib.networkSources.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      const Icon(Icons.dns_rounded,
                          size: 52, color: AppColors.teal),
                      const SizedBox(height: 14),
                      const Text(
                        'No Network Servers Added',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Connect SMB, FTP, WebDAV, Plex, Emby, or Jellyfin.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _openAddConnections,
                        child: const Text('Add Connections'),
                      ),
                    ],
                  ),
                )
              else
                ...lib.networkSources.map(
                  (src) => Card(
                    child: ListTile(
                      leading:
                          const Icon(Icons.dns_rounded, color: AppColors.teal),
                      title: Text(src.name),
                      subtitle: Text(src.displayAddress,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => lib.deleteNetworkSource(src.id),
                      ),
                      onTap: () => _openNetworkBrowser(src),
                    ),
                  ),
                ),
            ],
          ),
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (lib.cloudConnections.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      const Icon(Icons.cloud_outlined,
                          size: 52, color: AppColors.primaryBlue),
                      const SizedBox(height: 14),
                      const Text(
                        'No Cloud Accounts Connected',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Connect Dropbox, Box, Google Drive, OneDrive, or WebDAV.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _openAddConnections,
                        child: const Text('Add Cloud Connection'),
                      ),
                    ],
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
                      onTap: () => _openCloudBrowser(c),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class RemoteBrowserScreen extends StatefulWidget {
  final NetworkSource? networkSource;
  final CloudConnection? cloudConnection;
  final String title;
  final String? folderId;
  final String? folderPath;
  final List<RemoteMediaEntry>? preloadedEntries;

  const RemoteBrowserScreen._({
    this.networkSource,
    this.cloudConnection,
    required this.title,
    this.folderId,
    this.folderPath,
    this.preloadedEntries,
  });

  factory RemoteBrowserScreen.network({
    required NetworkSource source,
    required String title,
    String? folderId,
    String? folderPath,
    List<RemoteMediaEntry>? preloadedEntries,
  }) =>
      RemoteBrowserScreen._(
        networkSource: source,
        title: title,
        folderId: folderId,
        folderPath: folderPath,
        preloadedEntries: preloadedEntries,
      );

  factory RemoteBrowserScreen.cloud({
    required CloudConnection connection,
    required String title,
    String? folderId,
    String? folderPath,
    List<RemoteMediaEntry>? preloadedEntries,
  }) =>
      RemoteBrowserScreen._(
        cloudConnection: connection,
        title: title,
        folderId: folderId,
        folderPath: folderPath,
        preloadedEntries: preloadedEntries,
      );

  @override
  State<RemoteBrowserScreen> createState() => _RemoteBrowserScreenState();
}

class _RemoteBrowserScreenState extends State<RemoteBrowserScreen> {
  List<RemoteMediaEntry> _entries = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    if (widget.preloadedEntries != null) {
      _entries = widget.preloadedEntries!;
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = widget.networkSource != null
          ? await NetworkMediaService.browseSource(
              widget.networkSource!,
              folderId: widget.folderId,
              folderPath: widget.folderPath,
            )
          : await NetworkMediaService.browseCloud(
              widget.cloudConnection!,
              folderId: widget.folderId,
              folderPath: widget.folderPath,
            );
      if (mounted) {
        setState(() {
          _entries = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  Future<void> _onEntryTap(RemoteMediaEntry entry) async {
    if (entry.isDirectory) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => widget.networkSource != null
              ? RemoteBrowserScreen.network(
                  source: widget.networkSource!,
                  title: entry.name,
                  folderId: entry.fileId,
                  folderPath: entry.remotePath,
                )
              : RemoteBrowserScreen.cloud(
                  connection: widget.cloudConnection!,
                  title: entry.name,
                  folderId: entry.fileId,
                  folderPath: entry.remotePath,
                ),
        ),
      );
      return;
    }

    final lib = context.read<LibraryProvider>();
    final playerProv = context.read<PlayerProvider>();
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      String url = entry.url;
      if (widget.cloudConnection != null) {
        url = await NetworkMediaService.resolveCloudPlayableUrl(
          widget.cloudConnection!,
          entry,
        );
      }
      if (url.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(content: Text('No playable stream URL for this item.')),
        );
        return;
      }
      final item = await lib.addStreamUrl(
        url: url,
        title: entry.name,
        type: entry.mediaType,
        sourceType: widget.cloudConnection != null
            ? MediaSourceType.cloud
            : MediaSourceType.network,
      );
      await playerProv.playMedia(item);
      if (!mounted) return;
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => entry.mediaType == MediaType.audio
              ? const MusicPlayerScreen()
              : VideoPlayerScreen(item: item),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Playback error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _search.isEmpty
        ? _entries
        : _entries
            .where((e) => e.name.toLowerCase().contains(_search.toLowerCase()))
            .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Filter files or folders...',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.cloud_off_rounded,
                                  size: 48, color: AppColors.red),
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _load,
                                child: const Text('Retry Connection'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'Connected! No media files found in this folder.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, idx) {
                                final entry = filtered[idx];
                                return Card(
                                  child: ListTile(
                                    leading: Icon(
                                      entry.isDirectory
                                          ? Icons.folder_rounded
                                          : (entry.mediaType == MediaType.audio
                                              ? Icons.music_note_rounded
                                              : Icons.play_circle_filled_rounded),
                                      color: entry.isDirectory
                                          ? AppColors.orange
                                          : AppColors.primaryBlue,
                                      size: 28,
                                    ),
                                    title: Text(
                                      entry.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    subtitle: entry.subtitle.isNotEmpty
                                        ? Text(
                                            entry.subtitle,
                                            style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12),
                                          )
                                        : null,
                                    trailing: Icon(
                                      entry.isDirectory
                                          ? Icons.chevron_right_rounded
                                          : Icons.play_arrow_rounded,
                                      color: AppColors.textSecondary,
                                    ),
                                    onTap: () => _onEntryTap(entry),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class AddConnectionsScreen extends StatelessWidget {
  const AddConnectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Add Connections')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('ADD NEW CONNECTION'),
          _group([
            _row(context, 'SMB Server', Icons.grid_view_rounded, AppColors.teal,
                () => _openNetworkForm(context, NetworkProtocol.smb, 'SMB Server', 445)),
            _row(context, 'FTP Server', Icons.folder_shared_rounded, AppColors.primaryBlue,
                () => _openNetworkForm(context, NetworkProtocol.ftp, 'FTP Server', 21)),
            _row(context, 'SFTP / FTPES Server', Icons.lock_outline_rounded, AppColors.cyan,
                () => _openNetworkForm(context, NetworkProtocol.sftp, 'SFTP Server', 22)),
            _row(context, 'WebDAV Server', Icons.cloud_queue_rounded, AppColors.indigo,
                () => _openNetworkForm(context, NetworkProtocol.webdav, 'WebDAV Server', 443),
                divider: false),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('CLOUD CONNECTION'),
          _group([
            _row(context, 'Drop Box', Icons.inventory_2_rounded, AppColors.primaryBlue,
                () => _openCloudForm(context, CloudProviderType.dropbox, 'Dropbox')),
            _row(context, 'Box', Icons.crop_square_rounded, AppColors.electricBlue,
                () => _openCloudForm(context, CloudProviderType.box, 'Box')),
            _row(context, 'Google Drive', Icons.add_to_drive_rounded, AppColors.green,
                () => _openCloudForm(context, CloudProviderType.googleDrive, 'Google Drive')),
            _row(context, 'OneDrive', Icons.cloud_rounded, AppColors.teal,
                () => _openCloudForm(context, CloudProviderType.oneDrive, 'OneDrive'),
                divider: false),
          ]),
          const SizedBox(height: 20),
          _sectionTitle('MEDIA SERVERS'),
          _group([
            _row(context, 'Plex Server', Icons.play_arrow_rounded, AppColors.orange,
                () => _openNetworkForm(context, NetworkProtocol.plex, 'Plex Server', 32400)),
            _row(context, 'Emby Server', Icons.play_circle_rounded, AppColors.green,
                () => _openNetworkForm(context, NetworkProtocol.emby, 'Emby Server', 8096)),
            _row(context, 'Jellyfin Server', Icons.change_history_rounded, AppColors.premiumPurple,
                () => _openNetworkForm(context, NetworkProtocol.jellyfin, 'Jellyfin Server', 8096),
                divider: false),
          ]),
        ],
      ),
    );
  }

  Future<void> _openNetworkForm(BuildContext context, NetworkProtocol proto,
      String title, int defaultPort) async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _NetworkFormScreen(
          protocol: proto,
          title: title,
          defaultPort: defaultPort,
        ),
      ),
    );
  }

  Future<void> _openCloudForm(
      BuildContext context, CloudProviderType type, String title) async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CloudFormScreen(provider: type, title: title),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.7,
            color: AppColors.textSecondary,
          ),
        ),
      );

  Widget _group(List<Widget> children) => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(children: children),
      );

  Widget _row(BuildContext context, String label, IconData icon, Color color,
      VoidCallback onTap,
      {bool divider = true}) {
    return Column(
      children: [
        ListTile(
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          trailing: const Icon(Icons.chevron_right_rounded,
              color: AppColors.textMuted),
          onTap: onTap,
        ),
        if (divider) const Divider(indent: 62),
      ],
    );
  }
}

class _NetworkFormScreen extends StatefulWidget {
  final NetworkProtocol protocol;
  final String title;
  final int defaultPort;

  const _NetworkFormScreen({
    required this.protocol,
    required this.title,
    required this.defaultPort,
  });

  @override
  State<_NetworkFormScreen> createState() => _NetworkFormScreenState();
}

class _NetworkFormScreenState extends State<_NetworkFormScreen> {
  static const _uuid = Uuid();
  final _nameCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  late final TextEditingController _portCtrl;
  final _pathCtrl = TextEditingController();
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _portCtrl = TextEditingController(text: '${widget.defaultPort}');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _tokenCtrl.dispose();
    _portCtrl.dispose();
    _pathCtrl.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!mounted) return;
    if (_urlCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a server host or URL.')),
      );
      return;
    }

    final source = NetworkSource(
      id: _uuid.v4(),
      name: _nameCtrl.text.trim().isEmpty ? widget.title : _nameCtrl.text.trim(),
      protocol: widget.protocol,
      host: _urlCtrl.text.trim(),
      port: int.tryParse(_portCtrl.text.trim()) ?? widget.defaultPort,
      username: _userCtrl.text.trim(),
      password: _passCtrl.text,
      token: _tokenCtrl.text.trim(),
      basePath: _pathCtrl.text.trim(),
    );

    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _connecting = true);
    try {
      final entries = await NetworkMediaService.browseSource(source);
      await lib.addNetworkSource(source);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RemoteBrowserScreen.network(
            source: source,
            title: source.name,
            preloadedEntries: entries,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _connecting = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Connection failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMediaServer = widget.protocol == NetworkProtocol.plex ||
        widget.protocol == NetworkProtocol.emby ||
        widget.protocol == NetworkProtocol.jellyfin;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_connecting)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _connect,
              child: const Text('Connect',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                _fieldRow('Name', _nameCtrl, 'My${widget.protocol.name.toUpperCase()} (Optional)'),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 100,
                        child: Text('Protocol', style: TextStyle(fontSize: 15)),
                      ),
                      Text(
                        widget.protocol.name.toUpperCase(),
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 15),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                _fieldRow('URL', _urlCtrl, '192.168.1.13 or http://server'),
                const Divider(),
                if (isMediaServer)
                  _fieldRow('API Token', _tokenCtrl, 'X-Plex-Token / API Key')
                else ...[
                  _fieldRow('Username', _userCtrl, 'Required or Guest'),
                  const Divider(),
                  _fieldRow('Password', _passCtrl, 'Required', obscure: true),
                  const Divider(),
                  _fieldRow('Share Path', _pathCtrl, '/Movies (Optional)'),
                ],
                const Divider(),
                _fieldRow('Port', _portCtrl, '${widget.defaultPort}',
                    keyboardType: TextInputType.number),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldRow(
    String label,
    TextEditingController ctrl,
    String hint, {
    bool obscure = false,
    TextInputType? keyboardType,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: const TextStyle(fontSize: 15)),
        ),
        Expanded(
          child: TextField(
            controller: ctrl,
            obscureText: obscure,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              hintText: hint,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
        ),
      ],
    );
  }
}

class _CloudFormScreen extends StatefulWidget {
  final CloudProviderType provider;
  final String title;

  const _CloudFormScreen({required this.provider, required this.title});

  @override
  State<_CloudFormScreen> createState() => _CloudFormScreenState();
}

class _CloudFormScreenState extends State<_CloudFormScreen> {
  static const _uuid = Uuid();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  bool _connecting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (!await PremiumPaywallSheet.requirePremium(context)) return;
    if (!mounted) return;
    if (_tokenCtrl.text.trim().isEmpty && _urlCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an Access Token or Share / WebDAV URL.'),
        ),
      );
      return;
    }

    final conn = CloudConnection(
      id: _uuid.v4(),
      name: _nameCtrl.text.trim().isEmpty ? widget.title : _nameCtrl.text.trim(),
      provider: widget.provider,
      accountEmail: _emailCtrl.text.trim(),
      accessToken: _tokenCtrl.text.trim(),
      endpointUrl: _urlCtrl.text.trim(),
      connectedAt: DateTime.now(),
    );

    final lib = context.read<LibraryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _connecting = true);
    try {
      final entries = await NetworkMediaService.browseCloud(conn);
      await lib.addCloudConnection(conn);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RemoteBrowserScreen.cloud(
            connection: conn,
            title: conn.name,
            preloadedEntries: entries,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _connecting = false);
      messenger.showSnackBar(
        SnackBar(content: Text('Cloud connection failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (_connecting)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              onPressed: _connect,
              child: const Text('Connect',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    hintText: '${widget.title} Account',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: _emailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    hintText: 'Account email (optional)',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: _tokenCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Access Token',
                    hintText: 'OAuth Bearer token',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
                const Divider(),
                TextField(
                  controller: _urlCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Share / WebDAV URL',
                    hintText: 'Direct file or WebDAV URL (optional)',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
