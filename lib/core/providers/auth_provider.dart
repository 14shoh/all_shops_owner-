import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/auth_response.dart';
import '../models/user_model.dart';
import '../../config/app_config.dart';

class AuthProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();
  
  UserModel? _user;
  bool _isLoading = false;
  String? _error;
  
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;
  
  Future<void> initialize() async {
    final userData = await _storageService.getUserData();
    if (userData != null) {
      try {
        _user = UserModel.fromJson(userData);
        notifyListeners();
        // Продление сессии идёт в фоне и не задерживает запуск
        unawaited(refreshSession());
      } catch (e) {
        await _storageService.clearAll();
      }
    }
  }
  
  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    
    try {
      final response = await _apiService.post(
        AppConfig.loginEndpoint,
        data: {
          'username': username,
          'password': password,
        },
      );
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final authResponse = AuthResponse.fromJson(response.data);
          // В приложении владельца магазина допускаем только роли shop_owner / admin_of_app
          final role = authResponse.user.role;
          final isAllowedRole = role == 'shop_owner' || role == 'admin_of_app';
          if (!isAllowedRole) {
            // Наиболее частая причина "не работает финансы/аналитика" — вход продавцом.
            await _storageService.clearAll();
            _user = null;
            _error = 'Этот аккаунт не является владельцем магазина. Войдите как owner.';
            _isLoading = false;
            notifyListeners();
            return false;
          }

          _user = authResponse.user;
          
          await _storageService.saveToken(authResponse.accessToken);
          await _storageService.saveUserData(authResponse.user.toJson());
          
          if (authResponse.user.shopId != null) {
            await _storageService.saveShopId(authResponse.user.shopId!);
          }
          
          _isLoading = false;
          notifyListeners();
          return true;
        } catch (parseError) {
          _error = 'Ошибка обработки ответа сервера';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      } else {
        _error = 'Неверный логин или пароль';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } on DioException catch (e) {
      final serverUrl = AppConfig.baseUrl;
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        _error = 'Превышено время ожидания. Проверьте интернет.\nСервер: $serverUrl';
      } else if (e.response?.statusCode == 401) {
        _error = 'Неверный логин или пароль';
      } else if (e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.unknown) {
        _error = 'Нет подключения к интернету.\nСервер: $serverUrl';
      } else {
        _error = 'Ошибка подключения к серверу.\nСервер: $serverUrl';
      }
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _error = 'Неожиданная ошибка: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  /// Продлевает сессию по ещё действующему токену, чтобы через сутки
  /// не пришлось входить заново. Без интернета просто ничего не делает;
  /// если токен истёк или пользователя заблокировали — выходит из аккаунта.
  Future<void> refreshSession() async {
    if (_user == null) return;
    try {
      final response = await _apiService.post('/auth/refresh');
      final data = response.data;
      if (data is! Map) return;
      final token = data['access_token'];
      final user = data['user'];
      if (token is String && token.isNotEmpty) {
        await _storageService.saveToken(token);
      }
      if (user is Map) {
        final userJson = Map<String, dynamic>.from(user);
        await _storageService.saveUserData(userJson);
        _user = UserModel.fromJson(userJson);
        notifyListeners();
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await logout();
      }
    } catch (_) {
      // Сессия продлится при следующем запуске
    }
  }
  Future<void> logout() async {
    _user = null;
    _error = null;
    await _storageService.clearAll();
    notifyListeners();
  }
}
