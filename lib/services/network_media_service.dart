import 'dart:convert';
import 'dart:io';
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
  final String? remotePath;

  const RemoteMediaEntry({
    required this.name,
    required this.url,
    this.isDirectory = false,
    this.mediaType = MediaType.video,
    this.subtitle = '',
    this.fileId,
    this.remotePath,
  });
}

class NetworkMediaService {
  static Future<List<RemoteMediaEntry>> browseSource(
    NetworkSource source, {
    String? folderId,
    String? folderPath,
  }) async {
    switch (source.protocol) {
      case NetworkProtocol.plex:
        return _browsePlex(source, sectionId: folderId);
      case NetworkProtocol.jellyfin:
      case NetworkProtocol.emby:
        return _browseJellyfinOrEmby(source, parentId: folderId);
      case NetworkProtocol.webdav:
        return _browseWebDav(source, overridePath: folderPath);
      case NetworkProtocol.smb:
      case NetworkProtocol.ftp:
      case NetworkProtocol.sftp:
      case NetworkProtocol.nfs:
      case NetworkProtocol.nas:
        return _connectSocketShare(source);
    }
  }

  static Future<List<RemoteMediaEntry>> browseCloud(
    CloudConnection conn, {
    String? folderId,
    String? folderPath,
  }) async {
    switch (conn.provider) {
      case CloudProviderType.dropbox:
        return _browseDropbox(conn, path: folderPath ?? '');
      case CloudProviderType.box:
        return _browseBox(conn, folderId: folderId ?? '0');
      case CloudProviderType.webdav:
        if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
          return _browseWebDav(
            NetworkSource(
              id: conn.id,
              name: conn.name,
              protocol: NetworkProtocol.webdav,
              host: conn.endpointUrl!,
            ),
            overridePath: folderPath,
          );
        }
        throw Exception('Enter a WebDAV server URL to browse.');
      case CloudProviderType.googleDrive:
        return _browseGoogleDrive(conn, folderId: folderId ?? 'root');
      case CloudProviderType.oneDrive:
        return _browseOneDrive(conn, folderId: folderId);
    }
  }

  static Future<String> resolveCloudPlayableUrl(
    CloudConnection conn,
    RemoteMediaEntry entry,
  ) async {
    if (conn.provider == CloudProviderType.dropbox &&
        conn.accessToken != null &&
        conn.accessToken!.isNotEmpty &&
        entry.remotePath != null) {
      final linkRes = await http
          .post(
            Uri.parse('https://api.dropboxapi.com/2/files/get_temporary_link'),
            headers: {
              'Authorization': 'Bearer ${conn.accessToken!.trim()}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'path': entry.remotePath}),
          )
          .timeout(const Duration(seconds: 12));
      if (linkRes.statusCode == 200) {
        final linkJson = jsonDecode(linkRes.body) as Map<String, dynamic>;
        final link = linkJson['link'] as String? ?? '';
        if (link.isNotEmpty) return link;
      }
      throw Exception('Could not generate Dropbox temporary stream link.');
    }
    return entry.url;
  }

  static Future<List<RemoteMediaEntry>> _browseDropbox(
    CloudConnection conn, {
    required String path,
  }) async {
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
      throw Exception('Enter a Dropbox OAuth Access Token or direct share URL.');
    }

    final listRes = await http
        .post(
          Uri.parse('https://api.dropboxapi.com/2/files/list_folder'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'path': path, 'recursive': false, 'limit': 100}),
        )
        .timeout(const Duration(seconds: 15));

    if (listRes.statusCode < 200 || listRes.statusCode >= 300) {
      throw Exception('Dropbox API error (HTTP ${listRes.statusCode})');
    }

    final decoded = jsonDecode(listRes.body) as Map<String, dynamic>;
    final entries = decoded['entries'] as List<dynamic>? ?? [];
    final results = <RemoteMediaEntry>[];

    for (final raw in entries) {
      final item = raw as Map<String, dynamic>;
      final tag = item['.tag'] as String? ?? '';
      final name = (item['name'] as String?) ?? '';
      final pathLower = (item['path_lower'] as String?) ?? '';

      if (tag == 'folder') {
        results.add(RemoteMediaEntry(
          name: name,
          url: '',
          isDirectory: true,
          remotePath: pathLower,
          subtitle: 'Folder',
        ));
      } else if (tag == 'file' &&
          (Formatters.isVideoPath(name) || Formatters.isAudioPath(name))) {
        final size = (item['size'] as num?)?.toInt() ?? 0;
        results.add(RemoteMediaEntry(
          name: name,
          url: '',
          remotePath: pathLower,
          mediaType:
              Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
          subtitle: 'Dropbox • ${Formatters.formatBytes(size)}',
        ));
      }
    }
    return results;
  }

  static Future<List<RemoteMediaEntry>> _browseBox(
    CloudConnection conn, {
    required String folderId,
  }) async {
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
      throw Exception('Enter a Box OAuth Access Token or direct share URL.');
    }

    final res = await http.get(
      Uri.parse('https://api.box.com/2.0/folders/$folderId/items?limit=100'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Box API error (HTTP ${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final entries = json['entries'] as List<dynamic>? ?? [];
    final results = <RemoteMediaEntry>[];

    for (final raw in entries) {
      final item = raw as Map<String, dynamic>;
      final type = item['type'] as String? ?? '';
      final name = (item['name'] as String?) ?? '';
      final id = (item['id'] as String?) ?? '';

      if (type == 'folder') {
        results.add(RemoteMediaEntry(
          name: name,
          url: '',
          isDirectory: true,
          fileId: id,
          subtitle: 'Box Folder',
        ));
      } else if (type == 'file' &&
          (Formatters.isVideoPath(name) || Formatters.isAudioPath(name))) {
        results.add(RemoteMediaEntry(
          name: name,
          url: 'https://api.box.com/2.0/files/$id/content?access_token=$token',
          fileId: id,
          mediaType:
              Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
          subtitle: 'Box File',
        ));
      }
    }
    return results;
  }

  static Future<List<RemoteMediaEntry>> _browseGoogleDrive(
    CloudConnection conn, {
    required String folderId,
  }) async {
    final token = conn.accessToken?.trim() ?? '';
    if (token.isEmpty) {
      if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
        return [
          RemoteMediaEntry(
            name: conn.name,
            url: conn.endpointUrl!,
            subtitle: 'Google Drive Direct Link',
          ),
        ];
      }
      throw Exception('Enter a Google Drive OAuth Access Token or share URL.');
    }

    final q = Uri.encodeQueryComponent(
      "'$folderId' in parents and trashed = false",
    );
    final res = await http.get(
      Uri.parse(
        'https://www.googleapis.com/drive/v3/files?q=$q&fields=files(id,name,mimeType,size)&pageSize=100',
      ),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Google Drive API error (HTTP ${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final files = json['files'] as List<dynamic>? ?? [];
    final results = <RemoteMediaEntry>[];

    for (final raw in files) {
      final f = raw as Map<String, dynamic>;
      final id = (f['id'] as String?) ?? '';
      final name = (f['name'] as String?) ?? '';
      final mime = (f['mimeType'] as String?) ?? '';
      final size = int.tryParse('${f['size'] ?? 0}') ?? 0;

      if (mime == 'application/vnd.google-apps.folder') {
        results.add(RemoteMediaEntry(
          name: name,
          url: '',
          isDirectory: true,
          fileId: id,
          subtitle: 'Drive Folder',
        ));
      } else if (mime.startsWith('video/') ||
          mime.startsWith('audio/') ||
          Formatters.isVideoPath(name) ||
          Formatters.isAudioPath(name)) {
        final isAudio =
            mime.startsWith('audio/') || Formatters.isAudioPath(name);
        results.add(RemoteMediaEntry(
          name: name,
          url: 'https://www.googleapis.com/drive/v3/files/$id?alt=media&access_token=$token',
          fileId: id,
          mediaType: isAudio ? MediaType.audio : MediaType.video,
          subtitle: 'Google Drive • ${Formatters.formatBytes(size)}',
        ));
      }
    }
    return results;
  }

  static Future<List<RemoteMediaEntry>> _browseOneDrive(
    CloudConnection conn, {
    String? folderId,
  }) async {
    final token = conn.accessToken?.trim() ?? '';
    if (token.isEmpty) {
      if (conn.endpointUrl != null && conn.endpointUrl!.isNotEmpty) {
        return [
          RemoteMediaEntry(
            name: conn.name,
            url: conn.endpointUrl!,
            subtitle: 'OneDrive Direct Link',
          ),
        ];
      }
      throw Exception('Enter a OneDrive OAuth Access Token or direct share URL.');
    }

    final endpoint = (folderId != null && folderId.isNotEmpty)
        ? 'https://graph.microsoft.com/v1.0/me/drive/items/$folderId/children'
        : 'https://graph.microsoft.com/v1.0/me/drive/root/children';
    final res = await http.get(
      Uri.parse(endpoint),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('OneDrive API error (HTTP ${res.statusCode})');
    }

    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final values = json['value'] as List<dynamic>? ?? [];
    final results = <RemoteMediaEntry>[];

    for (final raw in values) {
      final item = raw as Map<String, dynamic>;
      final id = (item['id'] as String?) ?? '';
      final name = (item['name'] as String?) ?? '';
      if (item.containsKey('folder')) {
        results.add(RemoteMediaEntry(
          name: name,
          url: '',
          isDirectory: true,
          fileId: id,
          subtitle: 'OneDrive Folder',
        ));
      } else if (Formatters.isVideoPath(name) || Formatters.isAudioPath(name)) {
        final dlUrl =
            (item['@microsoft.graph.downloadUrl'] as String?) ?? '';
        if (dlUrl.isNotEmpty) {
          results.add(RemoteMediaEntry(
            name: name,
            url: dlUrl,
            fileId: id,
            mediaType: Formatters.isAudioPath(name)
                ? MediaType.audio
                : MediaType.video,
            subtitle: 'OneDrive',
          ));
        }
      }
    }
    return results;
  }

  static Future<List<RemoteMediaEntry>> _browsePlex(
    NetworkSource source, {
    String? sectionId,
  }) async {
    final base = _httpBase(source.host, source.port == 0 ? 32400 : source.port);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (source.token != null && source.token!.isNotEmpty)
        'X-Plex-Token': source.token!,
    };

    if (sectionId == null || sectionId.isEmpty) {
      final res = await http
          .get(Uri.parse('$base/library/sections'), headers: headers)
          .timeout(const Duration(seconds: 12));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('Plex server returned HTTP ${res.statusCode}');
      }
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final mc = json['MediaContainer'] as Map<String, dynamic>? ?? {};
      final dirs = mc['Directory'] as List<dynamic>? ?? [];
      if (dirs.isNotEmpty) {
        return dirs.map((d) {
          final m = d as Map<String, dynamic>;
          return RemoteMediaEntry(
            name: (m['title'] as String?) ?? 'Library',
            url: '',
            isDirectory: true,
            fileId: '${m['key'] ?? ''}',
            subtitle: (m['type'] as String? ?? 'library').toUpperCase(),
          );
        }).toList();
      }
    }

    final endpoint = (sectionId != null && sectionId.isNotEmpty)
        ? '$base/library/sections/$sectionId/all'
        : '$base/library/recentlyAdded';
    final res = await http
        .get(Uri.parse(endpoint), headers: headers)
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
        final parts = (mediaList.first as Map<String, dynamic>)['Part']
                as List<dynamic>? ??
            [];
        if (parts.isNotEmpty) {
          final key =
              (parts.first as Map<String, dynamic>)['key'] as String? ?? '';
          if (key.isNotEmpty) {
            final tokenParam =
                (source.token != null && source.token!.isNotEmpty)
                    ? '?X-Plex-Token=${Uri.encodeQueryComponent(source.token!)}'
                    : '';
            entries.add(RemoteMediaEntry(
              name: title,
              url: '$base$key$tokenParam',
              mediaType:
                  (map['type'] == 'track') ? MediaType.audio : MediaType.video,
              subtitle: (map['grandparentTitle'] as String?) ?? 'Plex Media',
            ));
          }
        }
      }
    }
    return entries;
  }

  static Future<List<RemoteMediaEntry>> _browseJellyfinOrEmby(
    NetworkSource source, {
    String? parentId,
  }) async {
    final base = _httpBase(source.host, source.port == 0 ? 8096 : source.port);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (source.token != null && source.token!.isNotEmpty)
        'X-Emby-Token': source.token!,
    };

    final query = (parentId != null && parentId.isNotEmpty)
        ? '$base/Items?ParentId=$parentId&Limit=100'
        : '$base/Items?IncludeItemTypes=CollectionFolder,Movie,Episode,Audio&Limit=100';
    final res = await http
        .get(Uri.parse(query), headers: headers)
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
      final isFolder = (map['IsFolder'] as bool?) ?? false;
      final isAudio = map['MediaType'] == 'Audio' || map['Type'] == 'Audio';
      final tokenQ = (source.token != null && source.token!.isNotEmpty)
          ? '&api_key=${Uri.encodeQueryComponent(source.token!)}'
          : '';
      if (isFolder) {
        return RemoteMediaEntry(
          name: (map['Name'] as String?) ?? 'Library',
          url: '',
          isDirectory: true,
          fileId: id,
          subtitle: 'Collection',
        );
      }
      return RemoteMediaEntry(
        name: (map['Name'] as String?) ?? 'Media Item',
        url: isAudio
            ? '$base/Audio/$id/universal?Container=mp3,aac,flac$tokenQ'
            : '$base/Videos/$id/stream?static=true$tokenQ',
        fileId: id,
        mediaType: isAudio ? MediaType.audio : MediaType.video,
        subtitle: (map['SeriesName'] as String?) ?? source.name,
      );
    }).toList();
  }

  static Future<List<RemoteMediaEntry>> _browseWebDav(
    NetworkSource source, {
    String? overridePath,
  }) async {
    final base = _httpBase(source.host, source.port);
    final path = overridePath ??
        (source.basePath?.isNotEmpty == true ? source.basePath! : '/');
    final targetUri = Uri.parse(path.startsWith('http') ? path : '$base$path');
    final req = http.Request('PROPFIND', targetUri);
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
    final respRegex = RegExp(
      r'<[^:>]*:?response>(.*?)</[^:>]*:?response>',
      caseSensitive: false,
      dotAll: true,
    );
    final hrefRegex =
        RegExp(r'<[^:>]*:?href>([^<]+)</[^:>]*:?href>', caseSensitive: false);
    final entries = <RemoteMediaEntry>[];

    for (final resp in respRegex.allMatches(body)) {
      final block = resp.group(1) ?? '';
      final hrefMatch = hrefRegex.firstMatch(block);
      if (hrefMatch == null) continue;
      final rawHref = hrefMatch.group(1) ?? '';
      final href = Uri.decodeFull(rawHref);
      if (href.isEmpty ||
          href == path ||
          href == targetUri.path ||
          href == '${targetUri.path}/') {
        continue;
      }
      final isCollection =
          block.toLowerCase().contains('collection') || href.endsWith('/');
      final resolvedUrl = href.startsWith('http') ? href : '$base$href';
      final segments = href.split('/').where((s) => s.isNotEmpty).toList();
      if (segments.isEmpty) continue;
      final name = segments.last;

      if (isCollection) {
        entries.add(RemoteMediaEntry(
          name: name,
          url: '',
          isDirectory: true,
          remotePath: href,
          subtitle: 'WebDAV Folder',
        ));
      } else if (Formatters.isVideoPath(name) || Formatters.isAudioPath(name)) {
        entries.add(RemoteMediaEntry(
          name: name,
          url: resolvedUrl,
          mediaType:
              Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
          subtitle: 'WebDAV File',
        ));
      }
    }
    return entries;
  }

  static Future<List<RemoteMediaEntry>> _connectSocketShare(
    NetworkSource source,
  ) async {
    final host = source.host
        .trim()
        .replaceFirst(RegExp(r'^[a-zA-Z]+://'), '')
        .split('/')
        .first;
    final port = source.port > 0
        ? source.port
        : (source.protocol == NetworkProtocol.smb
            ? 445
            : (source.protocol == NetworkProtocol.ftp ? 21 : 22));

    try {
      final sock = await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 4),
      );
      sock.destroy();
    } catch (e) {
      throw Exception('Cannot reach $host:$port (${source.protocol.name.toUpperCase()}): $e');
    }

    final basePath = source.basePath?.trim() ?? '';
    if (basePath.isNotEmpty) {
      final name = basePath.split('/').where((s) => s.isNotEmpty).lastOrNull ??
          source.name;
      return [
        RemoteMediaEntry(
          name: name,
          url: source.displayAddress,
          mediaType:
              Formatters.isAudioPath(name) ? MediaType.audio : MediaType.video,
          subtitle: '${source.protocol.name.toUpperCase()} Share ($host:$port)',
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
