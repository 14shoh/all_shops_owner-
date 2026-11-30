import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/router/app_router.dart';
import 'core/providers/auth_provider.dart';
import 'core/providers/warehouse_provider.dart';
import 'core/providers/finance_provider.dart';
import 'core/providers/sales_analytics_provider.dart';
import 'core/providers/inventory_provider.dart';
import 'core/providers/debt_provider.dart';
import 'core/providers/product_provider.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  final authProvider = AuthProvider();
  await authProvider.initialize();

  runApp(MyApp(authProvider: authProvider));
}

class MyApp extends StatelessWidget {
  final AuthProvider authProvider;

  const MyApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => WarehouseProvider()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ChangeNotifierProvider(create: (_) => SalesAnalyticsProvider()),
        ChangeNotifierProvider(create: (_) => InventoryProvider()),
        ChangeNotifierProvider(create: (_) => DebtProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
      ],
      child: _AppView(authProvider: authProvider),
    );
  }
}

class _AppView extends StatefulWidget {
  final AuthProvider authProvider;

  const _AppView({required this.authProvider});

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  // Роутер создаётся один раз: при пересборке виджета навигация не сбрасывается
  late final _router = createRouter(widget.authProvider);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'All Shops — владелец',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      // Русские подписи в календаре, диалогах и полях ввода
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: _router,
    );
  }
}
