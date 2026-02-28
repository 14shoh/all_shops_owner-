import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import '../models/financial_model.dart';
import '../../config/app_config.dart';

class FinanceProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  FinancialAnalyticsModel? _financialData;
  List<ExpenseModel> _expenses = [];
  String _selectedPeriod = 'day'; // day, month, year
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  bool _isLoading = false;
  String? _error;

  FinancialAnalyticsModel? get financialData => _financialData;
  List<ExpenseModel> get expenses => _expenses;
  String get selectedPeriod => _selectedPeriod;
  DateTime? get customStartDate => _customStartDate;
  DateTime? get customEndDate => _customEndDate;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadFinancialAnalytics({String? period, DateTime? startDate, DateTime? endDate}) async {
    _isLoading = true;
    _error = null;
    final currentPeriod = period ?? _selectedPeriod;
    
    // Если переданы конкретные даты, используем их
    if (startDate != null && endDate != null) {
      _customStartDate = startDate;
      _customEndDate = endDate;
      _selectedPeriod = 'custom';
    } else {
      _selectedPeriod = currentPeriod;
      _customStartDate = null;
      _customEndDate = null;
    }
    
    notifyListeners();

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        _error = 'Магазин не назначен';
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Если выбран кастомный период, используем период 'month' и фильтруем на клиенте
      // Или можно расширить бэкенд для поддержки startDate/endDate
      final queryParams = <String, dynamic>{};
      
      if (_customStartDate != null && _customEndDate != null) {
        // Для кастомного периода используем месяц, но загрузим все данные и отфильтруем
        queryParams['period'] = 'month';
      } else {
        queryParams['period'] = currentPeriod;
      }

      final response = await _apiService.get(
        '${AppConfig.analyticsEndpoint}/financial',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200) {
        var data = FinancialAnalyticsModel.fromJson(response.data);
        
        // Если выбран кастомный период, пересчитываем данные на основе дат
        if (_customStartDate != null && _customEndDate != null) {
          // Загружаем продажи и расходы за кастомный период
          await _loadCustomPeriodData(shopId, _customStartDate!, _customEndDate!);
        } else {
          _financialData = data;
        }
        
        _isLoading = false;
        notifyListeners();
      } else {
        _error = 'Ошибка загрузки финансовых данных';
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

  Future<void> _loadCustomPeriodData(int shopId, DateTime startDate, DateTime endDate) async {
    try {
      // Загружаем продажи за период (limit 200 для расчёта себестоимости)
      final salesResponse = await _apiService.get(
        AppConfig.salesEndpoint,
        queryParameters: {
          'startDate': startDate.toIso8601String().split('T')[0],
          'endDate': endDate.toIso8601String().split('T')[0],
          'limit': 200,
        },
      );

      // Загружаем расходы за период
      final expensesResponse = await _apiService.get(
        AppConfig.expensesEndpoint,
        queryParameters: {
          'startDate': startDate.toIso8601String().split('T')[0],
          'endDate': endDate.toIso8601String().split('T')[0],
        },
      );

      double revenue = 0.0;
      double costOfGoods = 0.0;
      int salesCount = 0;
      if (salesResponse.statusCode == 200) {
        List<dynamic> sales = [];
        final data = salesResponse.data;
        if (data is List) {
          sales = data;
        } else if (data is Map && data['data'] is List) {
          sales = data['data'] as List;
        }
        for (final sale in sales) {
          if (sale is! Map) continue;
          final rawDate = sale['createdAt'];
          if (rawDate == null) continue;
          final saleDate = DateTime.tryParse(rawDate.toString());
          if (saleDate == null) continue;
          if (saleDate.isAfter(startDate.subtract(const Duration(seconds: 1))) &&
              saleDate.isBefore(endDate.add(const Duration(days: 1)))) {
            final amount = sale['totalAmount'];
            if (amount is num) {
              revenue += amount.toDouble();
            } else if (amount is String) {
              revenue += double.tryParse(amount) ?? 0.0;
            }
            // Себестоимость: с учётом единиц (кг/л хранятся в г/мл)
            // weight=null → шт: qty * price
            // weight≈1   → кг: (qty_г / 1000) * price_за_кг
            // weight≈2   → л:  (qty_мл / 1000) * price_за_л
            final items = sale['items'];
            if (items is List) {
              for (final it in items) {
                if (it is! Map) continue;
                final qty = (it['quantity'] is num)
                    ? (it['quantity'] as num).toInt()
                    : int.tryParse(it['quantity']?.toString() ?? '0') ?? 0;
                double purchasePrice = 0.0;
                double? weight;
                final product = it['product'];
                if (product is Map) {
                  final pp = product['purchasePrice'];
                  if (pp is num) {
                    purchasePrice = pp.toDouble();
                  } else if (pp is String) {
                    purchasePrice = double.tryParse(pp) ?? 0.0;
                  }
                  final w = product['weight'];
                  if (w != null && w.toString() != 'null') {
                    weight = w is num ? w.toDouble() : double.tryParse(w.toString());
                  }
                }
                final isWeighed = weight != null &&
                    ((weight - 1.0).abs() < 0.1 || (weight - 2.0).abs() < 0.1);
                final qtyInUnits = isWeighed ? qty / 1000.0 : qty.toDouble();
                costOfGoods += qtyInUnits * purchasePrice;
              }
            }
            salesCount++;
          }
        }
      }

      double expenses = 0.0;
      int expensesCount = 0;
      if (expensesResponse.statusCode == 200) {
        List<dynamic> expensesList = [];
        final data = expensesResponse.data;
        if (data is List) {
          expensesList = data;
        } else if (data is Map && data['data'] is List) {
          expensesList = data['data'] as List;
        }
        for (final expense in expensesList) {
          if (expense is! Map) continue;
          final rawDate = expense['createdAt'];
          if (rawDate == null) continue;
          final expenseDate = DateTime.tryParse(rawDate.toString());
          if (expenseDate == null) continue;
          if (expenseDate.isAfter(startDate.subtract(const Duration(seconds: 1))) &&
              expenseDate.isBefore(endDate.add(const Duration(days: 1)))) {
            final amount = expense['amount'];
            if (amount is num) {
              expenses += amount.toDouble();
            } else if (amount is String) {
              expenses += double.tryParse(amount) ?? 0.0;
            }
            expensesCount++;
          }
        }
      }

      _financialData = FinancialAnalyticsModel(
        period: 'custom',
        startDate: startDate,
        endDate: endDate,
        revenue: revenue,
        costOfGoods: costOfGoods,
        expenses: expenses,
        netProfit: revenue - costOfGoods - expenses,
        salesCount: salesCount,
        expensesCount: expensesCount,
      );
    } catch (e) {
      // В случае ошибки используем данные по умолчанию
    }
  }

  Future<void> loadExpenses({DateTime? startDate, DateTime? endDate}) async {
    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) return;

      final queryParams = <String, dynamic>{};
      if (startDate != null) {
        queryParams['startDate'] = startDate.toIso8601String().split('T')[0];
      }
      if (endDate != null) {
        queryParams['endDate'] = endDate.toIso8601String().split('T')[0];
      }

      // shopId берется из токена на бэкенде
      final response = await _apiService.get(
        AppConfig.expensesEndpoint,
        queryParameters: queryParams,
      );

      if (response.statusCode == 200) {
        final data = response.data;
        if (data is List) {
          _expenses = data
              .map((json) => ExpenseModel.fromJson(json))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      // Ошибка при загрузке расходов не критична
    }
  }

  Future<bool> addExpense({
    required double amount,
    required String description,
    String? category,
  }) async {
    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        _error = 'Магазин не назначен';
        notifyListeners();
        return false;
      }

      final response = await _apiService.post(
        AppConfig.expensesEndpoint,
        data: {
          'shopId': shopId,
          'amount': amount,
          'description': description,
          'category': category,
        },
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        await loadExpenses();
        await loadFinancialAnalytics();
        return true;
      } else {
        _error = 'Ошибка при добавлении расхода: ${response.statusMessage}';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Ошибка при добавлении расхода: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  void setPeriod(String period) {
    _selectedPeriod = period;
    _customStartDate = null;
    _customEndDate = null;
    loadFinancialAnalytics(period: period);
  }

  Future<void> setCustomPeriod({required DateTime startDate, required DateTime endDate}) async {
    _customStartDate = startDate;
    _customEndDate = endDate;
    _selectedPeriod = 'custom';
    await loadFinancialAnalytics(startDate: startDate, endDate: endDate);
    await loadExpenses(startDate: startDate, endDate: endDate);
  }

  Future<void> refresh() async {
    await loadFinancialAnalytics();
    await loadExpenses();
  }
}
