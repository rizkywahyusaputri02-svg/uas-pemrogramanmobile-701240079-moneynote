/// Pengaturan notifikasi milik satu akun (disimpan di SQLite).
class NotificationSettings {
  final String userId;

  // Pengingat harian: hanya dikirim jika belum ada pengeluaran hari itu.
  final bool dailyEnabled;
  final int dailyHour;
  final int dailyMinute;

  // Pengingat transaksi: alarm harian terpisah, selalu dikirim.
  final bool transactionEnabled;
  final int transactionHour;
  final int transactionMinute;

  // Peringatan anggaran.
  final bool budget80Enabled;
  final bool budget100Enabled;

  // Tanggal (yyyy-MM-dd) terakhir kali pengingat ditampilkan oleh
  // pemeriksa saat aplikasi terbuka (Chrome / desktop).
  final String? dailyLastFired;
  final String? transactionLastFired;

  const NotificationSettings({
    required this.userId,
    this.dailyEnabled = false,
    this.dailyHour = 20,
    this.dailyMinute = 0,
    this.transactionEnabled = false,
    this.transactionHour = 12,
    this.transactionMinute = 0,
    this.budget80Enabled = true,
    this.budget100Enabled = true,
    this.dailyLastFired,
    this.transactionLastFired,
  });

  factory NotificationSettings.defaults(String userId) {
    return NotificationSettings(userId: userId);
  }

  factory NotificationSettings.fromMap(Map<String, dynamic> map) {
    bool flag(String key, bool fallback) {
      final value = map[key];
      if (value == null) return fallback;
      return (value as num).toInt() == 1;
    }

    int number(String key, int fallback) {
      final value = map[key];
      if (value == null) return fallback;
      return (value as num).toInt();
    }

    return NotificationSettings(
      userId: map['user_id'] as String,
      dailyEnabled: flag('daily_enabled', false),
      dailyHour: number('daily_hour', 20).clamp(0, 23).toInt(),
      dailyMinute: number('daily_minute', 0).clamp(0, 59).toInt(),
      transactionEnabled: flag('transaction_enabled', false),
      transactionHour: number('transaction_hour', 12).clamp(0, 23).toInt(),
      transactionMinute: number('transaction_minute', 0).clamp(0, 59).toInt(),
      budget80Enabled: flag('budget_80_enabled', true),
      budget100Enabled: flag('budget_100_enabled', true),
      dailyLastFired: map['daily_last_fired'] as String?,
      transactionLastFired: map['transaction_last_fired'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'daily_enabled': dailyEnabled ? 1 : 0,
      'daily_hour': dailyHour,
      'daily_minute': dailyMinute,
      'transaction_enabled': transactionEnabled ? 1 : 0,
      'transaction_hour': transactionHour,
      'transaction_minute': transactionMinute,
      'budget_80_enabled': budget80Enabled ? 1 : 0,
      'budget_100_enabled': budget100Enabled ? 1 : 0,
      'daily_last_fired': dailyLastFired,
      'transaction_last_fired': transactionLastFired,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  NotificationSettings copyWith({
    bool? dailyEnabled,
    int? dailyHour,
    int? dailyMinute,
    bool? transactionEnabled,
    int? transactionHour,
    int? transactionMinute,
    bool? budget80Enabled,
    bool? budget100Enabled,
  }) {
    return NotificationSettings(
      userId: userId,
      dailyEnabled: dailyEnabled ?? this.dailyEnabled,
      dailyHour: dailyHour ?? this.dailyHour,
      dailyMinute: dailyMinute ?? this.dailyMinute,
      transactionEnabled: transactionEnabled ?? this.transactionEnabled,
      transactionHour: transactionHour ?? this.transactionHour,
      transactionMinute: transactionMinute ?? this.transactionMinute,
      budget80Enabled: budget80Enabled ?? this.budget80Enabled,
      budget100Enabled: budget100Enabled ?? this.budget100Enabled,
      dailyLastFired: dailyLastFired,
      transactionLastFired: transactionLastFired,
    );
  }

  static String formatTime(int hour, int minute) {
    final h = hour.toString().padLeft(2, '0');
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get dailyTimeLabel => formatTime(dailyHour, dailyMinute);
  String get transactionTimeLabel =>
      formatTime(transactionHour, transactionMinute);
}

/// Format tanggal yyyy-MM-dd yang dipakai untuk pemeriksaan per hari.
String dateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}
