import 'package:flutter/foundation.dart';

import '../data/product_database.dart';
import '../models/product.dart';

/// Manages product state and coordinates CRUD operations with [ProductDatabase].
class ProductProvider extends ChangeNotifier {
  final ProductDatabase _db;

  ProductProvider({ProductDatabase? database})
      : _db = database ?? ProductDatabase.instance;

  List<Product> _products = [];
  bool _isLoading = false;
  String? _highlightedBarcode;
  String? _lastSearchQuery;

  List<Product> get products => List.unmodifiable(_products);
  bool get isLoading => _isLoading;
  String? get highlightedBarcode => _highlightedBarcode;
  String? get lastSearchQuery => _lastSearchQuery;

  /// Loads all products from SQLite.
  Future<void> loadProducts() async {
    _isLoading = true;
    notifyListeners();
    try {
      _products = await _db.getAllProducts();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Searches for a product by exact [barcode].
  /// Returns the matching [Product] and highlights it, or `null` if not found.
  Future<Product?> searchByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    _lastSearchQuery = trimmed;
    final found = await _db.getProductByBarcode(trimmed);
    _highlightedBarcode = found?.barcodeNo;
    notifyListeners();
    return found;
  }

  /// Clears the active barcode search highlight.
  void clearSearch() {
    _highlightedBarcode = null;
    _lastSearchQuery = null;
    notifyListeners();
  }

  /// Inserts a new product after checking for duplicate barcodes.
  /// Returns `null` on success, or a user-friendly error message on failure.
  Future<String?> addProduct(Product product) async {
    final existing = await _db.getProductByBarcode(product.barcodeNo);
    if (existing != null) {
      return 'A product with barcode "${product.barcodeNo}" already exists.';
    }

    await _db.insertProduct(product);
    _products = await _db.getAllProducts();
    _highlightedBarcode = product.barcodeNo;
    notifyListeners();
    return null;
  }

  /// Updates an existing product in SQLite and refreshes the list.
  Future<void> updateProduct(Product product) async {
    await _db.updateProduct(product);
    _products = await _db.getAllProducts();
    _highlightedBarcode = product.barcodeNo;
    notifyListeners();
  }

  /// Deletes a product by [barcodeNo] and refreshes the list.
  Future<void> deleteProduct(String barcodeNo) async {
    await _db.deleteProduct(barcodeNo);
    if (_highlightedBarcode == barcodeNo) {
      _highlightedBarcode = null;
    }
    _products = await _db.getAllProducts();
    notifyListeners();
  }

  /// Exports the raw SQLite `.db` bytes.
  Future<Uint8List> exportDatabaseBytes() {
    return _db.exportDatabaseBytes();
  }

  /// Imports a SQLite `.db` file and reloads products.
  Future<void> importDatabaseBytes(Uint8List bytes) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _db.importDatabaseBytes(bytes);
      _highlightedBarcode = null;
      _lastSearchQuery = null;
      _products = await _db.getAllProducts();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Resets the database to the initial mock products and reloads the list.
  Future<void> resetToMockData() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _db.resetToMockData();
      _highlightedBarcode = null;
      _lastSearchQuery = null;
      _products = await _db.getAllProducts();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
