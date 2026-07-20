class Customer {
  final int? id;
  final String name;
  final String? phone;
  final double currentDebt;

  Customer({
    this.id,
    required this.name,
    this.phone,
    this.currentDebt = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'current_debt': currentDebt,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map) {
    return Customer(
      id: map['id'] as int?,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      currentDebt: (map['current_debt'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Customer copyWith({
    int? id,
    String? name,
    String? phone,
    double? currentDebt,
  }) {
    return Customer(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      currentDebt: currentDebt ?? this.currentDebt,
    );
  }
}
