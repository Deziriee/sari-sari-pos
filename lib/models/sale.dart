class Sale {
  final int? id;
  final String saleDate;
  final double totalAmount;
  final String paymentMethod;
  final int? customerId;

  Sale({
    this.id,
    required this.saleDate,
    required this.totalAmount,
    required this.paymentMethod,
    this.customerId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sale_date': saleDate,
      'total_amount': totalAmount,
      'payment_method': paymentMethod,
      'customer_id': customerId,
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      saleDate: map['sale_date'] as String,
      totalAmount: (map['total_amount'] as num).toDouble(),
      paymentMethod: map['payment_method'] as String,
      customerId: map['customer_id'] as int?,
    );
  }
}
