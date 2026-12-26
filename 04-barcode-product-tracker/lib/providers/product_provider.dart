import 'package:flutter/foundation.dart';

import '../data/product_database.dart';
import '../models/product.dart';

/// Manages product state and SQLite CRUD operations.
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

  /// Distinct sorted category names present in the database.
  List<String> get categories {
    final unique = _products.map((p) => p.category).toSet().toList()..sort();
    return unique;
  }

  /// Returns all products, placing any matched barcode first.
  List<Product> get sortedProducts {
    final list = List<Product>.from(_products);
    if (_highlightedBarcode != null) {
      list.sort((a, b) {
        if (a.barcodeNo == _highlightedBarcode) return -1;
        if (b.barcodeNo == _highlightedBarcode) return 1;
        return 0;
      });
    }
    return list;
  }

  /// Returns products belonging to [category].
  List<Product> productsForCategory(String category) {
    return _products.where((p) => p.category == category).toList();
  }

  /// Returns products ranked by barcode similarity to [query],
  /// excluding an exact match.
  List<Product> similarBarcodeMatches(String query, {int limit = 6}) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final candidates =
        _products.where((p) => p.barcodeNo != trimmed).toList();

    int score(Product p) {
      final b = p.barcodeNo;
      if (b.startsWith(trimmed)) return 0;
      if (b.contains(trimmed)) return 1;
      return 2 + _levenshtein(b, trimmed);
    }

    candidates.sort((a, b) {
      final cmp = score(a).compareTo(score(b));
      if (cmp != 0) return cmp;
      return a.barcodeNo.compareTo(b.barcodeNo);
    });

    return candidates.take(limit).toList();
  }

  int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 0; i < a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a.codeUnitAt(i) == b.codeUnitAt(j) ? 0 : 1;
        curr[j + 1] = [
          curr[j] + 1,
          prev[j + 1] + 1,
          prev[j] + cost,
        ].reduce((x, y) => x < y ? x : y);
      }
      prev = curr;
    }
    return prev[b.length];
  }

  int get totalStockCount => _products.fold<int>(
        0,
        (sum, p) => sum + (p.stockInfo ?? 0),
      );

  int get lowStockCount => _products
      .where((p) => p.stockInfo != null && p.stockInfo! <= 5)
      .length;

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

  /// Quickly increments or decrements [Product.stockInfo], clamping at 0.
  Future<void> adjustStock(Product product, int delta) async {
    final current = product.stockInfo ?? 0;
    final next = (current + delta).clamp(0, 999999);
    await _db.updateProduct(product.copyWith(stockInfo: next));
    _products = await _db.getAllProducts();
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
