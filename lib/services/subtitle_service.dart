import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import '../config/app_config.dart';
import 'storage_service.dart';

class OnlineSubtitleResult {
  final String id;
  final String fileId;
  final String fileName;
  final String language;
  final String downloadUrl;
  final String sourceLabel;

  const OnlineSubtitleResult({
    required this.id,
    this.fileId = '',
    required this.fileName,
    required this.language,
    required this.downloadUrl,
    required this.sourceLabel,
  });
}

class SubtitleService {
  static Future<List<OnlineSubtitleResult>> searchSubtitles(
    String query, {
    String language = 'en',
    String? apiKey,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    final key = (apiKey != null && apiKey.trim().isNotEmpty)
        ? apiKey.trim()
        : AppConfig.defaultOpenSubtitlesApiKey;

    if (key.isNotEmpty) {
      try {
        final uri = Uri.https('api.opensubtitles.com', '/api/v1/subtitles', {
          'query': cleanQuery,
          'languages': language,
        });
        final res = await http.get(
          uri,
          headers: {
            'Api-Key': key,
            'User-Agent': 'PlayAllPlayer v1.0',
            'Accept': 'application/json',
          },
        ).timeout(const Duration(seconds: 12));

        if (res.statusCode == 200) {
          final json = jsonDecode(res.body) as Map<String, dynamic>;
          final data = json['data'] as List<dynamic>? ?? [];
          final results = <OnlineSubtitleResult>[];
          for (final item in data.take(20)) {
            final attrs = (item as Map<String, dynamic>)['attributes']
                    as Map<String, dynamic>? ??
                {};
            final files = attrs['files'] as List<dynamic>? ?? [];
            if (files.isEmpty) continue;
            final f = files.first as Map<String, dynamic>;
            results.add(OnlineSubtitleResult(
              id: '${item['id'] ?? ''}',
              fileId: '${f['file_id'] ?? ''}',
              fileName: (f['file_name'] as String?) ?? '$cleanQuery.srt',
              language: (attrs['language'] as String?) ?? language.toUpperCase(),
              downloadUrl: '',
              sourceLabel: 'OpenSubtitles v1',
            ));
          }
          return results;
        }
      } catch (_) {}
    }

    // Legacy public fallback search
    try {
      final uri = Uri.https(
        'rest.opensubtitles.org',
        '/search/query-${Uri.encodeComponent(cleanQuery)}/sublanguageid-$language',
      );
      final res = await http.get(
        uri,
        headers: {'User-Agent': 'PlayAllPlayer v1.0'},
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded is List) {
          return decoded
              .take(20)
              .map((item) {
                final map = item as Map<String, dynamic>;
                return OnlineSubtitleResult(
                  id: '${map['IDSubtitleFile'] ?? map['IDSubtitle'] ?? ''}',
                  fileName: (map['SubFileName'] as String?) ?? '$cleanQuery.srt',
                  language: (map['LanguageName'] as String?) ??
                      language.toUpperCase(),
                  downloadUrl: (map['SubDownloadLink'] as String?) ?? '',
                  sourceLabel: 'OpenSubtitles',
                );
              })
              .where((r) => r.downloadUrl.isNotEmpty)
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<String> downloadSubtitleToFile(
    OnlineSubtitleResult result,
    StorageService storage, {
    String? apiKey,
  }) async {
    String url = result.downloadUrl;
    final key = (apiKey != null && apiKey.trim().isNotEmpty)
        ? apiKey.trim()
        : AppConfig.defaultOpenSubtitlesApiKey;

    if (url.isEmpty && result.fileId.isNotEmpty && key.isNotEmpty) {
      final dlRes = await http
          .post(
            Uri.parse('https://api.opensubtitles.com/api/v1/download'),
            headers: {
              'Api-Key': key,
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'User-Agent': 'PlayAllPlayer v1.0',
            },
            body: jsonEncode({'file_id': int.tryParse(result.fileId) ?? result.fileId}),
          )
          .timeout(const Duration(seconds: 12));
      if (dlRes.statusCode == 200) {
        final json = jsonDecode(dlRes.body) as Map<String, dynamic>;
        url = (json['link'] as String?) ?? '';
      } else {
        throw Exception('OpenSubtitles download error (HTTP ${dlRes.statusCode})');
      }
    }

    if (url.isEmpty) {
      throw Exception('Subtitle download link unavailable.');
    }

    final fileRes = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
    if (fileRes.statusCode != 200) {
      throw Exception('Download failed (HTTP ${fileRes.statusCode})');
    }

    final bytes = url.endsWith('.gz')
        ? gzip.decode(fileRes.bodyBytes)
        : fileRes.bodyBytes;
    final dir = await storage.getAppMediaDirectory();
    final safeName = result.fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File(p.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}_$safeName'));
    await file.writeAsBytes(bytes);
    return file.path;
  }
}
