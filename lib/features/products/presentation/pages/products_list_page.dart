import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/providers/product_provider.dart';
import '../../../../core/models/product_model.dart';
import '../../../../core/constants/app_constants.dart';

class ProductsListPage extends StatefulWidget {
  const ProductsListPage({super.key});

  @override
  State<ProductsListPage> createState() => _ProductsListPageState();
}

class _ProductsListPageState extends State<ProductsListPage> {
  final _searchController = TextEditingController();

  static const _cPrimary = Color(0xFF6366F1);
  static const _cGreen = Color(0xFF10B981);
  static const _cRed = Color(0xFFEF4444);
  static const _cOrange = Color(0xFFF59E0B);
  static const _cBg = Color(0xFFF5F7FA);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<ProductProvider>();
      provider.loadShopInfo();
      provider.loadProducts();
    });
    _searchController.addListener(() {
      context.read<ProductProvider>().searchProducts(_searchController.text);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _quantityColor(ProductModel p) {
    final threshold = p.isSoldByPieces ? 10.0 : 10.0; // 10 шт или 10 кг/л
    if (p.displayQuantity <= 0) return _cRed;
    if (p.displayQuantity <= threshold) return _cOrange;
    return _cGreen;
  }

  void _showEditDialog(ProductModel product) {
    final priceCtrl = TextEditingController(
      text: product.purchasePrice.toStringAsFixed(2),
    );
    final qtyCtrl = TextEditingController(
      text: product.isSoldByPieces
          ? product.quantity.toString()
          : product.displayQuantity.toStringAsFixed(2),
    );
    final unit = product.unitType;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          product.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Цена закупки (${AppConstants.currencySymbol})',
                prefixIcon: const Icon(Icons.attach_money_rounded),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType: product.isSoldByPieces
                  ? TextInputType.number
                  : const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Количество ($unit)',
                prefixIcon: const Icon(Icons.inventory_2_rounded),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () async {
              final newPrice = double.tryParse(priceCtrl.text);
              if (newPrice == null || newPrice <= 0) return;

              int newQty;
              if (product.isSoldByKg || product.isSoldByLiters) {
                // Пользователь вводит в кг/л → храним в граммах/мл
                final val = double.tryParse(qtyCtrl.text);
                if (val == null || val <= 0) return;
                newQty = (val * 1000).round();
              } else {
                final val = int.tryParse(qtyCtrl.text);
                if (val == null || val <= 0) return;
                newQty = val;
              }

              final provider = context.read<ProductProvider>();
              final ok = await provider.updateProduct(
                product.id!,
                purchasePrice: newPrice,
                quantity: newQty,
              );

              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(ok ? 'Товар обновлён' : 'Ошибка обновления'),
                backgroundColor: ok ? _cGreen : _cRed,
              ));
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cBg,
      appBar: AppBar(
        title: const Text('Управление товарами'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<ProductProvider>().loadProducts(),
            tooltip: 'Обновить',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/more/products/add'),
        backgroundColor: _cPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Добавить'),
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              // Поиск
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Поиск по названию, штрихкоду, категории...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              provider.searchProducts('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF1F5F9),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),

              // Счётчик
              if (!provider.isLoading)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        '${provider.products.length} позиций',
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                ),

              // Список
              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : provider.error != null && provider.products.isEmpty
                        ? _buildError(provider)
                        : provider.products.isEmpty
                            ? _buildEmpty()
                            : RefreshIndicator(
                                onRefresh: provider.loadProducts,
                                child: ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(
                                      16, 4, 16, 80),
                                  itemCount: provider.products.length,
                                  itemBuilder: (_, i) =>
                                      _buildCard(provider.products[i]),
                                ),
                              ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCard(ProductModel product) {
    final qColor = _quantityColor(product);
    final qBg = qColor.withValues(alpha: 0.12);
    final qtyStr = product.isSoldByPieces
        ? product.quantity.toString()
        : product.displayQuantity.toStringAsFixed(2);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showEditDialog(product),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Аватар — первая буква
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_cPrimary, Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    product.name[0].toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Название и цена
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name +
                          (product.size != null ? ' (${product.size})' : ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 2),
                    if (product.category != null)
                      Text(
                        product.category!,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    Text(
                      '${product.purchasePrice.toStringAsFixed(2)} ${AppConstants.currencySymbol}',
                      style: const TextStyle(
                          fontSize: 13,
                          color: _cPrimary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),

              // Количество + ед.
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: qBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$qtyStr ${product.unitType}',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: qColor),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(Icons.edit_rounded,
                      size: 16, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _searchController.text.isNotEmpty
                ? Icons.search_off_rounded
                : Icons.inventory_2_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            _searchController.text.isNotEmpty
                ? 'Товары не найдены'
                : 'Нет товаров',
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildError(ProductProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: _cRed),
          const SizedBox(height: 12),
          Text(provider.error ?? 'Ошибка загрузки',
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: provider.loadProducts,
            child: const Text('Повторить'),
          ),
        ],
      ),
    );
  }
}
