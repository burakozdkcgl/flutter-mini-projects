import 'package:flutter/material.dart';

import '../models/product.dart';
import '../theme/app_theme.dart';
import 'barcode_stripes.dart';
import 'dashed_divider.dart';

/// Supermarket shelf-tag & receipt styled card for a [Product].
class ProductCard extends StatelessWidget {
  final Product product;
  final bool isHighlighted;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onDecrementStock;
  final VoidCallback onIncrementStock;

  const ProductCard({
    super.key,
    required this.product,
    required this.isHighlighted,
    required this.onEdit,
    required this.onDelete,
    required this.onDecrementStock,
    required this.onIncrementStock,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final catColor = AppTheme.categoryColor(product.category);
    final catIcon = AppTheme.categoryIcon(product.category);

    return Card(
      elevation: isHighlighted ? 3 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isHighlighted ? colorScheme.primary : colorScheme.outlineVariant,
          width: isHighlighted ? 2 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(catIcon, size: 14, color: catColor),
                      const SizedBox(width: 5),
                      Text(
                        product.category,
                        style: textTheme.labelSmall?.copyWith(
                          color: catColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (isHighlighted)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.primary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'MATCH',
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.productName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Unit \$${product.unitPrice.toStringAsFixed(2)} • +${product.taxRate}% tax',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: colorScheme.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    '\$${product.price.toStringAsFixed(2)}',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  BarcodeStripes(barcode: product.barcodeNo, height: 18),
                  const SizedBox(height: 3),
                  Text(
                    product.barcodeNo,
                    style: textTheme.labelSmall?.copyWith(
                      fontFamily: 'monospace',
                      letterSpacing: 1.4,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            const DashedDivider(height: 14),
            Row(
              children: [
                _StockTag(stockInfo: product.stockInfo),
                const SizedBox(width: 6),
                _MiniStepButton(
                  icon: Icons.remove,
                  tooltip: 'Decrease stock',
                  onPressed: (product.stockInfo ?? 0) > 0
                      ? onDecrementStock
                      : null,
                ),
                const SizedBox(width: 4),
                _MiniStepButton(
                  icon: Icons.add,
                  tooltip: 'Increase stock',
                  onPressed: onIncrementStock,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit',
                  visualDensity: VisualDensity.compact,
                  onPressed: onEdit,
                  icon: Icon(
                    Icons.edit_outlined,
                    size: 19,
                    color: colorScheme.primary,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline,
                    size: 19,
                    color: colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StockTag extends StatelessWidget {
  final int? stockInfo;

  const _StockTag({required this.stockInfo});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isNull = stockInfo == null;
    final isLow = stockInfo != null && stockInfo! <= 5;

    final bgColor = isLow
        ? colorScheme.errorContainer
        : isNull
            ? colorScheme.surfaceContainerLow
            : colorScheme.secondary.withValues(alpha: 0.14);

    final fgColor = isLow
        ? colorScheme.onErrorContainer
        : isNull
            ? colorScheme.onSurfaceVariant
            : colorScheme.secondary;

    final label = isNull
        ? 'Stock: N/A'
        : isLow
            ? 'Low: $stockInfo'
            : '$stockInfo in stock';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
      ),
    );
  }
}

class _MiniStepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _MiniStepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 26,
      height: 26,
      child: IconButton.outlined(
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          side: BorderSide(color: colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        ),
        icon: Icon(icon, size: 15),
      ),
    );
  }
}
