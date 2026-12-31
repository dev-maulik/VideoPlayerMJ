import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/library_provider.dart';
import '../services/storage_service.dart';
import '../services/wifi_transfer_service.dart';
import '../theme/app_theme.dart';

class WifiTransferScreen extends StatefulWidget {
  const WifiTransferScreen({super.key});

  @override
  State<WifiTransferScreen> createState() => _WifiTransferScreenState();
}

class _WifiTransferScreenState extends State<WifiTransferScreen> {
  late final WifiTransferService _service;
  String? _url;
  String? _error;
  bool _starting = true;

  @override
  void initState() {
    super.initState();
    _service = WifiTransferService(context.read<StorageService>());
    _startServer();
  }

  Future<void> _startServer() async {
    try {
      final lib = context.read<LibraryProvider>();
      final url = await _service.start(
        onFileUploaded: (file) async {
          await lib.addImportedFile(file);
          if (mounted) setState(() {});
        },
      );
      if (mounted) {
        setState(() {
          _url = url;
          _starting = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _starting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _service.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('File Transfer')),
      body: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const SizedBox(height: 12),
            // Phone -> Play -> Desktop Illustration matching reference
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF93C5FD), Color(0xFF3B82F6)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white30, width: 2),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('• • ', style: TextStyle(color: AppColors.textMuted)),
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: AppColors.primaryBlue),
                ),
                const Text(' • •', style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(width: 12),
                const Icon(Icons.desktop_mac_rounded,
                    size: 92, color: Color(0xFF93C5FD)),
              ],
            ),
            const SizedBox(height: 28),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '1. Connect your computer to the same Wi-Fi Network.',
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
            ),
            const SizedBox(height: 10),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '2. Enter this Address in your web browser:',
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
            ),
            const SizedBox(height: 12),

            if (_starting)
              const CircularProgressIndicator()
            else if (_error != null)
              Text(
                'Could not start transfer server: $_error',
                style: const TextStyle(color: AppColors.red),
              )
            else if (_url != null)
              GestureDetector(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: _url!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Transfer URL copied')),
                  );
                },
                child: Text(
                  '$_url/',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),

            const SizedBox(height: 14),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '3. Use the Upload button or drag & drop videos into the browser window.',
                style: TextStyle(fontSize: 15, height: 1.4),
              ),
            ),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: AppColors.textSecondary, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Don't close this screen to keep the connection stable.",
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: _service.receivedFileNames.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Received (${_service.receivedFileNames.length})',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: ListView.builder(
                            itemCount: _service.receivedFileNames.length,
                            itemBuilder: (_, idx) => ListTile(
                              leading: const Icon(Icons.check_circle_rounded,
                                  color: AppColors.green),
                              title: Text(_service.receivedFileNames[idx]),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
