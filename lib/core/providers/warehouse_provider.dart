import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/warehouse_model.dart';
import '../../config/app_config.dart';

class WarehouseProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  WarehouseStatusModel? _warehouseStatus;
  bool _isLoading = false;
  String? _error;

  WarehouseStatusModel? get warehouseStatus => _warehouseStatus;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadWarehouseStatus() async {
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

      // shopId берется из токена на бэкенде, query параметр не нужен
      // shopId берется из токена на бэкенде, query параметр не нужен
      final response = await _apiService.get(
        '${AppConfig.warehouseEndpoint}/status',
      ).timeout(
        const Duration(seconds: 45),
        onTimeout: () => throw TimeoutException('Загрузка склада'),
      );

      if (response.statusCode == 200) {
        final parsed = WarehouseStatusModel.fromJson(response.data);
        // Пересчёт totalValue с учётом единиц:
        //   weight=null → шт: qty * price
        //   weight≈1   → кг:  (qty_гр / 1000) * price_за_кг
        //   weight≈2   → л:   (qty_мл / 1000) * price_за_л
        final correctTotalValue = parsed.products.fold<double>(
          0.0,
          (sum, p) => sum + p.computedTotalValue,
        );
        final categoryMap = <String, CategoryStatModel>{};
        for (final p in parsed.products) {
          final cat = p.category ?? 'Без категории';
          if (!categoryMap.containsKey(cat)) {
            categoryMap[cat] = CategoryStatModel(
              category: cat,
              count: 0,
              quantity: 0,
              value: 0.0,
            );
          }
          final cur = categoryMap[cat]!;
          categoryMap[cat] = CategoryStatModel(
            category: cat,
            count: cur.count + 1,
            // quantity хранит сырые единицы (г для кг, мл для л, шт для штук)
            quantity: cur.quantity + p.quantity,
            value: cur.value + p.computedTotalValue,
          );
        }
        _warehouseStatus = WarehouseStatusModel(
          shopId: parsed.shopId,
          shopName: parsed.shopName,
          totalProducts: parsed.totalProducts,
          totalQuantity: parsed.totalProducts, // кол-во позиций (SKU), не единиц
          totalValue: correctTotalValue,        // пересчитано с учётом кг/л
          categories: categoryMap.values.toList(),
          products: parsed.products,
        );
        _isLoading = false;
        notifyListeners();
      } else {
        _error = 'Ошибка загрузки данных склада';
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

  Future<void> refresh() async {
    await loadWarehouseStatus();
  }
}
