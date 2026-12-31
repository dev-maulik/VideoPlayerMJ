import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/media_item.dart';
import '../utils/formatters.dart';

class RemoteMediaEntry {
  final String name;
  final String url;
  final bool isDirectory;
  final MediaType mediaType;
  final String subtitle;
  final String? fileId;

  const RemoteMediaEntry({
    required this.name,
    required this.url,
    this.isDirectory = false,
    this.mediaType = MediaType.video,
    this.subtitle = '',
    this.fileId,
  });
}

class NetworkMediaService {
  static Future<List<RemoteMediaEntry>> browseSource(NetworkSource source) async {
    switch (source.protocol) {
      case NetworkProtocol.plex:
        return _browsePlex(source);
      case NetworkProtocol.jellyfin:
      case NetworkProtocol.emby:
        return _browseJellyfinOrEmby(source);
      case NetworkProtocol.webdav:
        return _browseWebDav(source);
      case NetworkProtocol.smb:
      case NetworkProtocol.ftp:
      case NetworkProtocol.sftp:
      case NetworkProtocol.nfs:
      case NetworkProtocol.nas:
        return _probeHttpOrDescribeProtocol(source);
    }
  }

  static Future<List<RemoteMediaEntry>> browseCloud(CloudConnection conn) async {
    switch (conn.provider) {
      case CloudProviderType.dropbox:
        return _browseDropbox(conn);
      case CloudProviderType.box:
        return _browseBox(conn);
      case CloudProviderType.webdav:
        if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
          return _browseWebDav(NetworkSource(
            id: conn.id,
            name: conn.name,
            protocol: NetworkProtocol.webdav,
            host: conn.endpointUrl!,
          ));
        }
        return [];
      case CloudProviderType.googleDrive:
      case CloudProviderType.oneDrive:
        if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
          return [
            RemoteMediaEntry(
              name: conn.name,
              url: conn.endpointUrl!,
              subtitle: '${conn.provider.name.toUpperCase()} Direct Link',
            ),
          ];
        }
        return [];
    }
  }

  static Future<List<RemoteMediaEntry>> _browseDropbox(CloudConnection conn) async {
    final token = conn.accessToken?.trim() ?? '';
    if (token.isEmpty) {
      if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
        return [
          RemoteMediaEntry(
            name: conn.name,
            url: conn.endpointUrl!,
            subtitle: 'Dropbox Direct Link',
          ),
        ];
      }
      throw Exception('Add a Dropbox Access Token or share URL to browse files.');
    }

    final listRes = await http
        .post(
          Uri.parse('https://api.dropboxapi.com/2/files/list_folder'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'path': '', 'recursive': true, 'limit': 60}),
        )
        .timeout(const Duration(seconds: 15));

    if (listRes.statusCode < 200 || listRes.statusCode >= 300) {
      throw Exception('Dropbox API error (HTTP ${listRes.statusCode})');
    }

    final decoded = jsonDecode(listRes.body) as Map<String, dynamic>;
    final entries = decoded['entries'] as List<dynamic>? ?? [];
    final media = <RemoteMediaEntry>[];

    for (final raw in entries) {
      final item = raw as Map<String, dynamic>;
      if (item['.tag'] != 'file') continue;
      final name = (item['name'] as String?) ?? '';
      final pathLower = (item['path_lower'] as String?) ?? '';
      if (!Formatters.isVideoPath(name) && !Formatters.isAudioPath(name)) continue;

      final linkRes = await http.post(
        Uri.parse('https://api.dropboxapi.com/2/files/get_temporary_link'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'path': pathLower}),
      );
      if (linkRes.statusCode == 200) {
        final linkJson = jsonDecode(linkRes.body) as Map<String, dynamic>;
        final tempLink = linkJson['link'] as String? ?? '';
        if (tempLink.isNotEmpty) {
          media.add(RemoteMediaEntry(
            name: name,
            url: tempLink,
            mediaType:
                Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
            subtitle: 'Dropbox',
          ));
        }
      }
    }
    return media;
  }

  static Future<List<RemoteMediaEntry>> _browseBox(CloudConnection conn) async {
    final token = conn.accessToken?.trim() ?? '';
    if (token.isEmpty) {
      if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
        return [
          RemoteMediaEntry(
            name: conn.name,
            url: conn.endpointUrl!,
            subtitle: 'Box Direct Link',
          ),
        ];
      }
      throw Exception('Add a Box Access Token or share URL to browse files.');
    }

    final res = await http.get(
      Uri.parse('https://api.box.com/2.0/folders/0/items?limit=60'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Box API error (HTTP ${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final entries = json['entries'] as List<dynamic>? ?? [];
    final media = <RemoteMediaEntry>[];

    for (final raw in entries) {
      final item = raw as Map<String, dynamic>;
      if (item['type'] != 'file') continue;
      final name = (item['name'] as String?) ?? '';
      final id = (item['id'] as String?) ?? '';
      if (!Formatters.isVideoPath(name) && !Formatters.isAudioPath(name)) continue;

      media.add(RemoteMediaEntry(
        name: name,
        url: 'https://api.box.com/2.0/files/$id/content?access_token=$token',
        fileId: id,
        mediaType:
            Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
        subtitle: 'Box Cloud',
      ));
    }
    return media;
  }

  static Future<List<RemoteMediaEntry>> _browsePlex(NetworkSource source) async {
    final base = _httpBase(source.host, source.port == 0 ? 32400 : source.port);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (source.token != null && source.token!.isNotEmpty)
        'X-Plex-Token': source.token!,
    };
    final res = await http
        .get(Uri.parse('$base/library/recentlyAdded'), headers: headers)
        .timeout(const Duration(seconds: 12));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Plex server returned HTTP ${res.statusCode}');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final mc = json['MediaContainer'] as Map<String, dynamic>? ?? {};
    final metadata = mc['Metadata'] as List<dynamic>? ?? [];
    final entries = <RemoteMediaEntry>[];

    for (final item in metadata) {
      final map = item as Map<String, dynamic>;
      final title = (map['title'] as String?) ?? 'Plex Media';
      final mediaList = map['Media'] as List<dynamic>? ?? [];
      if (mediaList.isNotEmpty) {
        final parts =
            (mediaList.first as Map<String, dynamic>)['Part'] as List<dynamic>? ??
                [];
        if (parts.isNotEmpty) {
          final key = (parts.first as Map<String, dynamic>)['key'] as String? ?? '';
          if (key.isNotEmpty) {
            final tokenParam = (source.token != null && source.token!.isNotEmpty)
                ? '?X-Plex-Token=${Uri.encodeQueryComponent(source.token!)}'
                : '';
            entries.add(RemoteMediaEntry(
              name: title,
              url: '$base$key$tokenParam',
              mediaType:
                  (map['type'] == 'track') ? MediaType.audio : MediaType.video,
              subtitle: (map['grandparentTitle'] as String?) ?? 'Plex Library',
            ));
          }
        }
      }
    }
    return entries;
  }

  static Future<List<RemoteMediaEntry>> _browseJellyfinOrEmby(
      NetworkSource source) async {
    final base = _httpBase(source.host, source.port == 0 ? 8096 : source.port);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (source.token != null && source.token!.isNotEmpty)
        'X-Emby-Token': source.token!,
    };
    final res = await http
        .get(
          Uri.parse(
              '$base/Items?Recursive=true&IncludeItemTypes=Movie,Episode,Audio&Limit=40'),
          headers: headers,
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception(
          '${source.protocol.name.toUpperCase()} returned HTTP ${res.statusCode}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final items = json['Items'] as List<dynamic>? ?? [];
    return items.map((raw) {
      final map = raw as Map<String, dynamic>;
      final id = map['Id'] as String? ?? '';
      final isAudio = map['MediaType'] == 'Audio' || map['Type'] == 'Audio';
      final tokenQ = (source.token != null && source.token!.isNotEmpty)
          ? '&api_key=${Uri.encodeQueryComponent(source.token!)}'
          : '';
      return RemoteMediaEntry(
        name: (map['Name'] as String?) ?? 'Media Item',
        url: isAudio
            ? '$base/Audio/$id/universal?Container=mp3,aac,flac$tokenQ'
            : '$base/Videos/$id/stream?static=true$tokenQ',
        mediaType: isAudio ? MediaType.audio : MediaType.video,
        subtitle: (map['SeriesName'] as String?) ?? source.name,
      );
    }).toList();
  }

  static Future<List<RemoteMediaEntry>> _browseWebDav(NetworkSource source) async {
    final base = _httpBase(source.host, source.port);
    final path = source.basePath?.isNotEmpty == true ? source.basePath! : '/';
    final req = http.Request('PROPFIND', Uri.parse('$base$path'));
    req.headers['Depth'] = '1';
    if (source.username != null && source.username!.isNotEmpty) {
      final auth =
          base64Encode(utf8.encode('${source.username}:${source.password ?? ''}'));
      req.headers['Authorization'] = 'Basic $auth';
    }
    final streamed = await req.send().timeout(const Duration(seconds: 12));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception('WebDAV returned HTTP ${streamed.statusCode}');
    }
    final hrefRegex =
        RegExp(r'<[^:>]*:?href>([^<]+)</[^:>]*:?href>', caseSensitive: false);
    final entries = <RemoteMediaEntry>[];
    for (final m in hrefRegex.allMatches(body)) {
      final href = Uri.decodeFull(m.group(1) ?? '');
      if (href.isEmpty || href == path) continue;
      if (!Formatters.isVideoPath(href) && !Formatters.isAudioPath(href)) {
        continue;
      }
      final resolvedUrl = href.startsWith('http') ? href : '$base$href';
      final name = href.split('/').where((s) => s.isNotEmpty).last;
      entries.add(RemoteMediaEntry(
        name: name,
        url: resolvedUrl,
        mediaType:
            Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
        subtitle: 'WebDAV File',
      ));
    }
    return entries;
  }

  static Future<List<RemoteMediaEntry>> _probeHttpOrDescribeProtocol(
      NetworkSource source) async {
    final basePath = source.basePath?.trim() ?? '';
    if (basePath.isNotEmpty) {
      return [
        RemoteMediaEntry(
          name: basePath.split('/').last.isEmpty
              ? source.name
              : basePath.split('/').last,
          url: source.displayAddress,
          subtitle: '${source.protocol.name.toUpperCase()} Direct Mount',
        ),
      ];
    }
    return [];
  }

  static String _httpBase(String host, int port) {
    final trimmed = host.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return port > 0 && !Uri.parse(trimmed).hasPort
          ? '$trimmed:$port'
          : trimmed;
    }
    return port > 0 ? 'http://$trimmed:$port' : 'http://$trimmed';
  }
}
