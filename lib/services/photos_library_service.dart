import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class PhotoVideoAsset {
  final String id;
  final String title;
  final int durationMs;
  final int sizeBytes;
  final DateTime createdAt;
  final String? thumbnailPath;

  const PhotoVideoAsset({
    required this.id,
    required this.title,
    required this.durationMs,
    required this.sizeBytes,
    required this.createdAt,
    this.thumbnailPath,
  });
}

class PickedPhotoVideo {
  final String path;
  final String title;
  final int durationMs;
  final int sizeBytes;
  final String? thumbnailPath;

  const PickedPhotoVideo({
    required this.path,
    required this.title,
    required this.durationMs,
    required this.sizeBytes,
    this.thumbnailPath,
  });
}

class PhotosFetchResult {
  final String status;
  final List<PhotoVideoAsset> videos;

  const PhotosFetchResult({required this.status, required this.videos});
}

class PhotosLibraryService {
  static const _channel = MethodChannel('com.playall.videoplayer/ios_tools');

  static Future<PhotosFetchResult> fetchAllVideos() async {
    if (kIsWeb || !Platform.isIOS) {
      return const PhotosFetchResult(status: 'unsupported', videos: []);
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('fetchPhotosVideos');
      if (raw == null) {
        return const PhotosFetchResult(status: 'unknown', videos: []);
      }
      final status = (raw['status'] as String?) ?? 'unknown';
      final rawList = (raw['videos'] as List<dynamic>?) ?? [];
      final videos = rawList.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        final thumb = (m['thumbnailPath'] as String?) ?? '';
        return PhotoVideoAsset(
          id: m['id'] as String,
          title: (m['title'] as String?) ?? 'Video',
          durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
          sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
          createdAt: DateTime.tryParse((m['createdAt'] as String?) ?? '') ??
              DateTime.now(),
          thumbnailPath: thumb.isNotEmpty ? thumb : null,
        );
      }).toList();
      return PhotosFetchResult(status: status, videos: videos);
    } catch (_) {
      return const PhotosFetchResult(status: 'error', videos: []);
    }
  }

  static Future<String?> resolveVideoPath(String phAssetId) async {
    if (kIsWeb || !Platform.isIOS) return null;
    try {
      return await _channel.invokeMethod<String>(
        'resolvePhotoVideoPath',
        {'assetId': phAssetId},
      );
    } catch (_) {
      return null;
    }
  }

  static Future<List<PickedPhotoVideo>> pickVideosFromPhotos() async {
    if (kIsWeb || !Platform.isIOS) return [];
    try {
      final rawList = await _channel.invokeListMethod<dynamic>('pickFromPhotos');
      if (rawList == null) return [];
      return rawList.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        final thumb = (m['thumbnailPath'] as String?) ?? '';
        return PickedPhotoVideo(
          path: m['path'] as String,
          title: (m['title'] as String?) ?? 'Video',
          durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
          sizeBytes: (m['sizeBytes'] as num?)?.toInt() ?? 0,
          thumbnailPath: thumb.isNotEmpty ? thumb : null,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> extractVideoMetadata(String path) async {
    if (kIsWeb || !Platform.isIOS) return const {};
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'extractVideoMetadata',
        {'path': path},
      );
      return raw ?? const {};
    } catch (_) {
      return const {};
    }
  }
}
