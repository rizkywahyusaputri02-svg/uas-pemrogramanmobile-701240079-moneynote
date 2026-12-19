import 'package:moneynote/models/transaction_model.dart';
import 'package:moneynote/services/database_helper.dart';

class TransactionService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Memvalidasi data transaksi.
  void _validateTransaction(TransactionModel transaction) {
    if (transaction.userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    if (!['income', 'expense'].contains(transaction.type)) {
      throw ArgumentError('Jenis transaksi tidak valid.');
    }

    if (transaction.amount <= 0) {
      throw ArgumentError('Nominal transaksi harus lebih dari nol.');
    }

    if (transaction.categoryName.trim().isEmpty) {
      throw ArgumentError('Kategori transaksi harus dipilih.');
    }

    if (transaction.categoryIcon.trim().isEmpty) {
      throw ArgumentError('Ikon kategori tidak boleh kosong.');
    }

    if (transaction.transactionDate.trim().isEmpty) {
      throw ArgumentError('Tanggal transaksi harus diisi.');
    }
  }

  // Menambahkan transaksi baru.
  Future<int> addTransaction(TransactionModel transaction) async {
    _validateTransaction(transaction);

    final db = await _databaseHelper.database;

    return db.insert(
      'transactions',
      {
        'user_id': transaction.userId,
        'category_id': transaction.categoryId,
        'category_name': transaction.categoryName,
        'category_icon': transaction.categoryIcon,
        'type': transaction.type,
        'amount': transaction.amount,
        'note': transaction.note?.trim(),
        'transaction_date': transaction.transactionDate,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  // Mengambil seluruh transaksi milik pengguna.
  Future<List<TransactionModel>> getTransactions(
    String userId, {
    String? type,
    int? categoryId,
    String? month,
    String? keyword,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak valid.');
    }

    final db = await _databaseHelper.database;

    final conditions = <String>['user_id = ?'];
    final arguments = <Object?>[userId];

    if (type != null) {
      if (!['income', 'expense'].contains(type)) {
        throw ArgumentError('Jenis transaksi tidak valid.');
      }

      conditions.add('type = ?');
      arguments.add(type);
    }

    if (categoryId != null) {
      conditions.add('category_id = ?');
      arguments.add(categoryId);
    }

    if (month != null && month.isNotEmpty) {
      conditions.add("strftime('%Y-%m', transaction_date) = ?");
      arguments.add(month);
    }

    if (keyword != null && keyword.trim().isNotEmpty) {
      conditions.add(
        '(category_name LIKE ? OR note LIKE ?)',
      );

      final searchKeyword = '%${keyword.trim()}%';
      arguments.add(searchKeyword);
      arguments.add(searchKeyword);
    }

    final result = await db.query(
      'transactions',
      where: conditions.join(' AND '),
      whereArgs: arguments,
      orderBy: 'transaction_date DESC, id DESC',
    );

    return result
        .map((map) => TransactionModel.fromMap(map))
        .toList();
  }

  // Mengambil satu transaksi berdasarkan ID dan pemiliknya.
  Future<TransactionModel?> getTransactionById({
    required int transactionId,
    required String userId,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'transactions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [transactionId, userId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return TransactionModel.fromMap(result.first);
  }

  // Memperbarui transaksi.
  Future<int> updateTransaction(
    TransactionModel transaction,
  ) async {
    if (transaction.id == null) {
      throw ArgumentError('ID transaksi tidak valid.');
    }

    _validateTransaction(transaction);

    final db = await _databaseHelper.database;

    return db.update(
      'transactions',
      {
        'category_id': transaction.categoryId,
        'category_name': transaction.categoryName,
        'category_icon': transaction.categoryIcon,
        'type': transaction.type,
        'amount': transaction.amount,
        'note': transaction.note?.trim(),
        'transaction_date': transaction.transactionDate,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [transaction.id, transaction.userId],
    );
  }

  // Menghapus transaksi.
  Future<int> deleteTransaction({
    required int transactionId,
    required String userId,
  }) async {
    final db = await _databaseHelper.database;

    return db.delete(
      'transactions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [transactionId, userId],
    );
  }

  // Menghitung total pemasukan atau pengeluaran.
  Future<int> getTotalByType({
    required String userId,
    required String type,
    String? month,
  }) async {
    if (!['income', 'expense'].contains(type)) {
      throw ArgumentError('Jenis transaksi tidak valid.');
    }

    final db = await _databaseHelper.database;

    String where = 'user_id = ? AND type = ?';
    final whereArgs = <Object?>[userId, type];

    if (month != null && month.isNotEmpty) {
      where += " AND strftime('%Y-%m', transaction_date) = ?";
      whereArgs.add(month);
    }

    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE $where
      ''',
      whereArgs,
    );

    return (result.first['total'] as num).toInt();
  }

  // Mengambil kumpulan tanggal (yyyy-MM-dd) yang sudah memiliki pengeluaran
  // pada rentang [fromDate, toDate]. Dipakai untuk pengingat harian.
  Future<Set<String>> getExpenseDates({
    required String userId,
    required String fromDate,
    required String toDate,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT DISTINCT substr(transaction_date, 1, 10) AS day
      FROM transactions
      WHERE user_id = ?
        AND type = 'expense'
        AND substr(transaction_date, 1, 10) BETWEEN ? AND ?
      ''',
      [userId, fromDate, toDate],
    );

    return result.map((row) => row['day'] as String).toSet();
  }

  // Menghitung jumlah seluruh transaksi pengguna.
  Future<int> getTransactionCount(String userId) async {
    final db = await _databaseHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) AS total
      FROM transactions
      WHERE user_id = ?
      ''',
      [userId],
    );

    return (result.first['total'] as num).toInt();
  }
}
