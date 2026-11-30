import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Общие виджеты All Shops. Файл одинаков в приложениях seller и shop_owner.

/// Заголовок экрана: значок-ценник, название и короткое пояснение.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color iconColor;
  final List<Widget>? actions;

  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.iconColor = AppTheme.primaryColor,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.paddingLG,
        AppTheme.paddingMD,
        AppTheme.paddingLG,
        AppTheme.paddingMD,
      ),
      child: Row(
        children: [
          TagBadge(icon: icon, color: iconColor),
          const SizedBox(width: AppTheme.paddingMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.screenTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTheme.screenSubtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}

/// Значок в форме бирки: три мягких угла и один острый.
class TagBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const TagBadge({
    super.key,
    required this.icon,
    this.color = AppTheme.primaryColor,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final isAccent = color == AppTheme.accentColor;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size * 0.3),
          topRight: Radius.circular(size * 0.3),
          bottomRight: Radius.circular(size * 0.3),
          bottomLeft: const Radius.circular(AppTheme.radiusTag),
        ),
      ),
      child: Icon(
        icon,
        color: isAccent ? AppTheme.inkColor : Colors.white,
        size: size * 0.5,
      ),
    );
  }
}

/// Карточка с единым стилем
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusLG);
    return Material(
      color: backgroundColor ?? AppTheme.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: AppTheme.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(AppTheme.paddingMD),
          child: child,
        ),
      ),
    );
  }
}

/// Главная кнопка действия. Имя сохранено для существующих экранов;
/// градиента больше нет — используется первый цвет из [colors].
class GradientButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final List<Color> colors;
  final IconData? icon;

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.colors = const [AppTheme.primaryColor, AppTheme.secondaryColor],
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final background = colors.first;
    final enabled = onPressed != null && !isLoading;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          disabledBackgroundColor: background.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white,
          foregroundColor: Colors.white,
        ),
        child: isLoading
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Поле ввода с единым стилем (оформление берётся из темы)
class AppTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final bool readOnly;

  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.suffixIcon,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
      readOnly: readOnly,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Подпись раздела
class SectionHeader extends StatelessWidget {
  final String title;

  const SectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.paddingSM),
      child: Text(title, style: AppTheme.labelText),
    );
  }
}

// ─── Чек ───────────────────────────────────────────────────────────────

/// Белая «кассовая лента» с зубчатым нижним краем.
/// Используется для сводок: итог дня, финансы, карточка долга.
class ReceiptCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const ReceiptCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 26),
  });

  @override
  Widget build(BuildContext context) {
    return PhysicalShape(
      clipper: const _ReceiptClipper(),
      color: AppTheme.surfaceColor,
      shadowColor: const Color(0x5513233A),
      elevation: 6,
      child: Padding(padding: padding, child: child),
    );
  }
}

class _ReceiptClipper extends CustomClipper<Path> {
  const _ReceiptClipper();

  static const double _tooth = 6;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - _tooth);
    final count = (size.width / (_tooth * 2)).floor().clamp(1, 400);
    final step = size.width / count;
    for (var i = count; i > 0; i--) {
      final right = step * i;
      path
        ..lineTo(right - step / 2, size.height)
        ..lineTo(right - step, size.height - _tooth);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Строка чека: название, отточие и значение моноширинным шрифтом.
class ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasized;

  const ReceiptRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                size: emphasized ? 14.5 : 13.5,
                weight: emphasized ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
          const Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(6, 0, 6, 4),
              child: DashedLine(dash: 2, gap: 3),
            ),
          ),
          Text(
            value,
            style: AppTheme.mono(
              size: emphasized ? 20 : 14.5,
              color: valueColor ?? AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Пунктир — линия отреза на чеке.
class DashedLine extends StatelessWidget {
  final double dash;
  final double gap;
  final Color color;

  const DashedLine({
    super.key,
    this.dash = 6,
    this.gap = 5,
    this.color = AppTheme.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: CustomPaint(painter: _DashedLinePainter(dash, gap, color)),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  final double dash;
  final double gap;
  final Color color;

  const _DashedLinePainter(this.dash, this.gap, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var x = 0.0;
    final y = size.height / 2;
    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset((x + dash).clamp(0, size.width), y), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) =>
      old.dash != dash || old.gap != gap || old.color != color;
}

/// Короткий ярлык статуса («Оплачен», «Долг», «Мало»).
class StatusTag extends StatelessWidget {
  final String text;
  final Color color;
  final Color background;

  const StatusTag({
    super.key,
    required this.text,
    this.color = AppTheme.secondaryColor,
    this.background = AppTheme.primarySoft,
  });

  const StatusTag.danger({super.key, required this.text})
      : color = AppTheme.errorColor,
        background = AppTheme.errorSoft;

  const StatusTag.accent({super.key, required this.text})
      : color = AppTheme.accentDeep,
        background = AppTheme.accentSoft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppTheme.radiusTag),
      ),
      child: Text(
        text,
        style: AppTheme.body(size: 12.5, weight: FontWeight.w600, color: color, height: 1.2),
      ),
    );
  }
}

// ─── Нижняя навигация ──────────────────────────────────────────────────

class AppNavItem {
  final IconData icon;
  final String label;

  const AppNavItem({required this.icon, required this.label});
}

/// Тёмная панель навигации. Выбранный раздел — шафрановый ценник.
class AppNavBar extends StatelessWidget {
  final List<AppNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Необязательная кнопка в середине панели (например, «добавить товар»).
  final Widget? center;

  const AppNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.center,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.railColor,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (center != null && i == (items.length / 2).ceil())
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: center!,
                  ),
                Expanded(
                  child: _AppNavButton(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AppNavButton extends StatelessWidget {
  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _AppNavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? AppTheme.inkColor : const Color(0xFFB9C6D6);
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accentColor : Colors.transparent,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(AppTheme.radiusMD),
              topRight: Radius.circular(AppTheme.radiusMD),
              bottomRight: Radius.circular(AppTheme.radiusMD),
              bottomLeft: Radius.circular(AppTheme.radiusTag),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.icon, color: foreground, size: 22),
              const SizedBox(height: 3),
              // Подпись ужимается, но не обрезается: на узких экранах шесть разделов
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: AppTheme.body(
                      size: 11,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: foreground,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
