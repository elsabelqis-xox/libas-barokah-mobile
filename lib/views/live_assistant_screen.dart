import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';

class LiveAssistantScreen extends StatefulWidget {
  const LiveAssistantScreen({super.key});

  @override
  State<LiveAssistantScreen> createState() => _LiveAssistantScreenState();
}

class _LiveAssistantScreenState extends State<LiveAssistantScreen> {
  static const List<String> _songkokSizes = ['5', '6', '7', '8', '9', '10'];
  static const List<String> _gradeFilters = [
    'Semua',
    'Super Premium',
    'Premium',
    'Standar',
  ];
  static const List<String> _fabricFilters = [
    'Semua',
    'Full Sutra',
    'Semi Sutra',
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
  String _selectedGrade = 'Semua';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filteredProducts(List<Product> products) {
    final query = _searchController.text.trim().toLowerCase();
    return products.where((product) {
      final matchingQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.brand.toLowerCase().contains(query) ||
          product.variants.any(
            (v) =>
                v.colorPattern.toLowerCase().contains(query) ||
                v.sizeNumber.toLowerCase().contains(query),
          );
      final matchesFabric =
          _selectedFabric == 'Semua' ||
          product.variants.any(
            (variant) =>
                _normalizeFabric(variant.fabricMaterial) ==
                _normalizeFabric(_selectedFabric),
          );
      return matchingQuery && matchesFabric;
    }).toList();
  }

  ProductVariant? _songkokVariantForSize(List<Product> products, String size) {
    final candidates =
        products
            .where(
              (product) =>
                  product.categoryId == 2 ||
                  product.brand == 'Peci Rotan Gorontalo',
            )
            .expand((product) => product.variants)
            .where((variant) {
              if (variant.sizeNumber != size) {
                return false;
              }
              if (_selectedGrade == 'Semua') {
                return true;
              }
              return _normalizeGrade(variant.gradeLevel) ==
                  _normalizeGrade(_selectedGrade);
            })
            .toList();

    return candidates.firstOrNull;
  }

  static String _normalizeGrade(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('super')) return 'super_premium';
    if (normalized.contains('premium')) return 'premium';
    return 'standard';
  }

  static String _shortGradeLabel(String? gradeLevel) {
    switch (_normalizeGrade(gradeLevel ?? '')) {
      case 'super_premium':
        return 'Rotan Super';
      case 'premium':
        return 'Rotan Prem.';
      default:
        return 'Rotan Std';
    }
  }

  static String _formatGradeLabel(String gradeLevel) {
    switch (_normalizeGrade(gradeLevel)) {
      case 'super_premium':
        return 'Super Premium';
      case 'premium':
        return 'Premium';
      default:
        return 'Standar';
    }
  }

  static String _formatFabricLabel(String fabricMaterial) {
    switch (_normalizeFabric(fabricMaterial)) {
      case 'full_sutra_basah':
        return 'Full Sutra Basah';
      case 'semi_sutra':
        return 'Semi Sutra';
      case 'mesres':
        return 'Mesres';
      case 'rayon':
        return 'Rayon';
      default:
        return fabricMaterial;
    }
  }

  static String _normalizeFabric(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('full')) return 'full_sutra_basah';
    if (normalized.contains('semi')) return 'semi_sutra';
    if (normalized.contains('mesres')) return 'mesres';
    if (normalized.contains('rayon')) return 'rayon';
    return normalized;
  }

  void _showVariantSheet(ProductVariant variant, {String? title}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  title ?? 'Peci Rotan Gorontalo No. ${variant.sizeNumber}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF064E3B),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _StockPill(stock: variant.stockQuantity),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Grade ${_formatGradeLabel(variant.gradeLevel)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _InfoRow(label: 'SKU', value: variant.sku),
                _InfoRow(
                  label: 'Bahan',
                  value: _formatFabricLabel(variant.fabricMaterial),
                ),
                _InfoRow(label: 'Warna / Motif', value: variant.colorPattern),
                _InfoRow(label: 'Ukuran', value: 'No. ${variant.sizeNumber}'),
                _InfoRow(
                  label: 'Harga Jual',
                  value: _idrFormat.format(variant.sellingPrice),
                ),
                _InfoRow(
                  label: 'Stok Tersisa',
                  value: '${variant.stockQuantity} pcs',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        variant.stockQuantity > 0
                            ? () {
                              context.read<AppState>().addToCart(
                                variant,
                                quantity: 1,
                              );
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'No. ${variant.sizeNumber} (${variant.colorPattern}) ditambahkan ke keranjang POS.',
                                    ),
                                    backgroundColor: const Color(0xFF047857),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                            }
                            : null,
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: Text(
                      variant.stockQuantity > 0
                          ? 'Masukkan ke Keranjang POS'
                          : 'Stok Sedang Habis',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF064E3B),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE2E8F0),
                      disabledForegroundColor: const Color(0xFF64748B),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final allProducts = context.watch<AppState>().products;
    final filteredProducts = _filteredProducts(allProducts);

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
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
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
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '🔴 LIVE STREAMING MODE',
                                    style: TextStyle(
                                      color: Color(0xFFB91C1C),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                ],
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
                                  Text(
                                    'Live inventory synced < 500ms',
                                    style: TextStyle(
                                      color: Color(0xFF065F46),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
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
                                        'Cari rotan super, lamiri ijo, no. 7...',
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
                                  onChanged: (value) {
                                    if (_debounce?.isActive ?? false) {
                                      _debounce!.cancel();
                                    }
                                    _debounce = Timer(
                                      const Duration(milliseconds: 300),
                                      () {
                                        if (mounted) {
                                          setState(() {});
                                        }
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
                                            'Live inventory disinkronkan (< 500ms).',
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
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Matriks Stok Peci Rotan Gorontalo (No. 5 – 10)',
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF064E3B),
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Ketuk nomor untuk detail & tambah ke POS',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children:
                                _gradeFilters.map((grade) {
                                  final selected = _selectedGrade == grade;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(grade),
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
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _selectedGrade = grade;
                                        });
                                      },
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final crossAxisCount =
                                constraints.maxWidth >= 600 ? 6 : 3;
                            return GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: crossAxisCount,
                                    mainAxisExtent: 128,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: _songkokSizes.length,
                              itemBuilder: (context, index) {
                                final size = _songkokSizes[index];
                                final variant = _songkokVariantForSize(
                                  allProducts,
                                  size,
                                );
                                final stock = variant?.stockQuantity ?? 0;
                                final gradeLabel =
                                    variant != null
                                        ? _shortGradeLabel(variant.gradeLevel)
                                        : (_selectedGrade == 'Semua'
                                            ? 'Rotan Super'
                                            : _shortGradeLabel(_selectedGrade));

                                return _SongkokMatrixCard(
                                  size: size,
                                  stock: stock,
                                  gradeLabel: gradeLabel,
                                  onTap:
                                      variant == null
                                          ? null
                                          : () => _showVariantSheet(variant),
                                );
                              },
                            );
                          },
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'Filter Sarung',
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
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Hasil Pencarian Cepat',
                              style: Theme.of(
                                context,
                              ).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF064E3B),
                              ),
                            ),
                            Text(
                              '${filteredProducts.length} produk',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      if (filteredProducts.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: const Text(
                              'Tidak ada produk yang cocok dengan pencarian saat ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                          ),
                        );
                      }

                      final product = filteredProducts[index];
                      final variant = product.variants.firstOrNull;
                      if (variant == null) {
                        return const SizedBox.shrink();
                      }

                      final brandBadge =
                          product.brand.trim().length >= 2
                              ? product.brand
                                  .trim()
                                  .substring(0, 2)
                                  .toUpperCase()
                              : 'LB';

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap:
                                () => _showVariantSheet(
                                  variant,
                                  title:
                                      '${product.name} (No. ${variant.sizeNumber})',
                                ),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF064E3B,
                                    ).withValues(alpha: 0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          const Color(0xFF064E3B),
                                          const Color(
                                            0xFF0F766E,
                                          ).withValues(alpha: 0.85),
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Center(
                                      child: Text(
                                        brandBadge,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleSmall?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${_formatGradeLabel(variant.gradeLevel)} • ${_formatFabricLabel(variant.fabricMaterial)} • ${variant.colorPattern}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall?.copyWith(
                                            color: const Color(0xFF475569),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              _idrFormat.format(
                                                variant.sellingPrice,
                                              ),
                                              style: const TextStyle(
                                                color: Color(0xFF064E3B),
                                                fontSize: 15,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            _StockBadge(
                                              stock: variant.stockQuantity,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }, childCount: filteredProducts.isEmpty ? 1 : filteredProducts.length),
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

class _SongkokMatrixCard extends StatelessWidget {
  const _SongkokMatrixCard({
    required this.size,
    required this.stock,
    required this.gradeLabel,
    required this.onTap,
  });

  final String size;
  final int stock;
  final String gradeLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isReady = stock >= 3;
    final isCritical = stock > 0 && stock <= 2;

    final Color bgColor;
    final Color borderColor;
    final Color accentColor;
    final Color badgeColor;
    final String statusText;

    if (isReady) {
      bgColor = const Color(0xFFECFDF5);
      borderColor = const Color(0xFF10B981);
      accentColor = const Color(0xFF065F46);
      badgeColor = const Color(0xFF059669);
      statusText = 'Ready: $stock';
    } else if (isCritical) {
      bgColor = const Color(0xFFFFFBEB);
      borderColor = const Color(0xFFF59E0B);
      accentColor = const Color(0xFF92400E);
      badgeColor = const Color(0xFFD97706);
      statusText = 'Kritis: $stock';
    } else {
      bgColor = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFF87171);
      accentColor = const Color(0xFF991B1B);
      badgeColor = const Color(0xFFDC2626);
      statusText = 'HABIS';
    }

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor, width: 1.25),
            boxShadow: [
              BoxShadow(
                color: borderColor.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    size: 13,
                    color: accentColor,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      gradeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: accentColor,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                'No. $size',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color:
                      stock == 0
                          ? const Color(0xFF991B1B)
                          : const Color(0xFF064E3B),
                  decoration: stock == 0 ? TextDecoration.lineThrough : null,
                  decorationThickness: 2,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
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

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.stock});

  final int stock;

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
            ? 'Ready $stock'
            : isCritical
            ? 'Kritis $stock'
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

class _StockPill extends StatelessWidget {
  const _StockPill({required this.stock});

  final int stock;

  @override
  Widget build(BuildContext context) {
    final isReady = stock >= 3;
    final isCritical = stock > 0 && stock <= 2;
    final color =
        isReady
            ? const Color(0xFF059669)
            : isCritical
            ? const Color(0xFFD97706)
            : const Color(0xFFDC2626);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isReady
            ? 'Ready $stock'
            : isCritical
            ? 'Kritis $stock'
            : 'HABIS',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension _IterableNullable<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
