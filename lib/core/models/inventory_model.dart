class InventoryModel {
  final int id;
  final int shopId;
  final int userId;
  final String? notes;
  final bool isCompleted;
  final DateTime createdAt;
  final DateTime? completedAt;
  final List<InventoryItemModel> items;

  InventoryModel({
    required this.id,
    required this.shopId,
    required this.userId,
    this.notes,
    required this.isCompleted,
    required this.createdAt,
    this.completedAt,
    required this.items,
  });

  factory InventoryModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    bool parseBool(dynamic value) {
      if (value == null) return false;
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) return value.toLowerCase() == 'true' || value == '1';
      return false;
    }

    return InventoryModel(
      id: parseInt(json['id']),
      shopId: parseInt(json['shopId']),
      userId: parseInt(json['userId']),
      notes: json['notes']?.toString(),
      isCompleted: parseBool(json['isCompleted']),
      createdAt: DateTime.parse(json['createdAt'].toString()),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'].toString())
          : null,
      items: (json['items'] as List?)
              ?.map((item) => InventoryItemModel.fromJson(item))
              .toList() ??
          [],
    );
  }
}

class InventoryItemModel {
  final int id;
  final int inventoryId;
  final int productId;
  final String? productName;
  final String? barcode;
  final String? category;
  final int expectedQuantity;
  final int actualQuantity;
  final int difference;

  InventoryItemModel({
    required this.id,
    required this.inventoryId,
    required this.productId,
    this.productName,
    this.barcode,
    this.category,
    required this.expectedQuantity,
    required this.actualQuantity,
    required this.difference,
  });

  factory InventoryItemModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    // Обработка вложенного объекта product
    String? productName;
    String? barcode;
    String? category;

    if (json['product'] != null) {
      final product = json['product'] as Map<String, dynamic>;
      productName = product['name']?.toString();
      barcode = product['barcode']?.toString();
      category = product['category']?.toString();
    } else {
      productName = json['productName']?.toString();
      barcode = json['barcode']?.toString();
      category = json['category']?.toString();
    }

    return InventoryItemModel(
      id: parseInt(json['id']),
      inventoryId: parseInt(json['inventoryId']),
      productId: parseInt(json['productId']),
      productName: productName,
      barcode: barcode,
      category: category,
      expectedQuantity: parseInt(json['expectedQuantity']),
      actualQuantity: parseInt(json['actualQuantity']),
      difference: parseInt(json['difference']),
    );
  }
}

class InventoryReportModel {
  final int inventoryId;
  final int shopId;
  final String shopName;
  final DateTime createdAt;
  final DateTime? completedAt;
  final bool isCompleted;
  final String? notes;
  final int totalItems;
  final int itemsWithDifference;
  final int totalDifference;
  final List<Map<String, dynamic>> discrepancies;
  final List<Map<String, dynamic>> items;

  InventoryReportModel({
    required this.inventoryId,
    required this.shopId,
    required this.shopName,
    required this.createdAt,
    this.completedAt,
    required this.isCompleted,
    this.notes,
    required this.totalItems,
    required this.itemsWithDifference,
    required this.totalDifference,
    required this.discrepancies,
    required this.items,
  });

  factory InventoryReportModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value) {
      if (value == null) return 0;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? 0;
      return 0;
    }

    bool parseBool(dynamic value) {
      if (value == null) return false;
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) return value.toLowerCase() == 'true' || value == '1';
      return false;
    }

    return InventoryReportModel(
      inventoryId: parseInt(json['inventoryId']),
      shopId: parseInt(json['shopId']),
      shopName: json['shopName']?.toString() ?? '',
      createdAt: DateTime.parse(json['createdAt'].toString()),
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'].toString())
          : null,
      isCompleted: parseBool(json['isCompleted']),
      notes: json['notes']?.toString(),
      totalItems: parseInt(json['totalItems']),
      itemsWithDifference: parseInt(json['itemsWithDifference']),
      totalDifference: parseInt(json['totalDifference']),
      discrepancies: (json['discrepancies'] as List?)
              ?.map((item) => item as Map<String, dynamic>)
              .toList() ??
          [],
      items: (json['items'] as List?)
              ?.map((item) => item as Map<String, dynamic>)
              .toList() ??
          [],
    );
  }
}
