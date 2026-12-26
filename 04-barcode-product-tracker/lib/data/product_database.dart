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
    Product(
      barcodeNo: '869000100001',
      productName: 'Whole Milk 1L',
      category: 'Dairy',
      unitPrice: 32.00,
      taxRate: 10,
      price: 35.20,
      stockInfo: 24,
    ),
    Product(
      barcodeNo: '869000100002',
      productName: 'Arabica Ground Coffee 250g',
      category: 'Beverages',
      unitPrice: 145.00,
      taxRate: 10,
      price: 159.50,
      stockInfo: 12,
    ),
    Product(
      barcodeNo: '869000100003',
      productName: 'Sourdough Bread 500g',
      category: 'Bakery',
      unitPrice: 40.00,
      taxRate: 1,
      price: 40.40,
      stockInfo: 8,
    ),
    Product(
      barcodeNo: '869000100004',
      productName: 'Extra Virgin Olive Oil 1L',
      category: 'Pantry',
      unitPrice: 280.00,
      taxRate: 10,
      price: 308.00,
      stockInfo: 5,
    ),
    Product(
      barcodeNo: '869000100005',
      productName: 'Dishwashing Liquid 750ml',
      category: 'Cleaning',
      unitPrice: 65.00,
      taxRate: 20,
      price: 78.00,
      stockInfo: null,
    ),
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
