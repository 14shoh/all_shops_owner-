import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

/// Виджеты сроков годности. Файл одинаков в приложениях seller и shop_owner.

final DateFormat _dateFormat = DateFormat('dd.MM.yyyy');

/// Дата в формате API (YYYY-MM-DD).
String toApiDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Разбирает дату из API (YYYY-MM-DD) без сдвига часового пояса.
DateTime? parseApiDate(dynamic value) {
  if (value == null) return null;
  final s = value.toString();
  if (s.length < 10) return null;
  final y = int.tryParse(s.substring(0, 4));
  final m = int.tryParse(s.substring(5, 7));
  final d = int.tryParse(s.substring(8, 10));
  if (y == null || m == null || d == null) return null;
  return DateTime(y, m, d);
}

/// Сколько дней осталось до даты: 0 — сегодня, отрицательное — уже прошла.
int daysUntil(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTime(date.year, date.month, date.day).difference(today).inDays;
}

String _plural(int n, String one, String few, String many) {
  final m10 = n % 10, m100 = n % 100;
  if (m10 == 1 && m100 != 11) return one;
  if (m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14)) return few;
  return many;
}

/// «просрочен 3 дня назад», «истекает сегодня», «осталось 5 дней»
String daysLeftText(int days) {
  if (days < 0) {
    final n = -days;
    return 'просрочен ${n == 1 ? 'вчера' : '$n ${_plural(n, 'день', 'дня', 'дней')} назад'}';
  }
  if (days == 0) return 'истекает сегодня';
  if (days == 1) return 'истекает завтра';
  return 'осталось $days ${_plural(days, 'день', 'дня', 'дней')}';
}

/// Короткий ярлык срока для карточек: красный — просрочено,
/// шафрановый — скоро истекает, бирюзовый — в порядке.
class ExpiryBadge extends StatelessWidget {
  final DateTime expiresAt;
  final int warnDays;

  const ExpiryBadge({super.key, required this.expiresAt, this.warnDays = 30});

  @override
  Widget build(BuildContext context) {
    final days = daysUntil(expiresAt);
    final Color fg;
    final Color bg;
    final String text;
    if (days < 0) {
      fg = AppTheme.errorColor;
      bg = AppTheme.errorSoft;
      text = 'Просрочен';
    } else if (days <= warnDays) {
      fg = AppTheme.accentDeep;
      bg = AppTheme.accentSoft;
      text = days == 0 ? 'Истекает сегодня' : 'До ${_dateFormat.format(expiresAt)}';
    } else {
      fg = AppTheme.secondaryColor;
      bg = AppTheme.primarySoft;
      text = 'До ${_dateFormat.format(expiresAt)}';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(AppTheme.radiusTag)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_rounded, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(text, style: AppTheme.body(size: 12, weight: FontWeight.w600, color: fg, height: 1.2)),
        ],
      ),
    );
  }
}

/// Поле «Годен до»: выбор в календаре или одним нажатием
/// (+6 месяцев, +1 год, +2 года) — даты на упаковке обычно такие.
class ExpiryDateField extends StatelessWidget {
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String label;

  const ExpiryDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Годен до',
  });

  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 15),
      helpText: 'Годен до',
      cancelText: 'Отмена',
      confirmText: 'Готово',
      locale: const Locale('ru'),
    );
    if (picked != null) onChanged(picked);
  }

  DateTime _plusMonths(int months) {
    final now = DateTime.now();
    final target = DateTime(now.year, now.month + months, 1);
    final lastDay = DateTime(target.year, target.month + 1, 0).day;
    return DateTime(target.year, target.month, now.day > lastDay ? lastDay : now.day);
  }

  @override
  Widget build(BuildContext context) {
    final v = value;
    final days = v == null ? null : daysUntil(v);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(AppTheme.radiusMD),
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Icons.event_rounded, size: 20),
              suffixIcon: v == null
                  ? const Icon(Icons.edit_calendar_rounded, size: 20)
                  : IconButton(
                      tooltip: 'Убрать дату',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => onChanged(null),
                    ),
            ),
            child: Text(
              v == null ? 'Не указан' : _dateFormat.format(v),
              style: v == null
                  ? AppTheme.body(size: 16, color: AppTheme.textTertiary)
                  : AppTheme.mono(size: 16),
            ),
          ),
        ),
        if (days != null) ...[
          const SizedBox(height: 4),
          Text(
            daysLeftText(days),
            style: AppTheme.body(
              size: 13,
              weight: FontWeight.w500,
              color: days < 0 ? AppTheme.errorColor : AppTheme.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry in const [(6, '+6 мес'), (12, '+1 год'), (24, '+2 года'), (36, '+3 года')])
              ActionChip(
                label: Text(entry.$2),
                labelStyle: AppTheme.body(size: 13, weight: FontWeight.w500),
                onPressed: () => onChanged(_plusMonths(entry.$1)),
              ),
          ],
        ),
      ],
    );
  }
}

/// Подсказка кассиру при продаже: в остатке есть просроченная партия
/// или ближайший срок совсем скоро. Без даты ничего не показывает
/// (у магазинов без учёта сроков партий нет).
class SaleExpiryNote extends StatelessWidget {
  final String? nearestExpiresAt;

  const SaleExpiryNote({super.key, required this.nearestExpiresAt});

  @override
  Widget build(BuildContext context) {
    final date = parseApiDate(nearestExpiresAt);
    if (date == null) return const SizedBox.shrink();
    final days = daysUntil(date);
    if (days > 7) return const SizedBox.shrink();

    final expired = days < 0;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: expired ? AppTheme.errorSoft : AppTheme.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusSM),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(expired ? Icons.event_busy_rounded : Icons.event_note_rounded,
              size: 18, color: expired ? AppTheme.errorColor : AppTheme.accentDeep),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              expired
                  ? 'В остатке есть просроченная партия (годен до ${_dateFormat.format(date)}). '
                      'Проверьте срок на упаковке; просроченное нужно списать.'
                  : 'Ближайший срок: ${_dateFormat.format(date)}, ${daysLeftText(days)}. '
                      'Отдайте покупателю эту партию — касса спишет её первой.',
              style: AppTheme.body(
                size: 13,
                weight: FontWeight.w500,
                color: expired ? const Color(0xFF8E1A39) : AppTheme.accentDeep,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}