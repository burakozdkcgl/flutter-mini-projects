import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/product.dart';
import 'db_bytes_io.dart' if (dart.library.js_interop) 'db_bytes_web.dart'
    as db_bytes;

/// Data Access Object (DAO) for local SQLite persistence of `ProductTable`.
class ProductDatabase {
  static const String tableName = 'ProductTable';
  static const String _dbFileName = 'products.db';

  static final ProductDatabase instance = ProductDatabase._internal();

  ProductDatabase._internal();

  Database? _database;

  /// Initial mock products inserted when the database file is created for the first time.
  static const List<Product> initialMockProducts = [
    // Dairy (13)
    Product(barcodeNo: '869000100001', productName: 'Whole Milk 1L', category: 'Dairy', unitPrice: 32.00, taxRate: 10, price: 35.20, stockInfo: 24),
    Product(barcodeNo: '869000100002', productName: 'Semi-Skimmed Milk 1L', category: 'Dairy', unitPrice: 31.00, taxRate: 10, price: 34.10, stockInfo: 18),
    Product(barcodeNo: '869000100003', productName: 'Eggs (10 Pack)', category: 'Dairy', unitPrice: 55.00, taxRate: 10, price: 60.50, stockInfo: 30),
    Product(barcodeNo: '869000100004', productName: 'Eggs (15 Pack)', category: 'Dairy', unitPrice: 78.00, taxRate: 10, price: 85.80, stockInfo: 14),
    Product(barcodeNo: '869000100005', productName: 'White Cheese 500g', category: 'Dairy', unitPrice: 110.00, taxRate: 10, price: 121.00, stockInfo: 12),
    Product(barcodeNo: '869000100006', productName: 'Cheddar Cheese 250g', category: 'Dairy', unitPrice: 95.00, taxRate: 10, price: 104.50, stockInfo: 9),
    Product(barcodeNo: '869000100007', productName: 'Butter 250g', category: 'Dairy', unitPrice: 105.00, taxRate: 10, price: 115.50, stockInfo: 4),
    Product(barcodeNo: '869000100008', productName: 'Plain Yogurt 1kg', category: 'Dairy', unitPrice: 48.00, taxRate: 10, price: 52.80, stockInfo: 20),
    Product(barcodeNo: '869000100009', productName: 'Strained Yogurt 500g', category: 'Dairy', unitPrice: 52.00, taxRate: 10, price: 57.20, stockInfo: 11),
    Product(barcodeNo: '869000100010', productName: 'Ayran 1L', category: 'Dairy', unitPrice: 28.00, taxRate: 10, price: 30.80, stockInfo: 22),
    Product(barcodeNo: '869000100011', productName: 'Cooking Cream 200ml', category: 'Dairy', unitPrice: 36.00, taxRate: 10, price: 39.60, stockInfo: 15),
    Product(barcodeNo: '869000100012', productName: 'Cottage Cheese 300g', category: 'Dairy', unitPrice: 64.00, taxRate: 10, price: 70.40, stockInfo: 7),
    Product(barcodeNo: '869000100013', productName: 'Kefir 500ml', category: 'Dairy', unitPrice: 38.00, taxRate: 10, price: 41.80, stockInfo: null),

    // Beverages (13)
    Product(barcodeNo: '869000200001', productName: 'Still Water 1.5L', category: 'Beverages', unitPrice: 10.00, taxRate: 10, price: 11.00, stockInfo: 60),
    Product(barcodeNo: '869000200002', productName: 'Still Water 500ml', category: 'Beverages', unitPrice: 5.00, taxRate: 10, price: 5.50, stockInfo: 80),
    Product(barcodeNo: '869000200003', productName: 'Sparkling Water (6 Pack)', category: 'Beverages', unitPrice: 35.00, taxRate: 10, price: 38.50, stockInfo: 25),
    Product(barcodeNo: '869000200004', productName: 'Black Tea 1kg', category: 'Beverages', unitPrice: 165.00, taxRate: 10, price: 181.50, stockInfo: 16),
    Product(barcodeNo: '869000200005', productName: 'Green Tea (20 Bags)', category: 'Beverages', unitPrice: 42.00, taxRate: 10, price: 46.20, stockInfo: 19),
    Product(barcodeNo: '869000200006', productName: 'Ground Coffee 250g', category: 'Beverages', unitPrice: 145.00, taxRate: 10, price: 159.50, stockInfo: 12),
    Product(barcodeNo: '869000200007', productName: 'Instant Coffee 100g', category: 'Beverages', unitPrice: 115.00, taxRate: 10, price: 126.50, stockInfo: 10),
    Product(barcodeNo: '869000200008', productName: 'Orange Juice 1L', category: 'Beverages', unitPrice: 45.00, taxRate: 10, price: 49.50, stockInfo: 14),
    Product(barcodeNo: '869000200009', productName: 'Apple Juice 1L', category: 'Beverages', unitPrice: 42.00, taxRate: 10, price: 46.20, stockInfo: 17),
    Product(barcodeNo: '869000200010', productName: 'Lemonade 1L', category: 'Beverages', unitPrice: 38.00, taxRate: 10, price: 41.80, stockInfo: 5),
    Product(barcodeNo: '869000200011', productName: 'Cola 1L', category: 'Beverages', unitPrice: 34.00, taxRate: 20, price: 40.80, stockInfo: 28),
    Product(barcodeNo: '869000200012', productName: 'Lemon Soda 1L', category: 'Beverages', unitPrice: 32.00, taxRate: 20, price: 38.40, stockInfo: 21),
    Product(barcodeNo: '869000200013', productName: 'Hot Chocolate Mix 250g', category: 'Beverages', unitPrice: 68.00, taxRate: 10, price: 74.80, stockInfo: 9),

    // Bakery (13)
    Product(barcodeNo: '869000300001', productName: 'White Bread', category: 'Bakery', unitPrice: 12.00, taxRate: 1, price: 12.12, stockInfo: 35),
    Product(barcodeNo: '869000300002', productName: 'Whole Wheat Bread', category: 'Bakery', unitPrice: 18.00, taxRate: 1, price: 18.18, stockInfo: 20),
    Product(barcodeNo: '869000300003', productName: 'Sourdough Bread 500g', category: 'Bakery', unitPrice: 40.00, taxRate: 1, price: 40.40, stockInfo: 8),
    Product(barcodeNo: '869000300004', productName: 'Baguette', category: 'Bakery', unitPrice: 22.00, taxRate: 1, price: 22.22, stockInfo: 14),
    Product(barcodeNo: '869000300005', productName: 'Sesame Bagel', category: 'Bakery', unitPrice: 15.00, taxRate: 1, price: 15.15, stockInfo: 26),
    Product(barcodeNo: '869000300006', productName: 'Butter Croissant', category: 'Bakery', unitPrice: 28.00, taxRate: 10, price: 30.80, stockInfo: 12),
    Product(barcodeNo: '869000300007', productName: 'Burger Buns (4 Pack)', category: 'Bakery', unitPrice: 36.00, taxRate: 1, price: 36.36, stockInfo: 15),
    Product(barcodeNo: '869000300008', productName: 'Sliced Toast Bread', category: 'Bakery', unitPrice: 32.00, taxRate: 1, price: 32.32, stockInfo: 19),
    Product(barcodeNo: '869000300009', productName: 'Pita Bread (5 Pack)', category: 'Bakery', unitPrice: 29.00, taxRate: 1, price: 29.29, stockInfo: 11),
    Product(barcodeNo: '869000300010', productName: 'Tortilla Wraps (6 Pack)', category: 'Bakery', unitPrice: 44.00, taxRate: 1, price: 44.44, stockInfo: 13),
    Product(barcodeNo: '869000300011', productName: 'Breadsticks 150g', category: 'Bakery', unitPrice: 24.00, taxRate: 10, price: 26.40, stockInfo: 16),
    Product(barcodeNo: '869000300012', productName: 'Dinner Rolls (6 Pack)', category: 'Bakery', unitPrice: 30.00, taxRate: 1, price: 30.30, stockInfo: 4),
    Product(barcodeNo: '869000300013', productName: 'Flatbread', category: 'Bakery', unitPrice: 16.00, taxRate: 1, price: 16.16, stockInfo: null),

    // Pantry (13)
    Product(barcodeNo: '869000400001', productName: 'White Flour 1kg', category: 'Pantry', unitPrice: 26.00, taxRate: 1, price: 26.26, stockInfo: 40),
    Product(barcodeNo: '869000400002', productName: 'Whole Wheat Flour 1kg', category: 'Pantry', unitPrice: 32.00, taxRate: 1, price: 32.32, stockInfo: 18),
    Product(barcodeNo: '869000400003', productName: 'Granulated Sugar 1kg', category: 'Pantry', unitPrice: 38.00, taxRate: 1, price: 38.38, stockInfo: 32),
    Product(barcodeNo: '869000400004', productName: 'Table Salt 750g', category: 'Pantry', unitPrice: 14.00, taxRate: 1, price: 14.14, stockInfo: 45),
    Product(barcodeNo: '869000400005', productName: 'White Rice 1kg', category: 'Pantry', unitPrice: 54.00, taxRate: 1, price: 54.54, stockInfo: 25),
    Product(barcodeNo: '869000400006', productName: 'Red Lentils 1kg', category: 'Pantry', unitPrice: 46.00, taxRate: 1, price: 46.46, stockInfo: 22),
    Product(barcodeNo: '869000400007', productName: 'Chickpeas 1kg', category: 'Pantry', unitPrice: 58.00, taxRate: 1, price: 58.58, stockInfo: 16),
    Product(barcodeNo: '869000400008', productName: 'Spaghetti 500g', category: 'Pantry', unitPrice: 22.00, taxRate: 1, price: 22.22, stockInfo: 38),
    Product(barcodeNo: '869000400009', productName: 'Penne Pasta 500g', category: 'Pantry', unitPrice: 22.00, taxRate: 1, price: 22.22, stockInfo: 34),
    Product(barcodeNo: '869000400010', productName: 'Sunflower Oil 1L', category: 'Pantry', unitPrice: 72.00, taxRate: 10, price: 79.20, stockInfo: 20),
    Product(barcodeNo: '869000400011', productName: 'Olive Oil 1L', category: 'Pantry', unitPrice: 280.00, taxRate: 10, price: 308.00, stockInfo: 5),
    Product(barcodeNo: '869000400012', productName: 'Tomato Paste 400g', category: 'Pantry', unitPrice: 36.00, taxRate: 10, price: 39.60, stockInfo: 24),
    Product(barcodeNo: '869000400013', productName: 'Black Pepper 50g', category: 'Pantry', unitPrice: 28.00, taxRate: 10, price: 30.80, stockInfo: 15),

    // Cleaning (13)
    Product(barcodeNo: '869000500001', productName: 'Dishwashing Liquid 750ml', category: 'Cleaning', unitPrice: 65.00, taxRate: 20, price: 78.00, stockInfo: null),
    Product(barcodeNo: '869000500002', productName: 'Laundry Detergent 2kg', category: 'Cleaning', unitPrice: 140.00, taxRate: 20, price: 168.00, stockInfo: 14),
    Product(barcodeNo: '869000500003', productName: 'Fabric Softener 1L', category: 'Cleaning', unitPrice: 75.00, taxRate: 20, price: 90.00, stockInfo: 18),
    Product(barcodeNo: '869000500004', productName: 'Surface Cleaner 1L', category: 'Cleaning', unitPrice: 55.00, taxRate: 20, price: 66.00, stockInfo: 22),
    Product(barcodeNo: '869000500005', productName: 'Glass Cleaner 750ml', category: 'Cleaning', unitPrice: 48.00, taxRate: 20, price: 57.60, stockInfo: 16),
    Product(barcodeNo: '869000500006', productName: 'Bleach 1L', category: 'Cleaning', unitPrice: 36.00, taxRate: 20, price: 43.20, stockInfo: 25),
    Product(barcodeNo: '869000500007', productName: 'Paper Towels (4 Rolls)', category: 'Cleaning', unitPrice: 62.00, taxRate: 20, price: 74.40, stockInfo: 20),
    Product(barcodeNo: '869000500008', productName: 'Toilet Paper (12 Rolls)', category: 'Cleaning', unitPrice: 115.00, taxRate: 20, price: 138.00, stockInfo: 12),
    Product(barcodeNo: '869000500009', productName: 'Trash Bags (20 Pack)', category: 'Cleaning', unitPrice: 32.00, taxRate: 20, price: 38.40, stockInfo: 30),
    Product(barcodeNo: '869000500010', productName: 'Kitchen Sponges (3 Pack)', category: 'Cleaning', unitPrice: 24.00, taxRate: 20, price: 28.80, stockInfo: 27),
    Product(barcodeNo: '869000500011', productName: 'Dishwasher Tablets (30 Pack)', category: 'Cleaning', unitPrice: 160.00, taxRate: 20, price: 192.00, stockInfo: 9),
    Product(barcodeNo: '869000500012', productName: 'Liquid Hand Soap 500ml', category: 'Cleaning', unitPrice: 45.00, taxRate: 20, price: 54.00, stockInfo: 19),
    Product(barcodeNo: '869000500013', productName: 'Bathroom Cleaner 750ml', category: 'Cleaning', unitPrice: 58.00, taxRate: 20, price: 69.60, stockInfo: 5),

    // Butcher (13)
    Product(barcodeNo: '869000600001', productName: 'Ground Beef 500g', category: 'Butcher', unitPrice: 240.00, taxRate: 1, price: 242.40, stockInfo: 10),
    Product(barcodeNo: '869000600002', productName: 'Beef Cubes 500g', category: 'Butcher', unitPrice: 265.00, taxRate: 1, price: 267.65, stockInfo: 8),
    Product(barcodeNo: '869000600003', productName: 'Beef Steak 400g', category: 'Butcher', unitPrice: 310.00, taxRate: 1, price: 313.10, stockInfo: 6),
    Product(barcodeNo: '869000600004', productName: 'Chicken Breast 500g', category: 'Butcher', unitPrice: 115.00, taxRate: 1, price: 116.15, stockInfo: 18),
    Product(barcodeNo: '869000600005', productName: 'Chicken Thighs 1kg', category: 'Butcher', unitPrice: 135.00, taxRate: 1, price: 136.35, stockInfo: 14),
    Product(barcodeNo: '869000600006', productName: 'Chicken Wings 1kg', category: 'Butcher', unitPrice: 145.00, taxRate: 1, price: 146.45, stockInfo: 12),
    Product(barcodeNo: '869000600007', productName: 'Whole Chicken 1.5kg', category: 'Butcher', unitPrice: 165.00, taxRate: 1, price: 166.65, stockInfo: 7),
    Product(barcodeNo: '869000600008', productName: 'Lamb Chops 500g', category: 'Butcher', unitPrice: 340.00, taxRate: 1, price: 343.40, stockInfo: 5),
    Product(barcodeNo: '869000600009', productName: 'Ground Lamb 500g', category: 'Butcher', unitPrice: 270.00, taxRate: 1, price: 272.70, stockInfo: 9),
    Product(barcodeNo: '869000600010', productName: 'Beef Sausage 300g', category: 'Butcher', unitPrice: 155.00, taxRate: 10, price: 170.50, stockInfo: 11),
    Product(barcodeNo: '869000600011', productName: 'Turkey Slices 200g', category: 'Butcher', unitPrice: 88.00, taxRate: 10, price: 96.80, stockInfo: 13),
    Product(barcodeNo: '869000600012', productName: 'Beef Burger Patties (4 Pack)', category: 'Butcher', unitPrice: 195.00, taxRate: 1, price: 196.95, stockInfo: 8),
    Product(barcodeNo: '869000600013', productName: 'Meatballs 400g', category: 'Butcher', unitPrice: 185.00, taxRate: 1, price: 186.85, stockInfo: null),

    // Produce (13)
    Product(barcodeNo: '869000700001', productName: 'Red Apples 1kg', category: 'Produce', unitPrice: 45.00, taxRate: 1, price: 45.45, stockInfo: 18),
    Product(barcodeNo: '869000700002', productName: 'Green Apples 1kg', category: 'Produce', unitPrice: 46.00, taxRate: 1, price: 46.46, stockInfo: 15),
    Product(barcodeNo: '869000700003', productName: 'Bananas 1kg', category: 'Produce', unitPrice: 68.00, taxRate: 1, price: 68.68, stockInfo: 22),
    Product(barcodeNo: '869000700004', productName: 'Oranges 1kg', category: 'Produce', unitPrice: 42.00, taxRate: 1, price: 42.42, stockInfo: 24),
    Product(barcodeNo: '869000700005', productName: 'Lemons 500g', category: 'Produce', unitPrice: 28.00, taxRate: 1, price: 28.28, stockInfo: 20),
    Product(barcodeNo: '869000700006', productName: 'Tomatoes 1kg', category: 'Produce', unitPrice: 38.00, taxRate: 1, price: 38.38, stockInfo: 26),
    Product(barcodeNo: '869000700007', productName: 'Cucumbers 1kg', category: 'Produce', unitPrice: 34.00, taxRate: 1, price: 34.34, stockInfo: 21),
    Product(barcodeNo: '869000700008', productName: 'Potatoes 2kg', category: 'Produce', unitPrice: 48.00, taxRate: 1, price: 48.48, stockInfo: 30),
    Product(barcodeNo: '869000700009', productName: 'Yellow Onions 1kg', category: 'Produce', unitPrice: 22.00, taxRate: 1, price: 22.22, stockInfo: 35),
    Product(barcodeNo: '869000700010', productName: 'Garlic 250g', category: 'Produce', unitPrice: 35.00, taxRate: 1, price: 35.35, stockInfo: 14),
    Product(barcodeNo: '869000700011', productName: 'Carrots 1kg', category: 'Produce', unitPrice: 26.00, taxRate: 1, price: 26.26, stockInfo: 19),
    Product(barcodeNo: '869000700012', productName: 'Bell Peppers 500g', category: 'Produce', unitPrice: 36.00, taxRate: 1, price: 36.36, stockInfo: 12),
    Product(barcodeNo: '869000700013', productName: 'Fresh Spinach 500g', category: 'Produce', unitPrice: 32.00, taxRate: 1, price: 32.32, stockInfo: 4),

    // Snacks (13)
    Product(barcodeNo: '869000800001', productName: 'Salted Potato Chips 150g', category: 'Snacks', unitPrice: 36.00, taxRate: 10, price: 39.60, stockInfo: 24),
    Product(barcodeNo: '869000800002', productName: 'Corn Chips 150g', category: 'Snacks', unitPrice: 34.00, taxRate: 10, price: 37.40, stockInfo: 20),
    Product(barcodeNo: '869000800003', productName: 'Salted Peanuts 200g', category: 'Snacks', unitPrice: 44.00, taxRate: 10, price: 48.40, stockInfo: 18),
    Product(barcodeNo: '869000800004', productName: 'Roasted Almonds 150g', category: 'Snacks', unitPrice: 85.00, taxRate: 10, price: 93.50, stockInfo: 10),
    Product(barcodeNo: '869000800005', productName: 'Sunflower Seeds 200g', category: 'Snacks', unitPrice: 28.00, taxRate: 10, price: 30.80, stockInfo: 25),
    Product(barcodeNo: '869000800006', productName: 'Milk Chocolate Bar 80g', category: 'Snacks', unitPrice: 35.00, taxRate: 10, price: 38.50, stockInfo: 22),
    Product(barcodeNo: '869000800007', productName: 'Dark Chocolate Bar 80g', category: 'Snacks', unitPrice: 38.00, taxRate: 10, price: 41.80, stockInfo: 15),
    Product(barcodeNo: '869000800008', productName: 'Butter Biscuits 200g', category: 'Snacks', unitPrice: 26.00, taxRate: 10, price: 28.60, stockInfo: 28),
    Product(barcodeNo: '869000800009', productName: 'Chocolate Cookies 150g', category: 'Snacks', unitPrice: 34.00, taxRate: 10, price: 37.40, stockInfo: 19),
    Product(barcodeNo: '869000800010', productName: 'Hazelnut Wafer Bar 50g', category: 'Snacks', unitPrice: 14.00, taxRate: 10, price: 15.40, stockInfo: 40),
    Product(barcodeNo: '869000800011', productName: 'Pretzel Sticks 100g', category: 'Snacks', unitPrice: 18.00, taxRate: 10, price: 19.80, stockInfo: 30),
    Product(barcodeNo: '869000800012', productName: 'Mixed Dried Fruit 200g', category: 'Snacks', unitPrice: 62.00, taxRate: 10, price: 68.20, stockInfo: 11),
    Product(barcodeNo: '869000800013', productName: 'Popcorn Kernels 500g', category: 'Snacks', unitPrice: 29.00, taxRate: 1, price: 29.29, stockInfo: 16),
  ];

  /// Returns the open database instance, initializing it if needed.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
      return openDatabase(
        _dbFileName,
        version: 1,
        onCreate: _onCreate,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbFileName);

    return openDatabase(
      fullPath,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableName (
        BarcodeNo TEXT PRIMARY KEY,
        ProductName TEXT NOT NULL,
        Category TEXT NOT NULL,
        UnitPrice REAL NOT NULL,
        TaxRate INTEGER NOT NULL,
        Price REAL NOT NULL,
        StockInfo INTEGER
      )
    ''');

    final batch = db.batch();
    for (final product in initialMockProducts) {
      batch.insert(tableName, product.toMap());
    }
    await batch.commit(noResult: true);
  }

  /// Fetches all products ordered by product name.
  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final rows = await db.query(tableName, orderBy: 'ProductName ASC');
    return rows.map(Product.fromMap).toList();
  }

  /// Queries a single product by its exact [barcodeNo].
  Future<Product?> getProductByBarcode(String barcodeNo) async {
    final db = await database;
    final rows = await db.query(
      tableName,
      where: 'BarcodeNo = ?',
      whereArgs: [barcodeNo],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Product.fromMap(rows.first);
  }

  /// Inserts a new product; throws if [Product.barcodeNo] already exists.
  Future<void> insertProduct(Product product) async {
    final db = await database;
    await db.insert(
      tableName,
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Updates an existing product matched by [Product.barcodeNo].
  Future<int> updateProduct(Product product) async {
    final db = await database;
    return db.update(
      tableName,
      product.toMap(),
      where: 'BarcodeNo = ?',
      whereArgs: [product.barcodeNo],
    );
  }

  /// Deletes a product by [barcodeNo].
  Future<int> deleteProduct(String barcodeNo) async {
    final db = await database;
    return db.delete(
      tableName,
      where: 'BarcodeNo = ?',
      whereArgs: [barcodeNo],
    );
  }

  /// Resolves the platform-specific database path or name.
  Future<String> _resolveDbPath() async {
    if (kIsWeb) {
      return _dbFileName;
    }
    final dbPath = await getDatabasesPath();
    return p.join(dbPath, _dbFileName);
  }

  /// Exports the raw SQLite `.db` file bytes.
  Future<Uint8List> exportDatabaseBytes() async {
    await database;
    await close();
    final path = await _resolveDbPath();
    return db_bytes.readDbBytes(path);
  }

  /// Validates and imports a `.db` file, replacing the current database.
  /// Restores the previous database if the imported file lacks `ProductTable`.
  Future<void> importDatabaseBytes(Uint8List bytes) async {
    const sqliteHeader = 'SQLite format 3\x00';
    if (bytes.length < 16 ||
        utf8.decode(bytes.sublist(0, 16), allowMalformed: true) != sqliteHeader) {
      throw const FormatException('Selected file is not a valid SQLite database.');
    }

    final backup = await exportDatabaseBytes();
    final path = await _resolveDbPath();

    try {
      await db_bytes.writeDbBytes(path, bytes);
      final db = await database;
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name=?",
        [tableName],
      );
      if (tables.isEmpty) {
        throw FormatException('Database does not contain "$tableName".');
      }
      // Verify columns match by running a lightweight query.
      await db.query(tableName, limit: 1);
    } catch (e) {
      await close();
      await db_bytes.writeDbBytes(path, backup);
      rethrow;
    }
  }

  /// Replaces all rows in `ProductTable` with [initialMockProducts].
  Future<void> resetToMockData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableName);
      for (final product in initialMockProducts) {
        await txn.insert(tableName, product.toMap());
      }
    });
  }

  /// Closes the database connection.
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
