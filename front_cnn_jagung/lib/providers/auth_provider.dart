import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../api/api_service.dart';
import '../models/user.dart';

class AuthProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? _token;
  bool _isLoggedIn = false;
  bool _isAdmin = false;
  User? _user;

  String? get token => _token;
  bool get isLoggedIn => _isLoggedIn;
  bool get isAdmin => _isAdmin;
  User? get user => _user;

  AuthProvider() {
    _loadInitialAuthData();
  }

  Future<void> _loadInitialAuthData() async {
    await tryAutoLogin();
  }

  Future<bool> login(String username, String password) async {
    try {
      final response = await _apiService.login(username, password);
      if (response.containsKey('access_token') &&
          response.containsKey('user')) {
        _token = response['access_token'];
        _user = User.fromJson(response['user']);
        _isLoggedIn = true;
        _isAdmin = _user?.role == 'admin';

        await _storage.write(key: 'token', value: _token);
        await _storage.write(
          key: 'user_data',
          value: json.encode(_user!.toJson()),
        );

        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> tryAutoLogin() async {
    final token = await _storage.read(key: 'token');
    final userDataJson = await _storage.read(key: 'user_data');

    if (token != null && userDataJson != null) {
      _token = token;
      _isLoggedIn = true;
      try {
        _user = User.fromJson(json.decode(userDataJson));
        _isAdmin = _user?.role == 'admin';
      } catch (e) {
        await logout();
      }
    } else {
      _isLoggedIn = false;
      _isAdmin = false;
      _user = null;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _isLoggedIn = false;
    _isAdmin = false;
    _user = null;
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'user_data');
    notifyListeners();
  }
}
