import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/market_awning.dart';
import '../widgets/product_card.dart';
import '../widgets/product_form_dialog.dart';
import 'category_products_screen.dart';
import 'settings_screen.dart';

/// Main supermarket shelf & barcode lookup screen.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _barcodeSearchController = TextEditingController();

  @override
  void dispose() {
    _barcodeSearchController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _openProductForm({
    Product? existingProduct,
    String? initialBarcode,
  }) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => ProductFormDialog(
        existingProduct: existingProduct,
        initialBarcode: initialBarcode,
      ),
    );
    if (result != null) {
      _showMessage(result);
    }
  }

  Future<void> _handleSearch() async {
    final query = _barcodeSearchController.text.trim();
    if (query.isEmpty) {
      _showMessage('Please enter a barcode number to search.', isError: true);
      return;
    }

    final provider = context.read<ProductProvider>();
    final match = await provider.searchByBarcode(query);
    if (!mounted) return;

    if (match != null) {
      _showMessage('Found "${match.productName}".');
    }
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(
          'Are you sure you want to delete "${product.productName}" (${product.barcodeNo})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<ProductProvider>().deleteProduct(product.barcodeNo);
      _showMessage('Product deleted.');
    }
  }

  void _clearSearch(ProductProvider provider) {
    _barcodeSearchController.clear();
    provider.clearSearch();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  void _openCategory(String category) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryProductsScreen(category: category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          final highlighted = provider.highlightedBarcode;
          final searchQuery = provider.lastSearchQuery;
          final isSearching = searchQuery != null && searchQuery.isNotEmpty;
          final categories = provider.categories;
          Product? matchedProduct;
          if (highlighted != null) {
            for (final item in provider.products) {
              if (item.barcodeNo == highlighted) {
                matchedProduct = item;
                break;
              }
            }
          }
          final similarProducts = isSearching
              ? provider.similarBarcodeMatches(searchQuery)
              : const <Product>[];

          return Column(
            children: [
              // Red & White Supermarket Awning Header
              MarketAwning(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.20),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Market Shelf',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Barcode & Inventory',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Settings',
                        onPressed: _openSettings,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                        ),
                        icon: const Icon(
                          Icons.settings_outlined,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Main scrollable content
              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;

                          return CustomScrollView(
                            slivers: [
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 14, 16, 0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Summary chips
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          _SummaryChip(
                                            icon: Icons.inventory_2_outlined,
                                            label:
                                                '${provider.products.length} Products',
                                          ),
                                          _SummaryChip(
                                            icon: Icons.layers_outlined,
                                            label:
                                                '${provider.totalStockCount} In Stock',
                                          ),
                                          if (provider.lowStockCount > 0)
                                            _SummaryChip(
                                              icon: Icons.warning_amber_rounded,
                                              label:
                                                  '${provider.lowStockCount} Low Stock',
                                              isAlert: true,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),

                                      // Readable barcode search bar
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextField(
                                              controller:
                                                  _barcodeSearchController,
                                              textInputAction:
                                                  TextInputAction.search,
                                              onSubmitted: (_) =>
                                                  _handleSearch(),
                                              onChanged: (_) => setState(() {}),
                                              decoration: InputDecoration(
                                                hintText: 'Enter barcode...',
                                                prefixIcon: const Icon(
                                                  Icons.qr_code_scanner_rounded,
                                                ),
                                                suffixIcon: _barcodeSearchController
                                                            .text.isNotEmpty ||
                                                        highlighted != null
                                                    ? IconButton(
                                                        tooltip: 'Clear',
                                                        onPressed: () =>
                                                            _clearSearch(
                                                          provider,
                                                        ),
                                                        icon: const Icon(
                                                          Icons.close,
                                                        ),
                                                      )
                                                    : null,
                                                filled: true,
                                                fillColor: colorScheme.surface,
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 14,
                                                ),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(28),
                                                  borderSide: BorderSide(
                                                    color: colorScheme
                                                        .outlineVariant,
                                                  ),
                                                ),
                                                enabledBorder:
                                                    OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(28),
                                                  borderSide: BorderSide(
                                                    color: colorScheme
                                                        .outlineVariant,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          FilledButton.icon(
                                            onPressed: _handleSearch,
                                            style: FilledButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 16,
                                                vertical: 15,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(28),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.search,
                                              size: 20,
                                            ),
                                            label: const Text('Search'),
                                          ),
                                        ],
                                      ),

                                      // Search mode: hide Market Aisles and show match / not-found + similar barcodes
                                      if (isSearching) ...[
                                        const SizedBox(height: 16),
                                        if (matchedProduct != null) ...[
                                          Row(
                                            children: [
                                              Text(
                                                'Search Result',
                                                style: textTheme.titleMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                              const Spacer(),
                                              TextButton(
                                                onPressed: () =>
                                                    _clearSearch(provider),
                                                child: const Text('Clear'),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          SizedBox(
                                            height: 256,
                                            width: width >= 640
                                                ? 420
                                                : double.infinity,
                                            child: ProductCard(
                                              product: matchedProduct,
                                              isHighlighted: true,
                                              onEdit: () => _openProductForm(
                                                existingProduct: matchedProduct,
                                              ),
                                              onDelete: () => _confirmDelete(
                                                matchedProduct!,
                                              ),
                                              onDecrementStock: () =>
                                                  provider.adjustStock(
                                                matchedProduct!,
                                                -1,
                                              ),
                                              onIncrementStock: () =>
                                                  provider.adjustStock(
                                                matchedProduct!,
                                                1,
                                              ),
                                            ),
                                          ),
                                        ] else ...[
                                          Card(
                                            child: Padding(
                                              padding: const EdgeInsets.all(16),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        Icons.search_off_rounded,
                                                        color:
                                                            colorScheme.error,
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Flexible(
                                                        child: Text(
                                                          'No exact product found for "$searchQuery"',
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: textTheme
                                                              .titleSmall
                                                              ?.copyWith(
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Would you like to add a new product?',
                                                    textAlign: TextAlign.center,
                                                    style: textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 14),
                                                  SizedBox(
                                                    width: double.infinity,
                                                    child: Wrap(
                                                      alignment:
                                                          WrapAlignment.center,
                                                      spacing: 10,
                                                      runSpacing: 8,
                                                      children: [
                                                        FilledButton.icon(
                                                          onPressed: () =>
                                                              _openProductForm(
                                                            initialBarcode:
                                                                searchQuery,
                                                          ),
                                                          icon: const Icon(
                                                            Icons.add,
                                                            size: 18,
                                                          ),
                                                          label: const Text(
                                                            'Add Product',
                                                          ),
                                                        ),
                                                        OutlinedButton(
                                                          onPressed: () =>
                                                              _clearSearch(
                                                            provider,
                                                          ),
                                                          child: const Text(
                                                            'Back to Aisles',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (similarProducts.isNotEmpty) ...[
                                          const SizedBox(height: 18),
                                          Text(
                                            'Closest Barcode Matches',
                                            style: textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 10),
                                          GridView.builder(
                                            shrinkWrap: true,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            gridDelegate:
                                                SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: width >= 1000
                                                  ? 3
                                                  : width >= 640
                                                      ? 2
                                                      : 1,
                                              crossAxisSpacing: 12,
                                              mainAxisSpacing: 12,
                                              mainAxisExtent: 256,
                                            ),
                                            itemCount: similarProducts.length,
                                            itemBuilder: (context, index) {
                                              final item =
                                                  similarProducts[index];
                                              return ProductCard(
                                                product: item,
                                                isHighlighted: false,
                                                onEdit: () => _openProductForm(
                                                  existingProduct: item,
                                                ),
                                                onDelete: () =>
                                                    _confirmDelete(item),
                                                onDecrementStock: () =>
                                                    provider.adjustStock(
                                                  item,
                                                  -1,
                                                ),
                                                onIncrementStock: () =>
                                                    provider.adjustStock(
                                                  item,
                                                  1,
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ]
                                      // Default mode: Varied-size Market Aisles (Bento Grid)
                                      else if (categories.isNotEmpty) ...[
                                        const SizedBox(height: 18),
                                        Row(
                                          children: [
                                            Text(
                                              'Market Aisles',
                                              style: textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '(${categories.length})',
                                              style: textTheme.bodySmall
                                                  ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        _BentoAislesGrid(
                                          categories: categories,
                                          provider: provider,
                                          onTapCategory: _openCategory,
                                        ),
                                        const SizedBox(height: 14),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 44,
                                          child: FilledButton.icon(
                                            onPressed: () => _openProductForm(),
                                            style: FilledButton.styleFrom(
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.add,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              'Add Product',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ] else ...[
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 48,
                                          ),
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.receipt_long_outlined,
                                                  size: 52,
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                                const SizedBox(height: 10),
                                                Text(
                                                  'No products in database.',
                                                  style: textTheme.titleMedium,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 88),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Varied-size Bento grid of clickable category aisle cards.
class _BentoAislesGrid extends StatelessWidget {
  final List<String> categories;
  final ProductProvider provider;
  final ValueChanged<String> onTapCategory;

  const _BentoAislesGrid({
    required this.categories,
    required this.provider,
    required this.onTapCategory,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < categories.length; i += 2) {
      final first = categories[i];
      final hasSecond = i + 1 < categories.length;

      if (!hasSecond) {
        rows.add(
          _AisleCard(
            category: first,
            products: provider.productsForCategory(first),
            isFeatured: true,
            onTap: () => onTapCategory(first),
          ),
        );
      } else {
        final second = categories[i + 1];
        // Alternate which card is wider for a lively supermarket shelf feel.
        final firstIsWide = (i ~/ 2).isEven;
        rows.add(
          Row(
            children: [
              Expanded(
                flex: firstIsWide ? 3 : 2,
                child: _AisleCard(
                  category: first,
                  products: provider.productsForCategory(first),
                  isFeatured: firstIsWide,
                  onTap: () => onTapCategory(first),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: firstIsWide ? 2 : 3,
                child: _AisleCard(
                  category: second,
                  products: provider.productsForCategory(second),
                  isFeatured: !firstIsWide,
                  onTap: () => onTapCategory(second),
                ),
              ),
            ],
          ),
        );
      }

      if (i + 2 < categories.length) {
        rows.add(const SizedBox(height: 10));
      }
    }

    return Column(children: rows);
  }
}

class _AisleCard extends StatelessWidget {
  final String category;
  final List<Product> products;
  final bool isFeatured;
  final VoidCallback onTap;

  const _AisleCard({
    required this.category,
    required this.products,
    required this.isFeatured,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.categoryColor(category);
    final icon = AppTheme.categoryIcon(category);
    final totalStock = products.fold<int>(
      0,
      (sum, p) => sum + (p.stockInfo ?? 0),
    );

    return Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.all(isFeatured ? 14 : 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: color, size: isFeatured ? 22 : 19),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: color.withValues(alpha: 0.75),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                isFeatured
                    ? '${products.length} items • $totalStock stock'
                    : '${products.length} items',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isAlert;

  const _SummaryChip({
    required this.icon,
    required this.label,
    this.isAlert = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bg = isAlert
        ? colorScheme.errorContainer
        : colorScheme.surfaceContainerLow;
    final fg = isAlert
        ? colorScheme.onErrorContainer
        : colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
          ),
        ],
      ),
    );
  }
}
