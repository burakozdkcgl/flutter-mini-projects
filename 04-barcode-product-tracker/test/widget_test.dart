import 'package:barcode_product_tracker/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Product model serializes and deserializes with nullable stockInfo', () {
    const productWithStock = Product(
      barcodeNo: '123456',
      productName: 'Test Tea',
      category: 'Beverages',
      unitPrice: 50.0,
      taxRate: 10,
      price: 55.0,
      stockInfo: 15,
    );

    final fromMap = Product.fromMap(productWithStock.toMap());
    expect(fromMap.barcodeNo, '123456');
    expect(fromMap.productName, 'Test Tea');
    expect(fromMap.stockInfo, 15);

    const productWithoutStock = Product(
      barcodeNo: '654321',
      productName: 'Test Soap',
      category: 'Cleaning',
      unitPrice: 20.0,
      taxRate: 20,
      price: 24.0,
    );

    final fromNullMap = Product.fromMap(productWithoutStock.toMap());
    expect(fromNullMap.stockInfo, isNull);
  });
}
