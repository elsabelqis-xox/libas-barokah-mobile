import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';

class LiveAssistantScreen extends StatefulWidget {
  const LiveAssistantScreen({super.key});

  @override
  State<LiveAssistantScreen> createState() => _LiveAssistantScreenState();
}

class _LiveAssistantScreenState extends State<LiveAssistantScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFabric = 'Semua';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  List<Product> _filteredProducts() {
    final query = _searchController.text.trim().toLowerCase();
    final products = context.read<AppState>().products;
    return products.where((product) {
      final matchingQuery =
          query.isEmpty ||
          product.name.toLowerCase().contains(query) ||
          product.brand.toLowerCase().contains(query);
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

  void _showVariantSheet(ProductVariant variant) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Peci Rotan Gorontalo No. ${variant.sizeNumber}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF064E3B),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _StockPill(stock: variant.stockQuantity),
                    const SizedBox(width: 8),
                    Text(
                      'Grade ${variant.gradeLevel.replaceAll('_', ' ')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _InfoRow(label: 'SKU', value: variant.sku),
                _InfoRow(label: 'Bahan', value: variant.fabricMaterial),
                _InfoRow(label: 'Warna', value: variant.colorPattern),
                _InfoRow(
                  label: 'Harga Jual',
                  value: 'Rp ${variant.sellingPrice.toInt()}',
                ),
                _InfoRow(
                  label: 'Stok Tersisa',
                  value: '${variant.stockQuantity} pcs',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.read<AppState>().addToCart(variant, quantity: 1);
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${variant.sizeNumber} ditambahkan ke POS cart.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add_shopping_cart_rounded),
                    label: const Text('Add to POS Cart'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF064E3B),
                      foregroundColor: Colors.white,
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

  static String _normalizeFabric(String value) {
    final normalized = value.trim().toLowerCase();
    if (normalized.contains('full')) return 'full_sutra_basah';
    if (normalized.contains('semi')) return 'semi_sutra';
    if (normalized.contains('mesres')) return 'mesres';
    if (normalized.contains('rayon')) return 'rayon';
    return normalized;
  }

  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: Colors.green.shade100),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.green.shade50,
                                  blurRadius: 10,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: TextField(
                              controller: _searchController,
                              decoration: const InputDecoration(
                                hintText: 'Cari rotan super, lamiri ijo...',
                                border: InputBorder.none,
                                icon: Icon(
                                  Icons.search_rounded,
                                  color: Color(0xFF064E3B),
                                ),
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
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF064E3B),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.sync,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: const [
                          Icon(
                            Icons.online_prediction_rounded,
                            color: Color(0xFF059669),
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Live inventory synced < 500ms',
                            style: TextStyle(
                              color: Color(0xFF065F46),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Songkok Number Matrix',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF064E3B),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 1.18,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: 6,
                      itemBuilder: (context, index) {
                        final sizes = ['5', '6', '7', '8', '9', '10'];
                        final variant =
                            context
                                .read<AppState>()
                                .products
                                .where(
                                  (product) =>
                                      product.brand == 'Peci Rotan Gorontalo',
                                )
                                .expand((product) => product.variants)
                                .where(
                                  (item) => item.sizeNumber == sizes[index],
                                )
                                .toList()
                                .firstOrNull;
                        final stock = variant?.stockQuantity ?? 0;

                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap:
                              variant == null
                                  ? null
                                  : () => _showVariantSheet(variant),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color:
                                  stock >= 3
                                      ? const Color(0xFFECFDF5)
                                      : stock > 0
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color:
                                    stock >= 3
                                        ? const Color(0xFF10B981)
                                        : stock > 0
                                        ? const Color(0xFFF59E0B)
                                        : const Color(0xFFEF4444),
                                width: 1.2,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'No. ${sizes[index]}',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: const Color(0xFF064E3B),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        stock >= 3
                                            ? const Color(0xFF22C55E)
                                            : stock > 0
                                            ? const Color(0xFFF59E0B)
                                            : const Color(0xFFEF4444),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    stock >= 3
                                        ? 'Ready: $stock'
                                        : stock > 0
                                        ? 'Kritis: $stock'
                                        : 'HABIS',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Filter Sarung',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF064E3B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 42,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children:
                            [
                                  'Semua',
                                  'Full Sutra',
                                  'Semi Sutra',
                                  'Mesres',
                                  'Rayon',
                                ]
                                .map(
                                  (filter) => Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      label: Text(filter),
                                      selected: _selectedFabric == filter,
                                      selectedColor: const Color(0xFF064E3B),
                                      labelStyle: TextStyle(
                                        color:
                                            _selectedFabric == filter
                                                ? Colors.white
                                                : const Color(0xFF064E3B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _selectedFabric = filter;
                                        });
                                      },
                                    ),
                                  ),
                                )
                                .toList(),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Hasil pencarian cepat',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF064E3B),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                if (products.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'Tidak ada produk yang cocok dengan pencarian saat ini.',
                    ),
                  );
                }

                final product = products[index];
                final variant =
                    product.variants.isNotEmpty ? product.variants.first : null;
                if (variant == null) {
                  return const SizedBox.shrink();
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 6,
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF064E3B),
                                const Color(0xFF0F766E).withValues(alpha: 0.8),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            child: Text(
                              product.brand.substring(0, 2).toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${variant.gradeLevel.replaceAll('_', ' ')} • ${variant.colorPattern}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: const Color(0xFF475569)),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Text(
                                    'Rp ${variant.sellingPrice.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => '.')} ',
                                    style: const TextStyle(
                                      color: Color(0xFF064E3B),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          variant.stockQuantity >= 3
                                              ? const Color(0xFFDCFCE7)
                                              : variant.stockQuantity > 0
                                              ? const Color(0xFFFEF3C7)
                                              : const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      variant.stockQuantity >= 3
                                          ? 'Ready ${variant.stockQuantity}'
                                          : variant.stockQuantity > 0
                                          ? 'Kritis ${variant.stockQuantity}'
                                          : 'Habis',
                                      style: TextStyle(
                                        color:
                                            variant.stockQuantity >= 3
                                                ? const Color(0xFF15803D)
                                                : variant.stockQuantity > 0
                                                ? const Color(0xFFB45309)
                                                : const Color(0xFFB91C1C),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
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
                );
              }, childCount: products.isEmpty ? 1 : products.length),
            ),
          ],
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
            ? const Color(0xFF22C55E)
            : isCritical
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
          fontSize: 11,
          fontWeight: FontWeight.w700,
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
