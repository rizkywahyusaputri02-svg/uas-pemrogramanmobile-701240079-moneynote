import 'package:bcrypt/bcrypt.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';

import 'database_helper.dart';

class AuthService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;
  final Uuid _uuid = const Uuid();

  // Registrasi akun baru.
  Future<String> register({
    required String name,
    required String email,
    required String password,
    required String recoveryPin,
  }) async {
    final db = await _databaseHelper.database;

    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.isEmpty) {
      throw Exception('Nama tidak boleh kosong.');
    }

    if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$')
        .hasMatch(cleanEmail)) {
      throw Exception('Format email tidak valid.');
    }

    if (password.length < 8) {
      throw Exception('Password minimal 8 karakter.');
    }

    if (!RegExp(r'^\d{6}$').hasMatch(recoveryPin)) {
      throw Exception('PIN pemulihan harus terdiri dari 6 angka.');
    }

    final existingUser = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    if (existingUser.isNotEmpty) {
      throw Exception('Email sudah terdaftar.');
    }

    final userId = _uuid.v4();

    final passwordSalt = BCrypt.gensalt();
    final passwordHash = BCrypt.hashpw(
      password,
      passwordSalt,
    );

    final pinSalt = BCrypt.gensalt();
    final pinHash = BCrypt.hashpw(
      recoveryPin,
      pinSalt,
    );

    await db.transaction((txn) async {
      await txn.insert('users', {
        'id': userId,
        'name': cleanName,
        'email': cleanEmail,
        'password_hash': passwordHash,
        'password_salt': passwordSalt,
        'recovery_pin_hash': pinHash,
        'recovery_pin_salt': pinSalt,
        'created_at': DateTime.now().toIso8601String(),
      });

      await txn.insert('user_profiles', {
        'user_id': userId,
        'display_name': cleanName,
        'avatar_key': 'cat',
        'created_at': DateTime.now().toIso8601String(),
      });
    });

    debugPrint('========== REGISTER DIAGNOSTIC ==========');
    debugPrint('Registrasi berhasil disimpan.');
    debugPrint('Email tersimpan: ${cleanEmail.isNotEmpty}');
    debugPrint('Password hash dibuat: ${passwordHash.isNotEmpty}');
    debugPrint('PIN hash dibuat: ${pinHash.isNotEmpty}');
    debugPrint('=========================================');

    return userId;
  }

  // Login menggunakan email dan password.
  Future<String> login({
    required String email,
    required String password,
  }) async {
    final db = await _databaseHelper.database;

    final cleanEmail = email.trim().toLowerCase();

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    debugPrint('========== LOGIN DIAGNOSTIC ==========');
    debugPrint('Email ditemukan: ${result.isNotEmpty}');

    if (result.isEmpty) {
      debugPrint('Penyebab: akun tidak ditemukan.');
      debugPrint('======================================');
      throw Exception('Email atau password salah.');
    }

    final user = result.first;
    final storedHash = user['password_hash'] as String?;

    debugPrint(
      'Password hash tersedia: ${storedHash != null && storedHash.isNotEmpty}',
    );

    if (storedHash == null || storedHash.isEmpty) {
      debugPrint('Penyebab: password hash kosong.');
      debugPrint('======================================');
      throw Exception('Data password akun tidak ditemukan.');
    }

    final bool isPasswordValid;

    try {
      isPasswordValid = BCrypt.checkpw(
        password,
        storedHash,
      );
    } catch (e) {
      debugPrint('Penyebab: pemeriksaan BCrypt gagal.');
      debugPrint('Jenis error: ${e.runtimeType}');
      debugPrint('======================================');
      throw Exception('Data password tidak dapat diverifikasi.');
    }

    debugPrint('Password cocok: $isPasswordValid');
    debugPrint('======================================');

    if (!isPasswordValid) {
      throw Exception('Email atau password salah.');
    }

    final userId = user['id'] as String;

    await _databaseHelper.saveSession(userId);

    debugPrint('Login berhasil dan session tersimpan.');

    return userId;
  }

  // Memverifikasi email dan PIN pemulihan.
  Future<bool> verifyRecoveryPin({
    required String email,
    required String recoveryPin,
  }) async {
    final db = await _databaseHelper.database;

    final cleanEmail = email.trim().toLowerCase();

    if (!RegExp(r'^\d{6}$').hasMatch(recoveryPin)) {
      throw Exception('PIN harus terdiri dari 6 angka.');
    }

    final result = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [cleanEmail],
      limit: 1,
    );

    debugPrint('========== PIN DIAGNOSTIC ==========');
    debugPrint('Email ditemukan: ${result.isNotEmpty}');

    if (result.isEmpty) {
      debugPrint('Penyebab: akun tidak ditemukan.');
      debugPrint('===================================');
      throw Exception('Email atau PIN pemulihan salah.');
    }

    final user = result.first;
    final storedPinHash = user['recovery_pin_hash'] as String?;

    debugPrint(
      'PIN hash tersedia: ${storedPinHash != null && storedPinHash.isNotEmpty}',
    );

    if (storedPinHash == null || storedPinHash.isEmpty) {
      debugPrint('Penyebab: PIN hash kosong.');
      debugPrint('===================================');
      throw Exception('Akun ini belum memiliki PIN pemulihan.');
    }

    final bool isPinValid;

    try {
      isPinValid = BCrypt.checkpw(
        recoveryPin,
        storedPinHash,
      );
    } catch (e) {
      debugPrint('Penyebab: pemeriksaan PIN BCrypt gagal.');
      debugPrint('Jenis error: ${e.runtimeType}');
      debugPrint('===================================');
      throw Exception('Data PIN tidak dapat diverifikasi.');
    }

    debugPrint('PIN cocok: $isPinValid');
    debugPrint('===================================');

    if (!isPinValid) {
      throw Exception('Email atau PIN pemulihan salah.');
    }

    return true;
  }

  // Mengganti password setelah PIN berhasil diverifikasi.
  Future<void> resetPassword({
    required String email,
    required String recoveryPin,
    required String newPassword,
  }) async {
    if (newPassword.length < 8) {
      throw Exception('Password baru minimal 8 karakter.');
    }

    await verifyRecoveryPin(
      email: email,
      recoveryPin: recoveryPin,
    );

    final db = await _databaseHelper.database;

    final cleanEmail = email.trim().toLowerCase();

    final newSalt = BCrypt.gensalt();
    final newHash = BCrypt.hashpw(
      newPassword,
      newSalt,
    );

    final updated = await db.update(
      'users',
      {
        'password_hash': newHash,
        'password_salt': newSalt,
      },
      where: 'email = ?',
      whereArgs: [cleanEmail],
    );

    if (updated == 0) {
      throw Exception('Password gagal diperbarui.');
    }

    debugPrint('Password berhasil diperbarui.');
  }

  // Mengambil akun yang sedang login.
  Future<Map<String, dynamic>?> getCurrentUser() async {
    final db = await _databaseHelper.database;

    final userId = await _databaseHelper.getSessionUserId();

    if (userId == null) return null;

    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      await _databaseHelper.clearSession();
      return null;
    }

    return result.first;
  }

  // Logout.
  Future<void> logout() async {
    await _databaseHelper.clearSession();
  }

  // Memeriksa status login.
  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }
}
