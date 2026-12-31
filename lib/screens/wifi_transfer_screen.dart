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
      appBar: AppBar(title: const Text('Wi-Fi File Transfer')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border, width: 0.7),
              ),
              child: Column(
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.wifi_tethering_rounded,
                      size: 36,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Transfer Videos & Music Over Wi-Fi',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Open this address in any browser on the same Wi-Fi network to upload files directly into PlayAll:',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  if (_starting)
                    const CircularProgressIndicator()
                  else if (_error != null)
                    Text(
                      'Could not start transfer server: $_error',
                      style: const TextStyle(color: AppColors.red),
                    )
                  else if (_url != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.primaryBlue),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: SelectableText(
                              _url!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: _url!));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Transfer URL copied')),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 18),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Received Files (${_service.receivedFileNames.length})',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _service.receivedFileNames.isEmpty
                  ? const Center(
                      child: Text(
                        'Waiting for incoming uploads...\nKeep this screen open during transfer.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _service.receivedFileNames.length,
                      itemBuilder: (context, idx) => ListTile(
                        leading: const Icon(Icons.check_circle_rounded,
                            color: AppColors.green),
                        title: Text(_service.receivedFileNames[idx]),
                        subtitle: const Text('Saved to PlayAll Library'),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
