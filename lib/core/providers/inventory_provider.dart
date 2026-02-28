import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../../config/app_config.dart';
import '../services/storage_service.dart';
import '../models/inventory_model.dart';

class InventoryProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  List<InventoryModel> _inventories = [];
  List<InventoryModel> _cache = [];
  InventoryModel? _selectedInventory;
  InventoryReportModel? _report;
  bool _isLoading = false;
  bool _isLoadingInBackground = false;
  String? _error;

  List<InventoryModel> get inventories => _inventories;
  InventoryModel? get selectedInventory => _selectedInventory;
  InventoryReportModel? get report => _report;
  bool get isLoading => _isLoading;
  bool get isLoadingInBackground => _isLoadingInBackground;
  String? get error => _error;

  /// Загрузка списка: при наличии кеша сразу показываем его, затем обновляем в фоне.
  Future<void> loadInventories() async {
    final hasCache = _cache.isNotEmpty;
    if (hasCache) {
      _inventories = List.from(_cache);
      _error = null;
      _isLoading = false;
      notifyListeners();
    } else {
      _isLoading = true;
      _error = null;
      notifyListeners();
    }

    _isLoadingInBackground = true;
    notifyListeners();

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        if (!hasCache) {
          _error = 'Магазин не назначен';
          _isLoading = false;
        }
        _isLoadingInBackground = false;
        notifyListeners();
        return;
      }

      final response = await _apiService.get(
        AppConfig.inventoryEndpoint,
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () => throw TimeoutException('Загрузка инвентаризаций'),
      );

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> list = [];
        if (data is List) {
          list = data;
        } else if (data is Map && data['data'] != null && data['data'] is List) {
          list = data['data'] as List;
        }
        _inventories = list
            .map((json) => InventoryModel.fromJson(json as Map<String, dynamic>))
            .toList();
        _cache = List.from(_inventories);
        _error = null;
      } else if (!hasCache) {
        _error = 'Ошибка загрузки инвентаризаций';
      }
    } on DioException catch (e) {
      if (!hasCache) {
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
      }
    } catch (e) {
      if (!hasCache) {
        _error = 'Неожиданная ошибка: ${e.toString()}';
        _inventories = [];
        _isLoading = false;
      }
    } finally {
      _isLoadingInBackground = false;
      notifyListeners();
    }
  }

  Future<void> loadInventory(int id) async {
    try {
      final response = await _apiService.get(
        '${AppConfig.inventoryEndpoint}/$id',
      );

      if (response.statusCode == 200) {
        _selectedInventory = InventoryModel.fromJson(response.data);
        notifyListeners();
      }
    } catch (e) {
      // Ошибка при загрузке
    }
  }

  Future<void> loadReport(int id) async {
    try {
      final response = await _apiService.get(
        '${AppConfig.inventoryEndpoint}/$id/report',
      );

      if (response.statusCode == 200) {
        _report = InventoryReportModel.fromJson(response.data);
        notifyListeners();
      }
    } catch (e) {
      // Ошибка при загрузке
    }
  }

  Future<bool> createInventory({
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    _error = null;
    notifyListeners();

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        _error = 'Магазин не назначен';
        notifyListeners();
        return false;
      }

      if (items.isEmpty) {
        _error = 'Добавьте хотя бы один товар';
        notifyListeners();
        return false;
      }

      final payload = <String, dynamic>{
        'shopId': shopId,
        'items': items.map((e) => {
          'productId': e['productId'] is int ? e['productId'] as int : int.tryParse(e['productId'].toString()) ?? 0,
          'expectedQuantity': e['expectedQuantity'] is int ? e['expectedQuantity'] as int : int.tryParse(e['expectedQuantity'].toString()) ?? 0,
          'actualQuantity': e['actualQuantity'] is int ? e['actualQuantity'] as int : int.tryParse(e['actualQuantity'].toString()) ?? 0,
        }).toList(),
      };
      if (notes != null && notes.isNotEmpty) payload['notes'] = notes;

      final response = await _apiService.post(
        AppConfig.inventoryEndpoint,
        data: payload,
      ).timeout(
        const Duration(seconds: 60),
        onTimeout: () => throw TimeoutException('Создание инвентаризации'),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _error = null;
        _cache = [];
        try {
          await loadInventories();
        } catch (_) {}
        notifyListeners();
        return true;
      }
      final errorMessage = response.data is Map && response.data['message'] != null
          ? response.data['message'].toString()
          : response.statusMessage ?? 'Неизвестная ошибка';
      _error = 'Ошибка создания: $errorMessage';
      notifyListeners();
      return false;
    } on DioException catch (e) {
      String msg = 'Ошибка подключения к серверу';
      if (e.response != null && e.response?.data is Map) {
        final m = e.response!.data['message'];
        if (m != null) msg = m.toString();
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        msg = 'Превышено время ожидания';
      } else if (e.type == DioExceptionType.connectionError) {
        msg = 'Нет связи с сервером';
      }
      _error = msg;
      notifyListeners();
      return false;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      return false;
    }
  }

  Future<bool> completeInventory(int id) async {
    try {
      final response = await _apiService.patch(
        '${AppConfig.inventoryEndpoint}/$id/complete',
      );

      if (response.statusCode == 200) {
        await loadInventories();
        await loadInventory(id);
        await loadReport(id);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<void> refresh() async {
    await loadInventories();
    if (_selectedInventory != null) {
      await loadInventory(_selectedInventory!.id);
      await loadReport(_selectedInventory!.id);
    }
  }
}
