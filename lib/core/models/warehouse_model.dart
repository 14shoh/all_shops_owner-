import '../constants/app_constants.dart';

class WarehouseStatusModel {
  final int shopId;
  final String shopName;
  final int totalProducts;
  final int totalQuantity;
  final double totalValue;
  final List<CategoryStatModel> categories;
  final List<ProductStatModel> products;

  WarehouseStatusModel({
    required this.shopId,
    required this.shopName,
    required this.totalProducts,
    required this.totalQuantity,
    required this.totalValue,
    required this.categories,
    required this.products,
  });

  factory WarehouseStatusModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    return WarehouseStatusModel(
      shopId: parseInt(json['shopId']),
      shopName: json['shopName']?.toString() ?? '',
      totalProducts: parseInt(json['totalProducts']),
      totalQuantity: parseInt(json['totalQuantity']),
      totalValue: parseDouble(json['totalValue']),
      categories: (json['categories'] as List?)
              ?.map((item) => CategoryStatModel.fromJson(item))
              .toList() ??
          [],
      products: (json['products'] as List?)
              ?.map((item) => ProductStatModel.fromJson(item))
              .toList() ??
          [],
    );
  }
}

class CategoryStatModel {
  final String category;
  final int count;
  final num quantity;
  final double value;

  CategoryStatModel({
    required this.category,
    required this.count,
    required this.quantity,
    required this.value,
  });

  factory CategoryStatModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    num parseNum(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value;
      if (value is String) return double.tryParse(value) ?? 0;
      return 0;
    }

    return CategoryStatModel(
      category: json['category']?.toString() ?? '',
      count: parseInt(json['count']),
      quantity: parseNum(json['quantity']),
      value: parseDouble(json['value']),
    );
  }
}

class ProductStatModel {
  final int id;
  final String name;
  final String? category;
  final num quantity; // в кг/л/шт (дробные для кг/л)
  final double? weight; // маркер единицы
  final double purchasePrice;
  final double totalValue;

  ProductStatModel({
    required this.id,
    required this.name,
    this.category,
    required this.quantity,
    this.weight,
    required this.purchasePrice,
    required this.totalValue,
  });

  /// Единица: weight null=шт, 1=кг, 2=л. quantity хранится в этих же единицах
  String get quantityUnit {
    if (weight == null) return AppConstants.unitPieces;
    if ((weight! - AppConstants.weightMarkerKg).abs() < 0.1) return AppConstants.unitKg;
    if ((weight! - AppConstants.weightMarkerLiters).abs() < 0.1) return AppConstants.unitLiters;
    return AppConstants.unitPieces;
  }

  /// Количество для отображения (quantity уже в кг/л/шт)
  double get displayQuantity {
    return quantity.toDouble();
  }

  /// Стоимость: quantity * purchasePrice (все единицы)
  double get computedTotalValue {
    return quantity * purchasePrice;
  }

  factory ProductStatModel.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic value) {
      if (value == null) return 0.0;
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    num parseNum(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value;
      if (value is String) return double.tryParse(value) ?? 0;
      return 0;
    }

    return ProductStatModel(
      id: parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString(),
      quantity: parseNum(json['quantity']),
      // weight: null=шт, 1=кг (qty в кг), 2=л (qty в л)
      // MySQL DECIMAL может прийти как строка "1.00", число 1 или null
      weight: (json['weight'] != null && json['weight'].toString() != 'null')
          ? parseDouble(json['weight'])
          : null,
      purchasePrice: parseDouble(json['purchasePrice']),
      totalValue: parseDouble(json['totalValue']),
    );
  }
}
