import 'package:moneynote/models/category.dart';
import 'package:moneynote/services/database_helper.dart';

class CategoryService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // Menyiapkan kategori bawaan untuk pengguna.
  Future<void> ensureDefaultCategories(String userId) async {
    final db = await _databaseHelper.database;

    final existingCategories = await db.query(
      'categories',
      columns: ['name', 'type'],
      where: 'user_id = ? AND is_default = 1',
      whereArgs: [userId],
    );

    final existingKeys = existingCategories
        .map((category) => '${category['name']}_${category['type']}')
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

    final batch = db.batch();

    for (final category in defaultCategories) {
      final key = '${category['name']}_${category['type']}';

      if (existingKeys.contains(key)) continue;

      batch.insert('categories', {
        'user_id': userId,
        'name': category['name'],
        'icon': category['icon'],
        'type': category['type'],
        'is_default': 1,
        'is_deleted': 0,
        'created_at': now,
      });
    }

    await batch.commit(noResult: true);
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

    final existing = await db.query(
      'categories',
      where: '''
        user_id = ? AND name = ? AND type = ? AND is_deleted = 0
      ''',
      whereArgs: [category.userId, name, category.type],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw ArgumentError('Kategori tersebut sudah tersedia.');
    }

    return db.insert(
      'categories',
      {
        'user_id': category.userId,
        'name': name,
        'icon': category.icon,
        'type': category.type,
        'is_default': 0,
        'is_deleted': 0,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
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

    return db.update(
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
