import 'package:flutter/foundation.dart';
import '../network/api_service.dart';
import '../utils/token_manager.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  String? _errorMessage;
  String? _errorCode;
  bool _isAuthenticated = false;
  String? _role;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get errorCode => _errorCode;
  bool get isAuthenticated => _isAuthenticated;
  String? get role => _role;
  bool get isAdmin => (_role ?? '').toLowerCase() == 'admin';

  Future<void> checkAuthStatus() async {
    _isAuthenticated = await TokenManager.isLoggedIn();
    _role = await TokenManager.getRole();
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      final response = await _apiService.post('/auth/login', {
        'email': email,
        'password': password,
      });

      final data = response['data'] ?? {};
      final token = data['token'];
      final user = data['user'];

      if (token != null && user != null) {
        final role = user['role']?.toString() ?? 'user';
        _role = role;
        await TokenManager.saveToken(token, user['id'].toString(), role: role);
        _isAuthenticated = true;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Invalid response from server';
      }
    } on ApiException catch (e) {
      _errorCode = e.code;
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      final response = await _apiService.post('/auth/register', {
        'username': username,
        'email': email,
        'password': password,
      });

      final data = response['data'] ?? {};
      final token = data['token'];
      final user = data['user'];

      if (token != null && user != null) {
        final role = user['role']?.toString() ?? 'user';
        _role = role;
        await TokenManager.saveToken(token, user['id'].toString(), role: role);
        _isAuthenticated = true;
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Invalid response from server';
      }
    } on ApiException catch (e) {
      _errorCode = e.code;
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    await TokenManager.clearSession();
    _isAuthenticated = false;
    _role = null;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> forgotPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      final response = await _apiService.post('/auth/forgot-password', {
        'email': email.trim(),
      });
      _isLoading = false;
      notifyListeners();
      return response['data'] as Map<String, dynamic>? ?? response as Map<String, dynamic>;
    } on ApiException catch (e) {
      _errorCode = e.code;
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
    return null;
  }

  Future<bool> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      await _apiService.post('/auth/reset-password', {
        'email': email.trim(),
        'otp': otp.trim(),
        'newPassword': newPassword,
      });
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorCode = e.code;
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      await _apiService.put('/me/password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorCode = e.code;
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> deleteAccount({String? password}) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      await _apiService.delete('/me');
      await logout();
      _isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorCode = e.code;
      _errorMessage = e.message;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '').trim();
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }
}
