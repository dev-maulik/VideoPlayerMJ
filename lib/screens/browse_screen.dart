import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../services/web_sniffer_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_paywall_sheet.dart';
import 'video_player_screen.dart';
import 'video_to_mp3_screen.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  bool _isSearchFocused = false;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      if (mounted) {
        setState(() => _isSearchFocused = _searchFocus.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _dismissSearch() {
    _searchFocus.unfocus();
  }

  void _openBuiltInBrowser(String initialInput, {bool preferPip = false}) {
    _dismissSearch();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _InAppBrowserPage(
          initialQueryOrUrl: initialInput,
          preferPip: preferPip,
        ),
      ),
    );
  }

  void _openNetworkStreamScreen({bool startInPip = false}) {
    _dismissSearch();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OpenNetworkStreamScreen(startInPip: startInPip),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.watch<LibraryProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: GestureDetector(
          onTap: _dismissSearch,
          behavior: HitTestBehavior.translucent,
          child: Stack(
            children: [
              // Main page locked from scrolling whenever search is open
              SingleChildScrollView(
                physics: _isSearchFocused
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search or enter website bar
                    TextField(
                      controller: _searchCtrl,
                      focusNode: _searchFocus,
                      textInputAction: TextInputAction.go,
                      onSubmitted: (val) {
                        if (val.trim().isNotEmpty) {
                          _openBuiltInBrowser(val.trim());
                        }
                      },
                      decoration: InputDecoration(
                        hintText: 'Search or enter website',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.textSecondary),
                        suffixIcon: _isSearchFocused
                            ? TextButton(
                                onPressed: _dismissSearch,
                                child: const Text('Done'),
                              )
                            : IconButton(
                                icon: const Icon(Icons.arrow_forward_rounded,
                                    color: AppColors.primaryBlue),
                                onPressed: () {
                                  if (_searchCtrl.text.trim().isNotEmpty) {
                                    _openBuiltInBrowser(
                                        _searchCtrl.text.trim());
                                  }
                                },
                              ),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: const BorderSide(
                              color: AppColors.border, width: 0.7),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Quick Bookmarks Grid (Rumble, Google, Reddit)
                    IgnorePointer(
                      ignoring: _isSearchFocused,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _isSearchFocused ? 0.45 : 1.0,
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children:
                                  lib.browserBookmarks.take(4).map((bm) {
                                return GestureDetector(
                                  onTap: () => _openBuiltInBrowser(bm.url),
                                  child: Column(
                                    children: [
                                      Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(16),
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
                              onTap: () async {
                                if (!await PremiumPaywallSheet.requirePremium(
                                    context)) {
                                  return;
                                }
                                if (!mounted) return;
                                _openBuiltInBrowser('https://m.youtube.com',
                                    preferPip: true);
                              },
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                            color: Colors.black
                                                .withValues(alpha: 0.25),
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
                                    onTap: () async {
                                      if (!await PremiumPaywallSheet
                                          .requirePremium(context)) {
                                        return;
                                      }
                                      if (!context.mounted) return;
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              const VideoToMp3Screen(),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      height: 174,
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        gradient:
                                            AppColors.videoToMp3Gradient,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: const Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                    onTap: () => _openNetworkStreamScreen(),
                                    child: Container(
                                      height: 174,
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        gradient:
                                            AppColors.urlStreamingGradient,
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: const Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OpenNetworkStreamScreen extends StatefulWidget {
  final bool startInPip;

  const OpenNetworkStreamScreen({super.key, this.startInPip = false});

  @override
  State<OpenNetworkStreamScreen> createState() =>
      _OpenNetworkStreamScreenState();
}

class _OpenNetworkStreamScreenState extends State<OpenNetworkStreamScreen> {
  final _urlCtrl = TextEditingController();

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _pasteClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.trim().isNotEmpty) {
      setState(() => _urlCtrl.text = data.text!.trim());
    }
  }

  Future<void> _openStream() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paste or enter a stream URL first.')),
      );
      return;
    }
    final lib = context.read<LibraryProvider>();
    final playerProv = context.read<PlayerProvider>();
    final item = await lib.addStreamUrl(url: url);
    await playerProv.playMedia(item, startInPip: widget.startInPip);
    if (!mounted) return;
    if (widget.startInPip) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => VideoPlayerScreen(item: item)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Open Network Stream')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Enter any HTTP, RTSP, RTMP, MMS, FTP or UDP/RTP\naddress to open the stream directly.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _urlCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Paste or enter stream URL',
                prefixIcon: const Icon(Icons.link_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Paste from Clipboard',
                  icon: const Icon(Icons.content_paste_rounded),
                  onPressed: _pasteClipboard,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _openStream,
                child: const Text(
                  'Open Network Stream',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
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
  bool _isFullscreen = false;
  final List<SniffedMediaLink> _detectedLinks = [];

  @override
  void initState() {
    super.initState();
    final initialUrl = WebSnifferService.normalizeInput(widget.initialQueryOrUrl);
    _urlCtrl = TextEditingController(text: initialUrl);
    _initWebView(initialUrl);
  }

  @override
  void dispose() {
    _setBrowserFullscreen(false);
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _setBrowserFullscreen(bool enable) async {
    if (mounted && _isFullscreen != enable) {
      setState(() => _isFullscreen = enable);
    }
    if (enable) {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
        DeviceOrientation.portraitUp,
      ]);
    } else {
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    }
  }

  void _initWebView(String initialUrl) {
    try {
      final params = Platform.isIOS
          ? WebKitWebViewControllerCreationParams(
              allowsInlineMediaPlayback: true,
              mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
            )
          : const PlatformWebViewControllerCreationParams();

      final ctrl = WebViewController.fromPlatformCreationParams(params)
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(AppColors.background)
        ..addJavaScriptChannel(
          'PlayAllFullscreen',
          onMessageReceived: (msg) {
            if (msg.message == 'toggle') {
              _setBrowserFullscreen(!_isFullscreen);
            } else if (msg.message == 'enter') {
              _setBrowserFullscreen(true);
            } else if (msg.message == 'exit') {
              _setBrowserFullscreen(false);
            }
          },
        )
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
              await _injectFullscreenBridge();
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

      if (ctrl.platform is WebKitWebViewController) {
        (ctrl.platform as WebKitWebViewController)
            .setAllowsBackForwardNavigationGestures(true);
      }
      _controller = ctrl;
    } catch (_) {
      _controller = null;
    }
  }

  Future<void> _injectFullscreenBridge() async {
    final ctrl = _controller;
    if (ctrl == null) return;
    try {
      await ctrl.runJavaScript('''
        (function() {
          if (window.__playAllFsPatched) return;
          window.__playAllFsPatched = true;

          function triggerNativeOrAppFs() {
            var v = document.querySelector('video');
            if (v && typeof v.webkitEnterFullscreen === 'function') {
              try { v.webkitEnterFullscreen(); return; } catch(e) {}
            }
            if (window.PlayAllFullscreen) {
              window.PlayAllFullscreen.postMessage('toggle');
            }
          }

          Element.prototype.requestFullscreen = function() {
            triggerNativeOrAppFs();
            return Promise.resolve();
          };
          Element.prototype.webkitRequestFullscreen = function() {
            triggerNativeOrAppFs();
          };

          document.addEventListener('click', function(e) {
            var target = e.target;
            if (!target || !target.closest) return;
            var fsBtn = target.closest(
              '.fullscreen-icon, .ytp-fullscreen-button, [aria-label*="Full screen"], [aria-label*="full screen"], [data-title-no-tooltip="Full screen"]'
            );
            if (fsBtn) {
              e.preventDefault();
              e.stopPropagation();
              triggerNativeOrAppFs();
            }
          }, true);
        })();
      ''');
    } catch (_) {}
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

  Future<void> _playDetectedLink(SniffedMediaLink link,
      {bool pip = false}) async {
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
      backgroundColor: Colors.black,
      appBar: _isFullscreen
          ? null
          : AppBar(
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
                      launchUrl(Uri.parse(url),
                          mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ],
            ),
      body: Stack(
        children: [
          Column(
            children: [
              if (!_isFullscreen && _progress > 0 && _progress < 1.0)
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
              if (!_isFullscreen)
                Container(
                  color: AppColors.surface,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18),
                          onPressed:
                              _canGoBack ? () => _controller?.goBack() : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_forward_ios_rounded,
                              size: 18),
                          onPressed: _canGoForward
                              ? () => _controller?.goForward()
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.refresh_rounded, size: 22),
                          onPressed: () => _controller?.reload(),
                        ),
                        IconButton(
                          tooltip: 'Fullscreen',
                          icon: const Icon(Icons.fullscreen_rounded, size: 24),
                          onPressed: () async {
                            try {
                              await _controller?.runJavaScript('''
                                var v = document.querySelector('video');
                                if (v && typeof v.webkitEnterFullscreen === 'function') {
                                  v.webkitEnterFullscreen();
                                } else {
                                  window.PlayAllFullscreen.postMessage('enter');
                                }
                              ''');
                            } catch (_) {
                              await _setBrowserFullscreen(true);
                            }
                          },
                        ),
                        TextButton.icon(
                          onPressed: _showDetectedStreamsSheet,
                          icon: const Icon(
                              Icons.picture_in_picture_alt_rounded,
                              size: 18),
                          label: Text(
                            _detectedLinks.isEmpty
                                ? 'Scan'
                                : 'Play (${_detectedLinks.length})',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (_isFullscreen)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              right: 16,
              child: GestureDetector(
                onTap: () => _setBrowserFullscreen(false),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.fullscreen_exit_rounded,
                          color: Colors.white, size: 18),
                      SizedBox(width: 6),
                      Text('Exit Fullscreen',
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
