import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_widgets.dart';
import '../../../../core/services/shop_features.dart';
import '../../../../core/services/storage_service.dart';

class MorePage extends StatefulWidget {
  const MorePage({super.key});

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  bool _expiry = false;

  @override
  void initState() {
    super.initState();
    // Пункт «Сроки годности» — только для магазинов с учётом сроков
    ShopFeatures.cached().then((f) {
      if (mounted) setState(() => _expiry = f.expiry);
    });
    StorageService().getShopId().then((id) async {
      if (id == null) return;
      final f = await ShopFeatures.load(id);
      if (mounted) setState(() => _expiry = f.expiry);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text('Ещё', style: AppTheme.display(size: 24)),
            const SizedBox(height: 22),
            const SectionHeader(title: 'Продажи'),
            _Tile(
              icon: Icons.query_stats_rounded,
              title: 'Аналитика продаж',
              subtitle: 'Динамика по дням и самые продаваемые товары',
              onTap: () => context.push('/more/sales-analytics'),
            ),
            _Tile(
              icon: Icons.delete_sweep_rounded,
              title: 'Удалённые чеки',
              subtitle: 'Кто и когда отменял продажи',
              onTap: () => context.push('/more/deleted-sales'),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Товары'),
            if (_expiry)
              _Tile(
                icon: Icons.event_note_rounded,
                title: 'Сроки годности',
                subtitle: 'Просроченное и то, что скоро истечёт',
                onTap: () => context.push('/more/expiry'),
              ),
            _Tile(
              icon: Icons.storefront_rounded,
              title: 'Управление товарами',
              subtitle: 'Добавить, изменить цену или остаток',
              onTap: () => context.push('/more/products'),
            ),
            _Tile(
              icon: Icons.inventory_2_rounded,
              title: 'Наличие товаров',
              subtitle: 'Что заканчивается и чего уже нет',
              onTap: () => context.push('/more/stock'),
            ),
            _Tile(
              icon: Icons.fact_check_rounded,
              title: 'Инвентаризация',
              subtitle: 'Сверка фактических остатков со складом',
              onTap: () => context.push('/more/inventory'),
            ),
            const SizedBox(height: 18),
            const SectionHeader(title: 'Магазин'),
            _Tile(
              icon: Icons.qr_code_2_rounded,
              title: 'Оплата по QR',
              subtitle: 'Номер, который продавец показывает покупателю',
              onTap: () => context.push('/more/payment-settings'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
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
      ),
    );
  }
}