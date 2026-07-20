import 'package:flutter/material.dart';
import '../helpers/formatter.dart';

class CartItemTile extends StatelessWidget {
  final String productName;
  final int quantity;
  final String unit;
  final double unitPrice;
  final double subtotal;
  final bool canToggleUnit;
  final bool isWholesale;
  final ValueChanged<int> onQuantityChanged;
  final VoidCallback onRemove;
  final VoidCallback? onToggleUnit;

  const CartItemTile({
    super.key,
    required this.productName,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.subtotal,
    required this.onQuantityChanged,
    required this.onRemove,
    this.canToggleUnit = false,
    this.isWholesale = false,
    this.onToggleUnit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      productName,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          formatPeso(unitPrice),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        if (canToggleUnit) ...[
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: onToggleUnit,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: isWholesale ? Colors.orange.shade100 : Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isWholesale ? Colors.orange.shade300 : Colors.blue.shade300,
                                ),
                              ),
                              child: Text(
                                isWholesale ? 'Pakyaw' : 'Tingi',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isWholesale ? Colors.orange.shade800 : Colors.blue.shade800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: quantity > 1 ? () => onQuantityChanged(quantity - 1) : null,
                    icon: const Icon(Icons.remove_circle_outline, size: 22),
                    constraints: const BoxConstraints(minWidth: 32),
                  ),
                  Text(
                    '$quantity',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => onQuantityChanged(quantity + 1),
                    icon: const Icon(Icons.add_circle_outline, size: 22),
                    constraints: const BoxConstraints(minWidth: 32),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              Text(
                formatPeso(subtotal),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              IconButton(
                onPressed: onRemove,
                icon: Icon(Icons.close, size: 18, color: Colors.red.shade400),
                constraints: const BoxConstraints(minWidth: 32),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
