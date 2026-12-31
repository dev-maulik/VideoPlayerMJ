import 'dart:async';
import 'dart:io';
import 'package:mime/mime.dart';
import 'package:path/path.dart' as p;
import 'storage_service.dart';

typedef OnFileUploaded = Future<void> Function(File savedFile);

class WifiTransferService {
  final StorageService storage;
  HttpServer? _server;
  String? _serverUrl;
  final List<String> receivedFileNames = [];

  WifiTransferService(this.storage);

  bool get isRunning => _server != null;
  String? get serverUrl => _serverUrl;

  Future<String> start({required OnFileUploaded onFileUploaded}) async {
    if (_server != null && _serverUrl != null) return _serverUrl!;

    final uploadDir = await storage.getAppMediaDirectory();
    final ip = await _resolveLanIp();
    _server = await HttpServer.bind(InternetAddress.anyIPv4, 8089, shared: true);
    _serverUrl = 'http://$ip:${_server!.port}';

    _server!.listen((HttpRequest request) async {
      try {
        if (request.method == 'GET' && request.uri.path == '/') {
          request.response.headers.contentType = ContentType.html;
          request.response.write(_buildUploadHtml(_serverUrl!));
          await request.response.close();
          return;
        }

        if (request.method == 'POST' && request.uri.path == '/upload') {
          final contentType = request.headers.contentType;
          if (contentType == null ||
              !contentType.mimeType.contains('multipart/form-data') ||
              contentType.parameters['boundary'] == null) {
            request.response.statusCode = HttpStatus.badRequest;
            request.response.write('Invalid multipart upload');
            await request.response.close();
            return;
          }

          final boundary = contentType.parameters['boundary']!;
          final transformer = MimeMultipartTransformer(boundary);
          final parts = transformer.bind(request);

          int count = 0;
          await for (final part in parts) {
            final disposition = part.headers['content-disposition'] ?? '';
            final match = RegExp(r'filename="([^"]+)"').firstMatch(disposition);
            if (match == null) continue;
            final rawName = p.basename(match.group(1)!);
            if (rawName.isEmpty) continue;

            final targetPath = p.join(
              uploadDir.path,
              '${DateTime.now().millisecondsSinceEpoch}_$rawName',
            );
            final file = File(targetPath);
            final sink = file.openWrite();
            await part.pipe(sink);
            await sink.close();

            receivedFileNames.insert(0, rawName);
            await onFileUploaded(file);
            count++;
          }

          request.response.headers.contentType = ContentType.json;
          request.response.write('{"uploaded": $count}');
          await request.response.close();
          return;
        }

        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      } catch (e) {
        try {
          request.response.statusCode = HttpStatus.internalServerError;
          request.response.write('Error: $e');
          await request.response.close();
        } catch (_) {}
      }
    });

    return _serverUrl!;
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
    _serverUrl = null;
  }

  Future<String> _resolveLanIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback &&
              (addr.address.startsWith('192.168.') ||
                  addr.address.startsWith('10.') ||
                  addr.address.startsWith('172.'))) {
            return addr.address;
          }
        }
      }
      if (interfaces.isNotEmpty && interfaces.first.addresses.isNotEmpty) {
        return interfaces.first.addresses.first.address;
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  String _buildUploadHtml(String url) {
    return '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>PlayAll Wi-Fi File Transfer</title>
  <style>
    body { margin:0; font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,sans-serif; background:#0D0F12; color:#F5F6F8; display:flex; align-items:center; justify-content:center; min-height:100vh; padding:20px; }
    .card { width:100%; max-width:520px; background:#17191E; border:1px solid #2A2D34; border-radius:20px; padding:28px; box-shadow:0 20px 50px rgba(0,0,0,0.45); }
    h1 { margin:0 0 6px; font-size:24px; }
    .sub { color:#8E929B; font-size:14px; margin-bottom:22px; }
    .drop { border:2px dashed #0A84FF; border-radius:16px; padding:34px 20px; text-align:center; background:#12151B; cursor:pointer; transition:0.2s; }
    .drop:hover { background:#182030; }
    input[type=file] { display:none; }
    .btn { margin-top:16px; width:100%; padding:14px; border:none; border-radius:999px; background:#0A84FF; color:#fff; font-weight:600; font-size:16px; cursor:pointer; }
    .status { margin-top:14px; font-size:13px; color:#30D158; min-height:20px; }
  </style>
</head>
<body>
  <div class="card">
    <h1>PlayAll Wi-Fi Transfer</h1>
    <div class="sub">Upload videos or music directly to your device ($url)</div>
    <label class="drop" for="files">
      <div style="font-size:32px;margin-bottom:8px;">📁</div>
      <div><strong>Tap to choose files</strong> or drag & drop here</div>
      <div style="color:#8E929B;font-size:12px;margin-top:6px;">MP4, MKV, AVI, MOV, MP3, FLAC, SRT, M3U</div>
    </label>
    <input id="files" type="file" multiple />
    <button class="btn" onclick="uploadFiles()">Upload to PlayAll</button>
    <div id="status" class="status"></div>
  </div>
  <script>
    async function uploadFiles() {
      const input = document.getElementById('files');
      const status = document.getElementById('status');
      if (!input.files.length) { status.textContent = 'Select at least one file first.'; return; }
      const form = new FormData();
      for (const f of input.files) form.append('file', f);
      status.style.color = '#0A84FF';
      status.textContent = 'Uploading ' + input.files.length + ' file(s)...';
      try {
        const res = await fetch('/upload', { method: 'POST', body: form });
        const json = await res.json();
        status.style.color = '#30D158';
        status.textContent = 'Uploaded ' + json.uploaded + ' file(s) to PlayAll!';
        input.value = '';
      } catch (e) {
        status.style.color = '#FF453A';
        status.textContent = 'Upload failed: ' + e;
      }
    }
  </script>
</body>
</html>
''';
  }
}
