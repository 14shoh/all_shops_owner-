import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/providers/finance_provider.dart';
import '../../../../core/providers/warehouse_provider.dart';
import '../../../../core/providers/debt_provider.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/api_service.dart';
import '../../../expiry/expiry_page.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';

final NumberFormat _money = NumberFormat('#,##0.00', 'ru');

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _periods = <String, String>{
    'day': 'Сегодня',
    'month': 'Месяц',
    'year': 'Год',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh(period: 'day'));
  }

  /// Все блоки грузятся параллельно — раньше обновление шло по очереди.
  Future<void> _refresh({String? period}) async {
    final finance = context.read<FinanceProvider>();
    final warehouse = context.read<WarehouseProvider>();
    final debts = context.read<DebtProvider>();
    final selected = period ?? (_periods.containsKey(finance.selectedPeriod) ? finance.selectedPeriod : 'day');
    await Future.wait([
      finance.loadFinancialAnalytics(period: selected),
      warehouse.loadWarehouseStatus(),
      debts.loadCustomerDebts(),
      debts.loadSupplierDebts(),
    ]);
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: const Text('Чтобы снова войти, понадобятся логин и пароль.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              minimumSize: const Size(96, 44),
            ),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<AuthProvider>().logout();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = context.select<AuthProvider, String>(
      (auth) => auth.user?.fullName?.isNotEmpty == true ? auth.user!.fullName! : (auth.user?.username ?? ''),
    );

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Мой магазин', style: AppTheme.display(size: 24)),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(size: 14, color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Выйти',
                    onPressed: _logout,
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const _Attention(),
              const _CashReceipt(periods: _periods),
              const SizedBox(height: 28),
              const SectionHeader(title: 'Деньги вне кассы'),
              const _MoneyOutside(),
              const SizedBox(height: 28),
              const SectionHeader(title: 'Разделы'),
              _ShortcutTile(
                icon: Icons.query_stats_rounded,
                title: 'Аналитика продаж',
                subtitle: 'Динамика по дням и самые продаваемые товары',
                onTap: () => context.go('/more/sales-analytics'),
              ),
              const SizedBox(height: 10),
              _ShortcutTile(
                icon: Icons.fact_check_rounded,
                title: 'Инвентаризация',
                subtitle: 'Сверка фактических остатков со складом',
                onTap: () => context.go('/more/inventory'),
              ),
              const SizedBox(height: 10),
              _ShortcutTile(
                icon: Icons.delete_sweep_rounded,
                title: 'Удалённые чеки',
                subtitle: 'Кто и когда отменял продажи',
                onTap: () => context.go('/more/deleted-sales'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «Требует внимания»: товары на исходе и чеки, удалённые сегодня.
/// Показывается, только когда есть что показать.
class _Attention extends StatefulWidget {
  const _Attention();

  @override
  State<_Attention> createState() => _AttentionState();
}

class _AttentionState extends State<_Attention> {
  int _deletedToday = 0;
  double _deletedAmount = 0;
  ExpirySummary? _expiry;

  @override
  void initState() {
    super.initState();
    _loadDeleted();
    ExpirySummary.load().then((s) {
      if (mounted) setState(() => _expiry = s);
    });
  }

  Future<void> _loadDeleted() async {
    try {
      final shopId = context.read<AuthProvider>().user?.shopId;
      if (shopId == null) return;
      final response = await ApiService().get('/sales/deleted/statistics', queryParameters: {'shopId': shopId});
      final data = response.data as Map;
      if (!mounted) return;
      setState(() {
        _deletedToday = (data['deletedToday'] as num?)?.toInt() ?? 0;
        _deletedAmount = (data['amountToday'] as num?)?.toDouble() ?? 0;
      });
    } catch (_) {
      // Без сети блок просто не покажет удалённые чеки
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<WarehouseProvider>().warehouseStatus?.products ?? const [];
    // Порог: 5 штук или 5 кг/л
    final running = products.where((p) => p.quantity > 0 && p.quantity <= 5).length;
    final out = products.where((p) => p.quantity <= 0).length;

    final rows = <Widget>[
      // Сроки годности — только для аптек и продуктовых (если учёт включён)
      if (_expiry?.enabled == true && _expiry!.expired > 0)
        _AttentionRow(
          icon: Icons.event_busy_rounded,
          color: AppTheme.errorColor,
          text: 'Просрочено партий: ${_expiry!.expired} — снять с полки',
          onTap: () => context.push('/more/expiry'),
        ),
      if (_expiry?.enabled == true && _expiry!.soon > 0)
        _AttentionRow(
          icon: Icons.event_note_rounded,
          color: AppTheme.accentColor,
          text: 'Срок истекает в ближайшие ${_expiry!.warnDays} дн.: ${_expiry!.soon}',
          onTap: () => context.push('/more/expiry'),
        ),
      if (out > 0)
        _AttentionRow(
          icon: Icons.remove_shopping_cart_rounded,
          color: AppTheme.errorColor,
          text: 'Закончились: $out ${_plural(out)}',
          onTap: () => context.go('/more/stock'),
        ),
      if (running > 0)
        _AttentionRow(
          icon: Icons.hourglass_bottom_rounded,
          color: AppTheme.accentColor,
          text: 'Заканчиваются: $running ${_plural(running)}',
          onTap: () => context.go('/more/stock'),
        ),
      if (_deletedToday > 0)
        _AttentionRow(
          icon: Icons.delete_sweep_rounded,
          color: AppTheme.errorColor,
          text: 'Сегодня удалено чеков: $_deletedToday на ${_money.format(_deletedAmount)}',
          onTap: () => context.go('/more/deleted-sales'),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: AppCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: rows),
      ),
    );
  }

  static String _plural(int n) {
    final m10 = n % 10, m100 = n % 100;
    if (m10 == 1 && m100 != 11) return 'товар';
    if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return 'товара';
    return 'товаров';
  }
}

class _AttentionRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback onTap;

  const _AttentionRow({required this.icon, required this.color, required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(icon, color: color == AppTheme.accentColor ? AppTheme.accentDeep : color, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: AppTheme.body(size: 14.5, weight: FontWeight.w500))),
            const Icon(Icons.chevron_right_rounded, color: AppTheme.textTertiary),
          ],
        ),
      ),
    );
  }
}

/// Касса за выбранный период в виде чека: выручка → себестоимость → расходы → прибыль.
class _CashReceipt extends StatelessWidget {
  final Map<String, String> periods;

  const _CashReceipt({required this.periods});

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final data = finance.financialData;
    final selected = periods.containsKey(finance.selectedPeriod) ? finance.selectedPeriod : 'day';
    final currency = AppConstants.currencySymbol;

    Widget body;
    if (finance.isLoading && data == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: LinearProgressIndicator(),
      );
    } else if (finance.error != null && data == null) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          finance.error!,
          style: AppTheme.body(size: 14, color: AppTheme.errorColor),
        ),
      );
    } else {
      final revenue = data?.revenue ?? 0;
      final cost = data?.costOfGoods ?? 0;
      final expenses = data?.expenses ?? 0;
      final profit = data?.netProfit ?? 0;
      body = Column(
        children: [
          ReceiptRow(label: 'Чеков', value: '${data?.salesCount ?? 0}'),
          ReceiptRow(label: 'Выручка', value: _money.format(revenue)),
          ReceiptRow(label: '− себестоимость', value: _money.format(cost)),
          ReceiptRow(label: '− расходы', value: _money.format(expenses)),
          const SizedBox(height: 10),
          const DashedLine(),
          const SizedBox(height: 10),
          ReceiptRow(
            label: 'Прибыль',
            value: _money.format(profit),
            emphasized: true,
            valueColor: profit < 0 ? AppTheme.errorColor : AppTheme.secondaryColor,
          ),
        ],
      );
    }

    return ReceiptCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text('Касса', style: AppTheme.display(size: 16))),
              if (finance.isLoading && data != null)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: [
              for (final entry in periods.entries)
                ButtonSegment(value: entry.key, label: Text(entry.value)),
            ],
            selected: {selected},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppTheme.accentColor,
              selectedForegroundColor: AppTheme.inkColor,
              side: const BorderSide(color: AppTheme.borderColor),
              textStyle: AppTheme.body(size: 14, weight: FontWeight.w600),
            ),
            onSelectionChanged: (value) =>
                context.read<FinanceProvider>().loadFinancialAnalytics(period: value.first),
          ),
          const SizedBox(height: 14),
          const DashedLine(),
          const SizedBox(height: 10),
          body,
          const SizedBox(height: 6),
          Text(
            currency,
            textAlign: TextAlign.center,
            style: AppTheme.mono(size: 12, weight: FontWeight.w400, color: AppTheme.textTertiary),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => context.go('/finance'),
              child: const Text('Расходы и подробности'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Долги клиентов, долги поставщикам и деньги в товаре.
class _MoneyOutside extends StatelessWidget {
  const _MoneyOutside();

  @override
  Widget build(BuildContext context) {
    final debts = context.watch<DebtProvider>();
    final warehouse = context.watch<WarehouseProvider>().warehouseStatus;
    final currency = AppConstants.currencySymbol;

    return Column(
      children: [
        _MoneyLine(
          icon: Icons.people_alt_rounded,
          color: AppTheme.primaryColor,
          title: 'Вам должны клиенты',
          value: '${_money.format(debts.totalCustomerDebts)} $currency',
          onTap: () => context.go('/debts/customers'),
        ),
        const SizedBox(height: 10),
        _MoneyLine(
          icon: Icons.local_shipping_rounded,
          color: AppTheme.errorColor,
          title: 'Вы должны поставщикам',
          value: '${_money.format(debts.totalSupplierRemaining)} $currency',
          onTap: () => context.go('/debts/suppliers'),
        ),
        const SizedBox(height: 10),
        _MoneyLine(
          icon: Icons.warehouse_rounded,
          color: AppTheme.accentColor,
          title: warehouse == null ? 'Товар на складе' : 'Товар на складе (${warehouse.totalProducts} поз.)',
          value: '${_money.format(warehouse?.totalValue ?? 0)} $currency',
          onTap: () => context.go('/warehouse'),
        ),
      ],
    );
  }
}

class _MoneyLine extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final VoidCallback onTap;

  const _MoneyLine({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          TagBadge(icon: icon, color: color, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.body(size: 13.5, color: AppTheme.textSecondary)),
                const SizedBox(height: 2),
                Text(value, style: AppTheme.mono(size: 17)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textTertiary),
        ],
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ShortcutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.secondaryColor),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTheme.body(size: 15.5, weight: FontWeight.w600)),
                Text(subtitle, style: AppTheme.body(size: 13, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.textTertiary),
        ],
      ),
    );
  }
}
