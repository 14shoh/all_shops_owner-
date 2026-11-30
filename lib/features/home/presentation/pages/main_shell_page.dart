import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_widgets.dart';

class MainShellPage extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShellPage({super.key, required this.navigationShell});

  static const List<AppNavItem> _items = [
    AppNavItem(icon: Icons.storefront_rounded, label: 'Главная'),
    AppNavItem(icon: Icons.warehouse_rounded, label: 'Склад'),
    AppNavItem(icon: Icons.account_balance_wallet_rounded, label: 'Финансы'),
    AppNavItem(icon: Icons.receipt_long_rounded, label: 'Долги'),
    AppNavItem(icon: Icons.more_horiz_rounded, label: 'Ещё'),
  ];

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      // Повторное нажатие на текущий раздел возвращает к его началу
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppNavBar(
        items: _items,
        currentIndex: navigationShell.currentIndex,
        onTap: _onTap,
      ),
    );
  }
}
