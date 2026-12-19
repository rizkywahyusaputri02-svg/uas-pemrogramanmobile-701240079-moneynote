import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import 'package:moneynote/models/budget.dart';
import 'package:moneynote/services/budget_service.dart';
import 'package:moneynote/services/database_helper.dart';
import 'package:moneynote/services/notification_service.dart';
import 'package:moneynote/services/notification_settings_service.dart';

/// Memeriksa anggaran setelah transaksi atau anggaran berubah, lalu
/// mengirim notifikasi 80% / 100% satu kali untuk setiap kondisi.
///
/// Setiap kondisi dicatat di tabel budget_notification_log. Selama kondisi
/// itu masih berlaku, notifikasinya tidak dikirim lagi. Jika pengeluaran
/// turun di bawah ambang (misalnya transaksi dihapus) catatannya dihapus,
/// sehingga bila ambang tercapai lagi notifikasi boleh muncul kembali.
class BudgetAlertService {
  BudgetAlertService._();

  static final BudgetAlertService instance = BudgetAlertService._();

  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final BudgetService _budgetService = BudgetService();
  final NotificationSettingsService _settingsService =
      NotificationSettingsService();

  // Evaluasi dijalankan satu per satu agar dua transaksi yang disimpan
  // hampir bersamaan tidak memicu notifikasi ganda.
  Future<void> _queue = Future<void>.value();

  /// Memeriksa semua anggaran untuk kategori dan bulan tertentu.
  Future<void> evaluate({
    required String userId,
    required int? categoryId,
    required String month,
  }) {
    if (categoryId == null) return Future<void>.value();

    final run = _queue.then((_) async {
      try {
        await _evaluate(userId, categoryId, month);
      } catch (e) {
        debugPrint('Pemeriksaan anggaran gagal: $e');
      }
    });

    _queue = run;
    return run;
  }

  /// Menghapus catatan notifikasi suatu anggaran, misalnya setelah nominal
  /// anggaran diubah atau anggaran dihapus.
  Future<void> clearLog({
    required String userId,
    required int budgetId,
  }) async {
    try {
      final db = await _databaseHelper.database;

      await db.delete(
        'budget_notification_log',
        where: 'user_id = ? AND budget_id = ?',
        whereArgs: [userId, budgetId],
      );
    } catch (e) {
      debugPrint('Gagal menghapus catatan notifikasi anggaran: $e');
    }
  }

  /// Mengambil bulan (yyyy-MM) dari teks tanggal transaksi.
  static String? monthOf(String transactionDate) {
    if (transactionDate.length < 7) return null;

    final month = transactionDate.substring(0, 7);
    return RegExp(r'^\d{4}-\d{2}$').hasMatch(month) ? month : null;
  }

  Future<void> _evaluate(
    String userId,
    int categoryId,
    String month,
  ) async {
    final db = await _databaseHelper.database;

    final rows = await db.query(
      'budgets',
      where: 'user_id = ? AND category_id = ? AND month = ?',
      whereArgs: [userId, categoryId, month],
    );

    if (rows.isEmpty) return;

    final settings = await _settingsService.getSettings(userId);

    for (final row in rows) {
      final budget = Budget.fromMap(row);
      final budgetId = budget.id;

      if (budgetId == null || budget.amount <= 0) continue;

      final spent = await _budgetService.getSpentAmount(
        userId: userId,
        categoryId: budget.categoryId,
        month: budget.month,
      );

      final reached80 = spent * 100 >= budget.amount * 80;
      final over = spent > budget.amount;

      final logged = await _loggedLevels(userId, budgetId);

      // Kondisi sudah tidak berlaku lagi: hapus catatan.
      if (!over && logged.contains(100)) {
        await _removeLevel(userId, budgetId, 100);
        logged.remove(100);
      }

      if (!reached80 && logged.contains(80)) {
        await _removeLevel(userId, budgetId, 80);
        logged.remove(80);
      }

      if (over) {
        if (!logged.contains(100)) {
          await _addLevel(userId, budgetId, budget.month, 100);

          if (settings.budget100Enabled) {
            await NotificationService.instance.showBudgetAlert(
              budgetId: budgetId,
              level: 100,
              title: 'Anggaran ${budget.categoryName} terlampaui',
              body: _body(budget, spent, over: true),
            );
          }
        }

        // Melonjak langsung melewati 100%: tingkat 80% dianggap sudah
        // terlewati dan tidak diberitahukan terpisah.
        if (!logged.contains(80)) {
          await _addLevel(userId, budgetId, budget.month, 80);
        }
      } else if (reached80 && !logged.contains(80)) {
        await _addLevel(userId, budgetId, budget.month, 80);

        if (settings.budget80Enabled) {
          await NotificationService.instance.showBudgetAlert(
            budgetId: budgetId,
            level: 80,
            title: 'Anggaran ${budget.categoryName} hampir habis',
            body: _body(budget, spent, over: false),
          );
        }
      }
    }
  }

  Future<Set<int>> _loggedLevels(String userId, int budgetId) async {
    final db = await _databaseHelper.database;

    final rows = await db.query(
      'budget_notification_log',
      columns: ['level'],
      where: 'user_id = ? AND budget_id = ?',
      whereArgs: [userId, budgetId],
    );

    return rows.map((row) => (row['level'] as num).toInt()).toSet();
  }

  Future<void> _addLevel(
    String userId,
    int budgetId,
    String month,
    int level,
  ) async {
    final db = await _databaseHelper.database;

    await db.rawInsert(
      '''
      INSERT OR IGNORE INTO budget_notification_log
        (user_id, budget_id, month, level, created_at)
      VALUES (?, ?, ?, ?, ?)
      ''',
      [userId, budgetId, month, level, DateTime.now().toIso8601String()],
    );
  }

  Future<void> _removeLevel(String userId, int budgetId, int level) async {
    final db = await _databaseHelper.database;

    await db.delete(
      'budget_notification_log',
      where: 'user_id = ? AND budget_id = ? AND level = ?',
      whereArgs: [userId, budgetId, level],
    );
  }

  String _body(Budget budget, int spent, {required bool over}) {
    final rupiah = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp',
      decimalDigits: 0,
    );

    final percent = (spent * 100 / budget.amount).floor();
    final monthLabel = _monthLabel(budget.month);

    if (over) {
      return 'Pengeluaran $monthLabel sudah $percent% '
          '(${rupiah.format(spent)} dari ${rupiah.format(budget.amount)}).';
    }

    return 'Pengeluaran $monthLabel sudah mencapai $percent% '
        '(${rupiah.format(spent)} dari ${rupiah.format(budget.amount)}).';
  }

  String _monthLabel(String month) {
    try {
      final parts = month.split('-');
      final date = DateTime(int.parse(parts[0]), int.parse(parts[1]));
      return DateFormat('MMMM yyyy', 'id_ID').format(date);
    } catch (_) {
      return month;
    }
  }
}
