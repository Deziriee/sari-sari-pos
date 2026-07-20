import 'package:flutter/material.dart';
import '../helpers/formatter.dart';
import '../models/product.dart';

const Map<String, Color> _categoryColors = {
  'drinks': Colors.blue,
  'beverages': Colors.blue,
  'snacks': Colors.orange,
  'chips': Colors.orange,
  'canned': Colors.red,
  'canned goods': Colors.red,
  'noodles': Colors.amber,
  'instant': Colors.amber,
  'coffee': Colors.brown,
  'sachet': Colors.brown,
  'hygiene': Colors.purple,
  'soap': Colors.purple,
  'rice': Colors.teal,
  'bread': Colors.pink,
  'dairy': Colors.cyan,
  'condiments': Colors.green,
};

Color _getCategoryColor(String? category) {
  if (category == null) return Colors.grey;
  final key = category.toLowerCase();
  return _categoryColors[key] ?? Colors.grey.shade600;
}

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final int cartQuantity;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.cartQuantity = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = _getCategoryColor(product.category);
    final isLowStock = product.stockQtyPcs <= 5;
    final hasWholesale = product.wholesalePrice != null;

    return Card(
      elevation: cartQuantity > 0 ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: cartQuantity > 0
            ? BorderSide(color: theme.colorScheme.primary, width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                decoration: BoxDecoration(
                  color: color.withAlpha(30),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLowStock)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: Colors.red.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'LOW',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: Colors.red.shade700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      formatPeso(product.retailPrice),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    if (hasWholesale)
                      Text(
                        '${formatPeso(product.wholesalePrice!)} each (pack of ${product.wholesaleQtyEquivalent})',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Container(
                color: theme.colorScheme.surfaceContainerHighest,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 13, color: Colors.grey.shade600),
                        const SizedBox(width: 4),
                        Text(
                          '${product.stockQtyPcs} pcs',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isLowStock ? Colors.red.shade700 : Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                    if (product.category != null && product.category!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.category!,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (cartQuantity > 0)
              Container(
                color: theme.colorScheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  'x$cartQuantity in cart',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: theme.colorScheme.onPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
