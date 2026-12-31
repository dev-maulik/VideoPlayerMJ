import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/media_item.dart';
import '../services/iptv_service.dart';
import '../services/photos_library_service.dart';
import '../services/storage_service.dart';
import '../services/video_to_mp3_service.dart';
import '../utils/formatters.dart';

class LibraryProvider extends ChangeNotifier {
  final StorageService _storage;
  static const _uuid = Uuid();

  List<MediaItem> _items = [];
  List<MediaFolder> _folders = [];
  List<MediaPlaylist> _playlists = [];
  List<VideoBookmark> _bookmarks = [];
  List<IptvPlaylist> _iptvPlaylists = [];
  List<NetworkSource> _networkSources = [];
  List<CloudConnection> _cloudConnections = [];
  List<BrowserBookmark> _browserBookmarks = [];
  bool _loaded = false;
  bool _syncingPhotos = false;
  String _photosPermissionStatus = 'unknown';

  LibraryProvider(this._storage);

  bool get isLoaded => _loaded;
  bool get isSyncingPhotos => _syncingPhotos;
  String get photosPermissionStatus => _photosPermissionStatus;
  List<MediaItem> get allItems => List.unmodifiable(_items);
  List<MediaItem> get visibleVideos =>
      _items.where((i) => !i.isHidden && i.type != MediaType.audio).toList();
  List<MediaItem> get hiddenVideos =>
      _items.where((i) => i.isHidden).toList();
  List<MediaItem> get musicTracks =>
      _items.where((i) => !i.isHidden && i.type == MediaType.audio).toList();
  List<MediaItem> get favoriteItems =>
      _items.where((i) => !i.isHidden && i.isFavorite).toList();
  List<MediaItem> get recentItems {
    final played = _items.where((i) => !i.isHidden && i.lastPlayedAt != null).toList();
    played.sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
    return played;
  }

  List<MediaFolder> get folders => List.unmodifiable(_folders);
  List<MediaPlaylist> get playlists => List.unmodifiable(_playlists);
  List<VideoBookmark> get bookmarks => List.unmodifiable(_bookmarks);
  List<IptvPlaylist> get iptvPlaylists => List.unmodifiable(_iptvPlaylists);
  List<NetworkSource> get networkSources => List.unmodifiable(_networkSources);
  List<CloudConnection> get cloudConnections => List.unmodifiable(_cloudConnections);
  List<BrowserBookmark> get browserBookmarks => List.unmodifiable(_browserBookmarks);

  Future<void> load() async {
    _items = await _storage.loadMediaItems();
    _folders = await _storage.loadFolders();
    _playlists = await _storage.loadPlaylists();
    _bookmarks = await _storage.loadBookmarks();
    _iptvPlaylists = await _storage.loadIptvPlaylists();
    _networkSources = await _storage.loadNetworkSources();
    _cloudConnections = await _storage.loadCloudConnections();
    _browserBookmarks = await _storage.loadBrowserBookmarks();

    if (_folders.isEmpty) {
      _folders = [
        MediaFolder(
          id: 'folder_albums',
          name: 'Albums',
          createdAt: DateTime.now(),
          colorValue: 0xFF3A7CA5,
        ),
      ];
      await _storage.saveFolders(_folders);
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> syncPhotosLibrary() async {
    if (_syncingPhotos) return;
    _syncingPhotos = true;
    notifyListeners();

    try {
      final result = await PhotosLibraryService.fetchAllVideos();
      _photosPermissionStatus = result.status;

      if (result.status == 'authorized' || result.status == 'limited') {
        final byUri = {for (final item in _items) item.pathOrUrl: item};
        final liveUris = <String>{};
        bool changed = false;

        for (final asset in result.videos) {
          final uri = 'ph://${asset.id}';
          liveUris.add(uri);
          final existing = byUri[uri];
          if (existing == null) {
            _items.add(MediaItem(
              id: 'ph_${asset.id.replaceAll('/', '_')}',
              title: asset.title,
              pathOrUrl: uri,
              type: MediaType.video,
              sourceType: MediaSourceType.local,
              folderId: 'folder_albums',
              durationMs: asset.durationMs,
              fileSizeBytes: asset.sizeBytes,
              addedAt: asset.createdAt,
              thumbnailPath: asset.thumbnailPath,
            ));
            changed = true;
          } else if (existing.thumbnailPath != asset.thumbnailPath ||
              existing.durationMs == 0 && asset.durationMs > 0) {
            final idx = _items.indexWhere((i) => i.id == existing.id);
            if (idx != -1) {
              _items[idx] = existing.copyWith(
                thumbnailPath: asset.thumbnailPath ?? existing.thumbnailPath,
                durationMs:
                    existing.durationMs > 0 ? existing.durationMs : asset.durationMs,
                fileSizeBytes: existing.fileSizeBytes > 0
                    ? existing.fileSizeBytes
                    : asset.sizeBytes,
              );
              changed = true;
            }
          }
        }

        // Remove ph:// items that were deleted from iPhone Photos
        final beforeCount = _items.length;
        _items.removeWhere(
          (item) =>
              item.pathOrUrl.startsWith('ph://') &&
              !liveUris.contains(item.pathOrUrl),
        );
        if (_items.length != beforeCount) {
          changed = true;
        }

        if (changed) {
          await _storage.saveMediaItems(_items);
        }
      }
    } finally {
      _syncingPhotos = false;
      notifyListeners();
    }
  }

  int countVideosInFolder(String folderId) =>
      _items.where((i) => !i.isHidden && i.type != MediaType.audio && i.folderId == folderId).length;

  List<MediaItem> videosInFolder(String folderId) =>
      _items.where((i) => !i.isHidden && i.type != MediaType.audio && i.folderId == folderId).toList();

  Future<int> importFromPhotos({String? folderId}) async {
    if (Platform.isIOS) {
      final picked = await PhotosLibraryService.pickVideosFromPhotos();
      if (picked.isEmpty) return 0;
      int imported = 0;
      for (final video in picked) {
        final file = File(video.path);
        if (!await file.exists()) continue;
        final existingIdx = _items.indexWhere((i) => i.pathOrUrl == video.path);
        if (existingIdx != -1) continue;

        final item = MediaItem(
          id: _uuid.v4(),
          title: video.title,
          pathOrUrl: video.path,
          type: MediaType.video,
          sourceType: MediaSourceType.local,
          folderId: folderId ?? 'folder_albums',
          durationMs: video.durationMs,
          fileSizeBytes: video.sizeBytes,
          addedAt: DateTime.now(),
          thumbnailPath: video.thumbnailPath,
        );
        _items.insert(0, item);
        imported++;
      }
      if (imported > 0) {
        await _storage.saveMediaItems(_items);
        notifyListeners();
      }
      return imported;
    }
    return importFromFilePicker(forceType: MediaType.video, folderId: folderId);
  }

  Future<int> importAudioFromPhotosVideo() async {
    if (!Platform.isIOS) {
      return importFromFilePicker(forceType: MediaType.audio);
    }
    final picked = await PhotosLibraryService.pickVideosFromPhotos();
    if (picked.isEmpty) return 0;
    final converter = VideoToMp3Service(_storage);
    int imported = 0;
    for (final video in picked) {
      final res = await converter.convertToMp3(
        inputPath: video.path,
        bitrateKbps: 192,
        durationMs: video.durationMs,
      );
      if (res.success && res.outputPath != null) {
        await addImportedFile(
          File(res.outputPath!),
          sourceType: MediaSourceType.local,
          forceType: MediaType.audio,
        );
        imported++;
      }
    }
    return imported;
  }

  Future<int> scanCableImports({MediaType? forceType, String? folderId}) async {
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dirs = <Directory>[
        docs,
        Directory(p.join(docs.path, 'PlayAllMedia')),
      ];
      int imported = 0;
      for (final dir in dirs) {
        if (!await dir.exists()) continue;
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is! File) continue;
          final path = entity.path;
          final isVideo = Formatters.isVideoPath(path);
          final isAudio = Formatters.isAudioPath(path);
          if (!isVideo && !isAudio) continue;
          if (forceType == MediaType.audio && !isAudio) continue;
          if (forceType == MediaType.video && !isVideo) continue;
          if (_items.any((i) => i.pathOrUrl == path)) continue;
          await addImportedFile(
            entity,
            sourceType: MediaSourceType.local,
            forceType: isAudio ? MediaType.audio : MediaType.video,
            folderId: folderId,
          );
          imported++;
        }
      }
      return imported;
    } catch (_) {
      return 0;
    }
  }

  Future<int> importFromFilePicker({MediaType? forceType, String? folderId}) async {
    final files = await FilePicker.pickFiles(
      type: forceType == MediaType.audio
          ? FileType.audio
          : (forceType == MediaType.video ? FileType.video : FileType.any),
    );
    if (files.isEmpty) return 0;

    int imported = 0;
    for (final picked in files) {
      final path = picked.path;
      if (path == null || path.isEmpty) continue;
      final detectedAudio = Formatters.isAudioPath(path);
      final detectedVideo = Formatters.isVideoPath(path);

      if (forceType == null && !detectedAudio && !detectedVideo) {
        continue;
      }
      final isAudio = forceType == MediaType.audio || (!detectedVideo && detectedAudio);
      final type = isAudio ? MediaType.audio : MediaType.video;

      final existingIdx = _items.indexWhere((i) => i.pathOrUrl == path);
      if (existingIdx != -1) continue;

      int sizeBytes = 0;
      try {
        sizeBytes = await File(path).length();
      } catch (_) {}

      int durationMs = 0;
      String? thumbnailPath;
      if (type == MediaType.video) {
        final meta = await PhotosLibraryService.extractVideoMetadata(path);
        durationMs = (meta['durationMs'] as num?)?.toInt() ?? 0;
        final t = (meta['thumbnailPath'] as String?) ?? '';
        if (t.isNotEmpty) thumbnailPath = t;
      }

      final item = MediaItem(
        id: _uuid.v4(),
        title: p.basenameWithoutExtension(picked.name),
        pathOrUrl: path,
        type: type,
        sourceType: MediaSourceType.local,
        folderId: type == MediaType.video ? (folderId ?? 'folder_albums') : null,
        durationMs: durationMs,
        fileSizeBytes: sizeBytes,
        addedAt: DateTime.now(),
        thumbnailPath: thumbnailPath,
      );
      _items.insert(0, item);
      imported++;
    }

    if (imported > 0) {
      await _storage.saveMediaItems(_items);
      notifyListeners();
    }
    return imported;
  }

  Future<MediaItem> addImportedFile(
    File file, {
    MediaSourceType sourceType = MediaSourceType.wifiTransfer,
    MediaType? forceType,
    String? folderId,
  }) async {
    final isAudio = forceType == MediaType.audio || Formatters.isAudioPath(file.path);
    final type = isAudio ? MediaType.audio : MediaType.video;
    final stat = await file.stat();

    int durationMs = 0;
    String? thumbnailPath;
    if (type == MediaType.video) {
      final meta = await PhotosLibraryService.extractVideoMetadata(file.path);
      durationMs = (meta['durationMs'] as num?)?.toInt() ?? 0;
      final t = (meta['thumbnailPath'] as String?) ?? '';
      if (t.isNotEmpty) thumbnailPath = t;
    }

    final item = MediaItem(
      id: _uuid.v4(),
      title: p.basenameWithoutExtension(file.path),
      pathOrUrl: file.path,
      type: type,
      sourceType: sourceType,
      folderId: type == MediaType.video ? (folderId ?? 'folder_albums') : null,
      durationMs: durationMs,
      fileSizeBytes: stat.size,
      addedAt: DateTime.now(),
      thumbnailPath: thumbnailPath,
    );
    _items.insert(0, item);
    await _storage.saveMediaItems(_items);
    notifyListeners();
    return item;
  }

  Future<MediaItem> addStreamUrl({
    required String url,
    String? title,
    MediaType type = MediaType.stream,
    MediaSourceType sourceType = MediaSourceType.url,
  }) async {
    final cleanUrl = url.trim();
    final resolvedTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : (Uri.tryParse(cleanUrl)?.pathSegments.lastOrNull?.isNotEmpty == true
            ? Uri.parse(cleanUrl).pathSegments.last
            : cleanUrl);

    final item = MediaItem(
      id: _uuid.v4(),
      title: resolvedTitle,
      pathOrUrl: cleanUrl,
      type: type,
      sourceType: sourceType,
      addedAt: DateTime.now(),
    );
    _items.insert(0, item);
    await _storage.saveMediaItems(_items);
    notifyListeners();
    return item;
  }

  Future<void> updateMediaProgress(
    String mediaId, {
    int? positionMs,
    int? durationMs,
    DateTime? lastPlayedAt,
    String? subtitlePath,
  }) async {
    final idx = _items.indexWhere((i) => i.id == mediaId);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(
      positionMs: positionMs,
      durationMs: durationMs,
      lastPlayedAt: lastPlayedAt,
      subtitlePath: subtitlePath,
    );
    notifyListeners();
    await _storage.saveMediaItems(_items);
  }

  Future<void> toggleFavorite(String mediaId) async {
    final idx = _items.indexWhere((i) => i.id == mediaId);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(isFavorite: !_items[idx].isFavorite);
    notifyListeners();
    await _storage.saveMediaItems(_items);
  }

  Future<void> toggleHidden(String mediaId) async {
    final idx = _items.indexWhere((i) => i.id == mediaId);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(isHidden: !_items[idx].isHidden);
    notifyListeners();
    await _storage.saveMediaItems(_items);
  }

  Future<void> moveToFolder(String mediaId, String? folderId) async {
    final idx = _items.indexWhere((i) => i.id == mediaId);
    if (idx == -1) return;
    _items[idx] = _items[idx].copyWith(folderId: folderId, clearFolder: folderId == null);
    notifyListeners();
    await _storage.saveMediaItems(_items);
  }

  Future<void> deleteMediaItem(String mediaId) async {
    _items.removeWhere((i) => i.id == mediaId);
    for (int i = 0; i < _playlists.length; i++) {
      if (_playlists[i].itemIds.contains(mediaId)) {
        _playlists[i] = _playlists[i].copyWith(
          itemIds: _playlists[i].itemIds.where((id) => id != mediaId).toList(),
        );
      }
    }
    _bookmarks.removeWhere((b) => b.mediaId == mediaId);
    notifyListeners();
    await _storage.saveMediaItems(_items);
    await _storage.savePlaylists(_playlists);
    await _storage.saveBookmarks(_bookmarks);
  }

  Future<MediaFolder> createFolder(String name, {int colorValue = 0xFF3A7CA5}) async {
    final folder = MediaFolder(
      id: _uuid.v4(),
      name: name.trim(),
      createdAt: DateTime.now(),
      colorValue: colorValue,
    );
    _folders.add(folder);
    notifyListeners();
    await _storage.saveFolders(_folders);
    return folder;
  }

  Future<void> deleteFolder(String folderId) async {
    if (folderId == 'folder_albums') return;
    _folders.removeWhere((f) => f.id == folderId);
    for (int i = 0; i < _items.length; i++) {
      if (_items[i].folderId == folderId) {
        _items[i] = _items[i].copyWith(folderId: 'folder_albums');
      }
    }
    notifyListeners();
    await _storage.saveFolders(_folders);
    await _storage.saveMediaItems(_items);
  }

  // Playlists
  Future<MediaPlaylist> createPlaylist(String name, {MediaType kind = MediaType.video}) async {
    final pl = MediaPlaylist(
      id: _uuid.v4(),
      name: name.trim(),
      kind: kind,
      createdAt: DateTime.now(),
    );
    _playlists.insert(0, pl);
    notifyListeners();
    await _storage.savePlaylists(_playlists);
    return pl;
  }

  Future<void> addToPlaylist(String playlistId, String mediaId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    if (_playlists[idx].itemIds.contains(mediaId)) return;
    final updated = List<String>.from(_playlists[idx].itemIds)..add(mediaId);
    _playlists[idx] = _playlists[idx].copyWith(itemIds: updated);
    notifyListeners();
    await _storage.savePlaylists(_playlists);
  }

  Future<void> removeFromPlaylist(String playlistId, String mediaId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final updated = _playlists[idx].itemIds.where((id) => id != mediaId).toList();
    _playlists[idx] = _playlists[idx].copyWith(itemIds: updated);
    notifyListeners();
    await _storage.savePlaylists(_playlists);
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
    await _storage.savePlaylists(_playlists);
  }

  List<MediaItem> itemsForPlaylist(MediaPlaylist playlist) {
    final byId = {for (final item in _items) item.id: item};
    return playlist.itemIds.map((id) => byId[id]).whereType<MediaItem>().toList();
  }

  // Bookmarks
  Future<VideoBookmark> addBookmark({
    required String mediaId,
    required String mediaTitle,
    required int positionMs,
    required String label,
  }) async {
    final bm = VideoBookmark(
      id: _uuid.v4(),
      mediaId: mediaId,
      mediaTitle: mediaTitle,
      positionMs: positionMs,
      label: label.trim().isEmpty ? 'Moment @ ${Formatters.formatMs(positionMs)}' : label.trim(),
      createdAt: DateTime.now(),
    );
    _bookmarks.insert(0, bm);
    notifyListeners();
    await _storage.saveBookmarks(_bookmarks);
    return bm;
  }

  Future<void> deleteBookmark(String id) async {
    _bookmarks.removeWhere((b) => b.id == id);
    notifyListeners();
    await _storage.saveBookmarks(_bookmarks);
  }

  List<VideoBookmark> bookmarksForMedia(String mediaId) =>
      _bookmarks.where((b) => b.mediaId == mediaId).toList();

  // IPTV
  Future<IptvPlaylist> importIptvFromUrl(String url, {String? name}) async {
    final pl = await IptvService.fetchFromUrl(url, name: name);
    _iptvPlaylists.insert(0, pl);
    notifyListeners();
    await _storage.saveIptvPlaylists(_iptvPlaylists);
    return pl;
  }

  Future<IptvPlaylist> importIptvFromFile(File file, {String? name}) async {
    final pl = await IptvService.parseFromFile(file, name: name);
    _iptvPlaylists.insert(0, pl);
    notifyListeners();
    await _storage.saveIptvPlaylists(_iptvPlaylists);
    return pl;
  }

  Future<void> deleteIptvPlaylist(String id) async {
    _iptvPlaylists.removeWhere((p) => p.id == id);
    notifyListeners();
    await _storage.saveIptvPlaylists(_iptvPlaylists);
  }

  // Network Sources
  Future<void> addNetworkSource(NetworkSource source) async {
    _networkSources.insert(0, source);
    notifyListeners();
    await _storage.saveNetworkSources(_networkSources);
  }

  Future<void> deleteNetworkSource(String id) async {
    _networkSources.removeWhere((s) => s.id == id);
    notifyListeners();
    await _storage.saveNetworkSources(_networkSources);
  }

  // Cloud Connections
  Future<void> addCloudConnection(CloudConnection conn) async {
    _cloudConnections.insert(0, conn);
    notifyListeners();
    await _storage.saveCloudConnections(_cloudConnections);
  }

  Future<void> deleteCloudConnection(String id) async {
    _cloudConnections.removeWhere((c) => c.id == id);
    notifyListeners();
    await _storage.saveCloudConnections(_cloudConnections);
  }

  // Browser Bookmarks
  Future<void> addBrowserBookmark(String title, String url) async {
    _browserBookmarks.add(BrowserBookmark(
      id: _uuid.v4(),
      title: title.trim(),
      url: url.trim(),
    ));
    notifyListeners();
    await _storage.saveBrowserBookmarks(_browserBookmarks);
  }

  Future<void> deleteBrowserBookmark(String id) async {
    _browserBookmarks.removeWhere((b) => b.id == id);
    notifyListeners();
    await _storage.saveBrowserBookmarks(_browserBookmarks);
  }

  Future<void> clearWatchHistory() async {
    _items = _items.map((i) => i.copyWith(positionMs: 0)).toList();
    notifyListeners();
    await _storage.saveMediaItems(_items);
  }
}
