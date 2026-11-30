import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/api_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/expiry_widgets.dart';

/// Экран «Сроки годности»: просроченные партии и те, что скоро истекут.
/// Файл одинаков в приложениях seller и shop_owner.
///
/// Показывается только магазинам с учётом сроков (аптеки, продукты).
class ExpiryPage extends StatefulWidget {
  const ExpiryPage({super.key});

  @override
  State<ExpiryPage> createState() => _ExpiryPageState();
}

enum _Filter { all, expired, soon }

final NumberFormat _money = NumberFormat('#,##0.00', 'ru');
final NumberFormat _qty = NumberFormat('#,##0.##', 'ru');
final DateFormat _date = DateFormat('dd.MM.yyyy');

class _ExpiryPageState extends State<ExpiryPage> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final response = await ApiService().get('/products/expiring');
      if (!mounted) return;
      setState(() {
        _data = Map<String, dynamic>.from(response.data as Map);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Список сроков загружается только при подключении к интернету.';
      });
    }
  }

  List<Map<String, dynamic>> get _items =>
      ((_data?['items'] as List?) ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

  String _unit(dynamic weight) {
    final w = weight is num ? weight.toDouble() : double.tryParse('$weight');
    if (w == null) return 'шт';
    if ((w - AppConstants.weightMarkerKg).abs() < 0.1) return 'кг';
    if ((w - AppConstants.weightMarkerLiters).abs() < 0.1) return 'л';
    return 'шт';
  }

  Future<void> _writeOff(Map<String, dynamic> item) async {
    final available = (item['quantity'] as num).toDouble();
    final unit = _unit(item['weight']);
    final controller = TextEditingController(text: _qty.format(available).replaceAll(' ', ''));

    final quantity = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Списать партию?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item['name']}, годен до ${_date.format(parseApiDate(item['expiresAt'])!)}. '
              'Списанный товар уйдёт с остатка и не будет продаваться.',
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: 'Сколько списать, $unit', helperText: 'В партии: ${_qty.format(available)} $unit'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.errorColor, minimumSize: const Size(110, 44)),
            onPressed: () {
              final v = double.tryParse(controller.text.trim().replaceAll(',', '.').replaceAll(' ', ''));
              if (v == null || v <= 0 || v > available + 0.001) return;
              Navigator.pop(ctx, v);
            },
            child: const Text('Списать'),
          ),
        ],
      ),
    );
    if (quantity == null) return;

    try {
      await ApiService().post(
        '/products/batches/${item['batchId']}/write-off',
        data: {'quantity': quantity, 'reason': (item['daysLeft'] as num) < 0 ? 'просрочено' : 'истекает срок'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Списано: ${item['name']}, ${_qty.format(quantity)} $unit')),
      );
      _load();
    } on DioException catch (e) {
      if (!mounted) return;
      final msg = (e.response?.data is Map) ? (e.response!.data as Map)['message'] : null;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.response == null ? 'Нет связи с сервером. Списать можно только онлайн.' : (msg?.toString() ?? 'Не удалось списать')),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сроки годности')),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading && _data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _data == null) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          const Icon(Icons.cloud_off_rounded, size: 40, color: AppTheme.textTertiary),
          const SizedBox(height: 12),
          Text(_error!, textAlign: TextAlign.center, style: AppTheme.body(size: 15, color: AppTheme.textSecondary)),
          const SizedBox(height: 12),
          Center(child: TextButton(onPressed: _load, child: const Text('Повторить'))),
        ],
      );
    }

    final enabled = _data?['enabled'] == true;
    final warnDays = (_data?['warnDays'] as num?)?.toInt() ?? 30;
    if (!enabled) {
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 60),
          Text(
            'Учёт сроков годности для этого магазина выключен. Его включает администратор в настройках магазина.',
            textAlign: TextAlign.center,
            style: AppTheme.body(size: 15, color: AppTheme.textSecondary),
          ),
        ],
      );
    }

    final all = _items;
    final expired = all.where((i) => i['status'] == 'expired').toList();
    final soon = all.where((i) => i['status'] != 'expired').toList();
    final shown = switch (_filter) {
      _Filter.all => all,
      _Filter.expired => expired,
      _Filter.soon => soon,
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        ReceiptCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReceiptRow(
                label: 'Просрочено партий',
                value: '${expired.length}',
                valueColor: expired.isEmpty ? null : AppTheme.errorColor,
              ),
              if (expired.isNotEmpty)
                ReceiptRow(
                  label: 'на сумму',
                  value: _money.format((_data?['expiredValue'] as num?) ?? 0),
                  valueColor: AppTheme.errorColor,
                ),
              ReceiptRow(label: 'Истекает за $warnDays дн.', value: '${soon.length}'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SegmentedButton<_Filter>(
          segments: [
            ButtonSegment(value: _Filter.all, label: Text('Все ${all.length}')),
            ButtonSegment(value: _Filter.expired, label: Text('Просрочено ${expired.length}')),
            ButtonSegment(value: _Filter.soon, label: Text('Скоро ${soon.length}')),
          ],
          selected: {_filter},
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: AppTheme.accentColor,
            selectedForegroundColor: AppTheme.inkColor,
            textStyle: AppTheme.body(size: 13.5, weight: FontWeight.w600),
          ),
          onSelectionChanged: (v) => setState(() => _filter = v.first),
        ),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                const Icon(Icons.verified_rounded, size: 40, color: AppTheme.primaryColor),
                const SizedBox(height: 10),
                Text(
                  _filter == _Filter.expired
                      ? 'Просроченных товаров нет.'
                      : 'Всё в порядке: ничего не истекает в ближайшие $warnDays дн.',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 15, color: AppTheme.textSecondary),
                ),
              ],
            ),
          )
        else
          for (final item in shown) _buildItem(item),
      ],
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final days = (item['daysLeft'] as num).toInt();
    final expiresAt = parseApiDate(item['expiresAt'])!;
    final isExpired = days < 0;
    final unit = _unit(item['weight']);
    final size = item['size']?.toString();
    final accent = isExpired ? AppTheme.errorColor : (days <= 7 ? AppTheme.accentDeep : AppTheme.textSecondary);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 44,
              decoration: BoxDecoration(
                color: isExpired ? AppTheme.errorColor : (days <= 7 ? AppTheme.accentColor : AppTheme.borderColor),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item['name']}${size != null && size.isNotEmpty ? ' ($size)' : ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(size: 15, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_qty.format(item['quantity'])} $unit, годен до ${_date.format(expiresAt)}',
                    style: AppTheme.mono(size: 12.5, weight: FontWeight.w400, color: AppTheme.textSecondary),
                  ),
                  Text(
                    daysLeftText(days),
                    style: AppTheme.body(size: 13, weight: FontWeight.w600, color: accent),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => _writeOff(item),
              style: TextButton.styleFrom(foregroundColor: isExpired ? AppTheme.errorColor : AppTheme.textSecondary),
              child: const Text('Списать'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Сводка по срокам для главных экранов: сколько просрочено и сколько скоро истечёт.
class ExpirySummary {
  final bool enabled;
  final int expired;
  final int soon;
  final int warnDays;

  const ExpirySummary({required this.enabled, required this.expired, required this.soon, required this.warnDays});

  static Future<ExpirySummary?> load() async {
    try {
      final response = await ApiService().get('/products/expiring');
      final d = response.data as Map;
      return ExpirySummary(
        enabled: d['enabled'] == true,
        expired: (d['expiredCount'] as num?)?.toInt() ?? 0,
        soon: (d['soonCount'] as num?)?.toInt() ?? 0,
        warnDays: (d['warnDays'] as num?)?.toInt() ?? 30,
      );
    } catch (_) {
      return null;
    }
  }
}
