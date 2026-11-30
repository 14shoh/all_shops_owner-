import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/pages/main_shell_page.dart';
import '../../features/home/presentation/pages/more_page.dart';
import '../../features/warehouse/presentation/pages/warehouse_page.dart';
import '../../features/finance/presentation/pages/finance_page.dart';
import '../../features/sales_analytics/presentation/pages/sales_analytics_page.dart';
import '../../features/sales_analytics/presentation/pages/deleted_sales_page.dart';
import '../../features/stock/presentation/pages/stock_page.dart';
import '../../features/inventory/presentation/pages/inventory_page.dart';
import '../../features/expiry/expiry_page.dart';
import '../../features/settings/presentation/pages/payment_settings_page.dart';
import '../../features/debts/presentation/pages/customer_debts_page.dart';
import '../../features/debts/presentation/pages/supplier_debts_page.dart';
import '../../features/debts/presentation/pages/debts_hub_page.dart';
import '../../features/products/presentation/pages/products_list_page.dart';
import '../../features/products/presentation/pages/add_product_page.dart';
import '../providers/auth_provider.dart';

GoRouter createRouter(AuthProvider authProvider) {
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: authProvider,
    redirect: (BuildContext context, GoRouterState state) {
      final isLoggedIn = authProvider.isAuthenticated;
      final currentLocation = state.matchedLocation;
      final isLoginRoute = currentLocation == '/login' || currentLocation == '/';
      
      if (!isLoggedIn) {
        if (!isLoginRoute) {
          return '/login';
        }
        return null;
      }
      
      if (isLoggedIn) {
        if (isLoginRoute) {
          return '/home';
        }
        return null;
      }
      
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, state) {
          return authProvider.isAuthenticated ? '/home' : '/login';
        },
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShellPage(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/warehouse',
                name: 'warehouse',
                builder: (context, state) => const WarehousePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/finance',
                name: 'finance',
                builder: (context, state) => const FinancePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/debts',
                name: 'debts',
                builder: (context, state) => const DebtsHubPage(),
                routes: [
                  GoRoute(
                    path: 'customers',
                    name: 'customer-debts',
                    builder: (context, state) => const CustomerDebtsPage(),
                  ),
                  GoRoute(
                    path: 'suppliers',
                    name: 'supplier-debts',
                    builder: (context, state) => const SupplierDebtsPage(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                name: 'more',
                builder: (context, state) => const MorePage(),
                routes: [
                  GoRoute(
                    path: 'sales-analytics',
                    name: 'sales-analytics',
                    builder: (context, state) => const SalesAnalyticsPage(),
                  ),
                  GoRoute(
                    path: 'deleted-sales',
                    name: 'deleted-sales',
                    builder: (context, state) => const DeletedSalesPage(),
                  ),
                  GoRoute(
                    path: 'stock',
                    name: 'stock',
                    builder: (context, state) => const StockPage(),
                  ),
                  GoRoute(
                    path: 'expiry',
                    name: 'expiry',
                    builder: (context, state) => const ExpiryPage(),
                  ),
                  GoRoute(
                    path: 'inventory',
                    name: 'inventory',
                    builder: (context, state) => const InventoryPage(),
                  ),
                  GoRoute(
                    path: 'payment-settings',
                    name: 'payment-settings',
                    builder: (context, state) => const PaymentSettingsPage(),
                  ),
                  GoRoute(
                    path: 'products',
                    name: 'products',
                    builder: (context, state) => const ProductsListPage(),
                    routes: [
                      GoRoute(
                        path: 'add',
                        name: 'add-product',
                        builder: (context, state) => const AddProductPage(),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
