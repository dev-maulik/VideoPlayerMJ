import 'package:http/http.dart' as http;

class SniffedMediaLink {
  final String url;
  final String label;
  final String format;

  const SniffedMediaLink({
    required this.url,
    required this.label,
    required this.format,
  });
}

class WebPageResult {
  final String url;
  final String title;
  final List<SniffedMediaLink> mediaLinks;

  const WebPageResult({
    required this.url,
    required this.title,
    required this.mediaLinks,
  });
}

class WebSnifferService {
  static String normalizeInput(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return 'https://www.google.com';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.contains('.') && !trimmed.contains(' ')) {
      return 'https://$trimmed';
    }
    return 'https://duckduckgo.com/?q=${Uri.encodeQueryComponent(trimmed)}';
  }

  static Future<WebPageResult> inspectUrl(String rawUrl) async {
    final url = normalizeInput(rawUrl);
    final uri = Uri.parse(url);

    // If URL itself points directly to a media stream, return it immediately
    if (_isDirectMediaUrl(url)) {
      final ext = _extractExt(url);
      return WebPageResult(
        url: url,
        title: uri.pathSegments.isNotEmpty ? uri.pathSegments.last : url,
        mediaLinks: [
          SniffedMediaLink(url: url, label: 'Direct Stream', format: ext),
        ],
      );
    }

    final res = await http.get(
      uri,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/125.0 Safari/537.36',
      },
    ).timeout(const Duration(seconds: 12));

    final body = res.body;
    final titleMatch = RegExp(r'<title[^>]*>(.*?)</title>', caseSensitive: false, dotAll: true)
        .firstMatch(body);
    final title = titleMatch?.group(1)?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? uri.host;

    final found = <String, SniffedMediaLink>{};

    // Extract direct video/audio URLs embedded in HTML/JSON/video tags
    final mediaRegex = RegExp(
      r'''(https?://[^\s"'<>\\]+\.(?:mp4|m3u8|webm|mkv|mov|mp3|flac|aac|ogg)(?:\?[^\s"'<>\\]*)?)''',
      caseSensitive: false,
    );
    for (final m in mediaRegex.allMatches(body)) {
      final link = m.group(1)!;
      final fmt = _extractExt(link);
      found.putIfAbsent(
        link,
        () => SniffedMediaLink(
          url: link,
          label: Uri.tryParse(link)?.pathSegments.lastOrNull ?? 'Detected Stream',
          format: fmt,
        ),
      );
    }

    // Check og:video meta tag
    final ogVideo = RegExp(
      r'''<meta[^>]+property=["']og:video(?::url)?["'][^>]+content=["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(body);
    if (ogVideo != null) {
      final link = ogVideo.group(1)!;
      found.putIfAbsent(
        link,
        () => SniffedMediaLink(
          url: link,
          label: 'Page Featured Video',
          format: _extractExt(link),
        ),
      );
    }

    return WebPageResult(
      url: url,
      title: title,
      mediaLinks: found.values.take(25).toList(),
    );
  }

  static bool _isDirectMediaUrl(String url) {
    final lower = url.toLowerCase().split('?').first;
    return lower.endsWith('.mp4') ||
        lower.endsWith('.m3u8') ||
        lower.endsWith('.mkv') ||
        lower.endsWith('.webm') ||
        lower.endsWith('.mov') ||
        lower.endsWith('.mp3') ||
        lower.endsWith('.flac') ||
        lower.endsWith('.aac');
  }

  static String _extractExt(String url) {
    final clean = url.split('?').first;
    final dot = clean.lastIndexOf('.');
    if (dot == -1 || dot == clean.length - 1) return 'STREAM';
    final ext = clean.substring(dot + 1).toUpperCase();
    return ext.length > 6 ? 'STREAM' : ext;
  }
}
