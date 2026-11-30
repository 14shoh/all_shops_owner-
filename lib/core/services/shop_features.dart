import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

/// Возможности магазина, которые администратор включает в панели
/// («Настройки → Возможности магазина»). Раньше приложения их не читали,
/// и переключатели ни на что не влияли.
///
/// Файл одинаков в приложениях seller и shop_owner.
class ShopFeatures {
  final bool sizes;
  final bool weight;
  final bool barcode;
  final bool categories;

  /// Учёт сроков годности (аптеки, продукты). По умолчанию выключен:
  /// продавец обувного магазина не должен видеть ничего про сроки.
  final bool expiry;

  /// За сколько дней предупреждать об окончании срока
  final int expiryWarnDays;

  const ShopFeatures({
    this.sizes = true,
    this.weight = true,
    this.barcode = true,
    this.categories = true,
    this.expiry = false,
    this.expiryWarnDays = 30,
  });

  /// Так приложение ведёт себя, пока настройки не загружены: обычные поля видны,
  /// сроки годности — нет.
  static const all = ShopFeatures();

  factory ShopFeatures.fromJson(Map<String, dynamic> json) {
    bool flag(String key) => json[key] == null ? true : json[key] == true || json[key] == 1;
    return ShopFeatures(
      sizes: flag('enableSizes'),
      weight: flag('enableWeight'),
      barcode: flag('enableBarcode'),
      categories: flag('enableCategories'),
      expiry: json['enableExpiry'] == true || json['enableExpiry'] == 1,
      expiryWarnDays: (json['expiryWarnDays'] as num?)?.toInt() ?? 30,
    );
  }

  Map<String, dynamic> toJson() => {
        'enableSizes': sizes,
        'enableWeight': weight,
        'enableBarcode': barcode,
        'enableCategories': categories,
        'enableExpiry': expiry,
        'expiryWarnDays': expiryWarnDays,
      };

  static const _cacheKey = 'shop_features_v1';

  /// Последние известные настройки — работают и без интернета.
  static Future<ShopFeatures> cached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null) return all;
      return ShopFeatures.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return all;
    }
  }

  /// Свежие настройки с сервера; при ошибке — сохранённые.
  static Future<ShopFeatures> load(int shopId) async {
    try {
      final response = await ApiService().get('/shop-settings/$shopId');
      final features = ShopFeatures.fromJson(Map<String, dynamic>.from(response.data as Map));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(features.toJson()));
      return features;
    } catch (_) {
      return cached();
    }
  }
}

/// Справочник категорий из админ-панели (кешируется на телефоне).
class CategoryCatalog {
  static const _cacheKey = 'category_catalog_v1';
  static List<String>? _memory;

  static Future<List<String>> load() async {
    if (_memory != null) return _memory!;
    final prefs = await SharedPreferences.getInstance();
    try {
      final response = await ApiService().get('/categories');
      final names = (response.data as List)
          .map((c) => (c is Map ? c['name'] : null)?.toString().trim() ?? '')
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList()
        ..sort();
      await prefs.setStringList(_cacheKey, names);
      return _memory = names;
    } catch (_) {
      return _memory = prefs.getStringList(_cacheKey) ?? const [];
    }
  }
}
