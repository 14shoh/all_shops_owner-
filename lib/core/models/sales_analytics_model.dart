class TopProductModel {
  final int productId;
  final String productName;
  final String? barcode;
  final int totalQuantity;
  final double totalRevenue;
  final int salesCount;

  TopProductModel({
    required this.productId,
    required this.productName,
    this.barcode,
    required this.totalQuantity,
    required this.totalRevenue,
    required this.salesCount,
  });

  factory TopProductModel.fromJson(Map<String, dynamic> json) {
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

    return TopProductModel(
      productId: parseInt(json['productId']),
      productName: json['productName']?.toString() ?? '',
      barcode: json['barcode']?.toString(),
      totalQuantity: parseInt(json['totalQuantity']),
      totalRevenue: parseDouble(json['totalRevenue']),
      salesCount: parseInt(json['salesCount']),
    );
  }
}

class UnsoldProductModel {
  final int id;
  final String name;
  final String? barcode;
  final String? category;
  final int quantity;
  final double purchasePrice;
  final double totalValue;

  UnsoldProductModel({
    required this.id,
    required this.name,
    this.barcode,
    this.category,
    required this.quantity,
    required this.purchasePrice,
    required this.totalValue,
  });

  factory UnsoldProductModel.fromJson(Map<String, dynamic> json) {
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

    return UnsoldProductModel(
      id: parseInt(json['id']),
      name: json['name']?.toString() ?? '',
      barcode: json['barcode']?.toString(),
      category: json['category']?.toString(),
      quantity: parseInt(json['quantity']),
      purchasePrice: parseDouble(json['purchasePrice']),
      totalValue: parseDouble(json['totalValue']),
    );
  }
}
