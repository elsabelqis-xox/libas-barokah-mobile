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
    this.imagePath = '',
    this.originalPrice,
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
  final String imagePath;
  final double? originalPrice;

  // Showcase convenience getters (aligned with single source of truth)
  String get name => colorPattern;
  double get price => sellingPrice;
  double get hpp => purchasePrice;
  int get stock => stockQuantity;
  String? get size => sizeNumber.trim().isEmpty ? null : sizeNumber.trim();

  bool get isSoldOut => stockQuantity == 0;
  bool get isCritical => stockQuantity > 0 && stockQuantity <= 2;
  bool get isReady => stockQuantity >= 3;

  ProductVariant copyWith({
    String? id,
    String? sku,
    String? gradeLevel,
    String? fabricMaterial,
    String? colorPattern,
    String? sizeNumber,
    int? stockQuantity,
    double? purchasePrice,
    double? sellingPrice,
    String? imagePath,
    double? originalPrice,
  }) {
    return ProductVariant(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      gradeLevel: gradeLevel ?? this.gradeLevel,
      fabricMaterial: fabricMaterial ?? this.fabricMaterial,
      colorPattern: colorPattern ?? this.colorPattern,
      sizeNumber: sizeNumber ?? this.sizeNumber,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      imagePath: imagePath ?? this.imagePath,
      originalPrice: originalPrice ?? this.originalPrice,
    );
  }

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: (json['id'] as String?) ?? json['sku']?.toString() ?? 'variant_id',
      sku: (json['sku'] as String?) ?? 'SKU',
      gradeLevel: (json['gradeLevel'] as String?) ?? 'standard',
      fabricMaterial: (json['fabricMaterial'] as String?) ?? 'rayon',
      colorPattern:
          (json['colorPattern'] as String?) ??
          (json['name'] as String?) ??
          'Solid',
      sizeNumber:
          (json['sizeNumber'] as String?) ?? (json['size'] as String?) ?? '',
      stockQuantity:
          (json['stockQuantity'] as num?)?.toInt() ??
          (json['stock'] as num?)?.toInt() ??
          0,
      purchasePrice:
          (json['purchasePrice'] as num?)?.toDouble() ??
          (json['hpp'] as num?)?.toDouble() ??
          0,
      sellingPrice:
          (json['sellingPrice'] as num?)?.toDouble() ??
          (json['price'] as num?)?.toDouble() ??
          0,
      imagePath: (json['imagePath'] as String?) ?? '',
      originalPrice: (json['originalPrice'] as num?)?.toDouble(),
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
      'imagePath': imagePath,
      if (originalPrice != null) 'originalPrice': originalPrice,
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
    this.productType = '',
    this.materialLabel = '',
    this.galleryImages = const [],
    this.availableSizes = const [],
  });

  final int id;
  final String name;
  final String brand;
  final int categoryId;
  final String description;
  final String thumbnailUrl;
  final List<ProductVariant> variants;
  final String productType;
  final String materialLabel;
  final List<String> galleryImages;
  final List<String> availableSizes;

  ProductVariant? get primaryVariant =>
      variants.isNotEmpty ? variants.first : null;

  int get totalStock =>
      variants.fold<int>(0, (sum, variant) => sum + variant.stockQuantity);

  bool get isPeciRotan =>
      categoryId == 2 ||
      name.toLowerCase().contains('peci') ||
      brand.toLowerCase().contains('peci');

  String get coverImagePath {
    if (galleryImages.isNotEmpty && galleryImages.first.isNotEmpty) {
      return galleryImages.first;
    }
    if (thumbnailUrl.isNotEmpty) {
      return thumbnailUrl;
    }
    if (variants.isNotEmpty && variants.first.imagePath.isNotEmpty) {
      return variants.first.imagePath;
    }
    return '';
  }

  double get minPrice {
    if (variants.isEmpty) return 0;
    return variants
        .map((v) => v.sellingPrice)
        .reduce((a, b) => a < b ? a : b);
  }

  double? get minOriginalPrice {
    final prices =
        variants
            .map((v) => v.originalPrice)
            .whereType<double>()
            .where((p) => p > 0)
            .toList();
    if (prices.isEmpty) return null;
    return prices.reduce((a, b) => a < b ? a : b);
  }

  Product copyWith({
    int? id,
    String? name,
    String? brand,
    int? categoryId,
    String? description,
    String? thumbnailUrl,
    List<ProductVariant>? variants,
    String? productType,
    String? materialLabel,
    List<String>? galleryImages,
    List<String>? availableSizes,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      categoryId: categoryId ?? this.categoryId,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      variants: variants ?? this.variants,
      productType: productType ?? this.productType,
      materialLabel: materialLabel ?? this.materialLabel,
      galleryImages: galleryImages ?? this.galleryImages,
      availableSizes: availableSizes ?? this.availableSizes,
    );
  }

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
      productType: (json['productType'] as String?) ?? '',
      materialLabel: (json['materialLabel'] as String?) ?? '',
      galleryImages:
          (json['galleryImages'] as List<dynamic>? ?? <dynamic>[])
              .map((e) => e.toString())
              .toList(),
      availableSizes:
          (json['availableSizes'] as List<dynamic>? ?? <dynamic>[])
              .map((e) => e.toString())
              .toList(),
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
      'productType': productType,
      'materialLabel': materialLabel,
      'galleryImages': galleryImages,
      'availableSizes': availableSizes,
      'variants': variants.map((variant) => variant.toJson()).toList(),
    };
  }
}
