import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/product.dart';

class ProductVariantPickerSheet extends StatefulWidget {
  const ProductVariantPickerSheet({
    super.key,
    required this.product,
    required this.idrFormat,
    required this.onConfirm,
    this.primaryLabel = 'Beli Sekarang',
    this.secondaryLabel = '+ Keranjang',
    this.showSecondaryButton = true,
  });

  final Product product;
  final NumberFormat idrFormat;
  final String primaryLabel;
  final String secondaryLabel;
  final bool showSecondaryButton;
  final void Function({
    required ProductVariant variant,
    required int quantity,
    required String? selectedSize,
    required String buyerNote,
    required bool isPrimaryAction,
  })
  onConfirm;

  static Future<void> show({
    required BuildContext context,
    required Product product,
    required NumberFormat idrFormat,
    required void Function({
      required ProductVariant variant,
      required int quantity,
      required String? selectedSize,
      required String buyerNote,
      required bool isPrimaryAction,
    })
    onConfirm,
    String primaryLabel = 'Beli Sekarang',
    String secondaryLabel = '+ Keranjang',
    bool showSecondaryButton = true,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return ProductVariantPickerSheet(
          product: product,
          idrFormat: idrFormat,
          primaryLabel: primaryLabel,
          secondaryLabel: secondaryLabel,
          showSecondaryButton: showSecondaryButton,
          onConfirm: ({
            required ProductVariant variant,
            required int quantity,
            required String? selectedSize,
            required String buyerNote,
            required bool isPrimaryAction,
          }) {
            Navigator.pop(sheetContext);
            onConfirm(
              variant: variant,
              quantity: quantity,
              selectedSize: selectedSize,
              buyerNote: buyerNote,
              isPrimaryAction: isPrimaryAction,
            );
          },
        );
      },
    );
  }

  @override
  State<ProductVariantPickerSheet> createState() =>
      _ProductVariantPickerSheetState();
}

class _ProductVariantPickerSheetState extends State<ProductVariantPickerSheet> {
  final TextEditingController _noteController = TextEditingController();
  late ProductVariant _selectedVariant;
  String? _selectedSize;
  int _quantity = 1;
  bool _showGalleryMode = false;
  int _galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedVariant = widget.product.variants.firstWhere(
      (v) => v.stockQuantity > 0,
      orElse: () => widget.product.variants.first,
    );
    if (_selectedVariant.stockQuantity <= 0) {
      _quantity = 0;
    }
    if (widget.product.availableSizes.isNotEmpty) {
      _selectedSize =
          widget.product.availableSizes.contains('7')
              ? '7'
              : widget.product.availableSizes.first;
    }
    _showGalleryMode =
        widget.product.isPeciRotan && widget.product.galleryImages.isNotEmpty;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _showSizeGuideDialog() {
    final sizeRows = [
      for (var n = 2; n <= 12; n++) ('No. $n', '≈ ${50 + n} cm'),
    ];
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.straighten_rounded, color: Color(0xFF064E3B)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Panduan Ukuran Peci Rotan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320, maxHeight: 380),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ukur lingkar kepala dengan meteran kain untuk hasil paling pas.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: const BoxDecoration(
                            color: Color(0xFF064E3B),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(11),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Ukuran Peci',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Lingkar Kepala',
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.end,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (var i = 0; i < sizeRows.length; i++)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            color:
                                i.isEven
                                    ? Colors.white
                                    : const Color(0xFFF8FAFC),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    sizeRows[i].$1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12.5,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    sizeRows[i].$2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
              ),
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final maxStock = _selectedVariant.stockQuantity;
    final previewImage =
        _showGalleryMode && product.galleryImages.isNotEmpty
            ? product.galleryImages[_galleryIndex.clamp(
              0,
              product.galleryImages.length - 1,
            )]
            : _selectedVariant.imagePath;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      child: SafeArea(
        top: false,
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
            // Header Preview
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: ProductAssetImage(
                      path: previewImage,
                      width: 82,
                      height: 82,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.idrFormat.format(_selectedVariant.price),
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                        if (_selectedVariant.originalPrice != null &&
                            _selectedVariant.originalPrice! >
                                _selectedVariant.price)
                          Text(
                            widget.idrFormat.format(
                              _selectedVariant.originalPrice!,
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          _selectedSize != null
                              ? 'Terpilih: ${_selectedVariant.name} • No. $_selectedSize'
                              : 'Terpilih: ${_selectedVariant.name}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                maxStock > 2
                                    ? const Color(0xFFECFDF5)
                                    : const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            maxStock > 0
                                ? 'Sisa $maxStock saja'
                                : 'Stok habis',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color:
                                  maxStock > 2
                                      ? const Color(0xFF047857)
                                      : const Color(0xFFB91C1C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  14,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (product.isPeciRotan &&
                        product.galleryImages.isNotEmpty) ...[
                      const Text(
                        'Galeri Foto Produk',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 62,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: product.galleryImages.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final active =
                                _showGalleryMode && _galleryIndex == index;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showGalleryMode = true;
                                  _galleryIndex = index;
                                });
                              },
                              child: Container(
                                width: 62,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color:
                                        active
                                            ? const Color(0xFF064E3B)
                                            : const Color(0xFFE2E8F0),
                                    width: active ? 2.2 : 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: ProductAssetImage(
                                    path: product.galleryImages[index],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Text(
                      'Pilih Varian (${product.variants.length})',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final cols = constraints.maxWidth >= 420 ? 4 : 3;
                        const gap = 8.0;
                        final itemWidth =
                            (constraints.maxWidth - (gap * (cols - 1))) / cols;

                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children:
                              product.variants.map((variant) {
                                final selected =
                                    variant.id == _selectedVariant.id;
                                final soldOut = variant.stockQuantity <= 0;

                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedVariant = variant;
                                      _showGalleryMode = false;
                                      if (variant.stockQuantity <= 0) {
                                        _quantity = 0;
                                      } else if (_quantity < 1) {
                                        _quantity = 1;
                                      } else if (_quantity >
                                          variant.stockQuantity) {
                                        _quantity = variant.stockQuantity;
                                      }
                                    });
                                  },
                                  child: Container(
                                    width: itemWidth,
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color:
                                          selected
                                              ? const Color(0xFFECFDF5)
                                              : Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color:
                                            selected
                                                ? const Color(0xFF064E3B)
                                                : const Color(0xFFE2E8F0),
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Stack(
                                          children: [
                                            AspectRatio(
                                              aspectRatio: 1,
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: Opacity(
                                                  opacity: soldOut ? 0.45 : 1,
                                                  child: ProductAssetImage(
                                                    path: variant.imagePath,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (selected)
                                              const Positioned(
                                                top: 4,
                                                right: 4,
                                                child: CircleAvatar(
                                                  radius: 9,
                                                  backgroundColor: Color(
                                                    0xFF064E3B,
                                                  ),
                                                  child: Icon(
                                                    Icons.check_rounded,
                                                    size: 12,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          variant.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight:
                                                selected
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                            color:
                                                selected
                                                    ? const Color(0xFF064E3B)
                                                    : const Color(0xFF334155),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                        );
                      },
                    ),
                    if (product.isPeciRotan &&
                        product.availableSizes.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          const Text(
                            'Pilih Ukuran (No. 2 – 12)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _showSizeGuideDialog,
                            icon: const Icon(
                              Icons.straighten_rounded,
                              size: 15,
                            ),
                            label: const Text('Panduan ukuran'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF047857),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            product.availableSizes.map((size) {
                              final active = _selectedSize == size;
                              return ChoiceChip(
                                label: Text('No. $size'),
                                selected: active,
                                showCheckmark: false,
                                selectedColor: const Color(0xFF064E3B),
                                backgroundColor: const Color(0xFFF8FAFC),
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      active
                                          ? Colors.white
                                          : const Color(0xFF0F172A),
                                ),
                                side: BorderSide(
                                  color:
                                      active
                                          ? const Color(0xFF064E3B)
                                          : const Color(0xFFCBD5E1),
                                ),
                                onSelected:
                                    (_) => setState(() => _selectedSize = size),
                              );
                            }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _noteController,
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          labelText: 'Catatan Pembeli (Opsional)',
                          hintText: 'Misal: Tinggi peci 9 cm',
                          prefixIcon: const Icon(
                            Icons.edit_note_rounded,
                            color: Color(0xFF064E3B),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF4FBF7),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFD1FAE5),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFD1FAE5),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Jumlah',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _QtyIconButton(
                              icon: Icons.remove_rounded,
                              onTap:
                                  _quantity > 1
                                      ? () => setState(() => _quantity--)
                                      : null,
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 38),
                              child: Text(
                                '$_quantity',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _QtyIconButton(
                              icon: Icons.add_rounded,
                              onTap:
                                  _quantity < maxStock
                                      ? () => setState(() => _quantity++)
                                      : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Row(
                children: [
                  if (widget.showSecondaryButton) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            maxStock <= 0
                                ? null
                                : () => widget.onConfirm(
                                  variant: _selectedVariant,
                                  quantity: _quantity.clamp(1, maxStock),
                                  selectedSize: _selectedSize,
                                  buyerNote: _noteController.text,
                                  isPrimaryAction: false,
                                ),
                        icon: const Icon(
                          Icons.shopping_cart_outlined,
                          size: 17,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(widget.secondaryLabel),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF064E3B),
                          side: const BorderSide(color: Color(0xFF064E3B)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed:
                          maxStock <= 0
                              ? null
                              : () => widget.onConfirm(
                                variant: _selectedVariant,
                                quantity: _quantity.clamp(1, maxStock),
                                selectedSize: _selectedSize,
                                buyerNote: _noteController.text,
                                isPrimaryAction: true,
                              ),
                      icon: Icon(
                        widget.showSecondaryButton
                            ? Icons.flash_on_rounded
                            : Icons.add_shopping_cart_rounded,
                        size: 17,
                      ),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          maxStock <= 0
                              ? 'Stok Habis'
                              : widget.primaryLabel,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFE2E8F0),
                        disabledForegroundColor: const Color(0xFF64748B),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProductAssetImage extends StatelessWidget {
  const ProductAssetImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (path.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: const Color(0xFFECFDF5),
        child: const Icon(Icons.image_outlined, color: Color(0xFF047857)),
      );
    }
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder:
          (_, __, ___) => Container(
            width: width,
            height: height,
            color: const Color(0xFFF1F5F9),
            child: const Icon(
              Icons.broken_image_outlined,
              color: Color(0xFF94A3B8),
            ),
          ),
    );
  }
}

class _QtyIconButton extends StatelessWidget {
  const _QtyIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            icon,
            size: 17,
            color: enabled ? const Color(0xFF064E3B) : const Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}
