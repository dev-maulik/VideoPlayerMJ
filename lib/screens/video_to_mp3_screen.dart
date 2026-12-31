import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/library_provider.dart';
import '../services/storage_service.dart';
import '../services/video_to_mp3_service.dart';
import '../theme/app_theme.dart';

class VideoToMp3Screen extends StatefulWidget {
  final MediaItem? initialVideo;

  const VideoToMp3Screen({super.key, this.initialVideo});

  @override
  State<VideoToMp3Screen> createState() => _VideoToMp3ScreenState();
}

class _VideoToMp3ScreenState extends State<VideoToMp3Screen> {
  String? _selectedPath;
  String? _selectedName;
  int? _durationMs;
  int _bitrate = 192;
  bool _converting = false;
  double _progress = 0;
  String? _statusMessage;
  bool _ffmpegInstalled = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialVideo != null && !widget.initialVideo!.isNetworkStream) {
      _selectedPath = widget.initialVideo!.pathOrUrl;
      _selectedName = widget.initialVideo!.title;
      _durationMs = widget.initialVideo!.durationMs;
    }
    _checkFfmpeg();
  }

  Future<void> _checkFfmpeg() async {
    final service = VideoToMp3Service(context.read<StorageService>());
    final ok = await service.isFfmpegAvailable();
    if (mounted) setState(() => _ffmpegInstalled = ok);
  }

  Future<void> _pickVideo() async {
    final picked = await FilePicker.pickFile(type: FileType.video);
    if (picked != null && picked.path != null) {
      setState(() {
        _selectedPath = picked.path;
        _selectedName = p.basename(picked.name);
        _statusMessage = null;
      });
    }
  }

  Future<void> _convert() async {
    if (_selectedPath == null) return;
    setState(() {
      _converting = true;
      _progress = 0;
      _statusMessage = null;
    });

    final lib = context.read<LibraryProvider>();
    final service = VideoToMp3Service(context.read<StorageService>());
    final result = await service.convertToMp3(
      inputPath: _selectedPath!,
      bitrateKbps: _bitrate,
      durationMs: _durationMs,
      onProgress: (pct) {
        if (mounted) setState(() => _progress = pct);
      },
    );

    if (result.success && result.outputPath != null) {
      await lib.addImportedFile(
        File(result.outputPath!),
        sourceType: MediaSourceType.local,
        forceType: MediaType.audio,
      );
    }

    if (mounted) {
      setState(() {
        _converting = false;
        _statusMessage = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final videos = context
        .watch<LibraryProvider>()
        .visibleVideos
        .where((v) => !v.isNetworkStream)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Video to MP3')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.videoToMp3Gradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.audiotrack_rounded, color: Colors.white, size: 40),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Extract High-Quality MP3',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Converted audio is saved automatically into your Music tab.',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          if (!_ffmpegInstalled)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.orange.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.orange.withValues(alpha: 0.5)),
              ),
              child: const Text(
                'Note: FFmpeg was not detected on your system PATH. Install FFmpeg to run local MP3 audio extraction.',
                style: TextStyle(color: AppColors.orange, fontSize: 13),
              ),
            ),

          Card(
            child: ListTile(
              leading: const Icon(Icons.video_file_rounded,
                  color: AppColors.primaryBlue),
              title: Text(_selectedName ?? 'Select a Video File'),
              subtitle: Text(_selectedPath ?? 'Tap to browse device videos'),
              trailing: const Icon(Icons.folder_open_rounded),
              onTap: _pickVideo,
            ),
          ),

          if (videos.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Or choose from library:',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 8),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: videos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final v = videos[idx];
                  return ChoiceChip(
                    label: Text(v.title),
                    selected: _selectedPath == v.pathOrUrl,
                    onSelected: (_) => setState(() {
                      _selectedPath = v.pathOrUrl;
                      _selectedName = v.title;
                      _durationMs = v.durationMs;
                    }),
                  );
                },
              ),
            ),
          ],

          const SizedBox(height: 20),
          const Text('Audio Bitrate',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 128, label: Text('128 kbps')),
              ButtonSegment(value: 192, label: Text('192 kbps')),
              ButtonSegment(value: 320, label: Text('320 kbps')),
            ],
            selected: {_bitrate},
            onSelectionChanged: (s) => setState(() => _bitrate = s.first),
          ),

          const SizedBox(height: 24),
          if (_converting) ...[
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 10),
            Text(
              'Converting... ${(_progress * 100).round()}%',
              textAlign: TextAlign.center,
            ),
          ] else
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                onPressed: _selectedPath == null ? null : _convert,
                icon: const Icon(Icons.transform_rounded),
                label: const Text(
                  'Convert to MP3',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),

          if (_statusMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              _statusMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}
