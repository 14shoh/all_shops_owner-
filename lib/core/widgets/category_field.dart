import 'package:flutter/material.dart';
import '../services/shop_features.dart';
import '../theme/app_theme.dart';

/// Поле категории с подсказками из общего справочника (раздел «Категории»
/// в админ-панели). Можно выбрать готовую категорию одним нажатием
/// или ввести свою — старые товары с произвольной категорией не ломаются.
///
/// Файл одинаков в приложениях seller и shop_owner.
class CategoryField extends StatefulWidget {
  final TextEditingController controller;
  final String label;

  const CategoryField({
    super.key,
    required this.controller,
    this.label = 'Категория',
  });

  @override
  State<CategoryField> createState() => _CategoryFieldState();
}

class _CategoryFieldState extends State<CategoryField> {
  List<String> _catalog = const [];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    CategoryCatalog.load().then((names) {
      if (mounted) setState(() => _catalog = names);
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final query = widget.controller.text.trim().toLowerCase();
    final suggestions = _catalog
        .where((name) => query.isEmpty || name.toLowerCase().contains(query))
        .take(12)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: widget.controller,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: widget.label,
            prefixIcon: const Icon(Icons.sell_outlined, size: 20),
            suffixIcon: widget.controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Очистить',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: widget.controller.clear,
                  ),
          ),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final name in suggestions)
                ChoiceChip(
                  label: Text(name),
                  selected: name.toLowerCase() == query,
                  showCheckmark: false,
                  selectedColor: AppTheme.accentColor,
                  labelStyle: AppTheme.body(
                    size: 13.5,
                    weight: FontWeight.w500,
                    color: name.toLowerCase() == query ? AppTheme.inkColor : AppTheme.textSecondary,
                  ),
                  onSelected: (_) {
                    widget.controller.text = name;
                    widget.controller.selection = TextSelection.collapsed(offset: name.length);
                    FocusScope.of(context).unfocus();
                  },
                ),
            ],
          ),
        ],
      ],
    );
  }
}
