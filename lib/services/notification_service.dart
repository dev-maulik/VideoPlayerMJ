import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef RemoteCommandCallback = void Function(String action, {int? positionMs});

class NotificationService {
  static const _channel = MethodChannel('com.playall.videoplayer/ios_tools');
  static bool _handlerRegistered = false;
  static RemoteCommandCallback? _remoteCallback;

  static void registerRemoteCommandHandler(RemoteCommandCallback callback) {
    _remoteCallback = callback;
    if (_handlerRegistered) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'remoteCommand' && call.arguments is Map) {
        final args = Map<String, dynamic>.from(call.arguments as Map);
        final action = args['action'] as String? ?? '';
        final positionMs = (args['positionMs'] as num?)?.toInt();
        _remoteCallback?.call(action, positionMs: positionMs);
      }
    });
  }

  static Future<void> updateNowPlaying({
    required String title,
    required String artist,
    required String album,
    required double durationSec,
    required double positionSec,
    required double rate,
    required bool isPlaying,
  }) async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<bool>('updateNowPlaying', {
        'title': title,
        'artist': artist,
        'album': album,
        'durationSec': durationSec,
        'positionSec': positionSec,
        'rate': rate,
        'isPlaying': isPlaying,
      });
    } catch (_) {}
  }

  static Future<void> clearNowPlaying() async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<bool>('clearNowPlaying');
    } catch (_) {}
  }

  static Future<bool> requestPermissionAndSchedule() async {
    if (kIsWeb || !Platform.isIOS) return false;
    try {
      final granted =
          await _channel.invokeMethod<bool>('requestNotificationPermission') ??
              false;
      if (granted) {
        await _channel.invokeMethod<bool>('scheduleAutomatedNotifications');
      }
      return granted;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setAutomatedReminders(bool enabled) async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      if (enabled) {
        await _channel.invokeMethod<bool>('scheduleAutomatedNotifications');
      } else {
        await _channel.invokeMethod<bool>('cancelAutomatedNotifications');
      }
    } catch (_) {}
  }

  static Future<bool> authenticateBiometrics({
    String reason = 'Unlock PlayAll Private Vault',
  }) async {
    if (kIsWeb || !Platform.isIOS) return false;
    try {
      return await _channel.invokeMethod<bool>(
            'authenticateBiometrics',
            {'reason': reason},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
