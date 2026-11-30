import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'app_widgets.dart';

final NumberFormat _money = NumberFormat('#,##0.00', 'ru');

enum DebtKind { customer, supplier }

/// История платежей по долгу: когда, сколько, кто принял и какой остался долг.
/// Файл одинаков в приложениях seller и shop_owner.
Future<void> showDebtPayments(
  BuildContext context, {
  required DebtKind kind,
  required int debtId,
  required String title,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.backgroundPrimary,
    builder: (_) => _DebtPaymentsSheet(kind: kind, debtId: debtId, title: title),
  );
}

class _DebtPaymentsSheet extends StatefulWidget {
  final DebtKind kind;
  final int debtId;
  final String title;

  const _DebtPaymentsSheet({required this.kind, required this.debtId, required this.title});

  @override
  State<_DebtPaymentsSheet> createState() => _DebtPaymentsSheetState();
}

class _DebtPaymentsSheetState extends State<_DebtPaymentsSheet> {
  late Future<List<Map<String, dynamic>>> _future = _load();

  Future<List<Map<String, dynamic>>> _load() async {
    final base = widget.kind == DebtKind.customer ? '/customer-debts' : '/supplier-debts';
    final response = await ApiService().get('$base/${widget.debtId}/payments');
    return (response.data as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
  }

  double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('История платежей', style: AppTheme.display(size: 18)),
              const SizedBox(height: 2),
              Text(widget.title, style: AppTheme.body(size: 14, color: AppTheme.textSecondary)),
              const SizedBox(height: 16),
              Flexible(
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'История загружается только при подключении к интернету.',
                            textAlign: TextAlign.center,
                            style: AppTheme.body(size: 14, color: AppTheme.textSecondary),
                          ),
                          TextButton(
                            onPressed: () => setState(() => _future = _load()),
                            child: const Text('Повторить'),
                          ),
                        ],
                      );
                    }
                    final payments = snapshot.data ?? const [];
                    if (payments.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          'Платежей пока не было. Записи появляются с момента обновления приложения.',
                          textAlign: TextAlign.center,
                          style: AppTheme.body(size: 14, color: AppTheme.textSecondary),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: payments.length,
                      separatorBuilder: (_, __) => const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: DashedLine(),
                      ),
                      itemBuilder: (context, i) {
                        final p = payments[i];
                        final date = DateTime.tryParse('${p['createdAt']}')?.toLocal();
                        final user = p['user'] as Map?;
                        final who = (user?['fullName']?.toString().isNotEmpty ?? false)
                            ? user!['fullName'].toString()
                            : user?['username']?.toString();
                        final note = p['note']?.toString();
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    date == null ? '—' : DateFormat('d MMMM yyyy, HH:mm', 'ru').format(date),
                                    style: AppTheme.body(size: 14, weight: FontWeight.w600),
                                  ),
                                  if (who != null || (note != null && note.isNotEmpty))
                                    Text(
                                      [if (who != null) who, if (note != null && note.isNotEmpty) note].join(', '),
                                      style: AppTheme.body(size: 13, color: AppTheme.textSecondary),
                                    ),
                                  Text(
                                    'Остаток: ${_money.format(_num(p['remainingAfter']))}',
                                    style: AppTheme.mono(size: 12.5, weight: FontWeight.w400, color: AppTheme.textTertiary),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '+ ${_money.format(_num(p['amount']))}',
                              style: AppTheme.mono(size: 16, color: AppTheme.secondaryColor),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
