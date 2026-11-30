import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:shop_owner/core/providers/auth_provider.dart';
import 'package:shop_owner/core/theme/app_theme.dart';
import 'package:shop_owner/core/widgets/app_widgets.dart';
import 'package:shop_owner/core/widgets/expiry_widgets.dart';
import 'package:shop_owner/features/auth/presentation/pages/login_page.dart';

Widget _wrap(Widget child) {
  return MaterialApp(theme: AppTheme.lightTheme, home: child);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // В тестах нет сети: шрифты берутся только из встроенных файлов
    GoogleFonts.config.allowRuntimeFetching = false;
    // Загружаем все начертания заранее, до первого теста: иначе загрузка шрифта
    // посреди теста оставляет запланированную перерисовку после его окончания
    await GoogleFonts.pendingFonts([
      AppTheme.display(),
      AppTheme.display(weight: FontWeight.w500),
      AppTheme.body(),
      AppTheme.body(weight: FontWeight.w500),
      AppTheme.body(weight: FontWeight.w600),
      AppTheme.body(weight: FontWeight.w700),
      AppTheme.mono(),
      AppTheme.mono(weight: FontWeight.w400),
    ]);
    AppTheme.lightTheme;
    await GoogleFonts.pendingFonts();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('экран входа проверяет пустые поля', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: _wrap(const LoginPage()),
      ),
    );
    // Встроенные шрифты грузятся асинхронно; дожидаемся их, иначе после теста
    // остаётся запланированная перерисовка «системные шрифты изменились»
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pumpAndSettle();

    expect(find.text('Вход'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);

    await tester.tap(find.text('Войти'));
    await tester.pump();

    expect(find.text('Введите логин'), findsOneWidget);
    expect(find.text('Введите пароль'), findsOneWidget);
  });

  testWidgets('панель навигации выделяет выбранный раздел и сообщает о нажатии', (tester) async {
    int? tapped;
    await tester.pumpWidget(
      _wrap(
        Scaffold(
          bottomNavigationBar: AppNavBar(
            items: const [
              AppNavItem(icon: Icons.home, label: 'Первый'),
              AppNavItem(icon: Icons.list, label: 'Второй'),
            ],
            currentIndex: 0,
            onTap: (i) => tapped = i,
          ),
        ),
      ),
    );

    expect(find.text('Первый'), findsOneWidget);
    await tester.tap(find.text('Второй'));
    expect(tapped, 1);
  });

  testWidgets('строка чека показывает название и сумму', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const Scaffold(
          body: ReceiptCard(
            child: ReceiptRow(label: 'Выручка', value: '925,00'),
          ),
        ),
      ),
    );

    expect(find.text('Выручка'), findsOneWidget);
    expect(find.text('925,00'), findsOneWidget);
  });

  group('сроки годности', () {
    test('текст оставшегося срока', () {
      expect(daysLeftText(-1), 'просрочен вчера');
      expect(daysLeftText(-5), 'просрочен 5 дней назад');
      expect(daysLeftText(0), 'истекает сегодня');
      expect(daysLeftText(1), 'истекает завтра');
      expect(daysLeftText(3), 'осталось 3 дня');
      expect(daysLeftText(21), 'осталось 21 день');
    });

    test('дата API разбирается без сдвига часового пояса', () {
      expect(parseApiDate('2027-03-05'), DateTime(2027, 3, 5));
      expect(toApiDate(DateTime(2027, 3, 5)), '2027-03-05');
      expect(parseApiDate(null), isNull);
    });

    testWidgets('ярлык срока: просрочено, скоро, в порядке', (tester) async {
      final now = DateTime.now();
      await tester.pumpWidget(_wrap(Scaffold(
        body: Column(children: [
          ExpiryBadge(expiresAt: now.subtract(const Duration(days: 2))),
          ExpiryBadge(expiresAt: DateTime(now.year, now.month, now.day)),
          ExpiryBadge(expiresAt: now.add(const Duration(days: 400))),
        ]),
      )));
      expect(find.text('Просрочен'), findsOneWidget);
      expect(find.text('Истекает сегодня'), findsOneWidget);
      expect(find.textContaining('До '), findsOneWidget);
    });

    testWidgets('кнопка «+1 год» в поле «Годен до» ставит дату', (tester) async {
      DateTime? picked;
      await tester.pumpWidget(_wrap(Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) => ExpiryDateField(
            value: picked,
            onChanged: (d) => setState(() => picked = d),
          ),
        ),
      )));
      expect(find.text('Не указан'), findsOneWidget);
      await tester.tap(find.text('+1 год'));
      await tester.pump();
      expect(picked, isNotNull);
      expect(picked!.year, DateTime.now().year + 1);
      expect(find.textContaining('осталось'), findsOneWidget);
    });

    testWidgets('предупреждение при продаже только для близких и просроченных сроков', (tester) async {
      final soon = toApiDate(DateTime.now().add(const Duration(days: 2)));
      final far = toApiDate(DateTime.now().add(const Duration(days: 200)));
      await tester.pumpWidget(_wrap(Scaffold(
        body: Column(children: [
          SaleExpiryNote(nearestExpiresAt: soon),
          SaleExpiryNote(nearestExpiresAt: far),
          const SaleExpiryNote(nearestExpiresAt: null),
        ]),
      )));
      expect(find.textContaining('Ближайший срок'), findsOneWidget);
      expect(find.textContaining('просроченная'), findsNothing);
    });
  });

  test('все шрифты встроены в приложение и грузятся без интернета', () async {
    const files = [
      'Onest-Regular', 'Onest-Medium', 'Onest-SemiBold', 'Onest-Bold',
      'Unbounded-Medium', 'Unbounded-SemiBold',
      'JetBrainsMono-Regular', 'JetBrainsMono-Bold',
    ];
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets();
    for (final name in files) {
      final path = 'assets/google_fonts/$name.ttf';
      expect(assets, contains(path), reason: 'нет файла $path');
      final data = await rootBundle.load(path);
      expect(data.lengthInBytes, greaterThan(10000), reason: 'пустой файл $path');
    }
    // Шрифты темы подхватываются из этих файлов, без загрузки из сети
    await GoogleFonts.pendingFonts([
      AppTheme.display(),
      AppTheme.display(weight: FontWeight.w500),
      AppTheme.body(),
      AppTheme.body(weight: FontWeight.w500),
      AppTheme.body(weight: FontWeight.w600),
      AppTheme.mono(),
      AppTheme.mono(weight: FontWeight.w400),
    ]);
  });
}