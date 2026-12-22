import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';
import '../widgets/product_variant_picker_sheet.dart';

class LiveAssistantScreen extends StatefulWidget {
  const LiveAssistantScreen({super.key});

  @override
  State<LiveAssistantScreen> createState() => _LiveAssistantScreenState();
}

class _LiveAssistantScreenState extends State<LiveAssistantScreen> {
  static const List<String> _fabricFilters = [
    'Semua',
    'Full Sutra',
    'Mesres',
    'Rayon',
  ];

  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  String _selectedFabric = 'Semua';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  static String _normalizeFabric(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('full')) return 'full_sutra';
    if (normalized.contains('mesres')) return 'mesres';
    if (normalized.contains('rayon')) return 'rayon';
    return normalized;
  }

  List<Product> _filteredSarungProducts(List<Product> products) {
    final query = _searchController.text.trim().toLowerCase();
    return products.where((product) {
      if (product.isPeciRotan) return false;
      final matchesQuery =
          query.isEmpty ||
          [
            product.name,
            product.brand,
            product.productType,
            product.materialLabel,
            ...product.variants.map((v) => '${v.colorPattern} ${v.sku}'),
          ].join(' ').toLowerCase().contains(query);
      final matchesFabric =
          _selectedFabric == 'Semua' ||
          _normalizeFabric(product.materialLabel) ==
              _normalizeFabric(_selectedFabric) ||
          product.variants.any(
            (v) =>
                _normalizeFabric(v.fabricMaterial) ==
                _normalizeFabric(_selectedFabric),
          );
      return matchesQuery && matchesFabric;
    }).toList();
  }

  List<Product> _filteredPeciProducts(List<Product> products) {
    final query = _searchController.text.trim().toLowerCase();
    return products.where((product) {
      if (!product.isPeciRotan) return false;
      if (query.isEmpty) return true;
      return [
        product.name,
        product.brand,
        product.productType,
        ...product.variants.map((v) => v.colorPattern),
      ].join(' ').toLowerCase().contains(query);
    }).toList();
  }

  void _openProductVariantPicker(Product product) {
    ProductVariantPickerSheet.show(
      context: context,
      product: product,
      idrFormat: _idrFormat,
      showSecondaryButton: false,
      primaryLabel: 'Masukkan ke Keranjang POS',
      onConfirm: ({
        required ProductVariant variant,
        required int quantity,
        required String? selectedSize,
        required String buyerNote,
        required bool isPrimaryAction,
      }) {
        final state = context.read<AppState>();
        final liveVariant = state.findVariantById(variant.id) ?? variant;
        if (liveVariant.stockQuantity <= 0) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Stok "${product.name}" sedang habis.'),
                backgroundColor: const Color(0xFFB91C1C),
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }
        final chosenVariant =
            selectedSize != null && selectedSize.isNotEmpty
                ? liveVariant.copyWith(sizeNumber: selectedSize)
                : liveVariant;
        state.addToCart(chosenVariant, quantity: quantity);

        final sizeInfo =
            selectedSize != null && selectedSize.isNotEmpty
                ? ' • No. $selectedSize'
                : '';
        final noteInfo =
            buyerNote.trim().isNotEmpty ? ' • Catatan: ${buyerNote.trim()}' : '';
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                '${product.name} (${variant.name}$sizeInfo) ×$quantity ditambahkan ke keranjang POS$noteInfo.',
              ),
              backgroundColor: const Color(0xFF047857),
              behavior: SnackBarBehavior.floating,
            ),
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allProducts = context.watch<AppState>().products;
    final peciTiers = _filteredPeciProducts(allProducts);
    final sarungProducts = _filteredSarungProducts(allProducts);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFFECACA),
                                ),
                              ),
                              child: const Text(
                                '🔴 LIVE STREAMING MODE',
                                style: TextStyle(
                                  color: Color(0xFFB91C1C),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFECFDF5),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFA7F3D0),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.online_prediction_rounded,
                                    color: Color(0xFF059669),
                                    size: 16,
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Stok Live Tersinkronisasi',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFF065F46),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFD1FAE5),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF064E3B,
                                      ).withValues(alpha: 0.05),
                                      blurRadius: 12,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: TextField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    hintText:
                                        'Cari peci rotan, lamiri mst, ketjubung...',
                                    border: InputBorder.none,
                                    icon: const Icon(
                                      Icons.search_rounded,
                                      color: Color(0xFF064E3B),
                                    ),
                                    suffixIcon:
                                        _searchController.text.isNotEmpty
                                            ? IconButton(
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {});
                                              },
                                              icon: const Icon(
                                                Icons.close_rounded,
                                                size: 18,
                                              ),
                                            )
                                            : null,
                                  ),
                                  onChanged: (_) {
                                    if (_debounce?.isActive ?? false) {
                                      _debounce!.cancel();
                                    }
                                    _debounce = Timer(
                                      const Duration(milliseconds: 220),
                                      () {
                                        if (mounted) setState(() {});
                                      },
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Tooltip(
                              message: 'Sinkronkan stok live',
                              child: Material(
                                color: const Color(0xFF064E3B),
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    setState(() {});
                                    ScaffoldMessenger.of(context)
                                      ..hideCurrentSnackBar()
                                      ..showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Stok live berhasil disinkronkan.',
                                          ),
                                          backgroundColor: Color(0xFF047857),
                                          duration: Duration(seconds: 1),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(13),
                                    child: Icon(
                                      Icons.sync_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Matriks Stok Peci Rotan Gorontalo (3 Tier Aktual)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Matriks Stok Peci Rotan Gorontalo',
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF064E3B),
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          '3 tier aktif (Standar, Premium, Super Premium) • Ukuran No. 2 – 12',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (peciTiers.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: const Text(
                              'Tidak ada tier peci yang cocok dengan pencarian.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                          )
                        else
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final cols =
                                  constraints.maxWidth >= 700 ? 3 : 1;
                              const gap = 12.0;
                              final cardWidth =
                                  (constraints.maxWidth - gap * (cols - 1)) /
                                  cols;

                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children:
                                    peciTiers.map((product) {
                                      return SizedBox(
                                        width: cardWidth,
                                        child: _PeciTierMatrixCard(
                                          product: product,
                                          idrFormat: _idrFormat,
                                          onTap:
                                              () => _openProductVariantPicker(
                                                product,
                                              ),
                                        ),
                                      );
                                    }).toList(),
                              );
                            },
                          ),
                        const SizedBox(height: 22),
                        Text(
                          'Etalase Sarung',
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF064E3B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children:
                                _fabricFilters.map((filter) {
                                  final selected = _selectedFabric == filter;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(filter),
                                      selected: selected,
                                      showCheckmark: false,
                                      selectedColor: const Color(0xFF064E3B),
                                      backgroundColor: Colors.white,
                                      side: BorderSide(
                                        color:
                                            selected
                                                ? const Color(0xFF064E3B)
                                                : const Color(0xFFCBD5E1),
                                      ),
                                      labelStyle: TextStyle(
                                        color:
                                            selected
                                                ? Colors.white
                                                : const Color(0xFF064E3B),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _selectedFabric = filter;
                                        });
                                      },
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          children: [
                            Text(
                              'Daftar Produk Sarung',
                              style: Theme.of(
                                context,
                              ).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              '${sarungProducts.length} produk induk',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),

                // Daftar Sarung (1 kartu = 1 Produk Induk berfoto)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        if (sarungProducts.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: const Text(
                              'Tidak ada produk sarung yang cocok dengan filter saat ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                          );
                        }

                        final product = sarungProducts[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _SarungShowcaseListCard(
                            product: product,
                            idrFormat: _idrFormat,
                            onTap: () => _openProductVariantPicker(product),
                          ),
                        );
                      },
                      childCount:
                          sarungProducts.isEmpty ? 1 : sarungProducts.length,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PeciTierMatrixCard extends StatelessWidget {
  const _PeciTierMatrixCard({
    required this.product,
    required this.idrFormat,
    required this.onTap,
  });

  final Product product;
  final NumberFormat idrFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalStock = product.totalStock;
    final isReady = totalStock >= 6;
    final isCritical = totalStock > 0 && totalStock < 6;
    final accent =
        product.productType.toLowerCase().contains('super')
            ? const Color(0xFF064E3B)
            : product.productType.toLowerCase().contains('premium')
            ? const Color(0xFF0F766E)
            : const Color(0xFFD97706);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color:
                  totalStock == 0
                      ? const Color(0xFFFCA5A5)
                      : accent.withValues(alpha: 0.35),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ProductAssetImage(
                      path: product.coverImagePath,
                      width: 60,
                      height: 60,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            product.productType.isNotEmpty
                                ? product.productType
                                : 'Peci Rotan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          idrFormat.format(product.minPrice),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF064E3B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 5,
                children: [
                  _StockBadge(stock: totalStock, prefix: 'Total '),
                  const _InfoChip(
                    label: 'No. 2 – 12',
                    bg: Color(0xFFF1F5F9),
                    fg: Color(0xFF334155),
                  ),
                  ...product.variants.map(
                    (v) => _InfoChip(
                      label: '${v.name}: ${v.stockQuantity}',
                      bg:
                          v.stockQuantity > 0
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFEF2F2),
                      fg:
                          v.stockQuantity > 0
                              ? const Color(0xFF065F46)
                              : const Color(0xFFB91C1C),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onTap,
                  icon: Icon(
                    isReady
                        ? Icons.add_shopping_cart_rounded
                        : isCritical
                        ? Icons.warning_amber_rounded
                        : Icons.block_rounded,
                    size: 16,
                  ),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Pilih Warna & Ukuran → POS'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF064E3B),
                    side: BorderSide(color: accent),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SarungShowcaseListCard extends StatelessWidget {
  const _SarungShowcaseListCard({
    required this.product,
    required this.idrFormat,
    required this.onTap,
  });

  final Product product;
  final NumberFormat idrFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final totalStock = product.totalStock;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF064E3B).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ProductAssetImage(
                  path: product.coverImagePath,
                  width: 70,
                  height: 70,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 5,
                      runSpacing: 4,
                      children: [
                        if (product.productType.isNotEmpty)
                          _InfoChip(
                            label: product.productType,
                            bg: const Color(0xFFECFDF5),
                            fg: const Color(0xFF065F46),
                          ),
                        if (product.materialLabel.isNotEmpty)
                          _InfoChip(
                            label: product.materialLabel,
                            bg: const Color(0xFFF1F5F9),
                            fg: const Color(0xFF334155),
                          ),
                        _InfoChip(
                          label: '${product.variants.length} varian',
                          bg: const Color(0xFFEFF6FF),
                          fg: const Color(0xFF1D4ED8),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          idrFormat.format(product.minPrice),
                          style: const TextStyle(
                            color: Color(0xFF064E3B),
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        _StockBadge(stock: totalStock),
                        FilledButton.icon(
                          onPressed: onTap,
                          icon: const Icon(Icons.style_outlined, size: 15),
                          label: const Text('Pilih Varian'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF064E3B),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.stock, this.prefix = ''});

  final int stock;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final isReady = stock >= 3;
    final isCritical = stock > 0 && stock <= 2;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color:
            isReady
                ? const Color(0xFFDCFCE7)
                : isCritical
                ? const Color(0xFFFEF3C7)
                : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isReady
            ? '${prefix}Ready $stock'
            : isCritical
            ? '${prefix}Kritis $stock'
            : 'Habis',
        style: TextStyle(
          color:
              isReady
                  ? const Color(0xFF15803D)
                  : isCritical
                  ? const Color(0xFFB45309)
                  : const Color(0xFFB91C1C),
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
