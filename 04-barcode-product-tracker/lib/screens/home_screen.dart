import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/product_form_dialog.dart';
import 'settings_screen.dart';

/// Main screen featuring barcode search and a responsive product grid.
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
      return;
    }

    final shouldAdd = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Product Not Found'),
        content: const Text(
          'Product not found. Would you like to add a new product?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Add Product'),
          ),
        ],
      ),
    );

    if (shouldAdd == true && mounted) {
      await _openProductForm(initialBarcode: query);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Barcode Product Tracker'),
        actions: [
          FilledButton.icon(
            onPressed: () => _openProductForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add Product'),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Settings',
            onPressed: _openSettings,
            icon: const Icon(Icons.settings),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          final highlighted = provider.highlightedBarcode;

          // Keep highlighted product first so the user sees it immediately.
          final sortedProducts = List<Product>.from(provider.products);
          if (highlighted != null) {
            sortedProducts.sort((a, b) {
              if (a.barcodeNo == highlighted) return -1;
              if (b.barcodeNo == highlighted) return 1;
              return 0;
            });
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _barcodeSearchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _handleSearch(),
                        decoration: InputDecoration(
                          labelText: 'Barcode Number',
                          hintText: 'Enter barcode (e.g. 869000100001)',
                          prefixIcon: const Icon(Icons.qr_code),
                          suffixIcon: _barcodeSearchController.text.isNotEmpty ||
                                  highlighted != null
                              ? IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () => _clearSearch(provider),
                                  icon: const Icon(Icons.clear),
                                )
                              : null,
                          border: const OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: _handleSearch,
                        icon: const Icon(Icons.search),
                        label: const Text('Search'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: provider.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : sortedProducts.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 56,
                                ),
                                const SizedBox(height: 12),
                                const Text('No products found in database.'),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: () => _openProductForm(),
                                  icon: const Icon(Icons.add),
                                  label: const Text('Add First Product'),
                                ),
                              ],
                            ),
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final crossAxisCount = width >= 1000
                                  ? 3
                                  : width >= 640
                                      ? 2
                                      : 1;

                              return GridView.builder(
                                padding: const EdgeInsets.all(16),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: 230,
                                ),
                                itemCount: sortedProducts.length,
                                itemBuilder: (context, index) {
                                  final product = sortedProducts[index];
                                  return ProductCard(
                                    product: product,
                                    isHighlighted:
                                        product.barcodeNo == highlighted,
                                    onEdit: () =>
                                        _openProductForm(existingProduct: product),
                                    onDelete: () => _confirmDelete(product),
                                  );
                                },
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
