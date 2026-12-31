import 'package:material_ui/material_ui.dart';
import '../models/media_item.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../utils/formatters.dart';

class SettingsProvider extends ChangeNotifier {
  final StorageService _storage;
  AppSettings _settings = const AppSettings();
  bool _loaded = false;

  SettingsProvider(this._storage);

  AppSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get hasPin => _settings.pinHash != null && _settings.pinHash!.isNotEmpty;

  Future<void> load() async {
    _settings = await _storage.loadSettings();
    _loaded = true;
    notifyListeners();
  }

  Future<void> update(AppSettings next) async {
    _settings = next;
    notifyListeners();
    await _storage.saveSettings(next);
  }

  Future<void> completeOnboarding() async {
    await update(_settings.copyWith(hasCompletedOnboarding: true));
  }

  Future<void> setNotificationsEnabled(bool enabled) async {
    await NotificationService.setAutomatedReminders(enabled);
    await update(_settings.copyWith(notificationsEnabled: enabled));
  }

  bool verifyPin(String pin) {
    if (!hasPin) return true;
    return Formatters.hashPin(pin) == _settings.pinHash;
  }

  bool verifyRecoveryAnswer(String answer) {
    if (_settings.recoveryAnswerHash == null) return false;
    return Formatters.hashPin(answer.trim().toLowerCase()) ==
        _settings.recoveryAnswerHash;
  }

  Future<void> setPin(String pin) async {
    await update(_settings.copyWith(
      pinHash: Formatters.hashPin(pin),
      appLockEnabled: true,
    ));
  }

  Future<void> setupVault({
    required String pin,
    required bool faceIdEnabled,
    String? recoveryQuestion,
    String? recoveryAnswer,
  }) async {
    await update(_settings.copyWith(
      pinHash: Formatters.hashPin(pin),
      faceIdEnabled: faceIdEnabled,
      recoveryQuestion: recoveryQuestion,
      recoveryAnswerHash: (recoveryAnswer != null && recoveryAnswer.trim().isNotEmpty)
          ? Formatters.hashPin(recoveryAnswer.trim().toLowerCase())
          : null,
    ));
  }

  Future<void> clearPin() async {
    await update(_settings.copyWith(
      clearPin: true,
      appLockEnabled: false,
      faceIdEnabled: false,
    ));
  }

  Future<void> toggleShortcut(String shortcutKey) async {
    final current = List<String>.from(_settings.enabledShortcuts);
    if (current.contains(shortcutKey)) {
      current.remove(shortcutKey);
    } else {
      current.add(shortcutKey);
    }
    await update(_settings.copyWith(enabledShortcuts: current));
  }

  Future<void> activatePremium(String plan) async {
    await update(_settings.copyWith(isPremium: true, selectedPlan: plan));
  }

  Future<void> resetAllSettings() async {
    await update(AppSettings(
      hasCompletedOnboarding: _settings.hasCompletedOnboarding,
      notificationsEnabled: _settings.notificationsEnabled,
      isPremium: _settings.isPremium,
      selectedPlan: _settings.selectedPlan,
    ));
  }
}
