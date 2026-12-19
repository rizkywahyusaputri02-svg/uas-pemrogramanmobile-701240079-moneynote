import 'package:moneynote/models/budget.dart';
import 'package:moneynote/services/database_helper.dart';

class BudgetService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Menambahkan anggaran baru.
  Future<int> addBudget(Budget budget) async {
    _validateBudget(budget);

    final db = await _databaseHelper.database;

    return db.insert(
      'budgets',
      {
        'user_id': budget.userId,
        'category_id': budget.categoryId,
        'category_name': budget.categoryName,
        'amount': budget.amount,
        'month': budget.month,
        'created_at': DateTime.now().toIso8601String(),
        'note': budget.note,
      },
    );
  }

  // Memvalidasi data anggaran.
  void _validateBudget(Budget budget) {
    if (budget.userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    if (budget.categoryId <= 0) {
      throw ArgumentError('Kategori anggaran tidak valid.');
    }

    if (budget.categoryName.trim().isEmpty) {
      throw ArgumentError('Nama kategori harus diisi.');
    }

    if (budget.amount <= 0) {
      throw ArgumentError('Nominal anggaran harus lebih dari nol.');
    }

    if (!RegExp(r'^\d{4}-\d{2}$').hasMatch(budget.month)) {
      throw ArgumentError('Format bulan harus YYYY-MM.');
    }
  }

  // Mengambil anggaran berdasarkan pengguna dan bulan.
  Future<List<Budget>> getBudgets({
    required String userId,
    required String month,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'budgets',
      where: 'user_id = ? AND month = ?',
      whereArgs: [userId, month],
      orderBy: 'category_name ASC',
    );

    return result.map((map) => Budget.fromMap(map)).toList();
  }

  // Mengambil satu anggaran berdasarkan ID.
  Future<Budget?> getBudgetById({
    required int budgetId,
    required String userId,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'budgets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [budgetId, userId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return Budget.fromMap(result.first);
  }

  // Memperbarui anggaran.
  Future<int> updateBudget(Budget budget) async {
    if (budget.id == null) {
      throw ArgumentError('ID anggaran tidak valid.');
    }

    _validateBudget(budget);

    final db = await _databaseHelper.database;

    return db.update(
      'budgets',
      {
        'category_id': budget.categoryId,
        'category_name': budget.categoryName,
        'amount': budget.amount,
        'month': budget.month,
        'note': budget.note,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [budget.id, budget.userId],
    );
  }

  // Menghapus anggaran.
  Future<int> deleteBudget({
    required int budgetId,
    required String userId,
  }) async {
    final db = await _databaseHelper.database;

    return db.delete(
      'budgets',
      where: 'id = ? AND user_id = ?',
      whereArgs: [budgetId, userId],
    );
  }

  // Menghitung total pengeluaran untuk kategori dan bulan tertentu.
  Future<int> getSpentAmount({
    required String userId,
    required int categoryId,
    required String month,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE user_id = ?
        AND category_id = ?
        AND type = 'expense'
        AND strftime('%Y-%m', transaction_date) = ?
      ''',
      [userId, categoryId, month],
    );

    return (result.first['total'] as num).toInt();
  }

  // Menghitung persentase penggunaan anggaran.
  Future<double> getUsagePercentage(Budget budget) async {
    final spent = await getSpentAmount(
      userId: budget.userId,
      categoryId: budget.categoryId,
      month: budget.month,
    );

    if (budget.amount <= 0) return 0;

    return spent / budget.amount;
  }

  // Memeriksa apakah anggaran sudah mencapai 80%.
  Future<bool> isBudgetWarning(Budget budget) async {
    final percentage = await getUsagePercentage(budget);

    return percentage >= 0.8 && percentage <= 1.0;
  }

  // Memeriksa apakah pengeluaran sudah melebihi anggaran.
  Future<bool> isOverBudget(Budget budget) async {
    final spent = await getSpentAmount(
      userId: budget.userId,
      categoryId: budget.categoryId,
      month: budget.month,
    );

    return spent > budget.amount;
  }

  // Menghitung sisa anggaran.
  Future<int> getRemainingBudget(Budget budget) async {
    final spent = await getSpentAmount(
      userId: budget.userId,
      categoryId: budget.categoryId,
      month: budget.month,
    );

    return budget.amount - spent;
  }
}
