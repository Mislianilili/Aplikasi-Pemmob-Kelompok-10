import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  bool _isLoading = false;
  bool _isAuthenticated = false;
  Map<String, dynamic>? _user;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  Map<String, dynamic>? get user => _user;
  String? get errorMessage => _errorMessage;

  Future<bool> checkAuth() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) {
      _isAuthenticated = false;
      notifyListeners();
      return false;
    }

    try {
      final response = await _api.dio.get('/user');
      _user = response.data['data'];
      _isAuthenticated = true;
      notifyListeners();
      return true;
    } catch (_) {
      await prefs.remove('auth_token');
      _isAuthenticated = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _api.dio.post('/login', data: {
        'email': email,
        'password': password,
      });

      final token = response.data['data']['token'];
      _user = response.data['data']['user'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);

      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _errorMessage =
          e.response?.data['message'] ?? 'Gagal terhubung ke server';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(
      String name, String email, String password, String confirmPassword) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _api.dio.post('/register', data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': confirmPassword,
      });

      final token = response.data['data']['token'];
      _user = response.data['data']['user'];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);

      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();
      return true;
    } on DioException catch (e) {
      _errorMessage =
          e.response?.data['message'] ?? 'Registrasi gagal, periksa inputan';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<String?> updateProfile({
    required String name,
    required String email,
    File? avatarFile,
  }) async {
    try {
      final Map<String, dynamic> formMap = {
        'name': name,
        'email': email,
      };

      if (avatarFile != null) {
        formMap['avatar'] = await MultipartFile.fromFile(
          avatarFile.path,
          filename: avatarFile.path.split('/').last,
        );
      }

      final formData = FormData.fromMap(formMap);
      final response = await _api.dio.post('/profile/update', data: formData);

      if (response.data['status'] == true && response.data['user'] != null) {
        _user = Map<String, dynamic>.from(response.data['user']);
        notifyListeners();
        return null; // null berarti sukses
      }

      return response.data['message']?.toString() ?? 'Gagal memperbarui profil';
    } on DioException catch (e) {
      return e.response?.data['message']?.toString() ??
          'Gagal terhubung ke server';
    } catch (e) {
      return 'Terjadi kesalahan: $e';
    }
  }

  Future<void> logout() async {
    try {
      await _api.dio.post('/logout');
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    _user = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}