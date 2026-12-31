import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'storage_service.dart';

class ConversionResult {
  final bool success;
  final String? outputPath;
  final String message;

  const ConversionResult({
    required this.success,
    this.outputPath,
    required this.message,
  });
}

class VideoToMp3Service {
  static const _iosChannel = MethodChannel('com.playall.videoplayer/ios_tools');
  final StorageService storage;

  VideoToMp3Service(this.storage);

  Future<bool> isFfmpegAvailable() async {
    if (kIsWeb) return false;
    if (Platform.isIOS) return true; // Uses native AVAssetExportSession on iOS
    try {
      final result = await Process.run('ffmpeg', ['-version']);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  Future<ConversionResult> convertToMp3({
    required String inputPath,
    required int bitrateKbps,
    int? durationMs,
    void Function(double progress)? onProgress,
  }) async {
    if (kIsWeb) {
      return const ConversionResult(
        success: false,
        message: 'Video-to-Audio conversion requires an iOS or desktop filesystem.',
      );
    }

    final outDir = await storage.getAudioOutputDirectory();
    final baseName = p.basenameWithoutExtension(inputPath);

    if (Platform.isIOS) {
      final outPath = p.join(
        outDir.path,
        '${baseName}_${DateTime.now().millisecondsSinceEpoch}.m4a',
      );
      try {
        onProgress?.call(0.3);
        final savedPath = await _iosChannel.invokeMethod<String>('extractAudio', {
          'inputPath': inputPath,
          'outputPath': outPath,
        });
        onProgress?.call(1.0);
        if (savedPath != null && await File(savedPath).exists()) {
          return ConversionResult(
            success: true,
            outputPath: savedPath,
            message: 'Audio extracted natively (M4A/AAC) and added to Music!',
          );
        }
        return const ConversionResult(
          success: false,
          message: 'iOS audio extraction did not produce an output file.',
        );
      } on PlatformException catch (e) {
        return ConversionResult(
          success: false,
          message: e.message ?? 'Could not extract audio from this video on iOS.',
        );
      }
    }

    final available = await isFfmpegAvailable();
    if (!available) {
      return const ConversionResult(
        success: false,
        message:
            'FFmpeg binary was not found on system PATH. Install FFmpeg to encode MP3 files locally.',
      );
    }

    final outPath = p.join(
      outDir.path,
      '${baseName}_${DateTime.now().millisecondsSinceEpoch}.mp3',
    );

    final process = await Process.start('ffmpeg', [
      '-y',
      '-i',
      inputPath,
      '-vn',
      '-acodec',
      'libmp3lame',
      '-b:a',
      '${bitrateKbps}k',
      '-progress',
      'pipe:1',
      outPath,
    ]);

    final totalSeconds = (durationMs != null && durationMs > 0) ? durationMs / 1000.0 : 0.0;
    final sub = process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen((line) {
      if (line.startsWith('out_time_ms=') && totalSeconds > 0) {
        final raw = int.tryParse(line.substring('out_time_ms='.length).trim());
        if (raw != null) {
          final currentSec = raw / 1000000.0;
          final pct = (currentSec / totalSeconds).clamp(0.0, 0.99);
          onProgress?.call(pct);
        }
      }
    });

    final exitCode = await process.exitCode;
    await sub.cancel();

    if (exitCode == 0 && await File(outPath).exists()) {
      onProgress?.call(1.0);
      return ConversionResult(
        success: true,
        outputPath: outPath,
        message: 'Converted successfully to MP3 (${bitrateKbps}kbps).',
      );
    }

    final errText = await process.stderr.transform(utf8.decoder).join();
    return ConversionResult(
      success: false,
      message: errText.isEmpty ? 'Conversion failed (exit code $exitCode).' : errText,
    );
  }
}
