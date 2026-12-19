import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  bool _isLoading = true;
  bool _isAuthenticated = false;
  bool _hasCheckedAuth = false;

  String? _userId;
  String? _userName;
  String? _userEmail;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  bool get hasCheckedAuth => _hasCheckedAuth;

  String? get userId => _userId;
  String? get userName => _userName;
  String? get userEmail => _userEmail;
  String? get errorMessage => _errorMessage;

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
    } finally {
      _hasCheckedAuth = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  // Registrasi akun tanpa login otomatis.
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

      await _authService.logout();
      _clearUser();

      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Login menggunakan email dan password.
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
        throw Exception('Akun tidak ditemukan. Silakan coba kembali.');
      }

      _setUser(user);
      return true;
    } catch (e) {
      _clearUser();
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> verifyRecoveryPin({
    required String email,
    required String recoveryPin,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      return await _authService.verifyRecoveryPin(
        email: email,
        recoveryPin: recoveryPin,
      );
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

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

      return true;
    } catch (e) {
      _errorMessage = _cleanError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await NotificationService.instance.cancelAll();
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
