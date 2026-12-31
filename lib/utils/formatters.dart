import 'dart:convert';
import 'package:crypto/crypto.dart';

class Formatters {
  static const Set<String> videoExtensions = {
    'mp4',
    'mkv',
    'avi',
    'mov',
    'webm',
    'flv',
    'wmv',
    'm4v',
    '3gp',
    'ts',
    'mts',
    'vob',
    'ogv',
  };

  static const Set<String> audioExtensions = {
    'mp3',
    'flac',
    'wav',
    'aac',
    'm4a',
    'ogg',
    'opus',
    'wma',
    'alac',
    'aiff',
  };

  static const Set<String> subtitleExtensions = {
    'srt',
    'vtt',
    'ass',
    'ssa',
    'sub',
  };

  static bool isVideoPath(String path) {
    final ext = _ext(path);
    return videoExtensions.contains(ext);
  }

  static bool isAudioPath(String path) {
    final ext = _ext(path);
    return audioExtensions.contains(ext);
  }

  static String _ext(String path) {
    final clean = path.split('?').first;
    final idx = clean.lastIndexOf('.');
    if (idx == -1 || idx == clean.length - 1) return '';
    return clean.substring(idx + 1).toLowerCase();
  }

  static String formatDuration(Duration duration) {
    if (duration.inMilliseconds < 0) duration = Duration.zero;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  static String formatMs(int ms) => formatDuration(Duration(milliseconds: ms));

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '—';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double size = bytes.toDouble();
    int unitIdx = 0;
    while (size >= 1024 && unitIdx < units.length - 1) {
      size /= 1024;
      unitIdx++;
    }
    return '${size.toStringAsFixed(unitIdx == 0 ? 0 : 1)} ${units[unitIdx]}';
  }

  static String hashPin(String pin) {
    return sha256.convert(utf8.encode('playall_salt_$pin')).toString();
  }
}
