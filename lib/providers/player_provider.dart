import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;
import '../models/media_item.dart';
import '../services/notification_service.dart';
import '../services/photos_library_service.dart';
import '../services/storage_service.dart';
import 'library_provider.dart';
import 'settings_provider.dart';

enum PlaybackRepeatMode { off, all, one }

enum AspectRatioMode { fit, fill, ratio16x9, ratio4x3, stretch }

class PlayerProvider extends ChangeNotifier {
  final StorageService _storage;
  final LibraryProvider _library;
  final SettingsProvider _settings;

  late final Player player;
  late final VideoController videoController;

  MediaItem? _currentItem;
  List<MediaItem> _queue = [];
  int _queueIndex = -1;

  bool _isPlaying = false;
  bool _isBuffering = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _playbackRate = 1.0;
  double _volume = 100.0;
  double _brightness = 1.0;

  // A-B Loop
  Duration? _loopStart;
  Duration? _loopEnd;

  // Audio / Subtitle tracks
  List<AudioTrack> _audioTracks = [];
  AudioTrack _activeAudioTrack = AudioTrack.auto();
  List<SubtitleTrack> _subtitleTracks = [];
  SubtitleTrack _activeSubtitleTrack = SubtitleTrack.auto();

  // Playback modes
  bool _shuffle = false;
  PlaybackRepeatMode _repeatMode = PlaybackRepeatMode.off;
  AspectRatioMode _aspectMode = AspectRatioMode.fit;
  bool _isInAppPip = false;
  String? _lastError;

  // Sleep timer
  Timer? _sleepTimer;
  DateTime? _sleepEndsAt;

  final List<StreamSubscription<dynamic>> _subs = [];

  PlayerProvider(this._storage, this._library, this._settings) {
    player = Player(
      configuration: const PlayerConfiguration(
        title: 'PlayAll Player',
      ),
    );
    videoController = VideoController(player);
    _bindStreams();
    NotificationService.registerRemoteCommandHandler(_handleRemoteCommand);
  }

  void _handleRemoteCommand(String action, {int? positionMs}) {
    switch (action) {
      case 'play':
        player.play();
        break;
      case 'pause':
        player.pause();
        break;
      case 'toggle':
        togglePlayPause();
        break;
      case 'next':
        playNext();
        break;
      case 'previous':
        playPrevious();
        break;
      case 'seek':
        if (positionMs != null) {
          seek(Duration(milliseconds: positionMs));
        }
        break;
    }
  }

  void _syncLockScreenNowPlaying() {
    final item = _currentItem;
    if (item == null) return;
    NotificationService.updateNowPlaying(
      title: item.title,
      artist: item.type == MediaType.audio ? item.artist : 'PlayAll Video',
      album: item.type == MediaType.audio ? item.album : '',
      durationSec: _duration.inMilliseconds / 1000.0,
      positionSec: _position.inMilliseconds / 1000.0,
      rate: _playbackRate,
      isPlaying: _isPlaying,
    );
  }

  MediaItem? get currentItem => _currentItem;
  List<MediaItem> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  bool get isPlaying => _isPlaying;
  bool get isBuffering => _isBuffering;
  Duration get position => _position;
  Duration get duration => _duration;
  double get playbackRate => _playbackRate;
  double get volume => _volume;
  double get brightness => _brightness;
  Duration? get loopStart => _loopStart;
  Duration? get loopEnd => _loopEnd;
  bool get hasAbLoop => _loopStart != null && _loopEnd != null;
  List<AudioTrack> get audioTracks => _audioTracks;
  AudioTrack get activeAudioTrack => _activeAudioTrack;
  List<SubtitleTrack> get subtitleTracks => _subtitleTracks;
  SubtitleTrack get activeSubtitleTrack => _activeSubtitleTrack;
  bool get shuffle => _shuffle;
  PlaybackRepeatMode get repeatMode => _repeatMode;
  AspectRatioMode get aspectMode => _aspectMode;
  bool get isInAppPip => _isInAppPip;
  String? get lastError => _lastError;
  DateTime? get sleepEndsAt => _sleepEndsAt;

  void _bindStreams() {
    _subs.add(player.stream.playing.listen((playing) {
      _isPlaying = playing;
      _syncLockScreenNowPlaying();
      notifyListeners();
    }));

    _subs.add(player.stream.buffering.listen((buffering) {
      _isBuffering = buffering;
      notifyListeners();
    }));

    _subs.add(player.stream.position.listen((pos) {
      _position = pos;
      // Enforce A-B Loop
      if (_loopStart != null && _loopEnd != null && pos >= _loopEnd!) {
        player.seek(_loopStart!);
      }
      notifyListeners();
    }));

    _subs.add(player.stream.duration.listen((dur) {
      _duration = dur;
      if (_currentItem != null && dur.inMilliseconds > 0) {
        _library.updateMediaProgress(
          _currentItem!.id,
          durationMs: dur.inMilliseconds,
        );
      }
      _syncLockScreenNowPlaying();
      notifyListeners();
    }));

    _subs.add(player.stream.tracks.listen((tracks) {
      _audioTracks = tracks.audio;
      _subtitleTracks = tracks.subtitle;
      notifyListeners();
    }));

    _subs.add(player.stream.track.listen((track) {
      _activeAudioTrack = track.audio;
      _activeSubtitleTrack = track.subtitle;
      notifyListeners();
    }));

    _subs.add(player.stream.completed.listen((completed) {
      if (completed) {
        _handleTrackCompleted();
      }
    }));

    _subs.add(player.stream.error.listen((err) {
      if (err.isNotEmpty) {
        _lastError = err;
        notifyListeners();
      }
    }));
  }

  Future<void> playMedia(
    MediaItem item, {
    List<MediaItem>? queue,
    bool startInPip = false,
  }) async {
    _lastError = null;
    _loopStart = null;
    _loopEnd = null;
    _isInAppPip = startInPip;

    if (queue != null && queue.isNotEmpty) {
      _queue = List.from(queue);
      _queueIndex = _queue.indexWhere((m) => m.id == item.id);
      if (_queueIndex == -1) {
        _queue.insert(0, item);
        _queueIndex = 0;
      }
    } else {
      _queue = [item];
      _queueIndex = 0;
    }

    _currentItem = item;
    _playbackRate = _settings.settings.defaultSpeed;
    notifyListeners();

    String playableUri = item.pathOrUrl;
    if (playableUri.startsWith('ph://')) {
      final resolved =
          await PhotosLibraryService.resolveVideoPath(playableUri.substring(5));
      if (resolved == null || resolved.isEmpty) {
        _lastError = 'Could not load video from Photos library.';
        notifyListeners();
        return;
      }
      playableUri = resolved;
    }

    await player.open(Media(playableUri), play: true);
    await player.setRate(_playbackRate);
    await player.setVolume(_volume);
    await applyEqualizerPreset(_settings.settings.equalizerPreset);
    _syncLockScreenNowPlaying();

    if (_settings.settings.resumePlayback &&
        item.positionMs > 2000 &&
        item.type != MediaType.stream) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      await player.seek(Duration(milliseconds: item.positionMs));
    }

    if (item.subtitlePath != null && item.subtitlePath!.isNotEmpty) {
      await loadExternalSubtitle(item.subtitlePath!);
    } else if (_settings.settings.autoLoadSubtitles && !item.isNetworkStream) {
      await _tryAutoLoadSiblingSubtitle(playableUri);
    }

    if (!_settings.settings.incognitoHistory) {
      await _library.updateMediaProgress(item.id, lastPlayedAt: DateTime.now());
    }
  }

  Future<void> togglePlayPause() async {
    await player.playOrPause();
  }

  Future<void> seek(Duration target) async {
    final clamped = target < Duration.zero
        ? Duration.zero
        : (_duration > Duration.zero && target > _duration ? _duration : target);
    await player.seek(clamped);
    _position = clamped;
    _syncLockScreenNowPlaying();
    await _savePosition();
  }

  Future<void> skipBySeconds(int seconds) async {
    await seek(_position + Duration(seconds: seconds));
  }

  Future<void> setSpeed(double rate) async {
    _playbackRate = rate.clamp(0.25, 4.0);
    await player.setRate(_playbackRate);
    _syncLockScreenNowPlaying();
    notifyListeners();
  }

  Future<void> setVolume(double val) async {
    _volume = val.clamp(0.0, _settings.settings.volumeBoost ? 150.0 : 100.0);
    await player.setVolume(_volume);
    notifyListeners();
  }

  void setBrightness(double val) {
    _brightness = val.clamp(0.15, 1.0);
    notifyListeners();
  }

  void cycleAspectRatio() {
    const values = AspectRatioMode.values;
    _aspectMode = values[(_aspectMode.index + 1) % values.length];
    notifyListeners();
  }

  void setAspectRatio(AspectRatioMode mode) {
    _aspectMode = mode;
    notifyListeners();
  }

  // A-B Loop
  void setLoopA() {
    _loopStart = _position;
    if (_loopEnd != null && _loopEnd! <= _loopStart!) {
      _loopEnd = null;
    }
    notifyListeners();
  }

  void setLoopB() {
    _loopStart ??= Duration.zero;
    if (_position > _loopStart!) {
      _loopEnd = _position;
      player.seek(_loopStart!);
    }
    notifyListeners();
  }

  void clearAbLoop() {
    _loopStart = null;
    _loopEnd = null;
    notifyListeners();
  }

  Future<void> selectAudioTrack(AudioTrack track) async {
    await player.setAudioTrack(track);
    notifyListeners();
  }

  Future<void> selectSubtitleTrack(SubtitleTrack track) async {
    await player.setSubtitleTrack(track);
    notifyListeners();
  }

  Future<void> loadExternalSubtitle(String pathOrUrl) async {
    await player.setSubtitleTrack(SubtitleTrack.uri(pathOrUrl));
    if (_currentItem != null) {
      await _library.updateMediaProgress(_currentItem!.id, subtitlePath: pathOrUrl);
    }
    notifyListeners();
  }

  Future<String?> captureScreenshot() async {
    try {
      final bytes = await player.screenshot();
      if (bytes == null || bytes.isEmpty) return null;
      final dir = await _storage.getScreenshotsDirectory();
      final title = (_currentItem?.title ?? 'capture')
          .replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File(p.join(
        dir.path,
        '${title}_${DateTime.now().millisecondsSinceEpoch}.png',
      ));
      await file.writeAsBytes(bytes);
      return file.path;
    } catch (_) {
      return null;
    }
  }

  void toggleInAppPip(bool enabled) {
    _isInAppPip = enabled;
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void cycleRepeatMode() {
    const values = PlaybackRepeatMode.values;
    _repeatMode = values[(_repeatMode.index + 1) % values.length];
    notifyListeners();
  }

  Future<void> _tryAutoLoadSiblingSubtitle(String mediaPath) async {
    try {
      final dir = p.dirname(mediaPath);
      final base = p.basenameWithoutExtension(mediaPath);
      for (final ext in const ['srt', 'vtt', 'ass']) {
        final candidate = File(p.join(dir, '$base.$ext'));
        if (await candidate.exists()) {
          await loadExternalSubtitle(candidate.path);
          break;
        }
      }
    } catch (_) {}
  }

  Future<void> applyEqualizerPreset(String preset) async {
    String af = '';
    switch (preset) {
      case 'Bass Boost':
        af = 'lavfi=[equalizer=f=80:t=q:w=1:g=6]';
        break;
      case 'Vocal':
        af = 'lavfi=[equalizer=f=1200:t=q:w=1.2:g=5]';
        break;
      case 'Treble':
        af = 'lavfi=[equalizer=f=8000:t=q:w=1:g=6]';
        break;
      default:
        af = '';
        break;
    }
    try {
      final dynamic native = player.platform;
      await native?.setProperty('af', af);
    } catch (_) {}
  }

  Future<void> handleAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused &&
        !_settings.settings.backgroundAudioPlayback &&
        _isPlaying) {
      await player.pause();
    }
  }

  Future<void> playNext() async {
    if (_queue.isEmpty) return;
    if (_shuffle && _queue.length > 1) {
      final rng = Random();
      int nextIdx = rng.nextInt(_queue.length);
      if (nextIdx == _queueIndex) {
        nextIdx = (nextIdx + 1) % _queue.length;
      }
      await playMedia(_queue[nextIdx], queue: _queue, startInPip: _isInAppPip);
      return;
    }
    if (_queueIndex + 1 < _queue.length) {
      await playMedia(_queue[_queueIndex + 1], queue: _queue, startInPip: _isInAppPip);
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      await playMedia(_queue.first, queue: _queue, startInPip: _isInAppPip);
    }
  }

  Future<void> playPrevious() async {
    if (_queue.isEmpty) return;
    if (_position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    if (_queueIndex > 0) {
      await playMedia(_queue[_queueIndex - 1], queue: _queue, startInPip: _isInAppPip);
    } else if (_repeatMode == PlaybackRepeatMode.all) {
      await playMedia(_queue.last, queue: _queue, startInPip: _isInAppPip);
    }
  }

  Future<void> _handleTrackCompleted() async {
    await _savePosition(resetToZero: true);
    if (_repeatMode == PlaybackRepeatMode.one && _currentItem != null) {
      await player.seek(Duration.zero);
      await player.play();
      return;
    }
    if (_settings.settings.autoPlayNext && _queue.length > 1) {
      await playNext();
    }
  }

  Future<void> _savePosition({bool resetToZero = false}) async {
    if (_currentItem == null || _settings.settings.incognitoHistory) return;
    await _library.updateMediaProgress(
      _currentItem!.id,
      positionMs: resetToZero ? 0 : _position.inMilliseconds,
    );
  }

  void setSleepTimer(Duration? duration) {
    _sleepTimer?.cancel();
    if (duration == null) {
      _sleepEndsAt = null;
      notifyListeners();
      return;
    }
    _sleepEndsAt = DateTime.now().add(duration);
    _sleepTimer = Timer(duration, () async {
      await player.pause();
      _sleepEndsAt = null;
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> stopPlayback() async {
    await _savePosition();
    await player.stop();
    await NotificationService.clearNowPlaying();
    _currentItem = null;
    _isInAppPip = false;
    _loopStart = null;
    _loopEnd = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    player.dispose();
    super.dispose();
  }
}
