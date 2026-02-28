import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/sales_analytics_model.dart';
import '../../config/app_config.dart';

class SalesAnalyticsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  List<TopProductModel> _topProducts = [];
  List<UnsoldProductModel> _unsoldProducts = [];
  int _unsoldDays = 30;
  bool _isLoading = false;
  String? _error;

  List<TopProductModel> get topProducts => _topProducts;
  List<UnsoldProductModel> get unsoldProducts => _unsoldProducts;
  int get unsoldDays => _unsoldDays;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadTopProducts({int limit = 10}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        _error = 'Магазин не назначен';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // shopId берется из токена на бэкенде
      final response = await _apiService.get(
        '${AppConfig.analyticsEndpoint}/top-products',
        queryParameters: {'limit': limit},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is List) {
          _topProducts = data
              .map((json) => TopProductModel.fromJson(json))
              .toList();
        } else {
          _topProducts = [];
        }
        _isLoading = false;
        notifyListeners();
      } else {
        _error = 'Ошибка загрузки топ товаров';
        _isLoading = false;
        notifyListeners();
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        _error = 'Превышено время ожидания. Проверьте подключение к интернету';
      } else if (e.type == DioExceptionType.connectionError) {
        _error = 'Ошибка подключения к серверу. Проверьте, что бэкенд запущен на ${AppConfig.baseUrl}';
      } else if (e.response != null) {
        _error = 'Ошибка сервера: ${e.response?.statusCode} - ${e.response?.statusMessage}';
      } else {
        _error = 'Ошибка подключения к серверу: ${e.message}';
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Неожиданная ошибка: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadUnsoldProducts({int days = 30}) async {
    _unsoldDays = days;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        _error = 'Магазин не назначен';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // shopId берется из токена на бэкенде
      final response = await _apiService.get(
        '${AppConfig.analyticsEndpoint}/unsold-products',
        queryParameters: {'days': days},
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is List) {
          _unsoldProducts = data
              .map((json) => UnsoldProductModel.fromJson(json))
              .toList();
        } else {
          _unsoldProducts = [];
        }
        _isLoading = false;
        notifyListeners();
      } else {
        _error = 'Ошибка загрузки непродаваемых товаров';
        _isLoading = false;
        notifyListeners();
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        _error = 'Превышено время ожидания. Проверьте подключение к интернету';
      } else if (e.type == DioExceptionType.connectionError) {
        _error = 'Ошибка подключения к серверу. Проверьте, что бэкенд запущен на ${AppConfig.baseUrl}';
      } else if (e.response != null) {
        _error = 'Ошибка сервера: ${e.response?.statusCode} - ${e.response?.statusMessage}';
      } else {
        _error = 'Ошибка подключения к серверу: ${e.message}';
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Неожиданная ошибка: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  void setUnsoldDays(int days) {
    _unsoldDays = days;
    loadUnsoldProducts(days: days);
  }

  Future<void> refresh() async {
    await loadTopProducts();
    await loadUnsoldProducts(days: _unsoldDays);
  }
}
