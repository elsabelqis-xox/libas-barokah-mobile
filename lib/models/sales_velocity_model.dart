class SalesVelocityModel {
  const SalesVelocityModel({
    required this.productName,
    required this.stockOnHand,
    required this.unitsSoldPerWeek,
    required this.leadTimeDays,
    required this.category,
  });

  final String productName;
  final int stockOnHand;
  final double unitsSoldPerWeek;
  final int leadTimeDays;
  final String category;

  double get velocity => unitsSoldPerWeek;

  double get runwayDays {
    if (stockOnHand <= 0) return 0;
    if (velocity <= 0) return double.infinity;
    return stockOnHand / (velocity / 7);
  }

  String get status {
    if (velocity >= 10) {
      return 'Fast-Moving';
    }
    if (velocity >= 3) {
      return 'Stable';
    }
    return 'Slow-Moving';
  }

  bool get earlyRamadanWarning =>
      runwayDays <= 21 && leadTimeDays >= 14 && leadTimeDays <= 28;

  Map<String, dynamic> toJson() {
    return {
      'productName': productName,
      'stockOnHand': stockOnHand,
      'unitsSoldPerWeek': unitsSoldPerWeek,
      'leadTimeDays': leadTimeDays,
      'category': category,
    };
  }

  factory SalesVelocityModel.fromJson(Map<String, dynamic> json) {
    return SalesVelocityModel(
      productName: (json['productName'] as String?) ?? '',
      stockOnHand: (json['stockOnHand'] as num?)?.toInt() ?? 0,
      unitsSoldPerWeek: (json['unitsSoldPerWeek'] as num?)?.toDouble() ?? 0,
      leadTimeDays: (json['leadTimeDays'] as num?)?.toInt() ?? 0,
      category: (json['category'] as String?) ?? 'General',
    );
  }
}
