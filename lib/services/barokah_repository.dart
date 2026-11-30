import '../models/category.dart';
import '../models/product.dart';
import '../models/sales_velocity_model.dart';

class BarokahRepository {
  const BarokahRepository();

  List<Category> get categories => const [
    Category(
      id: 1,
      name: 'Sarung',
      slug: 'sarung',
      description: 'Sarung khas Indonesia dengan variasi premium dan sutra.',
    ),
    Category(
      id: 2,
      name: 'Songkok',
      slug: 'songkok',
      description:
          'Peci rotan premium untuk kebutuhan Ramadhan dan acara formal.',
    ),
    Category(
      id: 3,
      name: 'Batik & Fashion',
      slug: 'batik-fashion',
      description: 'Pakaian muslimah dan busana keluarga.',
    ),
  ];

  List<Product> get products => [
    Product(
      id: 101,
      name: 'Sarung Lamiri Ijo Premium',
      brand: 'Sarung Lamiri',
      categoryId: 1,
      description:
          'Sarung premium warna hijau gelap dengan tekstur halus untuk acara formal.',
      thumbnailUrl:
          'https://images.unsplash.com/photo-1521572267360-ee0c2909d518?auto=format&fit=crop&w=200&q=80',
      variants: [
        const ProductVariant(
          id: 'sarung-lamiri-1',
          sku: 'SL-001',
          gradeLevel: 'premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Hijau Forest',
          sizeNumber: '8',
          stockQuantity: 12,
          purchasePrice: 165000,
          sellingPrice: 295000,
        ),
        const ProductVariant(
          id: 'sarung-lamiri-2',
          sku: 'SL-002',
          gradeLevel: 'premium',
          fabricMaterial: 'semi_sutra',
          colorPattern: 'Maroon Muda',
          sizeNumber: '7',
          stockQuantity: 2,
          purchasePrice: 140000,
          sellingPrice: 245000,
        ),
        const ProductVariant(
          id: 'sarung-lamiri-3',
          sku: 'SL-003',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Cream',
          sizeNumber: '9',
          stockQuantity: 0,
          purchasePrice: 90000,
          sellingPrice: 175000,
        ),
      ],
    ),
    Product(
      id: 102,
      name: 'Sarung BHS Royal Batik',
      brand: 'BHS',
      categoryId: 1,
      description:
          'Sarung batik premium dengan pola klasik yang cocok untuk event keluarga.',
      thumbnailUrl:
          'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?auto=format&fit=crop&w=200&q=80',
      variants: [
        const ProductVariant(
          id: 'bhs-royal-1',
          sku: 'BHS-101',
          gradeLevel: 'standard',
          fabricMaterial: 'mesres',
          colorPattern: 'Navy Batik',
          sizeNumber: '6',
          stockQuantity: 5,
          purchasePrice: 95000,
          sellingPrice: 180000,
        ),
        const ProductVariant(
          id: 'bhs-royal-2',
          sku: 'BHS-102',
          gradeLevel: 'premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Coklat Gold',
          sizeNumber: '8',
          stockQuantity: 1,
          purchasePrice: 155000,
          sellingPrice: 280000,
        ),
      ],
    ),
    Product(
      id: 103,
      name: 'Sarung Kecubung Elegance',
      brand: 'Kecubung',
      categoryId: 1,
      description:
          'Sarung bahan premium dengan motif batik alur yang harmonis dan modern.',
      thumbnailUrl:
          'https://images.unsplash.com/photo-1529139574466-a303027c1d8b?auto=format&fit=crop&w=200&q=80',
      variants: [
        const ProductVariant(
          id: 'kecubung-1',
          sku: 'KEC-1',
          gradeLevel: 'premium',
          fabricMaterial: 'semi_sutra',
          colorPattern: 'Biru Garis',
          sizeNumber: '7',
          stockQuantity: 3,
          purchasePrice: 130000,
          sellingPrice: 230000,
        ),
        const ProductVariant(
          id: 'kecubung-2',
          sku: 'KEC-2',
          gradeLevel: 'premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Merah Delima',
          sizeNumber: '9',
          stockQuantity: 2,
          purchasePrice: 170000,
          sellingPrice: 310000,
        ),
      ],
    ),
    Product(
      id: 104,
      name: 'Peci Rotan Gorontalo Super Premium',
      brand: 'Peci Rotan Gorontalo',
      categoryId: 2,
      description:
          'Peci dari rotan Gorontalo dengan kualitas premium untuk kebutuhan Ramadan.',
      thumbnailUrl:
          'https://images.unsplash.com/photo-1507679799987-c73779587ccf?auto=format&fit=crop&w=200&q=80',
      variants: [
        const ProductVariant(
          id: 'peci-super-7',
          sku: 'PRG-SP-7',
          gradeLevel: 'super_premium',
          fabricMaterial: 'rayon',
          colorPattern: 'Natural Rotan',
          sizeNumber: '7',
          stockQuantity: 6,
          purchasePrice: 85000,
          sellingPrice: 180000,
        ),
        const ProductVariant(
          id: 'peci-super-8',
          sku: 'PRG-SP-8',
          gradeLevel: 'super_premium',
          fabricMaterial: 'rayon',
          colorPattern: 'Natural Rotan',
          sizeNumber: '8',
          stockQuantity: 6,
          purchasePrice: 86000,
          sellingPrice: 185000,
        ),
        const ProductVariant(
          id: 'peci-super-5',
          sku: 'PRG-SP-5',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'Coklat Muda',
          sizeNumber: '5',
          stockQuantity: 1,
          purchasePrice: 70000,
          sellingPrice: 150000,
        ),
        const ProductVariant(
          id: 'peci-super-10',
          sku: 'PRG-SP-10',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'Hitam',
          sizeNumber: '10',
          stockQuantity: 0,
          purchasePrice: 72000,
          sellingPrice: 155000,
        ),
      ],
    ),
  ];

  List<Product> searchProducts(String query, {String fabricFilter = 'Semua'}) {
    final normalizedQuery = query.trim().toLowerCase();
    final items =
        products.where((product) {
          final matchesQuery =
              normalizedQuery.isEmpty ||
              product.name.toLowerCase().contains(normalizedQuery) ||
              product.brand.toLowerCase().contains(normalizedQuery);
          final matchesFabric =
              fabricFilter == 'Semua' ||
              product.variants.any(
                (variant) =>
                    _normalizeFabric(variant.fabricMaterial) ==
                    _normalizeFabric(fabricFilter),
              );
          return matchesQuery && matchesFabric;
        }).toList();

    return items;
  }

  List<SalesVelocityModel> get velocityMetrics => const [
    SalesVelocityModel(
      productName: 'Peci Rotan Super No. 7',
      stockOnHand: 6,
      unitsSoldPerWeek: 22,
      leadTimeDays: 21,
      category: 'Songkok',
    ),
    SalesVelocityModel(
      productName: 'Sarung Lamiri Full Sutra',
      stockOnHand: 12,
      unitsSoldPerWeek: 14,
      leadTimeDays: 18,
      category: 'Sarung',
    ),
    SalesVelocityModel(
      productName: 'Sarung Kecubung Semi Sutra',
      stockOnHand: 18,
      unitsSoldPerWeek: 7,
      leadTimeDays: 14,
      category: 'Sarung',
    ),
    SalesVelocityModel(
      productName: 'BHS Mesres Batik',
      stockOnHand: 21,
      unitsSoldPerWeek: 2,
      leadTimeDays: 30,
      category: 'Fashion',
    ),
  ];

  List<Map<String, dynamic>> get demoCart => [
    {
      'name': 'Peci Rotan Super No. 7',
      'variant': const ProductVariant(
        id: 'peci-super-7',
        sku: 'PRG-SP-7',
        gradeLevel: 'super_premium',
        fabricMaterial: 'rayon',
        colorPattern: 'Natural Rotan',
        sizeNumber: '7',
        stockQuantity: 6,
        purchasePrice: 85000,
        sellingPrice: 180000,
      ),
      'quantity': 1,
    },
    {
      'name': 'Sarung Lamiri Full Sutra',
      'variant': const ProductVariant(
        id: 'sarung-lamiri-1',
        sku: 'SL-001',
        gradeLevel: 'premium',
        fabricMaterial: 'full_sutra_basah',
        colorPattern: 'Hijau Forest',
        sizeNumber: '8',
        stockQuantity: 12,
        purchasePrice: 165000,
        sellingPrice: 295000,
      ),
      'quantity': 2,
    },
  ];

  static String _normalizeFabric(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized == 'full sutra' ||
        normalized == 'full_sutra' ||
        normalized == 'full_sutra_basah') {
      return 'full_sutra_basah';
    }
    if (normalized == 'semi sutra' || normalized == 'semi_sutra') {
      return 'semi_sutra';
    }
    if (normalized == 'mesres') {
      return 'mesres';
    }
    if (normalized == 'rayon') {
      return 'rayon';
    }
    return normalized;
  }
}
