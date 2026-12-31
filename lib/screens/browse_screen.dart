import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/web_sniffer_service.dart';
import '../theme/app_theme.dart';
import 'video_player_screen.dart';
import 'video_to_mp3_screen.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openBuiltInBrowser(String initialInput, {bool preferPip = false}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _InAppBrowserPage(
          initialQueryOrUrl: initialInput,
          preferPip: preferPip,
        ),
      ),
    );
  }

  Future<void> _showUrlStreamModal({bool startInPip = false}) async {
    final urlCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final lib = context.read<LibraryProvider>();
    final playerProv = context.read<PlayerProvider>();

    final play = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(startInPip ? 'Play Stream in PiP' : 'URL Streaming'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'https://... (.mp4, .m3u8, .mkv, .mp3)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: titleCtrl,
              decoration:
                  const InputDecoration(hintText: 'Stream title (optional)'),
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
            child: Text(startInPip ? 'Open PiP' : 'Stream Now'),
          ),
        ],
      ),
    );

    if (play == true && urlCtrl.text.trim().isNotEmpty) {
      final item = await lib.addStreamUrl(
        url: urlCtrl.text.trim(),
        title: titleCtrl.text.trim(),
      );
      await playerProv.playMedia(item, startInPip: startInPip);
      if (!startInPip && mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => VideoPlayerScreen(item: item)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search or enter website bar
              TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.go,
                onSubmitted: (val) {
                  if (val.trim().isNotEmpty) _openBuiltInBrowser(val.trim());
                },
                decoration: InputDecoration(
                  hintText: 'Search or enter website',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.textSecondary),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded,
                        color: AppColors.primaryBlue),
                    onPressed: () {
                      if (_searchCtrl.text.trim().isNotEmpty) {
                        _openBuiltInBrowser(_searchCtrl.text.trim());
                      }
                    },
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide:
                        const BorderSide(color: AppColors.border, width: 0.7),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Quick Bookmarks Grid (Rumble, Google, Reddit)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: lib.browserBookmarks.take(4).map((bm) {
                  return GestureDetector(
                    onTap: () => _openBuiltInBrowser(bm.url),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            bm.title.isNotEmpty
                                ? bm.title[0].toUpperCase()
                                : 'W',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Color(bm.badgeColor),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          bm.title,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // Red Banner: YouTube With PIP
              GestureDetector(
                onTap: () => _openBuiltInBrowser('https://m.youtube.com', preferPip: true),
                onLongPress: () => _showUrlStreamModal(startInPip: true),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppColors.youtubePipGradient,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Youtube With PIP',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Enjoy videos in a\nfloating window',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 68,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 12,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFFB92B27),
                          size: 34,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Side-by-side: Video To Mp3 | URL Streaming
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const VideoToMp3Screen(),
                        ),
                      ),
                      child: Container(
                        height: 174,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppColors.videoToMp3Gradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.library_music_rounded,
                                color: Colors.white, size: 36),
                            Spacer(),
                            Text(
                              'Video To Mp3',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Convert videos into\naudio instantly',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white70,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _showUrlStreamModal(startInPip: false),
                      child: Container(
                        height: 174,
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: AppColors.urlStreamingGradient,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.sensors_rounded,
                                color: Colors.white, size: 36),
                            Spacer(),
                            Text(
                              'URL Streaming',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Stream videos\ndirectly from any link',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.white70,
                                height: 1.25,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InAppBrowserPage extends StatefulWidget {
  final String initialQueryOrUrl;
  final bool preferPip;

  const _InAppBrowserPage({
    required this.initialQueryOrUrl,
    this.preferPip = false,
  });

  @override
  State<_InAppBrowserPage> createState() => _InAppBrowserPageState();
}

class _InAppBrowserPageState extends State<_InAppBrowserPage> {
  late final TextEditingController _urlCtrl;
  WebViewController? _controller;
  double _progress = 0;
  bool _canGoBack = false;
  bool _canGoForward = false;
  final List<SniffedMediaLink> _detectedLinks = [];

  @override
  void initState() {
    super.initState();
    final initialUrl = WebSnifferService.normalizeInput(widget.initialQueryOrUrl);
    _urlCtrl = TextEditingController(text: initialUrl);
    _initWebView(initialUrl);
  }

  void _initWebView(String initialUrl) {
    try {
      final ctrl = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(AppColors.background)
        ..setNavigationDelegate(
          NavigationDelegate(
            onProgress: (p) {
              if (mounted) setState(() => _progress = p / 100.0);
            },
            onPageStarted: (url) {
              if (mounted) {
                setState(() {
                  _urlCtrl.text = url;
                });
              }
            },
            onPageFinished: (url) async {
              await _refreshNavState();
              await _scanDomForMedia();
            },
            onNavigationRequest: (req) {
              final url = req.url;
              final lower = url.toLowerCase().split('?').first;
              if (lower.endsWith('.mp4') ||
                  lower.endsWith('.m3u8') ||
                  lower.endsWith('.mkv') ||
                  lower.endsWith('.mp3')) {
                _addDetectedLink(url, 'Direct Stream');
              }
              return NavigationDecision.navigate;
            },
          ),
        )
        ..loadRequest(Uri.parse(initialUrl));
      _controller = ctrl;
    } catch (_) {
      _controller = null;
    }
  }

  Future<void> _refreshNavState() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    final back = await ctrl.canGoBack();
    final fwd = await ctrl.canGoForward();
    if (mounted) {
      setState(() {
        _canGoBack = back;
        _canGoForward = fwd;
      });
    }
  }

  Future<void> _scanDomForMedia() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    try {
      final raw = await ctrl.runJavaScriptReturningResult('''
        (function() {
          var urls = [];
          document.querySelectorAll('video, source, audio').forEach(function(el) {
            var s = el.currentSrc || el.src;
            if (s && s.indexOf('http') === 0) urls.push(s);
          });
          return JSON.stringify(urls);
        })();
      ''');
      final str = raw.toString();
      final cleaned = str.startsWith('"') && str.endsWith('"')
          ? jsonDecode(str) as String
          : str;
      final decoded = jsonDecode(cleaned) as List<dynamic>;
      for (final u in decoded) {
        if (u is String && u.isNotEmpty) {
          _addDetectedLink(u, 'Page Video');
        }
      }
    } catch (_) {}
  }

  void _addDetectedLink(String url, String label) {
    if (_detectedLinks.any((l) => l.url == url)) return;
    final clean = url.split('?').first;
    final dot = clean.lastIndexOf('.');
    final fmt = (dot != -1 && dot < clean.length - 1)
        ? clean.substring(dot + 1).toUpperCase()
        : 'STREAM';
    if (mounted) {
      setState(() {
        _detectedLinks.insert(
          0,
          SniffedMediaLink(
            url: url,
            label: label,
            format: fmt.length > 6 ? 'STREAM' : fmt,
          ),
        );
      });
    }
  }

  void _navigateTo(String raw) {
    final normalized = WebSnifferService.normalizeInput(raw);
    _urlCtrl.text = normalized;
    _controller?.loadRequest(Uri.parse(normalized));
  }

  Future<void> _playDetectedLink(SniffedMediaLink link, {bool pip = false}) async {
    final lib = context.read<LibraryProvider>();
    final playerProv = context.read<PlayerProvider>();
    final item = await lib.addStreamUrl(
      url: link.url,
      title: link.label,
      type: MediaType.stream,
    );
    await playerProv.playMedia(item, startInPip: pip);
    if (!pip && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => VideoPlayerScreen(item: item)),
      );
    } else if (pip && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _showDetectedStreamsSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Detected Streams (${_detectedLinks.length})',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _scanDomForMedia();
                    },
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Rescan'),
                  ),
                ],
              ),
              if (_detectedLinks.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Play a video on the page or tap Rescan to detect direct .mp4 / .m3u8 links.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _detectedLinks.length,
                    itemBuilder: (_, idx) {
                      final link = _detectedLinks[idx];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              AppColors.primaryBlue.withValues(alpha: 0.16),
                          child: Text(
                            link.format,
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryBlue),
                          ),
                        ),
                        title: Text(link.label,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(link.url,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'PiP',
                              icon: const Icon(
                                  Icons.picture_in_picture_alt_rounded),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _playDetectedLink(link, pip: true);
                              },
                            ),
                            IconButton(
                              tooltip: 'Play',
                              icon: const Icon(Icons.play_arrow_rounded,
                                  color: AppColors.primaryBlue),
                              onPressed: () {
                                Navigator.pop(ctx);
                                _playDetectedLink(link);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: TextField(
            controller: _urlCtrl,
            textInputAction: TextInputAction.go,
            onSubmitted: _navigateTo,
            decoration: const InputDecoration(
              hintText: 'Search or enter URL...',
              isDense: true,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Detected Streams',
            icon: Badge(
              isLabelVisible: _detectedLinks.isNotEmpty,
              label: Text('${_detectedLinks.length}'),
              child: const Icon(Icons.video_call_rounded),
            ),
            onPressed: _showDetectedStreamsSheet,
          ),
          IconButton(
            tooltip: 'Open in Safari',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: () {
              final url = _urlCtrl.text.trim();
              if (url.isNotEmpty) {
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (_progress > 0 && _progress < 1.0)
            LinearProgressIndicator(value: _progress, minHeight: 2.5),
          Expanded(
            child: _controller != null
                ? WebViewWidget(controller: _controller!)
                : const Center(
                    child: Text(
                      'Embedded WKWebView is active on iOS.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
          ),
          Container(
            color: AppColors.surface,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                    onPressed: _canGoBack ? () => _controller?.goBack() : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios_rounded, size: 18),
                    onPressed:
                        _canGoForward ? () => _controller?.goForward() : null,
                  ),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, size: 22),
                    onPressed: () => _controller?.reload(),
                  ),
                  TextButton.icon(
                    onPressed: _showDetectedStreamsSheet,
                    icon: const Icon(Icons.picture_in_picture_alt_rounded,
                        size: 18),
                    label: Text(
                      _detectedLinks.isEmpty
                          ? 'Scan Video'
                          : 'Play (${_detectedLinks.length})',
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
