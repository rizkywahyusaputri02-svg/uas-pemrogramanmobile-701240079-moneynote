import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._privateConstructor();

  static final DatabaseHelper instance =
      DatabaseHelper._privateConstructor();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'moneynote.db');

    return openDatabase(
      path,
      version: 7,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL COLLATE NOCASE UNIQUE,
        password_hash TEXT NOT NULL,
        password_salt TEXT NOT NULL,
        recovery_pin_hash TEXT NOT NULL,
        recovery_pin_salt TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_sessions (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        user_id TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profiles (
        user_id TEXT PRIMARY KEY,
        display_name TEXT,
        avatar_key TEXT NOT NULL DEFAULT 'cat',
        opening_balance INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        type TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        category_id INTEGER,
        category_name TEXT NOT NULL,
        category_icon TEXT NOT NULL,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        note TEXT,
        transaction_date TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        amount INTEGER NOT NULL,
        month TEXT NOT NULL,
        created_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        UNIQUE(user_id, category_id, month)
      )
    ''');

    await _createIndexes(db);
    await _ensureNotificationTables(db);
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE users (
          id TEXT PRIMARY KEY,
          name TEXT NOT NULL,
          email TEXT NOT NULL COLLATE NOCASE UNIQUE,
          password_hash TEXT NOT NULL,
          password_salt TEXT NOT NULL,
          created_at TEXT NOT NULL
        )
      ''');

      await db.execute('''
        CREATE TABLE app_sessions (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          user_id TEXT NOT NULL
        )
      ''');
    }

    if (oldVersion < 3) {
      await db.execute('''
        ALTER TABLE users
        ADD COLUMN recovery_pin_hash TEXT
      ''');

      await db.execute('''
        ALTER TABLE users
        ADD COLUMN recovery_pin_salt TEXT
      ''');
    }

    if (oldVersion < 4) {
      await db.execute('''
        ALTER TABLE user_profiles
        ADD COLUMN opening_balance INTEGER NOT NULL DEFAULT 0
      ''');
    }

    if (oldVersion < 5) {
      await db.execute('''
        ALTER TABLE budgets
        ADD COLUMN note TEXT NOT NULL DEFAULT ''
      ''');
    }

    // Versi 6 dan 7: tabel notifikasi. Dibuat dengan IF NOT EXISTS dan kolom
    // yang kurang ditambahkan satu per satu, sehingga data dan pengaturan
    // yang sudah tersimpan tidak pernah dihapus atau ditimpa.
    if (oldVersion < 7) {
      await _ensureNotificationTables(db);
    }

    await _createIndexes(db);
  }

  Future<void> _ensureNotificationTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS notification_settings (
        user_id TEXT PRIMARY KEY,
        daily_enabled INTEGER NOT NULL DEFAULT 0,
        daily_hour INTEGER NOT NULL DEFAULT 20,
        daily_minute INTEGER NOT NULL DEFAULT 0,
        transaction_enabled INTEGER NOT NULL DEFAULT 0,
        transaction_hour INTEGER NOT NULL DEFAULT 12,
        transaction_minute INTEGER NOT NULL DEFAULT 0,
        budget_80_enabled INTEGER NOT NULL DEFAULT 1,
        budget_100_enabled INTEGER NOT NULL DEFAULT 1,
        daily_last_fired TEXT,
        transaction_last_fired TEXT,
        updated_at TEXT NOT NULL DEFAULT ''
      )
    ''');

    // Jika tabel sudah ada dari versi sebelumnya, lengkapi kolom yang kurang.
    await _addMissingColumns(db, 'notification_settings', {
      'daily_enabled': 'INTEGER NOT NULL DEFAULT 0',
      'daily_hour': 'INTEGER NOT NULL DEFAULT 20',
      'daily_minute': 'INTEGER NOT NULL DEFAULT 0',
      'transaction_enabled': 'INTEGER NOT NULL DEFAULT 0',
      'transaction_hour': 'INTEGER NOT NULL DEFAULT 12',
      'transaction_minute': 'INTEGER NOT NULL DEFAULT 0',
      'budget_80_enabled': 'INTEGER NOT NULL DEFAULT 1',
      'budget_100_enabled': 'INTEGER NOT NULL DEFAULT 1',
      'daily_last_fired': 'TEXT',
      'transaction_last_fired': 'TEXT',
      'updated_at': "TEXT NOT NULL DEFAULT ''",
    });

    // Catatan notifikasi anggaran: satu baris per anggaran dan tingkat
    // (80 atau 100). Dipakai agar notifikasi tidak muncul berulang kali.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS budget_notification_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT NOT NULL,
        budget_id INTEGER NOT NULL,
        month TEXT NOT NULL DEFAULT '',
        level INTEGER NOT NULL,
        created_at TEXT NOT NULL DEFAULT '',
        UNIQUE(user_id, budget_id, level)
      )
    ''');

    await _addMissingColumns(db, 'budget_notification_log', {
      'month': "TEXT NOT NULL DEFAULT ''",
      'created_at': "TEXT NOT NULL DEFAULT ''",
    });
  }

  Future<void> _addMissingColumns(
    Database db,
    String table,
    Map<String, String> columns,
  ) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    final existing = info.map((row) => row['name'] as String).toSet();

    for (final entry in columns.entries) {
      if (!existing.contains(entry.key)) {
        await db.execute(
          'ALTER TABLE $table ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_categories_user
      ON categories(user_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_user
      ON transactions(user_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_date
      ON transactions(user_id, transaction_date)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_budgets_user
      ON budgets(user_id, month)
    ''');
  }

  Future<Map<String, dynamic>?> getUserProfile(
    String userId,
  ) async {
    final db = await database;

    final result = await db.query(
      'user_profiles',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first;
  }

  Future<void> saveDisplayName(
    String userId,
    String displayName,
  ) async {
    final db = await database;
    final existingProfile = await getUserProfile(userId);

    if (existingProfile == null) {
      await db.insert('user_profiles', {
        'user_id': userId,
        'display_name': displayName,
        'avatar_key': 'cat',
        'opening_balance': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      await db.update(
        'user_profiles',
        {'display_name': displayName},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    }
  }

  Future<void> saveUserAvatar(
    String userId,
    String avatarKey,
  ) async {
    final db = await database;
    final existingProfile = await getUserProfile(userId);

    if (existingProfile == null) {
      await db.insert('user_profiles', {
        'user_id': userId,
        'avatar_key': avatarKey,
        'opening_balance': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      await db.update(
        'user_profiles',
        {'avatar_key': avatarKey},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    }
  }

  Future<void> saveOpeningBalance(
    String userId,
    int amount,
  ) async {
    final db = await database;
    final existingProfile = await getUserProfile(userId);

    if (existingProfile == null) {
      await db.insert('user_profiles', {
        'user_id': userId,
        'avatar_key': 'cat',
        'opening_balance': amount,
        'created_at': DateTime.now().toIso8601String(),
      });
    } else {
      await db.update(
        'user_profiles',
        {'opening_balance': amount},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    }
  }

  Future<void> saveSession(String userId) async {
    final db = await database;

    await db.insert(
      'app_sessions',
      {
        'id': 1,
        'user_id': userId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getSessionUserId() async {
    final db = await database;

    final result = await db.query(
      'app_sessions',
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return result.first['user_id'] as String?;
  }

  Future<void> clearSession() async {
    final db = await database;

    await db.delete(
      'app_sessions',
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
