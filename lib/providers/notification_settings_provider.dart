
import 'package:flutter/foundation.dart';

import 'package:moneynote/models/notification_settings.dart';
import 'package:moneynote/services/notification_service.dart';
import 'package:moneynote/services/notification_settings_service.dart';

enum NotificationToggle {
  daily,
  transaction,
  budget80,
  budget100,
}

class NotificationSettingsProvider extends ChangeNotifier {
  final NotificationSettingsService _service =
      NotificationSettingsService();

  final NotificationService _notifications =
      NotificationService.instance;

  NotificationSettings? _settings;
  bool _isLoading = false;
  String? _errorMessage;
  bool _exactAlarmAllowed = true;
  bool _isSaving = false;

  NotificationSettings? get settings => _settings;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  bool get exactAlarmAllowed => _exactAlarmAllowed;

  bool get supportsBackgroundScheduling =>
      _notifications.supportsBackgroundScheduling;

  Future<void> load(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _notifications.init();

      _settings = await _service.getSettings(userId);

      _exactAlarmAllowed =
          await _notifications.canScheduleExactAlarms();
    } catch (e) {
      _errorMessage =
          'Gagal memuat pengaturan notifikasi: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengaktifkan atau menonaktifkan jenis notifikasi.
  Future<bool> setEnabled(
    NotificationToggle toggle,
    bool enabled,
  ) async {
    final current = _settings;
    if (current == null || _isSaving) return false;

    // Minta izin langsung dari interaksi pengguna.
    if (enabled) {
      final granted =
          await _notifications.requestPermission();

      if (!granted) return false;
    }

    final updated = switch (toggle) {
      NotificationToggle.daily =>
        current.copyWith(dailyEnabled: enabled),

      NotificationToggle.transaction =>
        current.copyWith(transactionEnabled: enabled),

      NotificationToggle.budget80 =>
        current.copyWith(budget80Enabled: enabled),

      NotificationToggle.budget100 =>
        current.copyWith(budget100Enabled: enabled),
    };

    await _save(updated);
    return _errorMessage == null;
  }

  Future<void> setDailyTime(
    int hour,
    int minute,
  ) async {
    final current = _settings;
    if (current == null) return;

    await _save(
      current.copyWith(
        dailyHour: hour,
        dailyMinute: minute,
      ),
    );
  }

  Future<void> setTransactionTime(
    int hour,
    int minute,
  ) async {
    final current = _settings;
    if (current == null) return;

    await _save(
      current.copyWith(
        transactionHour: hour,
        transactionMinute: minute,
      ),
    );
  }

  Future<void> requestExactAlarmPermission() async {
    _exactAlarmAllowed =
        await _notifications.requestExactAlarmPermission();

    final current = _settings;

    if (current != null) {
      await _notifications.syncSchedules(current.userId);
    }

    notifyListeners();
  }

  /// Mengirim notifikasi percobaan.
  Future<bool> sendTestNotification() async {
    final granted =
        await _notifications.requestPermission();

    if (!granted) return false;

    await _notifications.showTest();
    return true;
  }

  Future<void> _save(
    NotificationSettings updated,
  ) async {
    if (_isSaving) return;

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _service.saveSettings(updated);

      _settings = updated;

      await _notifications.syncSchedules(
        updated.userId,
      );
    } catch (e) {
      _errorMessage =
          'Gagal menyimpan pengaturan notifikasi: $e';
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clear() {
    _settings = null;
    _errorMessage = null;
    _isLoading = false;
    _isSaving = false;
    notifyListeners();
  }
}
