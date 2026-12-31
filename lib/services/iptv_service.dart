import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../models/media_item.dart';

class IptvService {
  static const _uuid = Uuid();

  static Future<IptvPlaylist> fetchFromUrl(String url, {String? name}) async {
    final uri = Uri.parse(url.trim());
    final response = await http.get(uri).timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('Failed to load M3U playlist (HTTP ${response.statusCode})');
    }
    final content = utf8.decode(response.bodyBytes, allowMalformed: true);
    final channels = parseM3uContent(content);
    if (channels.isEmpty) {
      throw const FormatException('No playable streams found in this M3U/M3U8 file.');
    }
    final derivedName = name?.trim().isNotEmpty == true
        ? name!.trim()
        : (uri.pathSegments.isNotEmpty && uri.pathSegments.last.isNotEmpty
            ? uri.pathSegments.last
            : uri.host);
    return IptvPlaylist(
      id: _uuid.v4(),
      name: derivedName,
      source: url.trim(),
      channels: channels,
      addedAt: DateTime.now(),
    );
  }

  static Future<IptvPlaylist> parseFromFile(File file, {String? name}) async {
    final content = await file.readAsString();
    final channels = parseM3uContent(content);
    if (channels.isEmpty) {
      throw const FormatException('No playable streams found in this M3U/M3U8 file.');
    }
    final fileName = file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : 'IPTV Playlist';
    return IptvPlaylist(
      id: _uuid.v4(),
      name: name?.trim().isNotEmpty == true ? name!.trim() : fileName,
      source: file.path,
      channels: channels,
      addedAt: DateTime.now(),
    );
  }

  static List<IptvChannel> parseM3uContent(String raw) {
    final lines = const LineSplitter().convert(raw);
    final channels = <IptvChannel>[];

    String? pendingTitle;
    String pendingGroup = 'General';
    String? pendingLogo;

    final logoRegex = RegExp(r'tvg-logo="([^"]*)"', caseSensitive: false);
    final groupRegex = RegExp(r'group-title="([^"]*)"', caseSensitive: false);

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;

      if (line.startsWith('#EXTINF')) {
        final commaIdx = line.lastIndexOf(',');
        pendingTitle = commaIdx != -1 && commaIdx < line.length - 1
            ? line.substring(commaIdx + 1).trim()
            : 'Channel ${channels.length + 1}';

        final logoMatch = logoRegex.firstMatch(line);
        pendingLogo = logoMatch?.group(1)?.trim();
        if (pendingLogo != null && pendingLogo.isEmpty) pendingLogo = null;

        final groupMatch = groupRegex.firstMatch(line);
        final grp = groupMatch?.group(1)?.trim();
        pendingGroup = (grp != null && grp.isNotEmpty) ? grp : 'General';
      } else if (line.startsWith('#EXTGRP:')) {
        final grp = line.substring('#EXTGRP:'.length).trim();
        if (grp.isNotEmpty) pendingGroup = grp;
      } else if (line.startsWith('#')) {
        continue;
      } else if (line.contains('://')) {
        channels.add(
          IptvChannel(
            id: _uuid.v4(),
            name: (pendingTitle != null && pendingTitle.isNotEmpty)
                ? pendingTitle
                : 'Stream ${channels.length + 1}',
            streamUrl: line,
            group: pendingGroup,
            logoUrl: pendingLogo,
          ),
        );
        pendingTitle = null;
        pendingGroup = 'General';
        pendingLogo = null;
      }
    }
    return channels;
  }
}
