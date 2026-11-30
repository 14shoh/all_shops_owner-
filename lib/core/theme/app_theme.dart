import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Единая тема All Shops — «касса и чек».
///
/// Бирюза (фирӯза) — действие, гранат (анор) — долг и опасность,
/// шафран (зард) — ценник и главный акцент. Заголовки набраны Unbounded,
/// текст — Onest, суммы — моноширинным JetBrains Mono, как на кассовой ленте.
///
/// Этот файл одинаков в приложениях seller и shop_owner.
class AppTheme {
  AppTheme._();

  // ── Палитра ────────────────────────────────────────────────────────
  static const Color primaryColor = Color(0xFF0B7A75); // фирӯза
  static const Color secondaryColor = Color(0xFF075955); // тёмная фирӯза
  static const Color primarySoft = Color(0xFFDDF0EC);
  static const Color accentColor = Color(0xFFF4B92B); // зард — ценник
  static const Color accentSoft = Color(0xFFFDF1CF);
  static const Color accentDeep = Color(0xFF8A6400);

  static const Color successColor = Color(0xFF2E9467);
  static const Color successSoft = Color(0xFFDCF1E6);
  static const Color errorColor = Color(0xFFB8234A); // анор
  static const Color errorSoft = Color(0xFFF9E1E7);
  static const Color warningColor = Color(0xFFE0A019);
  static const Color infoColor = Color(0xFF2F5FD0);

  static const Color inkColor = Color(0xFF13233A); // чернила
  static const Color railColor = Color(0xFF0F1D30); // панель навигации
  static const Color textPrimary = inkColor;
  static const Color textSecondary = Color(0xFF4B5B70);
  static const Color textTertiary = Color(0xFF8593A3);

  static const Color backgroundPrimary = Color(0xFFEEF3F1); // бумага
  static const Color backgroundSecondary = Color(0xFFE6ECEA);
  static const Color surfaceColor = Colors.white;
  static const Color borderColor = Color(0xFFD6DFDC);

  // ── Отступы ────────────────────────────────────────────────────────
  static const double paddingXS = 8.0;
  static const double paddingSM = 12.0;
  static const double paddingMD = 16.0;
  static const double paddingLG = 20.0;
  static const double paddingXL = 24.0;

  // ── Скругления: ярлык — острый, поле — среднее, панель — мягкая ────
  static const double radiusTag = 4.0;
  static const double radiusSM = 10.0;
  static const double radiusMD = 12.0;
  static const double radiusLG = 16.0;
  static const double radiusXL = 20.0;

  static List<BoxShadow> get panelShadow => const [
        BoxShadow(
          color: Color(0x1F13233A),
          blurRadius: 24,
          spreadRadius: -12,
          offset: Offset(0, 12),
        ),
      ];

  // ── Шрифты ─────────────────────────────────────────────────────────
  static TextStyle display({
    double size = 20,
    FontWeight weight = FontWeight.w600,
    Color color = textPrimary,
    double height = 1.2,
  }) {
    return GoogleFonts.unbounded(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.03 * size,
      height: height,
    );
  }

  static TextStyle body({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color color = textPrimary,
    double height = 1.45,
  }) {
    return GoogleFonts.onest(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  /// Моноширинные цифры: суммы, количества, время.
  static TextStyle mono({
    double size = 15,
    FontWeight weight = FontWeight.w700,
    Color color = textPrimary,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: -0.02 * size,
      height: 1.2,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  // Текстовая тема собирается из GoogleFonts.onest(...) напрямую: в google_fonts 9
  // помощник onestTextTheme() возвращает TextTheme из отдельного пакета material_ui,
  // несовместимый с TextTheme из Flutter.
  static final TextTheme _textTheme = TextTheme(
    displayLarge: display(size: 30),
    displayMedium: display(size: 26),
    displaySmall: display(size: 22),
    headlineLarge: display(size: 20),
    headlineMedium: display(size: 18, weight: FontWeight.w500),
    headlineSmall: display(size: 16, weight: FontWeight.w500),
    titleLarge: body(size: 18, weight: FontWeight.w600, height: 1.3),
    titleMedium: body(size: 16, weight: FontWeight.w600, height: 1.35),
    titleSmall: body(size: 14, weight: FontWeight.w600, height: 1.35),
    bodyLarge: body(size: 16),
    bodyMedium: body(size: 15),
    bodySmall: body(size: 13.5, color: textSecondary),
    labelLarge: body(size: 15, weight: FontWeight.w600, height: 1.3),
    labelMedium: body(size: 13, weight: FontWeight.w500, color: textSecondary, height: 1.3),
    labelSmall: body(size: 12, weight: FontWeight.w500, color: textTertiary, height: 1.3),
  );

  static OutlineInputBorder _inputBorder(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(radiusMD),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static final ButtonStyle _filledButton = ButtonStyle(
    minimumSize: const WidgetStatePropertyAll(Size(64, 52)),
    padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
    shape: WidgetStatePropertyAll(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMD)),
    ),
    elevation: const WidgetStatePropertyAll(0),
    textStyle: WidgetStatePropertyAll(body(size: 16, weight: FontWeight.w600)),
    backgroundColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled) ? const Color(0xFFB9C6C3) : primaryColor,
    ),
    foregroundColor: const WidgetStatePropertyAll(Colors.white),
    overlayColor: const WidgetStatePropertyAll(Color(0x22000000)),
  );

  static final ThemeData _lightTheme = _buildTheme();

  /// Тема строится один раз и переиспользуется.
  static ThemeData get lightTheme => _lightTheme;

  static ThemeData _buildTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    ).copyWith(
      primary: primaryColor,
      onPrimary: Colors.white,
      primaryContainer: primarySoft,
      onPrimaryContainer: secondaryColor,
      secondary: accentColor,
      onSecondary: inkColor,
      secondaryContainer: accentSoft,
      onSecondaryContainer: accentDeep,
      tertiary: infoColor,
      error: errorColor,
      onError: Colors.white,
      errorContainer: errorSoft,
      onErrorContainer: errorColor,
      surface: surfaceColor,
      onSurface: textPrimary,
      onSurfaceVariant: textSecondary,
      outline: borderColor,
      outlineVariant: backgroundSecondary,
      surfaceTint: Colors.transparent,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: backgroundPrimary,
      textTheme: _textTheme,
      primaryColor: primaryColor,
      dividerColor: borderColor,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: backgroundPrimary,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: display(size: 18),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        iconTheme: const IconThemeData(color: textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: _filledButton),
      filledButtonTheme: FilledButtonThemeData(style: _filledButton),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          foregroundColor: textPrimary,
          side: const BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMD)),
          textStyle: body(size: 16, weight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: secondaryColor,
          textStyle: body(size: 15, weight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSM)),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentColor,
        foregroundColor: inkColor,
        elevation: 2,
        highlightElevation: 4,
        extendedTextStyle: body(size: 15, weight: FontWeight.w600, color: inkColor),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(radiusLG),
            topRight: Radius.circular(radiusLG),
            bottomRight: Radius.circular(radiusLG),
            bottomLeft: Radius.circular(radiusTag),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: paddingMD, vertical: 15),
        border: _inputBorder(borderColor),
        enabledBorder: _inputBorder(borderColor),
        focusedBorder: _inputBorder(primaryColor, 2),
        errorBorder: _inputBorder(errorColor),
        focusedErrorBorder: _inputBorder(errorColor, 2),
        labelStyle: body(size: 15, color: textSecondary),
        floatingLabelStyle: body(size: 15, weight: FontWeight.w600, color: secondaryColor),
        hintStyle: body(size: 15, color: textTertiary),
        errorStyle: body(size: 12.5, weight: FontWeight.w500, color: errorColor),
        prefixIconColor: textTertiary,
        suffixIconColor: textTertiary,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surfaceColor,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLG),
          side: const BorderSide(color: borderColor),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXL)),
        titleTextStyle: display(size: 18),
        contentTextStyle: body(size: 15, color: textSecondary),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceColor,
        showDragHandle: true,
        dragHandleColor: borderColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXL)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: railColor,
        contentTextStyle: body(size: 14.5, weight: FontWeight.w500, color: Colors.white),
        actionTextColor: accentColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusMD)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: backgroundSecondary,
        selectedColor: primarySoft,
        side: BorderSide.none,
        labelStyle: body(size: 13.5, weight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusSM)),
      ),
      dividerTheme: const DividerThemeData(color: borderColor, thickness: 1, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: primaryColor,
        linearTrackColor: backgroundSecondary,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? primaryColor : const Color(0xFFC5D0CD),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: textPrimary,
        unselectedLabelColor: textTertiary,
        indicatorColor: accentColor,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: borderColor,
        labelStyle: body(size: 15, weight: FontWeight.w600),
        unselectedLabelStyle: body(size: 15, weight: FontWeight.w500),
      ),
      listTileTheme: const ListTileThemeData(iconColor: textSecondary),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusXL)),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }

  // ── Готовые стили (имена сохранены для существующих экранов) ───────
  static final TextStyle _screenTitle = display(size: 19);
  static final TextStyle _screenSubtitle = body(size: 13.5, color: textSecondary, height: 1.3);
  static final TextStyle _cardTitle = body(size: 16, weight: FontWeight.w600, height: 1.35);
  static final TextStyle _cardSubtitle = body(size: 14, color: textSecondary);
  static final TextStyle _priceText = mono(size: 18, color: secondaryColor);
  static final TextStyle _labelText = body(size: 13, weight: FontWeight.w600, color: textTertiary, height: 1.3);

  /// Заголовок экрана
  static TextStyle get screenTitle => _screenTitle;

  /// Подзаголовок экрана
  static TextStyle get screenSubtitle => _screenSubtitle;

  /// Название в карточке
  static TextStyle get cardTitle => _cardTitle;

  /// Описание в карточке
  static TextStyle get cardSubtitle => _cardSubtitle;

  /// Цена и сумма
  static TextStyle get priceText => _priceText;

  /// Подпись раздела
  static TextStyle get labelText => _labelText;
}

/// Шрифты встроены в приложение (assets/google_fonts) и распространяются
/// по лицензии SIL Open Font License — её текст показывается в «Лицензиях».
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final font in const ['Onest', 'Unbounded', 'JetBrainsMono']) {
      final text = await rootBundle.loadString('assets/google_fonts/$font-OFL.txt');
      yield LicenseEntryWithLineBreaks([font], text);
    }
  });
}
