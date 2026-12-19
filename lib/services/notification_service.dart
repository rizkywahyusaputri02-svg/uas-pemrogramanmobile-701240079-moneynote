import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:moneynote/models/notification_settings.dart';
import 'package:moneynote/services/notification_settings_service.dart';
import 'package:moneynote/services/transaction_service.dart';

class InAppAlert {
  final String title;
  final String body;

  const InAppAlert(this.title, this.body);
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const int _dailyBaseId = 1000;
  static const int _dailyIdRangeEnd = 1999;
  static const int _transactionReminderId = 2001;
  static const int _budgetBaseId = 100000;

  static const int _windowDays = 14;

  static const String _reminderChannelId = 'moneynote_reminders';
  static const String _reminderChannelName = 'Pengingat';
  static const String _budgetChannelId = 'moneynote_budget';
  static const String _budgetChannelName = 'Peringatan anggaran';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  final NotificationSettingsService _settingsService =
      NotificationSettingsService();

  final TransactionService _transactionService = TransactionService();

  final StreamController<InAppAlert> _inAppController =
      StreamController<InAppAlert>.broadcast();

  bool _initialized = false;
  bool _initializing = false;

  Completer<void>? _initCompleter;

  Timer? _ticker;
  String? _tickerUserId;
  bool _tickerBusy = false;

  Stream<InAppAlert> get inAppAlerts => _inAppController.stream;

  bool get supportsBackgroundScheduling {
    if (kIsWeb) return false;

    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // ---------------------------------------------------------------------------
  // INISIALISASI
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    if (_initialized) return;

    // Mencegah inisialisasi berjalan bersamaan.
    if (_initializing && _initCompleter != null) {
      await _initCompleter!.future;
      return;
    }

    _initializing = true;
    _initCompleter = Completer<void>();

    try {
      if (supportsBackgroundScheduling) {
        tzdata.initializeTimeZones();

        try {
          final info = await FlutterTimezone.getLocalTimezone();
          tz.setLocalLocation(tz.getLocation(info.identifier));
        } catch (e) {
          debugPrint('Zona waktu perangkat tidak terbaca: $e');
        }
      }

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );

      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const linuxSettings = LinuxInitializationSettings(
        defaultActionName: 'Buka MoneyNote',
      );

      const windowsSettings = WindowsInitializationSettings(
        appName: 'MoneyNote',
        appUserModelId: 'MoneyNote.App',
        guid: '7f3b2c1e-4a5d-4e8f-9b6a-1c2d3e4f5a6b',
      );

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
          macOS: darwinSettings,
          linux: linuxSettings,
          windows: windowsSettings,
          web: WebInitializationSettings(),
        ),
      );

      _initialized = true;
      debugPrint('NotificationService berhasil diinisialisasi.');
    } catch (e) {
      debugPrint('Gagal menyiapkan notifikasi: $e');
      _initialized = false;
    } finally {
      _initializing = false;

      if (!(_initCompleter?.isCompleted ?? true)) {
        _initCompleter!.complete();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // IZIN NOTIFIKASI
  // ---------------------------------------------------------------------------

  Future<bool> requestPermission() async {
    try {
      // Pastikan plugin siap sebelum meminta izin.
      await init();

      if (!_initialized) {
        debugPrint('Plugin notifikasi belum berhasil diinisialisasi.');
        return false;
      }

      if (kIsWeb) {
        final web = _plugin.resolvePlatformSpecificImplementation<
            WebFlutterLocalNotificationsPlugin>();

        if (web == null) {
          debugPrint('Plugin notifikasi web tidak tersedia.');
          return false;
        }

        if (web.permissionStatus == WebNotificationPermission.granted) {
          return true;
        }

        if (web.permissionStatus == WebNotificationPermission.denied) {
          debugPrint(
            'Izin notifikasi Chrome ditolak. Periksa izin situs di browser.',
          );
          return false;
        }

        final granted = await web.requestNotificationsPermission();

        return granted == true ||
            web.permissionStatus == WebNotificationPermission.granted;
      }

      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final android = _plugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

          final granted =
              await android?.requestNotificationsPermission();

          return granted ?? false;

        case TargetPlatform.iOS:
          final ios = _plugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();

          final granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );

          return granted ?? false;

        case TargetPlatform.macOS:
          final mac = _plugin.resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>();

          final granted = await mac?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          );

          return granted ?? false;

        default:
          return true;
      }
    } catch (e) {
      debugPrint('Gagal meminta izin notifikasi: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // IZIN ALARM ANDROID
  // ---------------------------------------------------------------------------

  Future<bool> canScheduleExactAlarms() async {
    if (!_isAndroid) return true;

    await init();

    if (!_initialized) return false;

    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      return await android?.canScheduleExactNotifications() ?? false;
    } catch (e) {
      debugPrint('Gagal memeriksa izin alarm: $e');
      return false;
    }
  }

  Future<bool> requestExactAlarmPermission() async {
    if (!_isAndroid) return true;

    await init();

    if (!_initialized) return false;

    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

      await android?.requestExactAlarmsPermission();

      return await canScheduleExactAlarms();
    } catch (e) {
      debugPrint('Gagal meminta izin alarm: $e');
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // SINKRONISASI JADWAL
  // ---------------------------------------------------------------------------

  Future<void> start(String userId) async {
    await init();

    if (!_initialized) return;

    await syncSchedules(userId);
  }

  Future<void> syncSchedules(String userId) async {
    try {
      await init();

      if (!_initialized) return;

      if (supportsBackgroundScheduling) {
        final settings = await _settingsService.getSettings(userId);
        await _syncOsSchedules(settings);
      } else {
        // Chrome dan desktop menggunakan pemeriksaan berkala.
        _ensureTicker(userId);
      }
    } catch (e) {
      debugPrint('Gagal menyinkronkan jadwal notifikasi: $e');
    }
  }

  Future<void> _syncOsSchedules(NotificationSettings settings) async {
    await _cancelScheduledReminders();

    final mode = await _scheduleMode();
    final now = tz.TZDateTime.now(tz.local);

    // PENGINGAT HARIAN
    if (settings.dailyEnabled) {
      final lastDay = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + _windowDays - 1,
      );

      final daysWithExpense = await _transactionService.getExpenseDates(
        userId: settings.userId,
        fromDate: dateKey(now),
        toDate: dateKey(lastDay),
      );

      for (var i = 0; i < _windowDays; i++) {
        final when = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + i,
          settings.dailyHour,
          settings.dailyMinute,
        );

        if (!when.isAfter(now)) continue;

        if (daysWithExpense.contains(dateKey(when))) continue;

        await _plugin.zonedSchedule(
          id: _dailyBaseId + i,
          title: 'Jangan lupa catat pengeluaranmu',
          body: 'Kamu belum mencatat pengeluaran hari ini. Catat sekarang, yuk!',
          scheduledDate: when,
          notificationDetails: _details(
            _reminderChannelId,
            _reminderChannelName,
            'Pengingat mencatat pengeluaran',
          ),
          androidScheduleMode: mode,
          payload: 'daily',
        );
      }
    }

    // PENGINGAT TRANSAKSI
    if (settings.transactionEnabled) {
      var when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        settings.transactionHour,
        settings.transactionMinute,
      );

      if (!when.isAfter(now)) {
        when = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + 1,
          settings.transactionHour,
          settings.transactionMinute,
        );
      }

      await _plugin.zonedSchedule(
        id: _transactionReminderId,
        title: 'Pengingat transaksi',
        body: 'Sudah mencatat transaksi hari ini? Perbarui catatan keuanganmu.',
        scheduledDate: when,
        notificationDetails: _details(
          _reminderChannelId,
          _reminderChannelName,
          'Pengingat mencatat pengeluaran',
        ),
        androidScheduleMode: mode,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'transaction',
      );
    }
  }

  Future<AndroidScheduleMode> _scheduleMode() async {
    if (!_isAndroid) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }

    final exactAllowed = await canScheduleExactAlarms();

    return exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _cancelScheduledReminders() async {
    final pending = await _plugin.pendingNotificationRequests();

    for (final request in pending) {
      final id = request.id;

      final isDaily = id >= _dailyBaseId && id <= _dailyIdRangeEnd;

      if (isDaily || id == _transactionReminderId) {
        await _plugin.cancel(id: id);
      }
    }
  }

  Future<void> cancelAll() async {
    stopTicker();

    if (!_initialized) return;

    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('Gagal membatalkan notifikasi: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // PEMERIKSA BERKALA CHROME / DESKTOP
  // ---------------------------------------------------------------------------

  void _ensureTicker(String userId) {
    if (_ticker != null && _tickerUserId == userId) return;

    stopTicker();

    _tickerUserId = userId;

    // Pemeriksaan setiap 20 detik selama aplikasi terbuka.
    _ticker = Timer.periodic(
      const Duration(seconds: 20),
      (_) {
        _tick();
      },
    );

    // Langsung periksa ketika pemeriksa mulai.
    _tick();
  }

  void stopTicker() {
    _ticker?.cancel();
    _ticker = null;
    _tickerUserId = null;
  }

  Future<void> _tick() async {
    final userId = _tickerUserId;

    if (userId == null || _tickerBusy) return;

    _tickerBusy = true;

    try {
      final settings = await _settingsService.getSettings(userId);

      final now = DateTime.now();
      final today = dateKey(now);

      bool due(int hour, int minute) {
        final at = DateTime(
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );

        final diff = now.difference(at);

        return !diff.isNegative &&
            diff < const Duration(hours: 1);
      }

      // PENGINGAT HARIAN
      if (settings.dailyEnabled &&
          settings.dailyLastFired != today &&
          due(settings.dailyHour, settings.dailyMinute)) {
        final days = await _transactionService.getExpenseDates(
          userId: userId,
          fromDate: today,
          toDate: today,
        );

        await _settingsService.markFired(
          userId: userId,
          daily: true,
          date: today,
        );

        if (!days.contains(today)) {
          await _show(
            id: _dailyBaseId,
            title: 'Jangan lupa catat pengeluaranmu',
            body: 'Kamu belum mencatat pengeluaran hari ini. Catat sekarang, yuk!',
            channelId: _reminderChannelId,
            channelName: _reminderChannelName,
            channelDescription: 'Pengingat mencatat pengeluaran',
            payload: 'daily',
          );
        }
      }

      // PENGINGAT TRANSAKSI
      if (settings.transactionEnabled &&
          settings.transactionLastFired != today &&
          due(
            settings.transactionHour,
            settings.transactionMinute,
          )) {
        await _settingsService.markFired(
          userId: userId,
          daily: false,
          date: today,
        );

        await _show(
          id: _transactionReminderId,
          title: 'Pengingat transaksi',
          body: 'Sudah mencatat transaksi hari ini? Perbarui catatan keuanganmu.',
          channelId: _reminderChannelId,
          channelName: _reminderChannelName,
          channelDescription: 'Pengingat mencatat pengeluaran',
          payload: 'transaction',
        );
      }
    } catch (e) {
      debugPrint('Pemeriksaan pengingat gagal: $e');
    } finally {
      _tickerBusy = false;
    }
  }

  // ---------------------------------------------------------------------------
  // NOTIFIKASI ANGGARAN
  // ---------------------------------------------------------------------------

  Future<void> showBudgetAlert({
    required int budgetId,
    required int level,
    required String title,
    required String body,
  }) async {
    await init();

    await _show(
      id: _budgetBaseId +
          (budgetId % 100000) * 10 +
          (level >= 100 ? 2 : 1),
      title: title,
      body: body,
      channelId: _budgetChannelId,
      channelName: _budgetChannelName,
      channelDescription:
          'Peringatan saat anggaran hampir atau sudah habis',
      payload: 'budget',
    );
  }

  // ---------------------------------------------------------------------------
  // NOTIFIKASI PERCOBAAN
  // ---------------------------------------------------------------------------

  Future<void> showTest() async {
    await init();

    await _show(
      id: 9999,
      title: 'Notifikasi MoneyNote aktif',
      body: 'Jika kamu melihat ini, notifikasi berfungsi di perangkat ini.',
      channelId: _reminderChannelId,
      channelName: _reminderChannelName,
      channelDescription: 'Pengingat mencatat pengeluaran',
      payload: 'test',
    );
  }

  // ---------------------------------------------------------------------------
  // MENAMPILKAN NOTIFIKASI
  // ---------------------------------------------------------------------------

  Future<void> _show({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required String channelDescription,
    String? payload,
  }) async {
    await init();

    if (_initialized) {
      try {
        await _plugin.show(
          id: id,
          title: title,
          body: body,
          notificationDetails: _details(
            channelId,
            channelName,
            channelDescription,
          ),
          payload: payload,
        );

        return;
      } catch (e) {
        debugPrint(
          'Notifikasi sistem gagal, memakai pesan dalam aplikasi: $e',
        );
      }
    }

    if (!_inAppController.isClosed) {
      _inAppController.add(
        InAppAlert(title, body),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // DETAIL NOTIFIKASI
  // ---------------------------------------------------------------------------

  NotificationDetails _details(
    String channelId,
    String channelName,
    String channelDescription,
  ) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );
  }
}
