class Product {
  final int? id;
  final String name;
  final String? category;
  final double retailPrice;
  final double? wholesalePrice;
  final int? wholesaleQtyEquivalent;
  final int stockQtyPcs;
  final double costPricePerPc;
  final bool isActive;

  Product({
    this.id,
    required this.name,
    this.category,
    required this.retailPrice,
    this.wholesalePrice,
    this.wholesaleQtyEquivalent,
    required this.stockQtyPcs,
    required this.costPricePerPc,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'retail_price': retailPrice,
      'wholesale_price': wholesalePrice,
      'wholesale_qty_equivalent': wholesaleQtyEquivalent,
      'stock_qty_pcs': stockQtyPcs,
      'cost_price_per_pc': costPricePerPc,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      name: map['name'] as String,
      category: map['category'] as String?,
      retailPrice: (map['retail_price'] as num).toDouble(),
      wholesalePrice: (map['wholesale_price'] as num?)?.toDouble(),
      wholesaleQtyEquivalent: map['wholesale_qty_equivalent'] as int?,
      stockQtyPcs: map['stock_qty_pcs'] as int,
      costPricePerPc: (map['cost_price_per_pc'] as num).toDouble(),
      isActive: (map['is_active'] as int) == 1,
    );
  }

  Product copyWith({
    int? id,
    String? name,
    String? category,
    double? retailPrice,
    double? wholesalePrice,
    int? wholesaleQtyEquivalent,
    int? stockQtyPcs,
    double? costPricePerPc,
    bool? isActive,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      retailPrice: retailPrice ?? this.retailPrice,
      wholesalePrice: wholesalePrice ?? this.wholesalePrice,
      wholesaleQtyEquivalent: wholesaleQtyEquivalent ?? this.wholesaleQtyEquivalent,
      stockQtyPcs: stockQtyPcs ?? this.stockQtyPcs,
      costPricePerPc: costPricePerPc ?? this.costPricePerPc,
      isActive: isActive ?? this.isActive,
    );
  }
}
