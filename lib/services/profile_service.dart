import 'package:moneynote/models/user_profile.dart';
import 'package:moneynote/services/database_helper.dart';

class ProfileService {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  Future<UserProfile> getProfile(String userId) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    final existingProfile =
        await _databaseHelper.getUserProfile(userId);

    if (existingProfile != null) {
      return UserProfile.fromMap(existingProfile);
    }

    final profile = UserProfile(
      userId: userId,
      displayName: '',
      avatarKey: 'cat',
      openingBalance: 0,
      createdAt: DateTime.now().toIso8601String(),
    );

    await _databaseHelper.saveUserAvatar(
      userId,
      profile.avatarKey,
    );

    return profile;
  }

  Future<void> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    if (displayName.trim().isEmpty) {
      throw ArgumentError('Nama profil tidak boleh kosong.');
    }

    await _databaseHelper.saveDisplayName(
      userId,
      displayName.trim(),
    );
  }

  Future<void> updateAvatar({
    required String userId,
    required String avatarKey,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    if (avatarKey.trim().isEmpty) {
      throw ArgumentError('Avatar tidak boleh kosong.');
    }

    await _databaseHelper.saveUserAvatar(
      userId,
      avatarKey,
    );
  }

  Future<void> updateOpeningBalance({
    required String userId,
    required int amount,
  }) async {
    if (userId.trim().isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    if (amount < 0) {
      throw ArgumentError('Saldo awal tidak boleh negatif.');
    }

    await _databaseHelper.saveOpeningBalance(
      userId,
      amount,
    );
  }
}
