import 'package:moneynote/models/category.dart';
import 'package:moneynote/services/database_helper.dart';

class CategoryService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Menyiapkan kategori bawaan sekaligus membersihkan duplikat lama.
  Future<void> ensureDefaultCategories(String userId) async {
    final db = await _databaseHelper.database;

    await db.transaction((txn) async {
      // Ambil seluruh kategori aktif milik pengguna.
      final existingCategories = await txn.query(
        'categories',
        where: 'user_id = ? AND is_deleted = 0',
        whereArgs: [userId],
      );

      // Kelompokkan berdasarkan nama dan jenis kategori.
      final grouped = <String, List<Map<String, dynamic>>>{};

      for (final category in existingCategories) {
        final name = (category['name'] as String).trim().toLowerCase();
        final type = category['type'] as String;
        final key = '${name}_$type';

        grouped.putIfAbsent(key, () => []);
        grouped[key]!.add(category);
      }

      // Bersihkan kategori yang sudah terlanjur tersimpan ganda.
      for (final group in grouped.values) {
        if (group.length <= 1) continue;

        int bestId = group.first['id'] as int;
        int bestScore = -1;
        int bestDefault = -1;

        for (final category in group) {
          final categoryId = category['id'] as int;

          // Prioritaskan kategori yang paling banyak dipakai transaksi
          // dan anggaran agar relasi data lama tetap terjaga.
          final transactionResult = await txn.rawQuery(
            '''
            SELECT COUNT(*) AS total
            FROM transactions
            WHERE user_id = ? AND category_id = ?
            ''',
            [userId, categoryId],
          );

          final budgetResult = await txn.rawQuery(
            '''
            SELECT COUNT(*) AS total
            FROM budgets
            WHERE user_id = ? AND category_id = ?
            ''',
            [userId, categoryId],
          );

          final transactionCount =
              transactionResult.first['total'] as int? ?? 0;

          final budgetCount =
              budgetResult.first['total'] as int? ?? 0;

          final score = transactionCount + budgetCount;
          final isDefault = category['is_default'] as int? ?? 0;

          if (score > bestScore ||
              (score == bestScore && isDefault > bestDefault)) {
            bestScore = score;
            bestDefault = isDefault;
            bestId = categoryId;
          }
        }

        // Duplikat dinonaktifkan, bukan dihapus permanen.
        for (final category in group) {
          final categoryId = category['id'] as int;

          if (categoryId == bestId) continue;

          await txn.update(
            'categories',
            {'is_deleted': 1},
            where: 'id = ? AND user_id = ?',
            whereArgs: [categoryId, userId],
          );
        }
      }

      // Periksa kategori aktif setelah proses pembersihan.
      final activeCategories = await txn.query(
        'categories',
        columns: ['name', 'type'],
        where: 'user_id = ? AND is_deleted = 0',
        whereArgs: [userId],
      );

      final existingKeys = activeCategories
          .map(
            (category) =>
                '${(category['name'] as String).trim().toLowerCase()}_${category['type']}',
          )
          .toSet();

      final now = DateTime.now().toIso8601String();

      final defaultCategories = [
        // Kategori pengeluaran.
        {
          'name': 'Makanan',
          'icon': '🍔',
          'type': 'expense',
        },
        {
          'name': 'Transportasi',
          'icon': '🚗',
          'type': 'expense',
        },
        {
          'name': 'Belanja',
          'icon': '🛍️',
          'type': 'expense',
        },
        {
          'name': 'Tagihan',
          'icon': '🧾',
          'type': 'expense',
        },
        {
          'name': 'Kesehatan',
          'icon': '💊',
          'type': 'expense',
        },
        {
          'name': 'Pendidikan',
          'icon': '📚',
          'type': 'expense',
        },
        {
          'name': 'Hiburan',
          'icon': '🎮',
          'type': 'expense',
        },
        {
          'name': 'Rumah',
          'icon': '🏠',
          'type': 'expense',
        },
        {
          'name': 'Lainnya',
          'icon': '📦',
          'type': 'expense',
        },

        // Kategori pemasukan.
        {
          'name': 'Gaji',
          'icon': '💼',
          'type': 'income',
        },
        {
          'name': 'Uang Saku',
          'icon': '💵',
          'type': 'income',
        },
        {
          'name': 'Bonus',
          'icon': '🎁',
          'type': 'income',
        },
        {
          'name': 'Hadiah',
          'icon': '🎉',
          'type': 'income',
        },
        {
          'name': 'Investasi',
          'icon': '📈',
          'type': 'income',
        },
        {
          'name': 'Lainnya',
          'icon': '💰',
          'type': 'income',
        },
      ];

      // Tambahkan hanya kategori yang benar-benar belum tersedia.
      for (final category in defaultCategories) {
        final name = category['name'] as String;
        final type = category['type'] as String;
        final key = '${name.toLowerCase()}_$type';

        if (existingKeys.contains(key)) continue;

        await txn.insert('categories', {
          'user_id': userId,
          'name': name,
          'icon': category['icon'],
          'type': type,
          'is_default': 1,
          'is_deleted': 0,
          'created_at': now,
        });

        existingKeys.add(key);
      }
    });
  }

  // Mengambil seluruh kategori aktif milik pengguna.
  Future<List<Category>> getCategories(
    String userId, {
    String? type,
  }) async {
    final db = await _databaseHelper.database;

    final result = await db.query(
      'categories',
      where: type == null
          ? 'user_id = ? AND is_deleted = 0'
          : 'user_id = ? AND is_deleted = 0 AND type = ?',
      whereArgs: type == null ? [userId] : [userId, type],
      orderBy: 'is_default DESC, name ASC',
    );

    return result.map((map) => Category.fromMap(map)).toList();
  }

  // Menambahkan kategori buatan pengguna.
  Future<int> addCategory(Category category) async {
    final db = await _databaseHelper.database;

    final name = category.name.trim();

    if (name.isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }

    if (category.userId.isEmpty) {
      throw ArgumentError('User ID tidak valid.');
    }

    if (!['income', 'expense'].contains(category.type)) {
      throw ArgumentError('Jenis kategori tidak valid.');
    }

    return db.transaction((txn) async {
      final existing = await txn.query(
        'categories',
        where: '''
          user_id = ?
          AND LOWER(TRIM(name)) = LOWER(TRIM(?))
          AND type = ?
          AND is_deleted = 0
        ''',
        whereArgs: [category.userId, name, category.type],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        throw ArgumentError('Kategori tersebut sudah tersedia.');
      }

      return txn.insert('categories', {
        'user_id': category.userId,
        'name': name,
        'icon': category.icon,
        'type': category.type,
        'is_default': 0,
        'is_deleted': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    });
  }

  // Mengubah kategori buatan pengguna.
  Future<int> updateCategory(Category category) async {
    if (category.id == null) {
      throw ArgumentError('ID kategori tidak valid.');
    }

    final db = await _databaseHelper.database;
    final name = category.name.trim();

    if (name.isEmpty) {
      throw ArgumentError('Nama kategori tidak boleh kosong.');
    }

    if (!['income', 'expense'].contains(category.type)) {
      throw ArgumentError('Jenis kategori tidak valid.');
    }

    return db.transaction((txn) async {
      final duplicate = await txn.query(
        'categories',
        where: '''
          user_id = ?
          AND LOWER(TRIM(name)) = LOWER(TRIM(?))
          AND type = ?
          AND id != ?
          AND is_deleted = 0
        ''',
        whereArgs: [
          category.userId,
          name,
          category.type,
          category.id,
        ],
        limit: 1,
      );

      if (duplicate.isNotEmpty) {
        throw ArgumentError('Nama kategori tersebut sudah digunakan.');
      }

      return txn.update(
        'categories',
        {
          'name': name,
          'icon': category.icon,
          'type': category.type,
        },
        where: '''
          id = ? AND user_id = ? AND is_default = 0 AND is_deleted = 0
        ''',
        whereArgs: [category.id, category.userId],
      );
    });
  }

  // Menghapus kategori secara soft delete.
  Future<int> deleteCategory({
    required int categoryId,
    required String userId,
  }) async {
    final db = await _databaseHelper.database;

    return db.update(
      'categories',
      {'is_deleted': 1},
      where: '''
        id = ? AND user_id = ? AND is_default = 0 AND is_deleted = 0
      ''',
      whereArgs: [categoryId, userId],
    );
  }
}
