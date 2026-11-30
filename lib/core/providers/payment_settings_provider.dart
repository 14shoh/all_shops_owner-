import 'package:flutter/foundation.dart';
import 'package:shop_owner/core/utils/log.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/storage_service.dart';
import 'package:dio/dio.dart';

class PaymentSettingsProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  String? _accountNumber;
  bool _isLoading = false;
  String? _error;

  String? get accountNumber => _accountNumber;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadPaymentAccount() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Сначала пытаемся загрузить из API
      try {
        final shopId = await _storageService.getShopId();
        if (shopId != null) {
          final response = await _apiService.get('/shops/$shopId/phone');
          if (response.statusCode == 200 && response.data is Map) {
            final data = response.data as Map<String, dynamic>;
            final phone = data['phone']?.toString();
            if (phone != null && phone.trim().isNotEmpty) {
              _accountNumber = phone.trim();
              // Локальный кэш
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('payment_account_number', _accountNumber!);
              _isLoading = false;
              notifyListeners();
              return;
            }
          } 
        }
      } catch (e) {
        // Если API не доступен, загружаем из локального хранилища
        if (kDebugMode) {
          logDebug('API недоступен, загружаем из локального хранилища: $e');
        }
      }

      // Загружаем из локального хранилища
      final prefs = await SharedPreferences.getInstance();
      final localAccount = prefs.getString('payment_account_number');
      _accountNumber = localAccount;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Ошибка загрузки номера счета';
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> savePaymentAccount(String accountNumber) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Сохраняем локально
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('payment_account_number', accountNumber);

      // Пытаемся сохранить через API
      try {
        final shopId = await _storageService.getShopId();
        if (shopId != null) {
          final response = await _apiService.patch(
            '/shops/$shopId/phone',
            data: {
              'phone': accountNumber,
            },
          );

          if (response.statusCode == 200) {
            _accountNumber = accountNumber;
            _isLoading = false;
            notifyListeners();
            return true;
          }
        }
      } on DioException catch (e) {
        // Если API недоступен, просто сохраняем локально
        if (kDebugMode) {
          logDebug('API недоступен, сохраняем только локально: $e');
        }
      }

      // Если API не доступен или не поддерживает, просто сохраняем локально
      _accountNumber = accountNumber;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Ошибка сохранения номера счета: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
