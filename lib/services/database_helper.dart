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

    return await openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // Membuat seluruh tabel database baru.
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
        UNIQUE(user_id, category_id, month)
      )
    ''');

    await _createIndexes(db);
  }

  // Migrasi database versi lama.
  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Migrasi versi 1 ke versi 2.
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

    // Migrasi versi 2 ke versi 3.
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
  }

  // Membuat index untuk mempercepat pencarian.
  Future<void> _createIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX idx_categories_user
      ON categories(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_user
      ON transactions(user_id)
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_date
      ON transactions(user_id, transaction_date)
    ''');

    await db.execute('''
      CREATE INDEX idx_budgets_user
      ON budgets(user_id, month)
    ''');
  }

  // Mengambil profil pengguna.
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

  // Menyimpan atau memperbarui avatar.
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

  // Menyimpan sesi login.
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

  // Mengambil ID pengguna yang sedang login.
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

  // Menghapus sesi ketika logout.
  Future<void> clearSession() async {
    final db = await database;

    await db.delete(
      'app_sessions',
      where: 'id = ?',
      whereArgs: [1],
    );
  }

  // Menutup koneksi database.
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}
