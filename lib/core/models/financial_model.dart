class FinancialAnalyticsModel {
  final String period;
  final DateTime startDate;
  final DateTime endDate;
  final double revenue;
  final double costOfGoods; // себестоимость (закупочная сумма проданных товаров)
  final double expenses;
  final double netProfit;
  final int salesCount;
  final int expensesCount;

  FinancialAnalyticsModel({
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.revenue,
    this.costOfGoods = 0.0,
    required this.expenses,
    required this.netProfit,
    required this.salesCount,
    required this.expensesCount,
  });

  factory FinancialAnalyticsModel.fromJson(Map<String, dynamic> json) {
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

    return FinancialAnalyticsModel(
      period: json['period']?.toString() ?? 'day',
      startDate: DateTime.parse(json['startDate'].toString()),
      endDate: DateTime.parse(json['endDate'].toString()),
      revenue: parseDouble(json['revenue']),
      costOfGoods: parseDouble(json['costOfGoods']),
      expenses: parseDouble(json['expenses']),
      netProfit: parseDouble(json['netProfit']),
      salesCount: parseInt(json['salesCount']),
      expensesCount: parseInt(json['expensesCount']),
    );
  }
}

class ExpenseModel {
  final int id;
  final double amount;
  final String description;
  final String? category;
  final DateTime createdAt;

  ExpenseModel({
    required this.id,
    required this.amount,
    required this.description,
    this.category,
    required this.createdAt,
  });

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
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

    return ExpenseModel(
      id: parseInt(json['id']),
      amount: parseDouble(json['amount']),
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString(),
      createdAt: DateTime.parse(json['createdAt'].toString()),
    );
  }
}
