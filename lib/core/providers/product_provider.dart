import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/product_model.dart';
import '../models/shop_model.dart';
import '../../config/app_config.dart';

class ProductProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  List<ProductModel> _products = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = false;
  String? _error;
  ShopModel? _shop;
  String _searchQuery = '';

  List<ProductModel> get products =>
      _searchQuery.isEmpty ? _products : _filteredProducts;
  bool get isLoading => _isLoading;
  String? get error => _error;
  ShopModel? get shop => _shop;

  bool get isClothingShop => _shop?.type == 'clothing';
  bool get isGroceryShop => _shop?.type == 'grocery';

  Future<void> loadShopInfo() async {
    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) return;
      final response = await _apiService.get('/shops/$shopId');
      if (response.statusCode == 200) {
        _shop = ShopModel.fromJson(response.data);
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> loadProducts() async {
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

      final response = await _apiService.get(
        AppConfig.productsEndpoint,
        queryParameters: {'limit': 500, 'page': 1},
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final data = response.data;
        List<dynamic> list = [];
        if (data is List) {
          list = data;
        } else if (data is Map && data['data'] is List) {
          list = data['data'] as List;
          // Подгружаем остальные страницы если их больше одной
          final totalPages = data['totalPages'] as int? ?? 1;
          if (totalPages > 1) {
            for (int page = 2; page <= totalPages; page++) {
              final pageResp = await _apiService.get(
                AppConfig.productsEndpoint,
                queryParameters: {'limit': 500, 'page': page},
              );
              if (pageResp.statusCode == 200 &&
                  pageResp.data is Map &&
                  pageResp.data['data'] is List) {
                list = [...list, ...pageResp.data['data'] as List];
              }
            }
          }
        }
        _products = list
            .map((json) => ProductModel.fromJson(json as Map<String, dynamic>))
            .toList();
        _filterProducts();
        _error = null;
      } else {
        _error = 'Ошибка загрузки товаров';
      }
    } on TimeoutException {
      _error = 'Превышено время ожидания';
    } catch (e) {
      _error = 'Ошибка: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addProduct(ProductModel product) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.post(
        AppConfig.productsEndpoint,
        data: product.toJson(),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        final added = ProductModel.fromJson(response.data);
        _products.add(added);
        _filterProducts();
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = (response.data is Map && response.data['message'] != null)
          ? response.data['message'].toString()
          : 'Ошибка добавления товара';
    } catch (e) {
      _error = 'Ошибка: ${e.toString()}';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> updateProduct(
    int productId, {
    double? purchasePrice,
    double? quantity,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final updateData = <String, dynamic>{};
      if (purchasePrice != null) updateData['purchasePrice'] = purchasePrice;
      if (quantity != null) updateData['quantity'] = quantity;
      if (updateData.isEmpty) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final response = await _apiService.patch(
        '${AppConfig.productsEndpoint}/$productId',
        data: updateData,
      );

      if (response.statusCode == 200) {
        final updated = ProductModel.fromJson(response.data);
        final idx = _products.indexWhere((p) => p.id == productId);
        if (idx >= 0) {
          _products[idx] = updated;
          _filterProducts();
        }
        _isLoading = false;
        notifyListeners();
        return true;
      }
      _error = (response.data is Map && response.data['message'] != null)
          ? response.data['message'].toString()
          : 'Ошибка обновления товара';
    } catch (e) {
      _error = 'Ошибка: ${e.toString()}';
    }
    _isLoading = false;
    notifyListeners();
    return false;
  }

  void searchProducts(String query) {
    _searchQuery = query.toLowerCase().trim();
    _filterProducts();
    notifyListeners();
  }

  void _filterProducts() {
    if (_searchQuery.isEmpty) {
      _filteredProducts = _products;
      return;
    }
    _filteredProducts = _products.where((p) {
      return p.name.toLowerCase().contains(_searchQuery) ||
          (p.barcode?.toLowerCase().contains(_searchQuery) ?? false) ||
          (p.category?.toLowerCase().contains(_searchQuery) ?? false);
    }).toList();
  }
}
