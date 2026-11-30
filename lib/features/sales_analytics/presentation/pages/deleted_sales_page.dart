import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/constants/app_constants.dart';

class DeletedSalesPage extends StatefulWidget {
  const DeletedSalesPage({super.key});

  @override
  State<DeletedSalesPage> createState() => _DeletedSalesPageState();
}

class _DeletedSalesPageState extends State<DeletedSalesPage> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();
  
  bool _isLoading = false;
  Map<String, dynamic>? _statistics;

  @override
  void initState() {
    super.initState();
    _loadStatistics();
  }

  Future<void> _loadStatistics() async {
    setState(() => _isLoading = true);
    
    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        setState(() => _isLoading = false);
        return;
      }

      final response = await _apiService.get(
        '/sales/deleted/statistics',
        queryParameters: {'shopId': shopId},
      );

      if (response.statusCode == 200 && mounted) {
        setState(() {
          _statistics = response.data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка: $e'), backgroundColor: const Color(0xFFB8234A)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F6),
      appBar: AppBar(
        title: const Text('Удалённые продажи'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _statistics == null
              ? const Center(child: Text('Нет данных'))
              : RefreshIndicator(
                  onRefresh: _loadStatistics,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Статистика
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Всего удалено',
                                '${_statistics!['totalDeleted']}',
                                const Color(0xFFE0A019),
                                Icons.delete_sweep_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                'Сумма',
                                '${(_statistics!['totalAmount'] as num).toStringAsFixed(0)} ${AppConstants.currencySymbol}',
                                const Color(0xFFB8234A),
                                Icons.attach_money_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'Сегодня',
                                '${_statistics!['deletedToday']}',
                                const Color(0xFF2F5FD0),
                                Icons.today_rounded,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                'Сумма сегодня',
                                '${(_statistics!['amountToday'] as num).toStringAsFixed(0)} ${AppConstants.currencySymbol}',
                                const Color(0xFF075955),
                                Icons.calendar_today_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        
                        // Список удалённых продаж
                        const Text(
                          'Последние удалённые',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        if (_statistics!['recentDeleted'].isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(32),
                              child: Text('Нет удалённых продаж'),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: (_statistics!['recentDeleted'] as List).length,
                            itemBuilder: (context, index) {
                              final sale = (_statistics!['recentDeleted'] as List)[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Продажа #${sale['id']}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          Text(
                                            '${(sale['totalAmount'] as num).toStringAsFixed(2)} ${AppConstants.currencySymbol}',
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFFB8234A),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(Icons.person, size: 16, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Продавец: ${sale['seller']['username']}',
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.delete, size: 16, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Удалил: ${sale['deleter']?['username'] ?? 'N/A'}',
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Создана: ${DateFormat('dd.MM.yyyy HH:mm').format(DateTime.parse(sale['createdAt']))}',
                                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(Icons.access_time, size: 16, color: const Color(0xFFB8234A)),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Удалена: ${DateFormat('dd.MM.yyyy HH:mm').format(DateTime.parse(sale['deletedAt']))}',
                                            style: const TextStyle(fontSize: 12, color: const Color(0xFFB8234A)),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
