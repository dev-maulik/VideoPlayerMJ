import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_item.dart';

class StorageService {
  static const _keyMedia = 'playall_media_items_v1';
  static const _keyFolders = 'playall_folders_v1';
  static const _keyPlaylists = 'playall_playlists_v1';
  static const _keyBookmarks = 'playall_bookmarks_v1';
  static const _keyIptv = 'playall_iptv_v1';
  static const _keyNetwork = 'playall_network_sources_v1';
  static const _keyCloud = 'playall_cloud_connections_v1';
  static const _keyBrowserBookmarks = 'playall_browser_bookmarks_v1';
  static const _keySettings = 'playall_settings_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<Directory> getAppMediaDirectory() async {
    if (kIsWeb) {
      throw UnsupportedError('Local filesystem directory is unavailable on web.');
    }
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'PlayAllMedia'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getScreenshotsDirectory() async {
    final base = await getAppMediaDirectory();
    final dir = Directory(p.join(base.path, 'Screenshots'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getAudioOutputDirectory() async {
    final base = await getAppMediaDirectory();
    final dir = Directory(p.join(base.path, 'ConvertedAudio'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<T>> _loadList<T>(
    String key,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final sp = await prefs;
    final raw = sp.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.map((e) => fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveList<T>(
    String key,
    List<T> items,
    Map<String, dynamic> Function(T) toJson,
  ) async {
    final sp = await prefs;
    await sp.setString(key, jsonEncode(items.map(toJson).toList()));
  }

  Future<List<MediaItem>> loadMediaItems() =>
      _loadList(_keyMedia, MediaItem.fromJson);
  Future<void> saveMediaItems(List<MediaItem> items) =>
      _saveList(_keyMedia, items, (i) => i.toJson());

  Future<List<MediaFolder>> loadFolders() =>
      _loadList(_keyFolders, MediaFolder.fromJson);
  Future<void> saveFolders(List<MediaFolder> items) =>
      _saveList(_keyFolders, items, (i) => i.toJson());

  Future<List<MediaPlaylist>> loadPlaylists() =>
      _loadList(_keyPlaylists, MediaPlaylist.fromJson);
  Future<void> savePlaylists(List<MediaPlaylist> items) =>
      _saveList(_keyPlaylists, items, (i) => i.toJson());

  Future<List<VideoBookmark>> loadBookmarks() =>
      _loadList(_keyBookmarks, VideoBookmark.fromJson);
  Future<void> saveBookmarks(List<VideoBookmark> items) =>
      _saveList(_keyBookmarks, items, (i) => i.toJson());

  Future<List<IptvPlaylist>> loadIptvPlaylists() =>
      _loadList(_keyIptv, IptvPlaylist.fromJson);
  Future<void> saveIptvPlaylists(List<IptvPlaylist> items) =>
      _saveList(_keyIptv, items, (i) => i.toJson());

  Future<List<NetworkSource>> loadNetworkSources() =>
      _loadList(_keyNetwork, NetworkSource.fromJson);
  Future<void> saveNetworkSources(List<NetworkSource> items) =>
      _saveList(_keyNetwork, items, (i) => i.toJson());

  Future<List<CloudConnection>> loadCloudConnections() =>
      _loadList(_keyCloud, CloudConnection.fromJson);
  Future<void> saveCloudConnections(List<CloudConnection> items) =>
      _saveList(_keyCloud, items, (i) => i.toJson());

  Future<List<BrowserBookmark>> loadBrowserBookmarks() async {
    final list = await _loadList(_keyBrowserBookmarks, BrowserBookmark.fromJson);
    if (list.isNotEmpty) return list;
    return const [
      BrowserBookmark(
        id: 'bm_rumble',
        title: 'Rumble',
        url: 'https://rumble.com',
        badgeColor: 0xFF85C742,
      ),
      BrowserBookmark(
        id: 'bm_google',
        title: 'Google',
        url: 'https://www.google.com',
        badgeColor: 0xFF4285F4,
      ),
      BrowserBookmark(
        id: 'bm_reddit',
        title: 'Reddit',
        url: 'https://www.reddit.com',
        badgeColor: 0xFFFF4500,
      ),
    ];
  }

  Future<void> saveBrowserBookmarks(List<BrowserBookmark> items) =>
      _saveList(_keyBrowserBookmarks, items, (i) => i.toJson());

  Future<AppSettings> loadSettings() async {
    final sp = await prefs;
    final raw = sp.getString(_keySettings);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      return AppSettings.decode(raw);
    } catch (_) {
      return const AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    final sp = await prefs;
    await sp.setString(_keySettings, settings.encode());
  }
}
