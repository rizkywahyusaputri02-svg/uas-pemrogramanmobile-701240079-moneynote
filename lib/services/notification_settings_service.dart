import 'package:sqflite/sqflite.dart';

import 'package:moneynote/models/notification_settings.dart';
import 'package:moneynote/services/database_helper.dart';

/// Membaca dan menyimpan pengaturan notifikasi per akun di SQLite.
class NotificationSettingsService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  /// Mengambil pengaturan akun. Jika belum ada, dibuat dari nilai bawaan.
  Future<NotificationSettings> getSettings(String userId) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'notification_settings',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isNotEmpty) {
      return NotificationSettings.fromMap(result.first);
    }

    final defaults = NotificationSettings.defaults(userId);

    await db.insert(
      'notification_settings',
      defaults.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );

    return defaults;
  }

  Future<void> saveSettings(NotificationSettings settings) async {
    final db = await _databaseHelper.database;

    final map = settings.toMap();
    // Tanggal "terakhir ditampilkan" dikelola terpisah oleh markFired().
    map.remove('daily_last_fired');
    map.remove('transaction_last_fired');

    final updated = await db.update(
      'notification_settings',
      map,
      where: 'user_id = ?',
      whereArgs: [settings.userId],
    );

    if (updated == 0) {
      await db.insert(
        'notification_settings',
        settings.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Mencatat bahwa pengingat sudah ditampilkan pada [date].
  Future<void> markFired({
    required String userId,
    required bool daily,
    required String date,
  }) async {
    final db = await _databaseHelper.database;

    await db.update(
      'notification_settings',
      {daily ? 'daily_last_fired' : 'transaction_last_fired': date},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }
}
