import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';

class CatalogInventoryScreen extends StatelessWidget {
  const CatalogInventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final products = context.watch<AppState>().products;
    final sarungProducts = products.where((p) => p.categoryId == 1).toList();
    final peciProducts = products.where((p) => p.categoryId == 2).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Katalog & Inventory',
                      style: Theme.of(
                        context,
                      ).textTheme.headlineSmall?.copyWith(
                        color: const Color(0xFF064E3B),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showAddProductDialog(context),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Tambah Stok'),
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
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _BrandSection(
                title: 'Sarung Brand',
                products: sarungProducts,
                accent: const Color(0xFF064E3B),
              ),
              const SizedBox(height: 18),
              _BrandSection(
                title: 'Peci Grade',
                products: peciProducts,
                accent: const Color(0xFFD97706),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddProductDialog(BuildContext context) async {
    final nameController = TextEditingController();
    final brandController = TextEditingController(text: 'Sarung Lamiri');
    final sizeController = TextEditingController(text: '8');
    final stockController = TextEditingController(text: '10');
    final priceController = TextEditingController(text: '250000');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tambah Produk / Stok Baru'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama Produk'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: brandController,
                  decoration: const InputDecoration(labelText: 'Brand / Merek'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sizeController,
                  decoration: const InputDecoration(labelText: 'Ukuran / Size'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stockController,
                  decoration: const InputDecoration(labelText: 'Jumlah Stok'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceController,
                  decoration: const InputDecoration(labelText: 'Harga Jual'),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final brand = brandController.text.trim();
                final size = sizeController.text.trim();
                final stock = int.tryParse(stockController.text) ?? 0;
                final price = double.tryParse(priceController.text) ?? 0;
                if (name.isEmpty ||
                    brand.isEmpty ||
                    size.isEmpty ||
                    stock <= 0 ||
                    price <= 0) {
                  return;
                }
                context.read<AppState>().addInventoryProduct(
                  name: name,
                  brand: brand,
                  size: size,
                  stock: stock,
                  price: price,
                );
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stok berhasil ditambahkan.')),
      );
    }
  }
}

class _BrandSection extends StatelessWidget {
  const _BrandSection({
    required this.title,
    required this.products,
    required this.accent,
  });

  final String title;
  final List<Product> products;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final brandGroups = <String, List<Product>>{};
    for (final product in products) {
      brandGroups.putIfAbsent(product.brand, () => []).add(product);
    }

    final rows = brandGroups.entries.toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.green.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: const Color(0xFF064E3B),
            ),
          ),
          const SizedBox(height: 14),
          if (rows.isEmpty)
            const Text('Belum ada data produk untuk kategori ini.')
          else
            ...rows.map((entry) {
              final productCount = entry.value.length;
              final totalStock = entry.value.fold<int>(
                0,
                (sum, product) =>
                    sum +
                    product.variants.fold<int>(
                      0,
                      (inner, variant) => inner + variant.stockQuantity,
                    ),
              );
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          entry.key.substring(0, 2).toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$productCount produk • $totalStock pcs tersedia',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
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
                          color:
                              totalStock > 0
                                  ? const Color(0xFF065F46)
                                  : const Color(0xFFB91C1C),
                          fontWeight: FontWeight.w800,
                        ),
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
