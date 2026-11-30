import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../constants/app_constants.dart';
import 'api_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();
  
  Future<void> saveToken(String token) async {
    ApiService().resetToken(); // новый токен подхватится следующим запросом
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.tokenKey, token);
  }
  
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(AppConstants.tokenKey);
  }
  
  Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(userData));
    if (userData['shopId'] != null) {
      await prefs.setInt(AppConstants.shopIdKey, userData['shopId']);
    }
  }
  
  Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final userDataJson = prefs.getString('user_data');
    if (userDataJson != null) {
      try {
        return jsonDecode(userDataJson) as Map<String, dynamic>;
      } catch (e) {
        return null;
      }
    }
    return null;
  }
  
  Future<void> saveShopId(int shopId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.shopIdKey, shopId);
  }
  
  Future<int?> getShopId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(AppConstants.shopIdKey);
  }
  
  /// Выход: удаляет вход и закешированные данные магазина, но сохраняет
  /// очереди неотправленных операций (офлайн-продажи, товары, платежи).
  /// Раньше здесь вызывался prefs.clear(), и при выходе без интернета
  /// неотправленные продажи пропадали безвозвратно.
  Future<void> clearAll() async {
    ApiService().resetToken();
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (!_isPendingQueueKey(key)) {
        await prefs.remove(key);
      }
    }
  }

  static bool _isPendingQueueKey(String key) {
    return key.startsWith('pending_') ||
        key.contains('_id_mapping') ||
        key == 'sync_queue';
  }
}
