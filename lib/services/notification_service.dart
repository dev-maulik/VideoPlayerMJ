import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NotificationService {
  static const _channel = MethodChannel('com.playall.videoplayer/ios_tools');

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
