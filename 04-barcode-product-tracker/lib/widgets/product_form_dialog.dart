import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../providers/product_provider.dart';

/// Shared Add/Edit form dialog for creating or updating a [Product].
class ProductFormDialog extends StatefulWidget {
  final Product? existingProduct;
  final String? initialBarcode;

  const ProductFormDialog({
    super.key,
    this.existingProduct,
    this.initialBarcode,
  });

  bool get isEditing => existingProduct != null;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _barcodeController;
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _unitPriceController;
  late final TextEditingController _taxRateController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;

  bool _isSaving = false;
  bool _priceManuallyEdited = false;
  String? _submitError;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _barcodeController = TextEditingController(
      text: p?.barcodeNo ?? widget.initialBarcode ?? '',
    );
    _nameController = TextEditingController(text: p?.productName ?? '');
    _categoryController = TextEditingController(text: p?.category ?? '');
    _unitPriceController = TextEditingController(
      text: p != null ? p.unitPrice.toStringAsFixed(2) : '',
    );
    _taxRateController = TextEditingController(
      text: p != null ? p.taxRate.toString() : '10',
    );
    _priceController = TextEditingController(
      text: p != null ? p.price.toStringAsFixed(2) : '',
    );
    _stockController = TextEditingController(
      text: p?.stockInfo?.toString() ?? '',
    );
    _priceManuallyEdited = p != null;
  }

  @override
  void dispose() {
    _barcodeController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _unitPriceController.dispose();
    _taxRateController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  void _recalculatePrice() {
    if (_priceManuallyEdited) return;
    final unit = double.tryParse(_unitPriceController.text.trim());
    final tax = int.tryParse(_taxRateController.text.trim());
    if (unit != null && tax != null && unit >= 0 && tax >= 0) {
      final total = unit * (1 + tax / 100);
      _priceController.text = total.toStringAsFixed(2);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    final stockText = _stockController.text.trim();
    final product = Product(
      barcodeNo: _barcodeController.text.trim(),
      productName: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      unitPrice: double.parse(_unitPriceController.text.trim()),
      taxRate: int.parse(_taxRateController.text.trim()),
      price: double.parse(_priceController.text.trim()),
      stockInfo: stockText.isEmpty ? null : int.parse(stockText),
    );

    final provider = context.read<ProductProvider>();
    if (widget.isEditing) {
      await provider.updateProduct(product);
      if (mounted) Navigator.of(context).pop('Product updated successfully.');
    } else {
      final error = await provider.addProduct(product);
      if (!mounted) return;
      if (error != null) {
        setState(() {
          _submitError = error;
          _isSaving = false;
        });
      } else {
        Navigator.of(context).pop('Product added successfully.');
      }
    }
  }

  String? _requiredValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  String? _nonNegativeDoubleValidator(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    final parsed = double.tryParse(value.trim());
    if (parsed == null) return 'Enter a valid number';
    if (parsed < 0) return '$label cannot be negative';
    return null;
  }

  String? _nonNegativeIntValidator(
    String? value,
    String label, {
    bool optional = false,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return optional ? null : '$label is required';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) return 'Enter a whole number';
    if (parsed < 0) return '$label cannot be negative';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isEditing ? 'Edit Product' : 'Add Product'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_submitError != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _submitError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextFormField(
                  controller: _barcodeController,
                  enabled: !widget.isEditing,
                  decoration: const InputDecoration(
                    labelText: 'Barcode No *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => _requiredValidator(v, 'Barcode No'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Product Name *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => _requiredValidator(v, 'Product Name'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Category *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => _requiredValidator(v, 'Category'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _unitPriceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Unit Price *',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _recalculatePrice(),
                        validator: (v) =>
                            _nonNegativeDoubleValidator(v, 'Unit Price'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _taxRateController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Tax Rate (%) *',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _recalculatePrice(),
                        validator: (v) =>
                            _nonNegativeIntValidator(v, 'Tax Rate'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Final Price *',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => _priceManuallyEdited = true,
                        validator: (v) =>
                            _nonNegativeDoubleValidator(v, 'Price'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Stock',
                          hintText: 'Optional',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => _nonNegativeIntValidator(
                          v,
                          'Stock',
                          optional: true,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _handleSave,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
