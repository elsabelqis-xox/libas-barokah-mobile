import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';

class CatalogInventoryScreen extends StatelessWidget {
  const CatalogInventoryScreen({super.key});

  static final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  static const List<String> _presetCovers = [
    'assets/images/products/lamiri_rayon/olive.jpeg.jpeg',
    'assets/images/products/lamiri_skt_mesres/1.jpeg.jpeg',
    'assets/images/products/lamiri_mst_fullsutra_originalpabrik/hijau_tua.jpeg.jpeg',
    'assets/images/products/ketjubung_style_sgdgold/motif1.jpeg.jpeg',
    'assets/images/products/peci_rotan/peci_standart/peci_standartfoto1.jpeg.jpeg',
    'assets/images/products/peci_rotan/peci_premium/peci_premiumfoto1.jpeg.jpeg',
    'assets/images/products/peci_rotan/peci_super_premium/peci_super_premiumfoto1.jpeg.jpeg',
  ];

  @override
  Widget build(BuildContext context) {
    final products = context.watch<AppState>().products;
    final sarungProducts = products.where((p) => p.categoryId == 1).toList();
    final peciProducts = products.where((p) => p.categoryId == 2).toList();
    final otherProducts =
        products.where((p) => p.categoryId != 1 && p.categoryId != 2).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Katalog & Stok Owner',
                            style: Theme.of(
                              context,
                            ).textTheme.headlineSmall?.copyWith(
                              color: const Color(0xFF064E3B),
                              fontWeight: FontWeight.w800,
                              fontSize: 21,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${products.length} produk induk • Single Source of Truth',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _openSellerCenterForm(context),
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text('Tambah Produk / Stok'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF064E3B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _ProductCategorySection(
                    title: 'Koleksi Sarung (${sarungProducts.length})',
                    products: sarungProducts,
                    idrFormat: _idrFormat,
                    accent: const Color(0xFF064E3B),
                    onEdit:
                        (product) =>
                            _openSellerCenterForm(context, existing: product),
                  ),
                  const SizedBox(height: 16),
                  _ProductCategorySection(
                    title: 'Koleksi Peci Rotan (${peciProducts.length})',
                    products: peciProducts,
                    idrFormat: _idrFormat,
                    accent: const Color(0xFFD97706),
                    onEdit:
                        (product) =>
                            _openSellerCenterForm(context, existing: product),
                  ),
                  if (otherProducts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _ProductCategorySection(
                      title: 'Lainnya (${otherProducts.length})',
                      products: otherProducts,
                      idrFormat: _idrFormat,
                      accent: const Color(0xFF0F766E),
                      onEdit:
                          (product) =>
                              _openSellerCenterForm(context, existing: product),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSellerCenterForm(
    BuildContext context, {
    Product? existing,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (sheetContext) => _SellerCenterProductFormSheet(
            existingProduct: existing,
            presetCovers: _presetCovers,
          ),
    );

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Produk baru & varian berhasil disimpan.'
                  : 'Perubahan produk "${existing.name}" berhasil disimpan.',
            ),
            backgroundColor: const Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }
}

class _ProductCategorySection extends StatelessWidget {
  const _ProductCategorySection({
    required this.title,
    required this.products,
    required this.idrFormat,
    required this.accent,
    required this.onEdit,
  });

  final String title;
  final List<Product> products;
  final NumberFormat idrFormat;
  final Color accent;
  final ValueChanged<Product> onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 12),
          if (products.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Belum ada produk pada kategori ini.',
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            )
          else
            ...products.map((product) {
              final totalStock = product.totalStock;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        product.coverImagePath,
                        width: 54,
                        height: 54,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, __, ___) => Container(
                              width: 54,
                              height: 54,
                              color: accent.withValues(alpha: 0.12),
                              child: Icon(
                                Icons.inventory_2_outlined,
                                color: accent,
                              ),
                            ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              Text(
                                idrFormat.format(product.minPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12.5,
                                  color: Color(0xFF064E3B),
                                ),
                              ),
                              Text(
                                '• ${product.variants.length} varian',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      totalStock > 0
                                          ? const Color(0xFFECFDF5)
                                          : const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  totalStock > 0 ? '$totalStock pcs' : 'Habis',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color:
                                        totalStock > 0
                                            ? const Color(0xFF065F46)
                                            : const Color(0xFFB91C1C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => onEdit(product),
                      tooltip: 'Edit produk',
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Color(0xFF064E3B),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _VariantDraft {
  _VariantDraft({
    required this.id,
    required this.sku,
    required this.nameController,
    required this.priceController,
    required this.originalPriceController,
    required this.hppController,
    required this.stockController,
    required this.imagePath,
    required this.gradeLevel,
    required this.fabricMaterial,
    required this.sizeNumber,
  });

  final String id;
  final String sku;
  final TextEditingController nameController;
  final TextEditingController priceController;
  final TextEditingController originalPriceController;
  final TextEditingController hppController;
  final TextEditingController stockController;
  String imagePath;
  final String gradeLevel;
  final String fabricMaterial;
  final String sizeNumber;

  void dispose() {
    nameController.dispose();
    priceController.dispose();
    originalPriceController.dispose();
    hppController.dispose();
    stockController.dispose();
  }
}

class _SellerCenterProductFormSheet extends StatefulWidget {
  const _SellerCenterProductFormSheet({
    required this.existingProduct,
    required this.presetCovers,
  });

  final Product? existingProduct;
  final List<String> presetCovers;

  @override
  State<_SellerCenterProductFormSheet> createState() =>
      _SellerCenterProductFormSheetState();
}

class _SellerCenterProductFormSheetState
    extends State<_SellerCenterProductFormSheet> {
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _typeMaterialController = TextEditingController();
  final _descriptionController = TextEditingController();

  late int _categoryId;
  late String _coverImagePath;
  late final List<_VariantDraft> _variantDrafts;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingProduct;
    if (existing != null) {
      _nameController.text = existing.name;
      _brandController.text = existing.brand;
      _typeMaterialController.text = [
        existing.productType,
        existing.materialLabel,
      ].where((s) => s.isNotEmpty).join(' / ');
      _descriptionController.text = existing.description;
      _categoryId = existing.categoryId;
      _coverImagePath =
          existing.coverImagePath.isNotEmpty
              ? existing.coverImagePath
              : widget.presetCovers.first;
      _variantDrafts =
          existing.variants.map((v) {
            return _VariantDraft(
              id: v.id,
              sku: v.sku,
              nameController: TextEditingController(text: v.colorPattern),
              priceController: TextEditingController(
                text: v.sellingPrice.round().toString(),
              ),
              originalPriceController: TextEditingController(
                text: v.originalPrice?.round().toString() ?? '',
              ),
              hppController: TextEditingController(
                text: v.purchasePrice.round().toString(),
              ),
              stockController: TextEditingController(
                text: v.stockQuantity.toString(),
              ),
              imagePath: v.imagePath,
              gradeLevel: v.gradeLevel,
              fabricMaterial: v.fabricMaterial,
              sizeNumber: v.sizeNumber,
            );
          }).toList();
    } else {
      _brandController.text = 'Lamiri';
      _typeMaterialController.text = 'MST / Rayon';
      _categoryId = 1;
      _coverImagePath = widget.presetCovers.first;
      _variantDrafts = [_createEmptyVariantDraft(1)];
    }
  }

  _VariantDraft _createEmptyVariantDraft(int number) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    return _VariantDraft(
      id: 'var-$ts-$number',
      sku: 'SKU-${ts.toString().substring(7)}-$number',
      nameController: TextEditingController(text: 'Varian $number'),
      priceController: TextEditingController(text: '120000'),
      originalPriceController: TextEditingController(),
      hppController: TextEditingController(text: '75000'),
      stockController: TextEditingController(text: '5'),
      imagePath: _coverImagePath,
      gradeLevel: 'standard',
      fabricMaterial: 'rayon',
      sizeNumber: _categoryId == 2 ? '7' : 'Dewasa',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _typeMaterialController.dispose();
    _descriptionController.dispose();
    for (final draft in _variantDrafts) {
      draft.dispose();
    }
    super.dispose();
  }

  void _saveProduct() {
    final name = _nameController.text.trim();
    final brand = _brandController.text.trim();
    final typeMaterial = _typeMaterialController.text.trim();
    final description = _descriptionController.text.trim();

    if (name.isEmpty || brand.isEmpty || _variantDrafts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama Produk, Brand, dan minimal 1 Varian wajib diisi.'),
          backgroundColor: Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final parts = typeMaterial.split('/').map((e) => e.trim()).toList();
    final productType = parts.isNotEmpty ? parts[0] : '';
    final materialLabel = parts.length > 1 ? parts[1] : '';

    final variants =
        _variantDrafts.map((draft) {
          final sellingPrice = double.tryParse(draft.priceController.text) ?? 0;
          final originalRaw = draft.originalPriceController.text.trim();
          final originalPrice =
              originalRaw.isNotEmpty ? double.tryParse(originalRaw) : null;
          final hpp =
              double.tryParse(draft.hppController.text) ??
              (sellingPrice * 0.65);
          final stock = int.tryParse(draft.stockController.text) ?? 0;

          return ProductVariant(
            id: draft.id,
            sku: draft.sku,
            gradeLevel: draft.gradeLevel,
            fabricMaterial:
                materialLabel.isNotEmpty ? materialLabel : draft.fabricMaterial,
            colorPattern:
                draft.nameController.text.trim().isEmpty
                    ? 'Varian'
                    : draft.nameController.text.trim(),
            sizeNumber: draft.sizeNumber,
            stockQuantity: stock.clamp(0, 99999),
            purchasePrice: hpp,
            sellingPrice: sellingPrice,
            originalPrice: originalPrice,
            imagePath:
                draft.imagePath.isNotEmpty ? draft.imagePath : _coverImagePath,
          );
        }).toList();

    final existing = widget.existingProduct;
    final product = Product(
      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch,
      name: name,
      brand: brand,
      categoryId: _categoryId,
      productType: productType,
      materialLabel: materialLabel,
      description: description,
      thumbnailUrl: _coverImagePath,
      galleryImages:
          existing != null && existing.galleryImages.isNotEmpty
              ? [
                _coverImagePath,
                ...existing.galleryImages.where((p) => p != _coverImagePath),
              ]
              : [_coverImagePath],
      availableSizes:
          existing?.availableSizes ??
          (_categoryId == 2
              ? const [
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
              ]
              : const []),
      variants: variants,
    );

    context.read<AppState>().addOrUpdateProduct(product);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingProduct != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEdit ? 'Edit Produk & Varian' : 'Tambah Produk Baru',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        const Text(
                          'Format Seller Center • Sinkron ke Katalog & POS',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 14, 16, bottomInset + 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Info Dasar
                    const _SectionHeader(
                      icon: Icons.info_outline_rounded,
                      title: 'Info Dasar',
                    ),
                    const SizedBox(height: 10),
                    // Foto Cover Picker
                    const Text(
                      'Foto Cover Produk',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF334155),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 60,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: widget.presetCovers.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final path = widget.presetCovers[index];
                          final active = path == _coverImagePath;
                          return GestureDetector(
                            onTap: () => setState(() => _coverImagePath = path),
                            child: Container(
                              width: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color:
                                      active
                                          ? const Color(0xFF064E3B)
                                          : const Color(0xFFE2E8F0),
                                  width: active ? 2.4 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(
                                  path,
                                  fit: BoxFit.cover,
                                  errorBuilder:
                                      (_, __, ___) => const Icon(
                                        Icons.image_outlined,
                                        color: Color(0xFF94A3B8),
                                      ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _nameController,
                      decoration: _fieldDecoration('Nama Produk'),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Sarung'),
                          selected: _categoryId == 1,
                          selectedColor: const Color(0xFF064E3B),
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color:
                                _categoryId == 1
                                    ? Colors.white
                                    : const Color(0xFF064E3B),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _categoryId = 1),
                        ),
                        ChoiceChip(
                          label: const Text('Peci Rotan'),
                          selected: _categoryId == 2,
                          selectedColor: const Color(0xFF064E3B),
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color:
                                _categoryId == 2
                                    ? Colors.white
                                    : const Color(0xFF064E3B),
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _categoryId = 2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final sideBySide = constraints.maxWidth >= 380;
                        if (sideBySide) {
                          return Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _brandController,
                                  decoration: _fieldDecoration('Brand'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _typeMaterialController,
                                  decoration: _fieldDecoration(
                                    'Tipe / Bahan',
                                    hint: 'Cth: MST / Rayon',
                                  ),
                                ),
                              ),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            TextField(
                              controller: _brandController,
                              decoration: _fieldDecoration('Brand'),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _typeMaterialController,
                              decoration: _fieldDecoration(
                                'Tipe / Bahan',
                                hint: 'Cth: MST / Rayon',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _descriptionController,
                      maxLines: 2,
                      decoration: _fieldDecoration('Deskripsi'),
                    ),

                    const SizedBox(height: 20),
                    // 2. Varian Dinamis
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _SectionHeader(
                          icon: Icons.style_outlined,
                          title: 'Varian (${_variantDrafts.length})',
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _variantDrafts.add(
                                _createEmptyVariantDraft(
                                  _variantDrafts.length + 1,
                                ),
                              );
                            });
                          },
                          icon: const Icon(Icons.add_rounded, size: 17),
                          label: const Text('Tambah Varian'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF064E3B),
                            side: const BorderSide(color: Color(0xFF064E3B)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < _variantDrafts.length; i++)
                      _buildVariantDraftCard(i, _variantDrafts[i]),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _saveProduct,
                  icon: const Icon(Icons.save_outlined, size: 19),
                  label: Text(isEdit ? 'Simpan Perubahan' : 'Simpan Produk'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF064E3B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVariantDraftCard(int index, _VariantDraft draft) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Varian #${index + 1}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
              if (_variantDrafts.length > 1)
                IconButton(
                  onPressed: () {
                    setState(() {
                      final removed = _variantDrafts.removeAt(index);
                      removed.dispose();
                    });
                  },
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFDC2626),
                    size: 19,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Hapus varian',
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: draft.nameController,
            decoration: _fieldDecoration('Nama Varian / Warna / Ukuran'),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: draft.priceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _fieldDecoration('Harga Jual'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: draft.originalPriceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _fieldDecoration('Harga Coret'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: draft.hppController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _fieldDecoration('HPP'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: draft.stockController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: _fieldDecoration('Stok'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF047857), width: 1.5),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: const Color(0xFF064E3B)),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF064E3B),
          ),
        ),
      ],
    );
  }
}
