import 'package:flutter/foundation.dart';
import 'package:moneynote/models/user_profile.dart';
import 'package:moneynote/services/profile_service.dart';

class ProfileProvider extends ChangeNotifier {
  final ProfileService _profileService = ProfileService();

  UserProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;

  UserProfile? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get openingBalance => _profile?.openingBalance ?? 0;

  Future<void> loadProfile(String userId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _profileService.getProfile(userId);
    } catch (e) {
      _errorMessage = 'Gagal memuat profil: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateDisplayName({
    required String userId,
    required String displayName,
  }) async {
    try {
      await _profileService.updateDisplayName(
        userId: userId,
        displayName: displayName,
      );

      await loadProfile(userId);
    } catch (e) {
      _errorMessage = 'Gagal memperbarui nama: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateAvatar({
    required String userId,
    required String avatarKey,
  }) async {
    try {
      await _profileService.updateAvatar(
        userId: userId,
        avatarKey: avatarKey,
      );

      await loadProfile(userId);
    } catch (e) {
      _errorMessage = 'Gagal memperbarui avatar: $e';
      notifyListeners();
      rethrow;
    }
  }

  Future<void> updateOpeningBalance({
    required String userId,
    required int amount,
  }) async {
    try {
      await _profileService.updateOpeningBalance(
        userId: userId,
        amount: amount,
      );

      await loadProfile(userId);
    } catch (e) {
      _errorMessage = 'Gagal memperbarui saldo awal: $e';
      notifyListeners();
      rethrow;
    }
  }
}
