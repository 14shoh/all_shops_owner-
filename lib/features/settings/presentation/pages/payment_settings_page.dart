import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../config/app_config.dart';

class PaymentSettingsPage extends StatefulWidget {
  const PaymentSettingsPage({super.key});

  @override
  State<PaymentSettingsPage> createState() => _PaymentSettingsPageState();
}

class _PaymentSettingsPageState extends State<PaymentSettingsPage> {
  final TextEditingController _accountNumberController = TextEditingController();
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPaymentAccount();
  }

  @override
  void dispose() {
    _accountNumberController.dispose();
    super.dispose();
  }

  Future<void> _loadPaymentAccount() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        setState(() {
          _error = 'Магазин не назначен';
          _isLoading = false;
        });
        return;
      }

      // По требованию: номер для QR хранится в таблице shops.phone
      final response = await _apiService.get('/shops/$shopId/phone');

      if (response.statusCode == 200) {
        final data = response.data;
        setState(() {
          _accountNumberController.text = data['phone'] ?? '';
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'Ошибка загрузки настроек';
          _isLoading = false;
        });
      }
    } on DioException catch (e) {
      String errorMessage = 'Ошибка подключения к серверу';
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Превышено время ожидания. Проверьте подключение к интернету';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Ошибка подключения к серверу. Проверьте, что бэкенд запущен на ${AppConfig.baseUrl}';
      } else if (e.response != null) {
        errorMessage = 'Ошибка сервера: ${e.response?.statusCode} - ${e.response?.statusMessage ?? e.message}';
      } else {
        errorMessage = 'Ошибка подключения: ${e.message}';
      }
      setState(() {
        _error = errorMessage;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Неожиданная ошибка: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _savePaymentAccount() async {
    if (_accountNumberController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Введите номер счета или телефона'),
          backgroundColor: const Color(0xFFE0A019),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final shopId = await _storageService.getShopId();
      if (shopId == null) {
        setState(() {
          _error = 'Магазин не назначен';
          _isSaving = false;
        });
        return;
      }

      final response = await _apiService.patch('/shops/$shopId/phone', data: {
        'phone': _accountNumberController.text.trim(),
      });

      if (response.statusCode == 200) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Номер для QR успешно сохранен'),
            backgroundColor: const Color(0xFF2E9467),
          ),
        );
      } else {
        setState(() {
          _error = 'Ошибка сохранения';
          _isSaving = false;
        });
      }
    } on DioException catch (e) {
      String errorMessage = 'Ошибка подключения к серверу';
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        errorMessage = 'Превышено время ожидания. Проверьте подключение к интернету';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'Ошибка подключения к серверу. Проверьте, что бэкенд запущен на ${AppConfig.baseUrl}';
      } else if (e.response != null) {
        errorMessage = 'Ошибка сервера: ${e.response?.statusCode} - ${e.response?.statusMessage ?? e.message}';
      } else {
        errorMessage = 'Ошибка подключения: ${e.message}';
      }
      setState(() {
        _error = errorMessage;
        _isSaving = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Неожиданная ошибка: ${e.toString()}';
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF3F1),
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
              decoration: const BoxDecoration(
                color: Color(0xFF0B7A75),
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Настройки оплаты',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Номер счета для QR кода',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_error != null)
                            Container(
                              padding: const EdgeInsets.all(16),
                              margin: const EdgeInsets.only(bottom: 24),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9E1E7),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFE8A9B9)!),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline_rounded, color: const Color(0xFF8E1A39)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: TextStyle(color: const Color(0xFF8E1A39)),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Color(0xFF0B7A75),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.account_balance_wallet_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    const Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Номер счета/телефона',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF13233A),
                                            ),
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            'Используется для генерации QR кода оплаты',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: Color(0xFF4B5B70),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                TextField(
                                  controller: _accountNumberController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    labelText: 'Номер счета или телефона',
                                    hintText: '9762000121115488',
                                    prefixIcon: const Icon(Icons.phone_rounded, color: Color(0xFF0B7A75)),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(color: Color(0xFFD6DFDC)),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(color: Color(0xFFD6DFDC)),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: const BorderSide(color: Color(0xFF0B7A75), width: 2),
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xFFF4F8F6),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDDF0EC),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: const Color(0xFFB5DDD6)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.info_outline_rounded, color: Color(0xFF2F5FD0), size: 20),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          'Этот номер будет использоваться в QR коде для оплаты. Формат: http://pay.expresspay.tj/?A={номер}&s={сумма}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: const Color(0xFF2F5FD0),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),

            // Save Button
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _savePaymentAccount,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0B7A75),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.save_rounded, size: 24),
                            SizedBox(width: 8),
                            Text(
                              'Сохранить',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
