class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.type = CustomerType.reguler,
  });

  final String id;
  final String name;
  final String phone;
  final CustomerType type;

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      type: CustomerType.values.firstWhere(
        (value) => value.apiValue == (json['type'] as String? ?? ''),
        orElse: () => CustomerType.reguler,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'name': name, 'phone': phone, 'type': type.apiValue};
  }
}

enum CustomerType { reguler, santri, reseller }

extension CustomerTypeX on CustomerType {
  String get label {
    switch (this) {
      case CustomerType.reguler:
        return 'Reguler';
      case CustomerType.santri:
        return 'Santri';
      case CustomerType.reseller:
        return 'Reseller';
    }
  }

  String get apiValue {
    switch (this) {
      case CustomerType.reguler:
        return 'reguler';
      case CustomerType.santri:
        return 'santri';
      case CustomerType.reseller:
        return 'reseller';
    }
  }
}
