import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/product_model.dart';
import '../../../../core/services/api_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/widgets/expiry_widgets.dart';
import '../../../../core/services/shop_features.dart';

final NumberFormat _money = NumberFormat('#,##0.00', 'ru');

double? _parse(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

/// Приход товара от поставщика. Возвращает true, если приход оформлен.
Future<bool> showReceiveStock(BuildContext context, ProductModel product) async {
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.backgroundPrimary,
    builder: (_) => _ReceiveStockSheet(product: product),
  );
  return done == true;
}

class _ReceiveStockSheet extends StatefulWidget {
  final ProductModel product;

  const _ReceiveStockSheet({required this.product});

  @override
  State<_ReceiveStockSheet> createState() => _ReceiveStockSheetState();
}

class _ReceiveStockSheetState extends State<_ReceiveStockSheet> {
  final _formKey = GlobalKey<FormState>();
  final _qty = TextEditingController();
  late final _price = TextEditingController(text: widget.product.purchasePrice.toStringAsFixed(2));
  final _supplier = TextEditingController();
  final _paid = TextEditingController();
  bool _paidInFull = true;
  bool _expiryEnabled = false;
  DateTime? _expiresAt;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_qty, _price, _paid]) {
      c.addListener(() => setState(() {}));
    }
    // Поле срока показываем только магазинам с учётом сроков (аптеки, продукты)
    ShopFeatures.cached().then((f) {
      if (mounted) setState(() => _expiryEnabled = f.expiry);
    });
  }

  @override
  void dispose() {
    for (final c in [_qty, _price, _supplier, _paid]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _cost => (_parse(_qty.text) ?? 0) * (_parse(_price.text) ?? 0);

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _sending = true;
      _error = null;
    });

    final price = _parse(_price.text)!;
    final body = <String, dynamic>{
      'quantity': _parse(_qty.text),
      if ((price - widget.product.purchasePrice).abs() > 0.001) 'purchasePrice': price,
      if (_expiresAt != null) 'expiresAt': toApiDate(_expiresAt!),
      if (!_paidInFull && _supplier.text.trim().isNotEmpty) ...{
        'supplierName': _supplier.text.trim(),
        'paidNow': _parse(_paid.text) ?? 0,
      },
    };

    try {
      final response = await ApiService().post('/products/${widget.product.id}/receive', data: body);
      final debt = (response.data as Map?)?['supplierDebt'] as Map?;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(debt == null
            ? 'Приход оформлен'
            : 'Приход оформлен, долг «${debt['supplierName']}»: ${_money.format(debt['remainingAmount'] ?? 0)} ${AppConstants.currencySymbol}'),
      ));
      Navigator.pop(context, true);
    } on DioException catch (e) {
      final msg = (e.response?.data is Map) ? (e.response!.data as Map)['message'] : null;
      setState(() {
        _sending = false;
        _error = e.response == null
            ? 'Нет связи с сервером. Приход оформляется только онлайн.'
            : (msg is List ? msg.join('. ') : (msg?.toString() ?? 'Не удалось оформить приход'));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final unit = widget.product.unitType;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Приход товара', style: AppTheme.display(size: 18)),
              const SizedBox(height: 2),
              Text(
                '${widget.product.name}, сейчас на складе: ${NumberFormat('#,##0.##', 'ru').format(widget.product.quantity)} $unit',
                style: AppTheme.body(size: 14, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 18),
              if (_error != null) ...[
                Text(_error!, style: AppTheme.body(size: 14, color: AppTheme.errorColor)),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _qty,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'Пришло, $unit'),
                      validator: (v) => (_parse(v ?? '') ?? 0) <= 0 ? 'Сколько пришло?' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: 'Цена за $unit'),
                      validator: (v) => (_parse(v ?? '') ?? -1) < 0 ? 'Укажите цену' : null,
                    ),
                  ),
                ],
              ),
              if (_expiryEnabled) ...[
                const SizedBox(height: 14),
                // Свежая поставка — отдельная партия со своим сроком,
                // старые партии продаются первыми
                ExpiryDateField(value: _expiresAt, onChanged: (d) => setState(() => _expiresAt = d)),
              ],
              const SizedBox(height: 14),
              ReceiptRow(label: 'Сумма прихода', value: _money.format(_cost), emphasized: true),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _paidInFull,
                onChanged: (v) => setState(() => _paidInFull = v),
                title: Text('Оплачено полностью', style: AppTheme.body(size: 15, weight: FontWeight.w600)),
                subtitle: Text(
                  _paidInFull ? 'Долг поставщику не появится' : 'Остаток запишется в долги фирмам',
                  style: AppTheme.body(size: 13, color: AppTheme.textSecondary),
                ),
              ),
              if (!_paidInFull) ...[
                const SizedBox(height: 6),
                TextFormField(
                  controller: _supplier,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(labelText: 'Поставщик'),
                  validator: (v) => !_paidInFull && (v ?? '').trim().isEmpty ? 'Кому вы должны?' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _paid,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Заплачено сразу', hintText: '0'),
                  validator: (v) {
                    final paid = _parse(v ?? '') ?? 0;
                    if (paid < 0) return 'Не может быть меньше нуля';
                    if (paid > _cost + 0.001) return 'Больше суммы прихода';
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                ReceiptRow(
                  label: 'Долг поставщику',
                  value: _money.format((_cost - (_parse(_paid.text) ?? 0)).clamp(0, double.infinity)),
                  valueColor: AppTheme.errorColor,
                ),
              ],
              const SizedBox(height: 20),
              GradientButton(text: 'Оформить приход', isLoading: _sending, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
