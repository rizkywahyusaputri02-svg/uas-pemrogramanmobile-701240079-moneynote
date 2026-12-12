import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _isLoading = true;
  bool _isAuthenticated = false;

  String? _userId;
  String? _userName;
  String? _userEmail;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get userId => _userId;
  String? get userName => _userName;
  String? get userEmail => _userEmail;
  String? get errorMessage => _errorMessage;

  // Memeriksa sesi ketika aplikasi dibuka.
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final user = await _authService.getCurrentUser();

      if (user != null) {
        _setUser(user);
      } else {
        _clearUser();
      }
    } catch (e) {
      _clearUser();
      _errorMessage = _cleanError(e);
    }

    _isLoading = false;
    notifyListeners();
  }

  // Registrasi akun baru.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String recoveryPin,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.register(
        name: name,
        email: email,
        password: password,
        recoveryPin: recoveryPin,
      );

      final userId = await _authService.login(
        email: email,
        password: password,
      );

      final user = await _authService.getCurrentUser();

      if (user == null || user['id'] != userId) {
        throw Exception('Gagal memuat akun.');
      }

      _setUser(user);
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Login akun.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.login(
        email: email,
        password: password,
      );

      final user = await _authService.getCurrentUser();

      if (user == null) {
        throw Exception('Akun tidak ditemukan.');
      }

      _setUser(user);
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // Verifikasi PIN pemulihan.
  Future<bool> verifyRecoveryPin({
    required String email,
    required String recoveryPin,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.verifyRecoveryPin(
        email: email,
        recoveryPin: recoveryPin,
      );

      _isLoading = false;
      notifyListeners();

      return result;
    } catch (e) {
      _errorMessage = _cleanError(e);
      _isLoading = false;
      notifyListeners();

      return false;
    }
  }

  // Mengganti password.
  Future<bool> resetPassword({
    required String email,
    required String recoveryPin,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.resetPassword(
        email: email,
        recoveryPin: recoveryPin,
        newPassword: newPassword,
      );

      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      _isLoading = false;
      notifyListeners();

      return false;
    }
  }

  // Logout.
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _authService.logout();
    } finally {
      _clearUser();
      _isLoading = false;
      notifyListeners();
    }
  }

  void _setUser(Map<String, dynamic> user) {
    _userId = user['id'] as String;
    _userName = user['name'] as String;
    _userEmail = user['email'] as String;
    _isAuthenticated = true;
    _errorMessage = null;
  }

  void _clearUser() {
    _userId = null;
    _userName = null;
    _userEmail = null;
    _isAuthenticated = false;
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
