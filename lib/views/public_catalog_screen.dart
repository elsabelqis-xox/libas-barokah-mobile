import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/product.dart';
import '../services/app_providers.dart';

enum _CatalogCategoryFilter {
  all('Semua'),
  peciRotan('Peci Rotan'),
  sarungLamiri('Sarung Lamiri'),
  sarungBhs('Sarung BHS'),
  sarungKetjubung('Sarung Ketjubung');

  const _CatalogCategoryFilter(this.label);
  final String label;
}

enum _PickupMethod {
  storePickup('Ambil di Toko'),
  expedition('Kirim Ekspedisi');

  const _PickupMethod(this.label);
  final String label;
}

class _CatalogItemEntry {
  const _CatalogItemEntry({required this.product, required this.variant});

  final Product product;
  final ProductVariant variant;
}

class _CartLine {
  const _CartLine({required this.entry, required this.quantity});

  final _CatalogItemEntry entry;
  final int quantity;

  _CartLine copyWith({int? quantity}) {
    return _CartLine(entry: entry, quantity: quantity ?? this.quantity);
  }
}

class PublicCatalogScreen extends StatefulWidget {
  const PublicCatalogScreen({super.key});

  @override
  State<PublicCatalogScreen> createState() => _PublicCatalogScreenState();
}

class _PublicCatalogScreenState extends State<PublicCatalogScreen> {
  static const String _storeWhatsAppNumber = '6287866141966';
  static const String _storeWhatsAppDisplay = '+62 878-6614-1966';
  static const String _storeBankAccountNumber = '646501013284536';
  static const List<String> _songkokSizes = ['5', '6', '7', '8', '9', '10'];

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _buyerNameController = TextEditingController();
  final NumberFormat _idrNumberFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: '',
    decimalDigits: 0,
  );

  String _searchQuery = '';
  _CatalogCategoryFilter _selectedCategory = _CatalogCategoryFilter.all;
  String? _selectedSize;
  _PickupMethod _pickupMethod = _PickupMethod.storePickup;
  final Map<String, _CartLine> _cart = <String, _CartLine>{};

  @override
  void dispose() {
    _searchController.dispose();
    _buyerNameController.dispose();
    super.dispose();
  }

  String _formatRupiah(double amount) {
    return 'Rp ${_idrNumberFormat.format(amount).trim()}';
  }

  String _formatGrade(String gradeLevel) {
    switch (gradeLevel.toLowerCase()) {
      case 'super_premium':
        return 'Super Premium';
      case 'premium':
        return 'Premium';
      default:
        return 'Standard';
    }
  }

  String _formatFabric(String fabricMaterial) {
    switch (fabricMaterial.toLowerCase()) {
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

  bool _matchesCategory(Product product, _CatalogCategoryFilter filter) {
    final text = '${product.name} ${product.brand}'.toLowerCase();
    switch (filter) {
      case _CatalogCategoryFilter.all:
        return true;
      case _CatalogCategoryFilter.peciRotan:
        return product.categoryId == 2 ||
            text.contains('peci') ||
            text.contains('rotan');
      case _CatalogCategoryFilter.sarungLamiri:
        return text.contains('lamiri');
      case _CatalogCategoryFilter.sarungBhs:
        return text.contains('bhs');
      case _CatalogCategoryFilter.sarungKetjubung:
        return text.contains('ketjubung') || text.contains('kecubung');
    }
  }

  bool _matchesSearch(Product product, ProductVariant variant, String query) {
    if (query.isEmpty) {
      return true;
    }
    final normalized = query.toLowerCase().replaceAll('nomor ', '').trim();
    final searchable =
        '${product.name} ${product.brand} ${variant.colorPattern} '
                '${_formatFabric(variant.fabricMaterial)} ${_formatGrade(variant.gradeLevel)} '
                'no ${variant.sizeNumber} ${variant.sizeNumber}'
            .toLowerCase();
    return searchable.contains(query.toLowerCase()) ||
        (normalized.isNotEmpty && searchable.contains(normalized));
  }

  List<_CatalogItemEntry> _buildFilteredEntries(List<Product> products) {
    final query = _searchQuery.trim();
    final entries = <_CatalogItemEntry>[];

    for (final product in products) {
      if (!_matchesCategory(product, _selectedCategory)) {
        continue;
      }
      for (final variant in product.variants) {
        if (_selectedSize != null && variant.sizeNumber != _selectedSize) {
          continue;
        }
        if (!_matchesSearch(product, variant, query)) {
          continue;
        }
        entries.add(_CatalogItemEntry(product: product, variant: variant));
      }
    }

    return entries;
  }

  bool _hasReadyStockForSize(List<Product> products, String size) {
    for (final product in products) {
      if (!_matchesCategory(product, _selectedCategory)) {
        continue;
      }
      for (final variant in product.variants) {
        if (variant.sizeNumber == size && variant.stockQuantity > 0) {
          return true;
        }
      }
    }
    return false;
  }

  int get _totalCartItems {
    var total = 0;
    for (final line in _cart.values) {
      total += line.quantity;
    }
    return total;
  }

  double get _totalCartPrice {
    var total = 0.0;
    for (final line in _cart.values) {
      total += line.entry.variant.sellingPrice * line.quantity;
    }
    return total;
  }

  void _addToCart(_CatalogItemEntry entry) {
    final variant = entry.variant;
    if (variant.stockQuantity <= 0) {
      return;
    }

    setState(() {
      final existing = _cart[variant.id];
      if (existing == null) {
        _cart[variant.id] = _CartLine(entry: entry, quantity: 1);
      } else if (existing.quantity < variant.stockQuantity) {
        _cart[variant.id] = existing.copyWith(quantity: existing.quantity + 1);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Maksimal stok tersedia untuk ${entry.product.name} (${variant.stockQuantity} pcs).',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
        return;
      }
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${entry.product.name} (No. ${variant.sizeNumber}) ditambahkan ke keranjang.',
          ),
          backgroundColor: const Color(0xFF064E3B),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _updateCartQuantity(String variantId, int delta, int maxStock) {
    setState(() {
      final existing = _cart[variantId];
      if (existing == null) {
        return;
      }
      final nextQty = existing.quantity + delta;
      if (nextQty <= 0) {
        _cart.remove(variantId);
      } else {
        _cart[variantId] = existing.copyWith(
          quantity: nextQty.clamp(1, maxStock),
        );
      }
    });
  }

  void _syncCartWithLatestInventory(List<Product> products) {
    final latestById = <String, _CatalogItemEntry>{};
    for (final product in products) {
      for (final variant in product.variants) {
        latestById[variant.id] = _CatalogItemEntry(
          product: product,
          variant: variant,
        );
      }
    }

    final keysToRemove = <String>[];
    for (final entry in _cart.entries) {
      final latest = latestById[entry.key];
      if (latest == null || latest.variant.stockQuantity <= 0) {
        keysToRemove.add(entry.key);
      } else {
        final clampedQty = entry.value.quantity.clamp(
          1,
          latest.variant.stockQuantity,
        );
        _cart[entry.key] = _CartLine(entry: latest, quantity: clampedQty);
      }
    }
    for (final key in keysToRemove) {
      _cart.remove(key);
    }
  }

  Future<void> _submitWhatsAppOrder() async {
    if (_cart.isEmpty) {
      return;
    }

    final itemsText = _cart.values
        .map((line) {
          final v = line.entry.variant;
          return '- ${line.entry.product.name} (${v.colorPattern}, No. ${v.sizeNumber}) x${line.quantity} = ${_formatRupiah(v.sellingPrice * line.quantity)}';
        })
        .join('\n');

    final buyerName = _buyerNameController.text.trim();
    final formattedTotal = _idrNumberFormat.format(_totalCartPrice).trim();

    final message =
        "Assalamu'alaikum Owner Toko Libas Barokah, saya mau konfirmasi pesanan dari Katalog Digital:\n"
        '$itemsText\n'
        'Total Transfer: Rp $formattedTotal\n'
        'Nama Pembeli: ${buyerName.isEmpty ? 'Pelanggan Katalog' : buyerName}\n'
        'Metode: ${_pickupMethod.label}\n\n'
        'Pembayaran via Transfer Bank BRI ($_storeBankAccountNumber).\n'
        'Berikut saya lampirkan bukti transfernya di bawah ini ya Kak! 🙏';

    final uri = Uri.parse(
      'https://wa.me/$_storeWhatsAppNumber?text=${Uri.encodeComponent(message)}',
    );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka WhatsApp di perangkat ini.'),
          backgroundColor: Color(0xFFB91C1C),
        ),
      );
    }
  }

  void _openCartBottomSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final cartLines = _cart.values.toList();
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.85,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Icon(
                            Icons.shopping_bag_rounded,
                            color: Color(0xFF064E3B),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Keranjang Pesanan Pelanggan',
                              style: TextStyle(
                                color: Color(0xFF064E3B),
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              '0% Biaya Admin',
                              style: TextStyle(
                                color: Color(0xFF047857),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (cartLines.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Text(
                            'Keranjang Anda masih kosong. Pilih produk dengan menekan tombol "+ Pesan".',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF64748B)),
                          ),
                        )
                      else
                        Flexible(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: cartLines.length,
                                  separatorBuilder:
                                      (_, __) => const Divider(height: 16),
                                  itemBuilder: (context, index) {
                              final line = cartLines[index];
                              final product = line.entry.product;
                              final variant = line.entry.variant;
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${variant.colorPattern} • No. ${variant.sizeNumber} • ${_formatRupiah(variant.sellingPrice)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        onPressed: () {
                                          _updateCartQuantity(
                                            variant.id,
                                            -1,
                                            variant.stockQuantity,
                                          );
                                          setSheetState(() {});
                                        },
                                        icon: const Icon(
                                          Icons.remove_circle_outline_rounded,
                                        ),
                                        color: const Color(0xFF64748B),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      Text(
                                        '${line.quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed:
                                            line.quantity <
                                                    variant.stockQuantity
                                                ? () {
                                                  _updateCartQuantity(
                                                    variant.id,
                                                    1,
                                                    variant.stockQuantity,
                                                  );
                                                  setSheetState(() {});
                                                }
                                                : null,
                                        icon: const Icon(
                                          Icons.add_circle_outline_rounded,
                                        ),
                                        color: const Color(0xFF064E3B),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _buyerNameController,
                          decoration: InputDecoration(
                            labelText: 'Nama Pembeli (Opsional)',
                            hintText: 'Contoh: Bapak Ahmad',
                            prefixIcon: const Icon(Icons.person_outline),
                            filled: true,
                            fillColor: const Color(0xFFF8FAFC),
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: Color(0xFFE2E8F0),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Metode Pengambilan',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF334155),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children:
                              _PickupMethod.values.map((method) {
                                final isSelected = _pickupMethod == method;
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right:
                                          method == _PickupMethod.storePickup
                                              ? 8
                                              : 0,
                                    ),
                                    child: ChoiceChip(
                                      label: SizedBox(
                                        width: double.infinity,
                                        child: Text(
                                          method.label,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                            color:
                                                isSelected
                                                    ? Colors.white
                                                    : const Color(0xFF064E3B),
                                          ),
                                        ),
                                      ),
                                      selected: isSelected,
                                      showCheckmark: false,
                                      selectedColor: const Color(0xFF064E3B),
                                      backgroundColor: const Color(0xFFF0FDF4),
                                      side: const BorderSide(
                                        color: Color(0xFFD1FAE5),
                                      ),
                                      onSelected: (_) {
                                        setState(() {
                                          _pickupMethod = method;
                                        });
                                        setSheetState(() {});
                                      },
                                    ),
                                  ),
                                );
                              }).toList(),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF4FBF7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFD1FAE5)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total Estimasi',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF334155),
                                ),
                              ),
                              Text(
                                _formatRupiah(_totalCartPrice),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                  color: Color(0xFF064E3B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFEFF6FF), Color(0xFFF8FAFC)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1D4ED8),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'BANK BRI',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Rekening Pembayaran Resmi',
                                      style: TextStyle(
                                        color: Color(0xFF1E3A8A),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _storeBankAccountNumber,
                                          style: TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: 1.0,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                        SizedBox(height: 2),
                                        Text(
                                          'a.n. Toko Libas Barokah',
                                          style: TextStyle(
                                            color: Color(0xFF475569),
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        const ClipboardData(
                                          text: _storeBankAccountNumber,
                                        ),
                                      );
                                      if (!mounted) return;
                                      ScaffoldMessenger.of(this.context)
                                        ..hideCurrentSnackBar()
                                        ..showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Nomor rekening BRI 646501013284536 berhasil disalin!',
                                            ),
                                            backgroundColor: Color(0xFF047857),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                    },
                                    icon: const Icon(Icons.copy, size: 16),
                                    label: const Text(
                                      'Salin Rekening',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: const Color(0xFF1D4ED8),
                                      backgroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Color(0xFF93C5FD),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 52,
                          child: ElevatedButton.icon(
                            onPressed: _submitWhatsAppOrder,
                            icon: const Icon(Icons.chat_rounded),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Pesan & Kirim Bukti Transfer ke WA Owner',
                                maxLines: 1,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF15803D),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Direct ke WhatsApp Owner ($_storeWhatsAppDisplay) • Bebas Biaya Admin 0%',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF047857),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _navigateToStaffLogin() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacementNamed('/login');
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<AppState>().products;
    _syncCartWithLatestInventory(products);
    final filteredEntries = _buildFilteredEntries(products);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF064E3B),
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo.png.jpeg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Katalog Toko Libas Barokah',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _navigateToStaffLogin,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text(
                'Keluar / Login Staf',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFFCD34D),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF064E3B), Color(0xFF0F766E)],
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: const Text(
                  'Pusat Grosir & Ecer Sarung Lamiri, BHS, Ketjubung & Peci Rotan Gorontalo • Stok Real-Time',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    _cart.isNotEmpty ? 104 : 24,
                  ),
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: 'Cari sarung Lamiri, BHS, peci nomor 7...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF064E3B),
                        ),
                        suffixIcon:
                            _searchQuery.isNotEmpty
                                ? IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                  icon: const Icon(Icons.close_rounded),
                                )
                                : null,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFFD1FAE5),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFFD1FAE5),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFF047857),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children:
                            _CatalogCategoryFilter.values.map((filter) {
                              final selected = _selectedCategory == filter;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(filter.label),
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
                                            : const Color(0xFF0F172A),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedCategory = filter;
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFD1FAE5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.straighten_rounded,
                                size: 18,
                                color: Color(0xFF064E3B),
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Cek Ketersediaan Ukuran (No. 5–10)',
                                  style: TextStyle(
                                    color: Color(0xFF064E3B),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (_selectedSize != null)
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      _selectedSize = null;
                                    });
                                  },
                                  child: const Text(
                                    'Reset',
                                    style: TextStyle(
                                      color: Color(0xFF047857),
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Semua'),
                                selected: _selectedSize == null,
                                showCheckmark: false,
                                selectedColor: const Color(0xFF064E3B),
                                backgroundColor: const Color(0xFFF8FAFC),
                                labelStyle: TextStyle(
                                  color:
                                      _selectedSize == null
                                          ? Colors.white
                                          : const Color(0xFF334155),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                                onSelected: (_) {
                                  setState(() {
                                    _selectedSize = null;
                                  });
                                },
                              ),
                              ..._songkokSizes.map((size) {
                                final isSelected = _selectedSize == size;
                                final hasStock = _hasReadyStockForSize(
                                  products,
                                  size,
                                );
                                return ChoiceChip(
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color:
                                              isSelected
                                                  ? const Color(0xFFFCD34D)
                                                  : (hasStock
                                                      ? const Color(0xFF10B981)
                                                      : const Color(
                                                        0xFFEF4444,
                                                      )),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text('No. $size'),
                                    ],
                                  ),
                                  selected: isSelected,
                                  showCheckmark: false,
                                  selectedColor: const Color(0xFF064E3B),
                                  backgroundColor: const Color(0xFFF8FAFC),
                                  labelStyle: TextStyle(
                                    color:
                                        isSelected
                                            ? Colors.white
                                            : const Color(0xFF0F172A),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                  onSelected: (_) {
                                    setState(() {
                                      _selectedSize = isSelected ? null : size;
                                    });
                                  },
                                );
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (filteredEntries.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 40,
                              color: Color(0xFF94A3B8),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Produk belum ditemukan untuk filter ini.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF475569),
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Coba ubah kata kunci pencarian atau pilih ukuran lain.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isWide = constraints.maxWidth >= 680;
                          final cardWidth =
                              isWide
                                  ? (constraints.maxWidth - 14) / 2
                                  : constraints.maxWidth;

                          return Wrap(
                            spacing: 14,
                            runSpacing: 14,
                            children:
                                filteredEntries.map((entry) {
                                  final inCartQty =
                                      _cart[entry.variant.id]?.quantity ?? 0;
                                  return SizedBox(
                                    width: cardWidth,
                                    child: _PublicProductCard(
                                      entry: entry,
                                      formattedPrice: _formatRupiah(
                                        entry.variant.sellingPrice,
                                      ),
                                      gradeLabel: _formatGrade(
                                        entry.variant.gradeLevel,
                                      ),
                                      fabricLabel: _formatFabric(
                                        entry.variant.fabricMaterial,
                                      ),
                                      inCartQuantity: inCartQty,
                                      onAddPressed: () => _addToCart(entry),
                                    ),
                                  );
                                }).toList(),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          _cart.isEmpty
              ? null
              : Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: const Border(
                    top: BorderSide(color: Color(0xFFD1FAE5)),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF064E3B).withValues(alpha: 0.12),
                      blurRadius: 18,
                      offset: const Offset(0, -6),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 960),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$_totalCartItems item dipilih • 0% Biaya Admin',
                                  style: const TextStyle(
                                    color: Color(0xFF047857),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  _formatRupiah(_totalCartPrice),
                                  style: const TextStyle(
                                    color: Color(0xFF064E3B),
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: _openCartBottomSheet,
                            icon: const Icon(Icons.shopping_bag_rounded),
                            label: const Text(
                              'Keranjang & WA',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF064E3B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
    );
  }
}

class _PublicProductCard extends StatelessWidget {
  const _PublicProductCard({
    required this.entry,
    required this.formattedPrice,
    required this.gradeLabel,
    required this.fabricLabel,
    required this.inCartQuantity,
    required this.onAddPressed,
  });

  final _CatalogItemEntry entry;
  final String formattedPrice;
  final String gradeLabel;
  final String fabricLabel;
  final int inCartQuantity;
  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    final product = entry.product;
    final variant = entry.variant;

    final String statusLabel;
    final Color statusColor;
    final Color statusBg;
    if (variant.isSoldOut) {
      statusLabel = 'Habis';
      statusColor = const Color(0xFFDC2626);
      statusBg = const Color(0xFFFEE2E2);
    } else if (variant.isCritical) {
      statusLabel = 'Stok Terbatas (${variant.stockQuantity})';
      statusColor = const Color(0xFFB45309);
      statusBg = const Color(0xFFFEF3C7);
    } else {
      statusLabel = 'Ready Stock';
      statusColor = const Color(0xFF047857);
      statusBg = const Color(0xFFECFDF5);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.brand} • $gradeLabel',
                      style: const TextStyle(
                        color: Color(0xFF047857),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      product.name,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _InfoTag(
                icon: Icons.palette_outlined,
                label: variant.colorPattern,
              ),
              _InfoTag(icon: Icons.texture_rounded, label: fabricLabel),
              _InfoTag(
                icon: Icons.straighten_rounded,
                label: 'No. ${variant.sizeNumber}',
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  formattedPrice,
                  style: const TextStyle(
                    color: Color(0xFF064E3B),
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: variant.isSoldOut ? null : onAddPressed,
                icon: Icon(
                  variant.isSoldOut
                      ? Icons.block_rounded
                      : Icons.add_shopping_cart_rounded,
                  size: 18,
                ),
                label: Text(
                  variant.isSoldOut
                      ? 'Habis'
                      : (inCartQuantity > 0
                          ? '+ Pesan ($inCartQuantity)'
                          : '+ Pesan'),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF064E3B),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE2E8F0),
                  disabledForegroundColor: const Color(0xFF64748B),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: const Color(0xFF475569)),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
