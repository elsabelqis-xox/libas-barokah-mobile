import '../models/category.dart';
import '../models/product.dart';
import '../models/sales_velocity_model.dart';

class BarokahRepository {
  const BarokahRepository();

  static const List<String> peciSizes = [
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    '11',
    '12',
  ];

  List<Category> get categories => const [
    Category(
      id: 1,
      name: 'Sarung',
      slug: 'sarung',
      description: 'Sarung khas Indonesia dengan variasi rayon, mesres & sutra.',
    ),
    Category(
      id: 2,
      name: 'Peci Rotan',
      slug: 'peci-rotan',
      description: 'Peci rotan asli Gorontalo Standar, Premium & Super Premium.',
    ),
    Category(
      id: 3,
      name: 'Batik & Fashion',
      slug: 'batik-fashion',
      description: 'Pakaian muslim dan busana keluarga.',
    ),
  ];

  List<Product> get products => const [
    // 1. Sarung Lamiri MST Rayon (7 warna)
    Product(
      id: 201,
      name: 'Sarung Lamiri MST Rayon',
      brand: 'Lamiri',
      categoryId: 1,
      productType: 'MST',
      materialLabel: 'Rayon',
      description:
          'Sarung Lamiri tipe MST berbahan Rayon adem, halus, dan nyaman untuk ibadah harian maupun hadiah.',
      thumbnailUrl: 'assets/images/products/lamiri_rayon/olive.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/lamiri_rayon/olive.jpeg.jpeg',
        'assets/images/products/lamiri_rayon/maron.jpeg.jpeg',
        'assets/images/products/lamiri_rayon/pink.jpeg.jpeg',
        'assets/images/products/lamiri_rayon/hijau_army.jpeg.jpeg',
        'assets/images/products/lamiri_rayon/cokelat.jpeg.jpeg',
        'assets/images/products/lamiri_rayon/orange.jpeg.jpeg',
        'assets/images/products/lamiri_rayon/hijau_tua.jpeg.jpeg',
      ],
      variants: [
        ProductVariant(
          id: 'lm-mst-rayon-olive',
          sku: 'LM-RYN-OLV',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Olive',
          sizeNumber: 'Dewasa',
          stockQuantity: 6,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/olive.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-mst-rayon-maron',
          sku: 'LM-RYN-MRN',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Maron',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/maron.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-mst-rayon-pink',
          sku: 'LM-RYN-PNK',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Pink',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/pink.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-mst-rayon-army',
          sku: 'LM-RYN-ARM',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Hijau Army',
          sizeNumber: 'Dewasa',
          stockQuantity: 8,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/hijau_army.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-mst-rayon-cokelat',
          sku: 'LM-RYN-CKL',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Cokelat',
          sizeNumber: 'Dewasa',
          stockQuantity: 7,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/cokelat.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-mst-rayon-orange',
          sku: 'LM-RYN-ORG',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Orange',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/orange.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-mst-rayon-hijau-tua',
          sku: 'LM-RYN-HJT',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Hijau Tua',
          sizeNumber: 'Dewasa',
          stockQuantity: 9,
          purchasePrice: 75000,
          sellingPrice: 120000,
          originalPrice: 155000,
          imagePath: 'assets/images/products/lamiri_rayon/hijau_tua.jpeg.jpeg',
        ),
      ],
    ),

    // 2. Sarung Lamiri SKT Mesres (No. 1 - No. 9)
    Product(
      id: 202,
      name: 'Sarung Lamiri SKT Mesres',
      brand: 'Lamiri',
      categoryId: 1,
      productType: 'SKT',
      materialLabel: 'Mesres',
      description:
          'Sarung Lamiri SKT bahan Mesres tenun rapi dengan motif klasik elegan. Tersedia 9 pilihan motif.',
      thumbnailUrl: 'assets/images/products/lamiri_skt_mesres/1.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/lamiri_skt_mesres/1.jpeg.jpeg',
        'assets/images/products/lamiri_skt_mesres/2.jpeg.jpeg',
        'assets/images/products/lamiri_skt_mesres/3.jpeg.jpeg',
      ],
      variants: [
        ProductVariant(
          id: 'lm-skt-1',
          sku: 'LM-SKT-01',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 1',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/1.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-2',
          sku: 'LM-SKT-02',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 2',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/2.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-3',
          sku: 'LM-SKT-03',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 3',
          sizeNumber: 'Dewasa',
          stockQuantity: 6,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/3.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-4',
          sku: 'LM-SKT-04',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 4',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/4.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-5',
          sku: 'LM-SKT-05',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 5',
          sizeNumber: 'Dewasa',
          stockQuantity: 7,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/5.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-6',
          sku: 'LM-SKT-06',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 6',
          sizeNumber: 'Dewasa',
          stockQuantity: 2,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/6.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-7',
          sku: 'LM-SKT-07',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 7',
          sizeNumber: 'Dewasa',
          stockQuantity: 8,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/7.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-8',
          sku: 'LM-SKT-08',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 8',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/8.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-skt-9',
          sku: 'LM-SKT-09',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'No. 9',
          sizeNumber: 'Dewasa',
          stockQuantity: 6,
          purchasePrice: 225000,
          sellingPrice: 350000,
          originalPrice: 420000,
          imagePath: 'assets/images/products/lamiri_skt_mesres/9.jpeg.jpeg',
        ),
      ],
    ),

    // 3. Sarung Lamiri MST S90 Full Sutra Original Pabrik (11 file aktual)
    Product(
      id: 203,
      name: 'Sarung Lamiri MST S90 Full Sutra Original Pabrik',
      brand: 'Lamiri',
      categoryId: 1,
      productType: 'MST S90',
      materialLabel: 'Full Sutra',
      description:
          'Koleksi flagship Lamiri MST S90 Full Sutra Original Pabrik. Kilau sutra halus, jatuh mewah, cocok untuk acara istimewa.',
      thumbnailUrl:
          'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_tua.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_tua.jpeg.jpeg',
        'assets/images/products/lamiri_mst_fullsutra_originalpabrik/army.jpeg.jpeg',
        'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hitam.jpeg.jpeg',
      ],
      variants: [
        ProductVariant(
          id: 'lm-s90-army',
          sku: 'LM-S90-ARM',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Army',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/army.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-cokelat',
          sku: 'LM-S90-CKL',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Cokelat',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/cokelat.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-hijau-pupus',
          sku: 'LM-S90-HJP',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Hijau Pupus',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_pupus.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-hijau-tua',
          sku: 'LM-S90-HJT',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Hijau Tua',
          sizeNumber: 'Dewasa',
          stockQuantity: 6,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_tua.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-hijau-tua-lope',
          sku: 'LM-S90-LPE',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Hijau Tua Lope BHS',
          sizeNumber: 'Dewasa',
          stockQuantity: 2,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_tua_lope_bhs.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-hijau-tua-wajik',
          sku: 'LM-S90-WJK',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Hijau Tua Wajik',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_tua_wajik.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-hitam',
          sku: 'LM-S90-HTM',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Hitam',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hitam.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-orange-muda',
          sku: 'LM-S90-ORM',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Orange Muda',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/orange_muda.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-orange-tua',
          sku: 'LM-S90-ORT',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Orange Tua',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/orange_tua.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-pink',
          sku: 'LM-S90-PNK',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Pink',
          sizeNumber: 'Dewasa',
          stockQuantity: 2,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/pink.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'lm-s90-ungu',
          sku: 'LM-S90-UNG',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Ungu',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 820000,
          sellingPrice: 1200000,
          originalPrice: 1450000,
          imagePath:
              'assets/images/products/lamiri_mst_fullsutra_originalpabrik/ungu.jpeg.jpeg',
        ),
      ],
    ),

    // 4. Sarung Ketjubung Style SGD Gold (Motif 1 - Motif 9)
    Product(
      id: 204,
      name: 'Sarung Ketjubung Style SGD Gold',
      brand: 'Ketjubung',
      categoryId: 1,
      productType: 'Style SGD Gold',
      materialLabel: 'Full Sutra',
      description:
          'Sarung Ketjubung seri Style SGD Gold edisi eksklusif. Motif tenun mewah dengan 9 pilihan motif elegan.',
      thumbnailUrl:
          'assets/images/products/ketjubung_style_sgdgold/motif1.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/ketjubung_style_sgdgold/motif1.jpeg.jpeg',
        'assets/images/products/ketjubung_style_sgdgold/motif2.jpeg.jpeg',
        'assets/images/products/ketjubung_style_sgdgold/motif3.jpeg.jpeg',
      ],
      variants: [
        ProductVariant(
          id: 'ktj-sgd-1',
          sku: 'KTJ-SGD-01',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 1',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif1.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-2',
          sku: 'KTJ-SGD-02',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 2',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif2.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-3',
          sku: 'KTJ-SGD-03',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 3',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif3.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-4',
          sku: 'KTJ-SGD-04',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 4',
          sizeNumber: 'Dewasa',
          stockQuantity: 2,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif4.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-5',
          sku: 'KTJ-SGD-05',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 5',
          sizeNumber: 'Dewasa',
          stockQuantity: 6,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif5.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-6',
          sku: 'KTJ-SGD-06',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 6',
          sizeNumber: 'Dewasa',
          stockQuantity: 4,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif6.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-7',
          sku: 'KTJ-SGD-07',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 7',
          sizeNumber: 'Dewasa',
          stockQuantity: 3,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif7.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-8',
          sku: 'KTJ-SGD-08',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 8',
          sizeNumber: 'Dewasa',
          stockQuantity: 5,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif8.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'ktj-sgd-9',
          sku: 'KTJ-SGD-09',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Motif 9',
          sizeNumber: 'Dewasa',
          stockQuantity: 7,
          purchasePrice: 890000,
          sellingPrice: 1300000,
          originalPrice: 1550000,
          imagePath:
              'assets/images/products/ketjubung_style_sgdgold/motif9.jpeg.jpeg',
        ),
      ],
    ),

    // 5. Peci Rotan Gorontalo Standar (2 warna + galeri foto1-6 + size 2-12)
    Product(
      id: 205,
      name: 'Peci Rotan Gorontalo Standar',
      brand: 'Peci Rotan Gorontalo',
      categoryId: 2,
      productType: 'Standar',
      materialLabel: 'Anyaman Rotan',
      description:
          'Peci rotan asli pengrajin Gorontalo tier Standar. Ringan, sejuk, dan awet dipakai harian. Tersedia ukuran No. 2–12.',
      thumbnailUrl:
          'assets/images/products/peci_rotan/peci_standart/peci_standartfoto1.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/peci_rotan/peci_standart/peci_standartfoto1.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_standart/peci_standartfoto2.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_standart/peci_standartfoto3.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_standart/peci_standartfoto4.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_standart/peci_standartfoto5.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_standart/peci_standartfoto6.jpeg.jpeg',
      ],
      availableSizes: peciSizes,
      variants: [
        ProductVariant(
          id: 'peci-std-coklat-spesial',
          sku: 'PRG-STD-CS',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Coklat Spesial',
          sizeNumber: '7',
          stockQuantity: 6,
          purchasePrice: 90000,
          sellingPrice: 150000,
          originalPrice: 190000,
          imagePath:
              'assets/images/products/peci_rotan/peci_standart/coklat_spesial.jpeg - Copy.jpeg',
        ),
        ProductVariant(
          id: 'peci-std-coklat-alami',
          sku: 'PRG-STD-CA',
          gradeLevel: 'standard',
          fabricMaterial: 'rayon',
          colorPattern: 'Coklat Alami',
          sizeNumber: '8',
          stockQuantity: 8,
          purchasePrice: 90000,
          sellingPrice: 150000,
          originalPrice: 190000,
          imagePath:
              'assets/images/products/peci_rotan/peci_standart/coklat_alami.jpeg.jpeg',
        ),
      ],
    ),

    // 6. Peci Rotan Gorontalo Premium (2 warna + galeri foto1-4 + size 2-12)
    Product(
      id: 206,
      name: 'Peci Rotan Gorontalo Premium',
      brand: 'Peci Rotan Gorontalo',
      categoryId: 2,
      productType: 'Premium',
      materialLabel: 'Anyaman Rotan',
      description:
          'Peci rotan Gorontalo kualitas Premium dengan anyaman lebih rapat, halus, dan kokoh. Tersedia ukuran No. 2–12.',
      thumbnailUrl:
          'assets/images/products/peci_rotan/peci_premium/peci_premiumfoto1.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/peci_rotan/peci_premium/peci_premiumfoto1.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_premium/peci_premiumfoto2.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_premium/peci_premiumfoto3.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_premium/peci_premiumfoto4.jpeg.jpeg',
      ],
      availableSizes: peciSizes,
      variants: [
        ProductVariant(
          id: 'peci-prm-coklat-spesial',
          sku: 'PRG-PRM-CS',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'Coklat Spesial',
          sizeNumber: '7',
          stockQuantity: 5,
          purchasePrice: 165000,
          sellingPrice: 260000,
          originalPrice: 320000,
          imagePath:
              'assets/images/products/peci_rotan/peci_premium/peci_premiumcoklat_spesial.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'peci-prm-coklat-alami',
          sku: 'PRG-PRM-CA',
          gradeLevel: 'premium',
          fabricMaterial: 'mesres',
          colorPattern: 'Coklat Alami',
          sizeNumber: '8',
          stockQuantity: 7,
          purchasePrice: 165000,
          sellingPrice: 260000,
          originalPrice: 320000,
          imagePath:
              'assets/images/products/peci_rotan/peci_premium/peci_premiumcoklat_alami.jpeg.jpeg',
        ),
      ],
    ),

    // 7. Peci Rotan Gorontalo Super Premium (2 warna + galeri foto1-6 + size 2-12)
    Product(
      id: 207,
      name: 'Peci Rotan Gorontalo Super Premium',
      brand: 'Peci Rotan Gorontalo',
      categoryId: 2,
      productType: 'Super Premium',
      materialLabel: 'Anyaman Rotan',
      description:
          'Peci rotan Gorontalo seri tertinggi (Super Premium), anyaman ultra-halus kualitas kolektor. Tersedia ukuran No. 2–12.',
      thumbnailUrl:
          'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto1.jpeg.jpeg',
      galleryImages: [
        'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto1.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto2.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto3.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto4.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto5.jpeg.jpeg',
        'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto6.jpeg.jpeg',
      ],
      availableSizes: peciSizes,
      variants: [
        ProductVariant(
          id: 'peci-sp-coklat-spesial',
          sku: 'PRG-SP-CS',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Coklat Spesial',
          sizeNumber: '7',
          stockQuantity: 4,
          purchasePrice: 290000,
          sellingPrice: 450000,
          originalPrice: 550000,
          imagePath:
              'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumcoklat_spesial.jpeg.jpeg',
        ),
        ProductVariant(
          id: 'peci-sp-coklat-alami',
          sku: 'PRG-SP-CA',
          gradeLevel: 'super_premium',
          fabricMaterial: 'full_sutra_basah',
          colorPattern: 'Coklat Alami',
          sizeNumber: '8',
          stockQuantity: 5,
          purchasePrice: 290000,
          sellingPrice: 450000,
          originalPrice: 550000,
          imagePath:
              'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumcoklat_alami.jpeg.jpeg',
        ),
      ],
    ),
  ];

  List<Product> searchProducts(String query, {String fabricFilter = 'Semua'}) {
    final normalizedQuery = query.trim().toLowerCase();
    return products.where((product) {
      final matchesQuery =
          normalizedQuery.isEmpty ||
          product.name.toLowerCase().contains(normalizedQuery) ||
          product.brand.toLowerCase().contains(normalizedQuery) ||
          product.productType.toLowerCase().contains(normalizedQuery);
      final matchesFabric =
          fabricFilter == 'Semua' ||
          product.variants.any(
            (variant) =>
                _normalizeFabric(variant.fabricMaterial) ==
                _normalizeFabric(fabricFilter),
          );
      return matchesQuery && matchesFabric;
    }).toList();
  }

  List<SalesVelocityModel> get velocityMetrics => const [
    SalesVelocityModel(
      productName: 'Sarung Lamiri MST Rayon',
      stockOnHand: 42,
      unitsSoldPerWeek: 18,
      leadTimeDays: 12,
      category: 'Sarung',
    ),
    SalesVelocityModel(
      productName: 'Peci Rotan Gorontalo Super Premium',
      stockOnHand: 9,
      unitsSoldPerWeek: 14,
      leadTimeDays: 21,
      category: 'Peci Rotan',
    ),
    SalesVelocityModel(
      productName: 'Peci Rotan Gorontalo Premium',
      stockOnHand: 12,
      unitsSoldPerWeek: 12,
      leadTimeDays: 18,
      category: 'Peci Rotan',
    ),
    SalesVelocityModel(
      productName: 'Sarung Lamiri SKT Mesres',
      stockOnHand: 46,
      unitsSoldPerWeek: 11,
      leadTimeDays: 14,
      category: 'Sarung',
    ),
    SalesVelocityModel(
      productName: 'Peci Rotan Gorontalo Standar',
      stockOnHand: 14,
      unitsSoldPerWeek: 8,
      leadTimeDays: 14,
      category: 'Peci Rotan',
    ),
    SalesVelocityModel(
      productName: 'Sarung Lamiri MST S90 Full Sutra Original Pabrik',
      stockOnHand: 41,
      unitsSoldPerWeek: 5,
      leadTimeDays: 20,
      category: 'Sarung',
    ),
    SalesVelocityModel(
      productName: 'Sarung Ketjubung Style SGD Gold',
      stockOnHand: 39,
      unitsSoldPerWeek: 2,
      leadTimeDays: 24,
      category: 'Sarung',
    ),
  ];

  List<Map<String, dynamic>> get sampleCartItems => const [
    {
      'variant': ProductVariant(
        id: 'lm-mst-rayon-olive',
        sku: 'LM-RYN-OLV',
        gradeLevel: 'standard',
        fabricMaterial: 'rayon',
        colorPattern: 'Olive',
        sizeNumber: 'Dewasa',
        stockQuantity: 6,
        purchasePrice: 75000,
        sellingPrice: 120000,
        originalPrice: 155000,
        imagePath: 'assets/images/products/lamiri_rayon/olive.jpeg.jpeg',
      ),
      'quantity': 1,
    },
    {
      'variant': ProductVariant(
        id: 'peci-sp-coklat-spesial',
        sku: 'PRG-SP-CS',
        gradeLevel: 'super_premium',
        fabricMaterial: 'full_sutra_basah',
        colorPattern: 'Coklat Spesial',
        sizeNumber: '7',
        stockQuantity: 4,
        purchasePrice: 290000,
        sellingPrice: 450000,
        originalPrice: 550000,
        imagePath:
            'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumcoklat_spesial.jpeg.jpeg',
      ),
      'quantity': 1,
    },
  ];

  static String _normalizeFabric(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('full')) return 'full_sutra_basah';
    if (normalized.contains('semi')) return 'semi_sutra';
    if (normalized.contains('mesres')) return 'mesres';
    if (normalized.contains('rayon')) return 'rayon';
    return normalized;
  }
}
