import 'dart:convert';

enum MediaType { video, audio, stream }

enum MediaSourceType { local, url, iptv, network, cloud, wifiTransfer }

class MediaItem {
  final String id;
  final String title;
  final String pathOrUrl;
  final MediaType type;
  final MediaSourceType sourceType;
  final String? folderId;
  final int durationMs;
  final int positionMs;
  final String artist;
  final String album;
  final int fileSizeBytes;
  final bool isHidden;
  final bool isFavorite;
  final DateTime addedAt;
  final DateTime? lastPlayedAt;
  final String? thumbnailPath;
  final String? subtitlePath;

  const MediaItem({
    required this.id,
    required this.title,
    required this.pathOrUrl,
    required this.type,
    this.sourceType = MediaSourceType.local,
    this.folderId,
    this.durationMs = 0,
    this.positionMs = 0,
    this.artist = 'Unknown Artist',
    this.album = 'Unknown Album',
    this.fileSizeBytes = 0,
    this.isHidden = false,
    this.isFavorite = false,
    required this.addedAt,
    this.lastPlayedAt,
    this.thumbnailPath,
    this.subtitlePath,
  });

  bool get isNetworkStream =>
      pathOrUrl.startsWith('http://') ||
      pathOrUrl.startsWith('https://') ||
      pathOrUrl.startsWith('rtsp://') ||
      pathOrUrl.startsWith('smb://') ||
      pathOrUrl.startsWith('ftp://') ||
      pathOrUrl.startsWith('sftp://') ||
      pathOrUrl.startsWith('nfs://');

  String get extension {
    final clean = pathOrUrl.split('?').first;
    final idx = clean.lastIndexOf('.');
    if (idx == -1 || idx == clean.length - 1) return '';
    return clean.substring(idx + 1).toUpperCase();
  }

  MediaItem copyWith({
    String? id,
    String? title,
    String? pathOrUrl,
    MediaType? type,
    MediaSourceType? sourceType,
    String? folderId,
    bool clearFolder = false,
    int? durationMs,
    int? positionMs,
    String? artist,
    String? album,
    int? fileSizeBytes,
    bool? isHidden,
    bool? isFavorite,
    DateTime? addedAt,
    DateTime? lastPlayedAt,
    String? thumbnailPath,
    String? subtitlePath,
  }) {
    return MediaItem(
      id: id ?? this.id,
      title: title ?? this.title,
      pathOrUrl: pathOrUrl ?? this.pathOrUrl,
      type: type ?? this.type,
      sourceType: sourceType ?? this.sourceType,
      folderId: clearFolder ? null : (folderId ?? this.folderId),
      durationMs: durationMs ?? this.durationMs,
      positionMs: positionMs ?? this.positionMs,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      isHidden: isHidden ?? this.isHidden,
      isFavorite: isFavorite ?? this.isFavorite,
      addedAt: addedAt ?? this.addedAt,
      lastPlayedAt: lastPlayedAt ?? this.lastPlayedAt,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      subtitlePath: subtitlePath ?? this.subtitlePath,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'pathOrUrl': pathOrUrl,
        'type': type.name,
        'sourceType': sourceType.name,
        'folderId': folderId,
        'durationMs': durationMs,
        'positionMs': positionMs,
        'artist': artist,
        'album': album,
        'fileSizeBytes': fileSizeBytes,
        'isHidden': isHidden,
        'isFavorite': isFavorite,
        'addedAt': addedAt.toIso8601String(),
        'lastPlayedAt': lastPlayedAt?.toIso8601String(),
        'thumbnailPath': thumbnailPath,
        'subtitlePath': subtitlePath,
      };

  factory MediaItem.fromJson(Map<String, dynamic> json) {
    return MediaItem(
      id: json['id'] as String,
      title: json['title'] as String,
      pathOrUrl: json['pathOrUrl'] as String,
      type: MediaType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => MediaType.video,
      ),
      sourceType: MediaSourceType.values.firstWhere(
        (e) => e.name == json['sourceType'],
        orElse: () => MediaSourceType.local,
      ),
      folderId: json['folderId'] as String?,
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
      artist: (json['artist'] as String?) ?? 'Unknown Artist',
      album: (json['album'] as String?) ?? 'Unknown Album',
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
      isHidden: (json['isHidden'] as bool?) ?? false,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
      lastPlayedAt: json['lastPlayedAt'] != null
          ? DateTime.tryParse(json['lastPlayedAt'] as String)
          : null,
      thumbnailPath: json['thumbnailPath'] as String?,
      subtitlePath: json['subtitlePath'] as String?,
    );
  }
}

class MediaFolder {
  final String id;
  final String name;
  final DateTime createdAt;
  final int colorValue;

  const MediaFolder({
    required this.id,
    required this.name,
    required this.createdAt,
    this.colorValue = 0xFF3A7CA5,
  });

  MediaFolder copyWith({String? name, int? colorValue}) {
    return MediaFolder(
      id: id,
      name: name ?? this.name,
      createdAt: createdAt,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'colorValue': colorValue,
      };

  factory MediaFolder.fromJson(Map<String, dynamic> json) => MediaFolder(
        id: json['id'] as String,
        name: json['name'] as String,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
        colorValue: (json['colorValue'] as num?)?.toInt() ?? 0xFF3A7CA5,
      );
}

class MediaPlaylist {
  final String id;
  final String name;
  final MediaType kind;
  final List<String> itemIds;
  final DateTime createdAt;

  const MediaPlaylist({
    required this.id,
    required this.name,
    this.kind = MediaType.video,
    this.itemIds = const [],
    required this.createdAt,
  });

  MediaPlaylist copyWith({String? name, List<String>? itemIds}) {
    return MediaPlaylist(
      id: id,
      name: name ?? this.name,
      kind: kind,
      itemIds: itemIds ?? this.itemIds,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        'itemIds': itemIds,
        'createdAt': createdAt.toIso8601String(),
      };

  factory MediaPlaylist.fromJson(Map<String, dynamic> json) => MediaPlaylist(
        id: json['id'] as String,
        name: json['name'] as String,
        kind: MediaType.values.firstWhere(
          (e) => e.name == json['kind'],
          orElse: () => MediaType.video,
        ),
        itemIds: (json['itemIds'] as List<dynamic>? ?? []).cast<String>(),
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class VideoBookmark {
  final String id;
  final String mediaId;
  final String mediaTitle;
  final int positionMs;
  final String label;
  final DateTime createdAt;

  const VideoBookmark({
    required this.id,
    required this.mediaId,
    required this.mediaTitle,
    required this.positionMs,
    required this.label,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'mediaId': mediaId,
        'mediaTitle': mediaTitle,
        'positionMs': positionMs,
        'label': label,
        'createdAt': createdAt.toIso8601String(),
      };

  factory VideoBookmark.fromJson(Map<String, dynamic> json) => VideoBookmark(
        id: json['id'] as String,
        mediaId: json['mediaId'] as String,
        mediaTitle: json['mediaTitle'] as String,
        positionMs: (json['positionMs'] as num?)?.toInt() ?? 0,
        label: (json['label'] as String?) ?? 'Bookmark',
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class IptvChannel {
  final String id;
  final String name;
  final String streamUrl;
  final String group;
  final String? logoUrl;

  const IptvChannel({
    required this.id,
    required this.name,
    required this.streamUrl,
    this.group = 'General',
    this.logoUrl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'streamUrl': streamUrl,
        'group': group,
        'logoUrl': logoUrl,
      };

  factory IptvChannel.fromJson(Map<String, dynamic> json) => IptvChannel(
        id: json['id'] as String,
        name: json['name'] as String,
        streamUrl: json['streamUrl'] as String,
        group: (json['group'] as String?) ?? 'General',
        logoUrl: json['logoUrl'] as String?,
      );
}

class IptvPlaylist {
  final String id;
  final String name;
  final String source;
  final List<IptvChannel> channels;
  final DateTime addedAt;

  const IptvPlaylist({
    required this.id,
    required this.name,
    required this.source,
    required this.channels,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'source': source,
        'channels': channels.map((c) => c.toJson()).toList(),
        'addedAt': addedAt.toIso8601String(),
      };

  factory IptvPlaylist.fromJson(Map<String, dynamic> json) => IptvPlaylist(
        id: json['id'] as String,
        name: json['name'] as String,
        source: json['source'] as String,
        channels: (json['channels'] as List<dynamic>? ?? [])
            .map((e) => IptvChannel.fromJson(e as Map<String, dynamic>))
            .toList(),
        addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

enum NetworkProtocol { smb, ftp, sftp, nfs, nas, webdav, plex, emby, jellyfin }

class NetworkSource {
  final String id;
  final String name;
  final NetworkProtocol protocol;
  final String host;
  final int port;
  final String? username;
  final String? password;
  final String? token;
  final String? basePath;

  const NetworkSource({
    required this.id,
    required this.name,
    required this.protocol,
    required this.host,
    this.port = 0,
    this.username,
    this.password,
    this.token,
    this.basePath,
  });

  String get displayAddress {
    final p = port > 0 ? ':$port' : '';
    final path = (basePath != null && basePath!.isNotEmpty) ? basePath! : '';
    if (host.startsWith('http://') || host.startsWith('https://')) {
      return '$host$p$path';
    }
    return '${protocol.name}://$host$p$path';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'protocol': protocol.name,
        'host': host,
        'port': port,
        'username': username,
        'password': password,
        'token': token,
        'basePath': basePath,
      };

  factory NetworkSource.fromJson(Map<String, dynamic> json) => NetworkSource(
        id: json['id'] as String,
        name: json['name'] as String,
        protocol: NetworkProtocol.values.firstWhere(
          (e) => e.name == json['protocol'],
          orElse: () => NetworkProtocol.smb,
        ),
        host: json['host'] as String,
        port: (json['port'] as num?)?.toInt() ?? 0,
        username: json['username'] as String?,
        password: json['password'] as String?,
        token: json['token'] as String?,
        basePath: json['basePath'] as String?,
      );
}

enum CloudProviderType { dropbox, box, googleDrive, oneDrive, webdav }

class CloudConnection {
  final String id;
  final String name;
  final CloudProviderType provider;
  final String? accessToken;
  final String? accountEmail;
  final String? endpointUrl;
  final DateTime connectedAt;

  const CloudConnection({
    required this.id,
    required this.name,
    required this.provider,
    this.accessToken,
    this.accountEmail,
    this.endpointUrl,
    required this.connectedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'provider': provider.name,
        'accessToken': accessToken,
        'accountEmail': accountEmail,
        'endpointUrl': endpointUrl,
        'connectedAt': connectedAt.toIso8601String(),
      };

  factory CloudConnection.fromJson(Map<String, dynamic> json) => CloudConnection(
        id: json['id'] as String,
        name: json['name'] as String,
        provider: CloudProviderType.values.firstWhere(
          (e) => e.name == json['provider'],
          orElse: () => CloudProviderType.dropbox,
        ),
        accessToken: json['accessToken'] as String?,
        accountEmail: json['accountEmail'] as String?,
        endpointUrl: json['endpointUrl'] as String?,
        connectedAt: DateTime.tryParse(json['connectedAt'] as String? ?? '') ?? DateTime.now(),
      );
}

class BrowserBookmark {
  final String id;
  final String title;
  final String url;
  final int badgeColor;

  const BrowserBookmark({
    required this.id,
    required this.title,
    required this.url,
    this.badgeColor = 0xFF0A84FF,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'badgeColor': badgeColor,
      };

  factory BrowserBookmark.fromJson(Map<String, dynamic> json) => BrowserBookmark(
        id: json['id'] as String,
        title: json['title'] as String,
        url: json['url'] as String,
        badgeColor: (json['badgeColor'] as num?)?.toInt() ?? 0xFF0A84FF,
      );
}

class AppSettings {
  final bool hasCompletedOnboarding;
  final bool notificationsEnabled;
  final bool isPremium;
  final String? selectedPlan;
  final String? pinHash;
  final bool appLockEnabled;
  final bool faceIdEnabled;
  final String? recoveryQuestion;
  final String? recoveryAnswerHash;
  final bool incognitoHistory;
  final String language;

  // Playback
  final double defaultSpeed;
  final int skipDurationSeconds;
  final bool resumePlayback;
  final bool backgroundAudioPlayback;
  final bool hardwareAcceleration;
  final bool autoPlayNext;

  // Gestures
  final bool swipeBrightnessVolume;
  final bool twoFingerTapPlayPause;
  final bool longPress2xSpeed;
  final bool doubleTapToSkip;
  final bool pinchToZoomRatio;
  final bool pinchToClose;

  // Shortcuts enabled in player quick bar
  final List<String> enabledShortcuts;

  // Audio
  final String preferredAudioLanguage;
  final String equalizerPreset;
  final bool volumeBoost;

  // Subtitles
  final double subtitleFontSize;
  final int subtitleColorValue;
  final double subtitleBgOpacity;
  final bool autoLoadSubtitles;

  const AppSettings({
    this.hasCompletedOnboarding = false,
    this.notificationsEnabled = false,
    this.isPremium = false,
    this.selectedPlan,
    this.pinHash,
    this.appLockEnabled = false,
    this.faceIdEnabled = false,
    this.recoveryQuestion,
    this.recoveryAnswerHash,
    this.incognitoHistory = false,
    this.language = 'English',
    this.defaultSpeed = 1.0,
    this.skipDurationSeconds = 10,
    this.resumePlayback = true,
    this.backgroundAudioPlayback = true,
    this.hardwareAcceleration = true,
    this.autoPlayNext = true,
    this.swipeBrightnessVolume = true,
    this.twoFingerTapPlayPause = true,
    this.longPress2xSpeed = true,
    this.doubleTapToSkip = true,
    this.pinchToZoomRatio = true,
    this.pinchToClose = false,
    this.enabledShortcuts = const [
      'ab_loop',
      'bookmark',
      'screenshot',
      'speed',
      'subtitles',
      'audio_track',
      'pip',
      'cast',
    ],
    this.preferredAudioLanguage = 'Auto',
    this.equalizerPreset = 'Flat',
    this.volumeBoost = false,
    this.subtitleFontSize = 18.0,
    this.subtitleColorValue = 0xFFFFFFFF,
    this.subtitleBgOpacity = 0.55,
    this.autoLoadSubtitles = true,
  });

  AppSettings copyWith({
    bool? hasCompletedOnboarding,
    bool? notificationsEnabled,
    bool? isPremium,
    String? selectedPlan,
    String? pinHash,
    bool clearPin = false,
    bool? appLockEnabled,
    bool? faceIdEnabled,
    String? recoveryQuestion,
    String? recoveryAnswerHash,
    bool? incognitoHistory,
    String? language,
    double? defaultSpeed,
    int? skipDurationSeconds,
    bool? resumePlayback,
    bool? backgroundAudioPlayback,
    bool? hardwareAcceleration,
    bool? autoPlayNext,
    bool? swipeBrightnessVolume,
    bool? twoFingerTapPlayPause,
    bool? longPress2xSpeed,
    bool? doubleTapToSkip,
    bool? pinchToZoomRatio,
    bool? pinchToClose,
    List<String>? enabledShortcuts,
    String? preferredAudioLanguage,
    String? equalizerPreset,
    bool? volumeBoost,
    double? subtitleFontSize,
    int? subtitleColorValue,
    double? subtitleBgOpacity,
    bool? autoLoadSubtitles,
  }) {
    return AppSettings(
      hasCompletedOnboarding: hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isPremium: isPremium ?? this.isPremium,
      selectedPlan: selectedPlan ?? this.selectedPlan,
      pinHash: clearPin ? null : (pinHash ?? this.pinHash),
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      faceIdEnabled: faceIdEnabled ?? this.faceIdEnabled,
      recoveryQuestion: clearPin ? null : (recoveryQuestion ?? this.recoveryQuestion),
      recoveryAnswerHash:
          clearPin ? null : (recoveryAnswerHash ?? this.recoveryAnswerHash),
      incognitoHistory: incognitoHistory ?? this.incognitoHistory,
      language: language ?? this.language,
      defaultSpeed: defaultSpeed ?? this.defaultSpeed,
      skipDurationSeconds: skipDurationSeconds ?? this.skipDurationSeconds,
      resumePlayback: resumePlayback ?? this.resumePlayback,
      backgroundAudioPlayback: backgroundAudioPlayback ?? this.backgroundAudioPlayback,
      hardwareAcceleration: hardwareAcceleration ?? this.hardwareAcceleration,
      autoPlayNext: autoPlayNext ?? this.autoPlayNext,
      swipeBrightnessVolume: swipeBrightnessVolume ?? this.swipeBrightnessVolume,
      twoFingerTapPlayPause: twoFingerTapPlayPause ?? this.twoFingerTapPlayPause,
      longPress2xSpeed: longPress2xSpeed ?? this.longPress2xSpeed,
      doubleTapToSkip: doubleTapToSkip ?? this.doubleTapToSkip,
      pinchToZoomRatio: pinchToZoomRatio ?? this.pinchToZoomRatio,
      pinchToClose: pinchToClose ?? this.pinchToClose,
      enabledShortcuts: enabledShortcuts ?? this.enabledShortcuts,
      preferredAudioLanguage: preferredAudioLanguage ?? this.preferredAudioLanguage,
      equalizerPreset: equalizerPreset ?? this.equalizerPreset,
      volumeBoost: volumeBoost ?? this.volumeBoost,
      subtitleFontSize: subtitleFontSize ?? this.subtitleFontSize,
      subtitleColorValue: subtitleColorValue ?? this.subtitleColorValue,
      subtitleBgOpacity: subtitleBgOpacity ?? this.subtitleBgOpacity,
      autoLoadSubtitles: autoLoadSubtitles ?? this.autoLoadSubtitles,
    );
  }

  Map<String, dynamic> toJson() => {
        'hasCompletedOnboarding': hasCompletedOnboarding,
        'notificationsEnabled': notificationsEnabled,
        'isPremium': isPremium,
        'selectedPlan': selectedPlan,
        'pinHash': pinHash,
        'appLockEnabled': appLockEnabled,
        'faceIdEnabled': faceIdEnabled,
        'recoveryQuestion': recoveryQuestion,
        'recoveryAnswerHash': recoveryAnswerHash,
        'incognitoHistory': incognitoHistory,
        'language': language,
        'defaultSpeed': defaultSpeed,
        'skipDurationSeconds': skipDurationSeconds,
        'resumePlayback': resumePlayback,
        'backgroundAudioPlayback': backgroundAudioPlayback,
        'hardwareAcceleration': hardwareAcceleration,
        'autoPlayNext': autoPlayNext,
        'swipeBrightnessVolume': swipeBrightnessVolume,
        'twoFingerTapPlayPause': twoFingerTapPlayPause,
        'longPress2xSpeed': longPress2xSpeed,
        'doubleTapToSkip': doubleTapToSkip,
        'pinchToZoomRatio': pinchToZoomRatio,
        'pinchToClose': pinchToClose,
        'enabledShortcuts': enabledShortcuts,
        'preferredAudioLanguage': preferredAudioLanguage,
        'equalizerPreset': equalizerPreset,
        'volumeBoost': volumeBoost,
        'subtitleFontSize': subtitleFontSize,
        'subtitleColorValue': subtitleColorValue,
        'subtitleBgOpacity': subtitleBgOpacity,
        'autoLoadSubtitles': autoLoadSubtitles,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        hasCompletedOnboarding: (json['hasCompletedOnboarding'] as bool?) ?? false,
        notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? false,
        isPremium: (json['isPremium'] as bool?) ?? false,
        selectedPlan: json['selectedPlan'] as String?,
        pinHash: json['pinHash'] as String?,
        appLockEnabled: (json['appLockEnabled'] as bool?) ?? false,
        faceIdEnabled: (json['faceIdEnabled'] as bool?) ?? false,
        recoveryQuestion: json['recoveryQuestion'] as String?,
        recoveryAnswerHash: json['recoveryAnswerHash'] as String?,
        incognitoHistory: (json['incognitoHistory'] as bool?) ?? false,
        language: (json['language'] as String?) ?? 'English',
        defaultSpeed: (json['defaultSpeed'] as num?)?.toDouble() ?? 1.0,
        skipDurationSeconds: (json['skipDurationSeconds'] as num?)?.toInt() ?? 10,
        resumePlayback: (json['resumePlayback'] as bool?) ?? true,
        backgroundAudioPlayback: (json['backgroundAudioPlayback'] as bool?) ?? true,
        hardwareAcceleration: (json['hardwareAcceleration'] as bool?) ?? true,
        autoPlayNext: (json['autoPlayNext'] as bool?) ?? true,
        swipeBrightnessVolume: (json['swipeBrightnessVolume'] as bool?) ?? true,
        twoFingerTapPlayPause: (json['twoFingerTapPlayPause'] as bool?) ?? true,
        longPress2xSpeed: (json['longPress2xSpeed'] as bool?) ?? true,
        doubleTapToSkip: (json['doubleTapToSkip'] as bool?) ?? true,
        pinchToZoomRatio: (json['pinchToZoomRatio'] as bool?) ?? true,
        pinchToClose: (json['pinchToClose'] as bool?) ?? false,
        enabledShortcuts: (json['enabledShortcuts'] as List<dynamic>?)?.cast<String>() ??
            const [
              'ab_loop',
              'bookmark',
              'screenshot',
              'speed',
              'subtitles',
              'audio_track',
              'pip',
              'cast',
            ],
        preferredAudioLanguage: (json['preferredAudioLanguage'] as String?) ?? 'Auto',
        equalizerPreset: (json['equalizerPreset'] as String?) ?? 'Flat',
        volumeBoost: (json['volumeBoost'] as bool?) ?? false,
        subtitleFontSize: (json['subtitleFontSize'] as num?)?.toDouble() ?? 18.0,
        subtitleColorValue: (json['subtitleColorValue'] as num?)?.toInt() ?? 0xFFFFFFFF,
        subtitleBgOpacity: (json['subtitleBgOpacity'] as num?)?.toDouble() ?? 0.55,
        autoLoadSubtitles: (json['autoLoadSubtitles'] as bool?) ?? true,
      );

  String encode() => jsonEncode(toJson());
  factory AppSettings.decode(String raw) =>
      AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
