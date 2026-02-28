import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ещё')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _Tile(
            icon: Icons.analytics_rounded,
            title: 'Аналитика',
            subtitle: 'Статистика продаж и топ‑товары',
            onTap: () => context.push('/more/sales-analytics'),
          ),
          _Tile(
            icon: Icons.delete_sweep_rounded,
            title: 'Удалённые продажи',
            subtitle: 'Мониторинг удалённых продаж',
            onTap: () => context.push('/more/deleted-sales'),
          ),
          _Tile(
            icon: Icons.inventory_2_rounded,
            title: 'Наличие товаров',
            subtitle: 'Список остатков',
            onTap: () => context.push('/more/stock'),
          ),
          _Tile(
            icon: Icons.payment_rounded,
            title: 'Настройки оплаты',
            subtitle: 'QR / реквизиты',
            onTap: () => context.push('/more/payment-settings'),
          ),
          _Tile(
            icon: Icons.storefront_rounded,
            title: 'Управление товарами',
            subtitle: 'Добавление, редактирование, кг/л/шт',
            onTap: () => context.push('/more/products'),
          ),
        ],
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
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

