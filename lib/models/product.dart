enum ProductGrade { standard, premium, superPremium }

enum ProductFabric { rayon, mesres, semiSutra, fullSutraBasah }

enum UserRole { cashier, owner }

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.cashier:
        return 'Kasir';
      case UserRole.owner:
        return 'Owner';
    }
  }
}

extension ProductGradeX on ProductGrade {
  String get label {
    switch (this) {
      case ProductGrade.standard:
        return 'Standard';
      case ProductGrade.premium:
        return 'Premium';
      case ProductGrade.superPremium:
        return 'Super Premium';
    }
  }

  String get apiValue {
    switch (this) {
      case ProductGrade.standard:
        return 'standard';
      case ProductGrade.premium:
        return 'premium';
      case ProductGrade.superPremium:
        return 'super_premium';
    }
  }
}

extension ProductFabricX on ProductFabric {
  String get label {
    switch (this) {
      case ProductFabric.rayon:
        return 'Rayon';
      case ProductFabric.mesres:
        return 'Mesres';
      case ProductFabric.semiSutra:
        return 'Semi Sutra';
      case ProductFabric.fullSutraBasah:
        return 'Full Sutra';
    }
  }

  String get apiValue {
    switch (this) {
      case ProductFabric.rayon:
        return 'rayon';
      case ProductFabric.mesres:
        return 'mesres';
      case ProductFabric.semiSutra:
        return 'semi_sutra';
      case ProductFabric.fullSutraBasah:
        return 'full_sutra_basah';
    }
  }
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.sku,
    required this.gradeLevel,
    required this.fabricMaterial,
    required this.colorPattern,
    required this.sizeNumber,
    required this.stockQuantity,
    required this.purchasePrice,
    required this.sellingPrice,
  });

  final String id;
  final String sku;
  final String gradeLevel;
  final String fabricMaterial;
  final String colorPattern;
  final String sizeNumber;
  final int stockQuantity;
  final double purchasePrice;
  final double sellingPrice;

  bool get isSoldOut => stockQuantity == 0;
  bool get isCritical => stockQuantity > 0 && stockQuantity <= 2;
  bool get isReady => stockQuantity >= 3;

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: (json['id'] as String?) ?? json['sku']?.toString() ?? 'variant_id',
      sku: (json['sku'] as String?) ?? 'SKU',
      gradeLevel: (json['gradeLevel'] as String?) ?? 'standard',
      fabricMaterial: (json['fabricMaterial'] as String?) ?? 'rayon',
      colorPattern: (json['colorPattern'] as String?) ?? 'Solid',
      sizeNumber: (json['sizeNumber'] as String?) ?? 'L',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      purchasePrice: (json['purchasePrice'] as num?)?.toDouble() ?? 0,
      sellingPrice: (json['sellingPrice'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sku': sku,
      'gradeLevel': gradeLevel,
      'fabricMaterial': fabricMaterial,
      'colorPattern': colorPattern,
      'sizeNumber': sizeNumber,
      'stockQuantity': stockQuantity,
      'purchasePrice': purchasePrice,
      'sellingPrice': sellingPrice,
    };
  }
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.categoryId,
    required this.description,
    required this.thumbnailUrl,
    required this.variants,
  });

  final int id;
  final String name;
  final String brand;
  final int categoryId;
  final String description;
  final String thumbnailUrl;
  final List<ProductVariant> variants;

  ProductVariant? get primaryVariant =>
      variants.isNotEmpty ? variants.first : null;

  factory Product.fromJson(Map<String, dynamic> json) {
    final list =
        (json['variants'] as List<dynamic>? ?? <dynamic>[])
            .map(
              (item) => ProductVariant.fromJson(item as Map<String, dynamic>),
            )
            .toList();

    return Product(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? '',
      categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
      description: (json['description'] as String?) ?? '',
      thumbnailUrl: (json['thumbnailUrl'] as String?) ?? '',
      variants: list,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'categoryId': categoryId,
      'description': description,
      'thumbnailUrl': thumbnailUrl,
      'variants': variants.map((variant) => variant.toJson()).toList(),
    };
  }
}
