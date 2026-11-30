import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/product_provider.dart';
import '../../../../core/models/product_model.dart';
import '../../../../core/services/storage_service.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/shop_features.dart';
import '../../../../core/widgets/category_field.dart';
import '../../../../core/widgets/expiry_widgets.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _barcodeCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _sizeCtrl = TextEditingController();

  String? _selectedSize;
  String _sizeType = 'letter'; // letter, numeric, shoes
  Map<String, int> _sizeQuantities = {};
  int? _shopId;
  String _productUnit = 'pieces'; // pieces, kg, liters
  ShopFeatures _features = ShopFeatures.all;
  DateTime? _expiresAt; // годен до (аптеки, продукты)

  static const _cPrimary = Color(0xFF0B7A75);
  static const _cBg = Color(0xFFEEF3F1);

  @override
  void initState() {
    super.initState();
    _loadShopId();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().loadShopInfo();
    });
  }

  Future<void> _loadShopId() async {
    final id = await StorageService().getShopId();
    if (!mounted) return;
    setState(() => _shopId = id);
    // Возможности магазина из админ-панели: сначала сохранённые, затем свежие
    final cached = await ShopFeatures.cached();
    if (mounted) setState(() => _features = cached);
    if (id != null) {
      final fresh = await ShopFeatures.load(id);
      if (mounted) setState(() => _features = fresh);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _barcodeCtrl.dispose();
    _categoryCtrl.dispose();
    _priceCtrl.dispose();
    _quantityCtrl.dispose();
    _sizeCtrl.dispose();
    super.dispose();
  }

  List<String> _availableSizes() {
    switch (_sizeType) {
      case 'numeric':
        return AppConstants.numericSizes;
      case 'shoes':
        return AppConstants.shoeSizes;
      default:
        return AppConstants.clothingSizes;
    }
  }

  String _quantityLabel() {
    switch (_productUnit) {
      case 'kg':
        return 'Количество (кг)';
      case 'liters':
        return 'Количество (л)';
      default:
        return 'Количество (шт)';
    }
  }

  void _addSizeEntry() {
    if (_selectedSize == null) {
      _showSnack('Выберите размер', const Color(0xFFE0A019));
      return;
    }
    final qty = int.tryParse(_sizeCtrl.text.trim());
    if (qty == null || qty <= 0) {
      _showSnack('Введите корректное количество', const Color(0xFFE0A019));
      return;
    }
    setState(() {
      _sizeQuantities[_selectedSize!] = qty;
      _selectedSize = null;
      _sizeCtrl.clear();
    });
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_shopId == null) {
      _showSnack('Магазин не назначен', const Color(0xFFB8234A));
      return;
    }

    final provider = context.read<ProductProvider>();
    final shop = provider.shop;
    final price = double.parse(_priceCtrl.text.replaceAll(',', '.'));

    // --- Одежда: несколько размеров ---
    if (shop?.type == AppConstants.shopTypeClothing && _features.sizes) {
      if (_sizeQuantities.isEmpty) {
        _showSnack('Добавьте хотя бы один размер', const Color(0xFFB8234A));
        return;
      }
      int successCount = 0;
      for (final entry in _sizeQuantities.entries) {
        final product = ProductModel(
          name: _nameCtrl.text.trim(),
          barcode: _barcodeCtrl.text.trim().isEmpty
              ? null
              : _barcodeCtrl.text.trim(),
          category: _categoryCtrl.text.trim().isEmpty
              ? null
              : _categoryCtrl.text.trim(),
          purchasePrice: price,
          quantity: entry.value.toDouble(),
          size: entry.key,
          shopId: _shopId!,
      expiresAt: _expiresAt == null ? null : toApiDate(_expiresAt!),
        );
        final ok = await provider.addProduct(product);
        if (ok) successCount++;
      }
      if (!mounted) return;
      if (successCount > 0) {
        _showSnack('Добавлено размеров: $successCount', const Color(0xFF2E9467));
        _clearForm();
      } else {
        _showSnack(provider.error ?? 'Ошибка добавления', const Color(0xFFB8234A));
      }
      return;
    }

    // --- Продукты/общий: одна единица ---
    double qty;
    double? weightMarker;

    if (_productUnit == 'kg') {
      final kg = double.tryParse(_quantityCtrl.text.replaceAll(',', '.'));
      if (kg == null || kg <= 0) {
        _showSnack('Введите корректное количество (кг)', const Color(0xFFB8234A));
        return;
      }
      qty = kg; // остаток хранится в кг
      weightMarker = AppConstants.weightMarkerKg;
    } else if (_productUnit == 'liters') {
      final liters =
          double.tryParse(_quantityCtrl.text.replaceAll(',', '.'));
      if (liters == null || liters <= 0) {
        _showSnack('Введите корректное количество (л)', const Color(0xFFB8234A));
        return;
      }
      qty = liters; // остаток хранится в литрах
      weightMarker = AppConstants.weightMarkerLiters;
    } else {
      final pcs = int.tryParse(_quantityCtrl.text);
      if (pcs == null || pcs <= 0) {
        _showSnack('Введите корректное количество', const Color(0xFFB8234A));
        return;
      }
      qty = pcs.toDouble();
      // Для grocery ставим маркер шт, для остального — null
      weightMarker = shop?.type == AppConstants.shopTypeGrocery
          ? AppConstants.weightMarkerPieces
          : null;
    }

    final product = ProductModel(
      name: _nameCtrl.text.trim(),
      barcode:
          _barcodeCtrl.text.trim().isEmpty ? null : _barcodeCtrl.text.trim(),
      category: _categoryCtrl.text.trim().isEmpty
          ? null
          : _categoryCtrl.text.trim(),
      purchasePrice: price,
      quantity: qty,
      weight: weightMarker,
      shopId: _shopId!,
      expiresAt: _expiresAt == null ? null : toApiDate(_expiresAt!),
    );

    final ok = await provider.addProduct(product);
    if (!mounted) return;
    if (ok) {
      _showSnack('Товар успешно добавлен', const Color(0xFF2E9467));
      _clearForm();
    } else {
      _showSnack(provider.error ?? 'Ошибка добавления', const Color(0xFFB8234A));
    }
  }

  void _clearForm() {
    _formKey.currentState?.reset();
    _nameCtrl.clear();
    _barcodeCtrl.clear();
    _categoryCtrl.clear();
    _expiresAt = null;
    _priceCtrl.clear();
    _quantityCtrl.clear();
    _sizeCtrl.clear();
    setState(() {
      _selectedSize = null;
      _sizeQuantities = {};
      _productUnit = 'pieces';
    });
  }

  // ────────────────────────────── UI ──────────────────────────────

  Widget _unitButton(String label, String unit, IconData icon) {
    final selected = _productUnit == unit;
    return GestureDetector(
      onTap: () => setState(() => _productUnit = unit),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? _cPrimary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _cPrimary : const Color(0xFFD6DFDC),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 18, color: selected ? Colors.white : Colors.grey),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: selected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sizeTypeButton(String label, String type) {
    final selected = _sizeType == type;
    return GestureDetector(
      onTap: () => setState(() {
        _sizeType = type;
        _selectedSize = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? _cPrimary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? _cPrimary : const Color(0xFFD6DFDC),
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: selected ? Colors.white : Colors.grey.shade700,
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecor(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final shop = provider.shop;
    // Размеры — только для одежды и только если администратор их не отключил
    final isClothing = shop?.type == AppConstants.shopTypeClothing && _features.sizes;
    final isGroceryOrGeneral = _features.weight &&
        (shop?.type == AppConstants.shopTypeGrocery ||
            shop?.type == AppConstants.shopTypeGeneral);

    return Scaffold(
      backgroundColor: _cBg,
      appBar: AppBar(
        title: const Text('Добавить товар'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Основная информация ──
                _sectionTitle('Основная информация'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  decoration:
                      _fieldDecor('Название товара *', Icons.inventory_rounded),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Введите название' : null,
                ),
                if (_features.barcode) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _barcodeCtrl,
                    decoration:
                        _fieldDecor('Штрихкод (необязательно)', Icons.qr_code_rounded),
                  ),
                ],
                if (_features.categories) ...[
                  const SizedBox(height: 12),
                  CategoryField(controller: _categoryCtrl, label: 'Категория (необязательно)'),
                ],
                    // Срок годности — только там, где он нужен (аптеки, продукты)
                    if (_features.expiry) ...[
                      const SizedBox(height: 16),
                      ExpiryDateField(
                        value: _expiresAt,
                        onChanged: (d) => setState(() => _expiresAt = d),
                      ),
                    ],

                const SizedBox(height: 20),

                // ── Цена ──
                _sectionTitle('Цена и количество'),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _priceCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: _fieldDecor(
                      'Цена закупки (${AppConstants.currencySymbol}) *',
                      Icons.attach_money_rounded),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Введите цену';
                    final d =
                        double.tryParse(v.replaceAll(',', '.'));
                    if (d == null || d <= 0) return 'Некорректная цена';
                    return null;
                  },
                ),

                // ── Количество (не для одежды) ──
                if (!isClothing) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _quantityCtrl,
                    keyboardType: _productUnit == 'pieces'
                        ? TextInputType.number
                        : const TextInputType.numberWithOptions(decimal: true),
                    decoration: _fieldDecor(
                        _quantityLabel(), Icons.numbers_rounded),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Введите количество' : null,
                  ),
                ],

                // ── Единица измерения (grocery/general) ──
                if (isGroceryOrGeneral) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF0EC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _cPrimary.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Единица измерения:',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF4B5B70)),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _unitButton('Штуки', 'pieces',
                                  Icons.inventory_2_rounded),
                              const SizedBox(width: 8),
                              _unitButton('Килограммы', 'kg',
                                  Icons.scale_rounded),
                              const SizedBox(width: 8),
                              _unitButton('Литры', 'liters',
                                  Icons.water_drop_rounded),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // ── Размеры (одежда) ──
                if (isClothing) ...[
                  const SizedBox(height: 20),
                  _sectionTitle('Размеры и количество'),
                  const SizedBox(height: 12),

                  // Тип размера
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDDF0EC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _cPrimary.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Тип размера:',
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF4B5B70))),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _sizeTypeButton('Буквенные', 'letter'),
                              const SizedBox(width: 8),
                              _sizeTypeButton('Цифровые', 'numeric'),
                              const SizedBox(width: 8),
                              _sizeTypeButton('Обувь', 'shoes'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Выбор размера + количество
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: const Color(0xFFD6DFDC)),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _selectedSize,
                              hint: const Text('Размер'),
                              isExpanded: true,
                              items: _availableSizes()
                                  .map((s) => DropdownMenuItem(
                                      value: s, child: Text(s)))
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _selectedSize = v),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _sizeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: _fieldDecor('Кол-во', Icons.numbers_rounded),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _addSizeEntry,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: _cPrimary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.add_rounded,
                              color: Colors.white),
                        ),
                      ),
                    ],
                  ),

                  // Добавленные размеры
                  if (_sizeQuantities.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _sizeQuantities.entries.map((e) {
                        return Chip(
                          label: Text(
                            '${e.key}: ${e.value} шт.',
                            style: const TextStyle(
                                color: _cPrimary,
                                fontWeight: FontWeight.w600),
                          ),
                          backgroundColor:
                              const Color(0xFFDDF0EC),
                          side: BorderSide.none,
                          onDeleted: () => setState(
                              () => _sizeQuantities.remove(e.key)),
                          deleteIconColor: _cPrimary,
                        );
                      }).toList(),
                    ),
                  ],
                ],

                const SizedBox(height: 28),

                // ── Кнопка сохранить ──
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _cPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: provider.isLoading ? null : _submit,
                    icon: provider.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      provider.isLoading ? 'Сохранение...' : 'Сохранить товар',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: Color(0xFF2A3B52)),
    );
  }
}
