import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/product.dart';
import '../services/app_providers.dart';

enum _ShowcaseCategory {
  all('Semua'),
  peciRotan('Peci Rotan'),
  sarungLamiri('Sarung Lamiri'),
  sarungKetjubung('Sarung Ketjubung');

  const _ShowcaseCategory(this.label);
  final String label;
}

enum _PickupMethod {
  storePickup('Ambil di Toko'),
  expedition('Kirim Ekspedisi');

  const _PickupMethod(this.label);
  final String label;
}

class _ShowcaseCartLine {
  const _ShowcaseCartLine({
    required this.key,
    required this.product,
    required this.variant,
    required this.quantity,
    this.selectedSize,
    this.buyerNote = '',
  });

  final String key;
  final Product product;
  final ProductVariant variant;
  final int quantity;
  final String? selectedSize;
  final String buyerNote;

  double get subtotal => variant.sellingPrice * quantity;

  _ShowcaseCartLine copyWith({int? quantity}) {
    return _ShowcaseCartLine(
      key: key,
      product: product,
      variant: variant,
      quantity: quantity ?? this.quantity,
      selectedSize: selectedSize,
      buyerNote: buyerNote,
    );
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
  static const String _storeBankAccountOwner = 'Toko Libas Barokah';

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _buyerNameController = TextEditingController();
  final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  String _searchQuery = '';
  _ShowcaseCategory _selectedCategory = _ShowcaseCategory.all;
  _PickupMethod _pickupMethod = _PickupMethod.storePickup;
  final Map<String, _ShowcaseCartLine> _cart = <String, _ShowcaseCartLine>{};

  @override
  void dispose() {
    _searchController.dispose();
    _buyerNameController.dispose();
    super.dispose();
  }

  int get _totalCartPcs =>
      _cart.values.fold<int>(0, (sum, line) => sum + line.quantity);

  double get _totalCartAmount =>
      _cart.values.fold<double>(0, (sum, line) => sum + line.subtotal);

  bool _matchesCategory(Product product, _ShowcaseCategory filter) {
    final text = '${product.name} ${product.brand}'.toLowerCase();
    switch (filter) {
      case _ShowcaseCategory.all:
        return true;
      case _ShowcaseCategory.peciRotan:
        return product.isPeciRotan;
      case _ShowcaseCategory.sarungLamiri:
        return text.contains('lamiri');
      case _ShowcaseCategory.sarungKetjubung:
        return text.contains('ketjubung') || text.contains('kecubung');
    }
  }

  List<Product> _filterProducts(List<Product> allProducts) {
    final query = _searchQuery.trim().toLowerCase();
    return allProducts.where((product) {
      if (!_matchesCategory(product, _selectedCategory)) return false;
      if (query.isEmpty) return true;
      final haystack = [
        product.name,
        product.brand,
        product.productType,
        product.materialLabel,
        product.description,
        ...product.variants.map((v) => v.colorPattern),
      ].join(' ').toLowerCase();
      return haystack.contains(query);
    }).toList();
  }

  void _addToGuestCart({
    required Product product,
    required ProductVariant variant,
    required int quantity,
    String? selectedSize,
    String buyerNote = '',
  }) {
    final trimmedNote = buyerNote.trim();
    final key = '${variant.id}::${selectedSize ?? ''}::$trimmedNote';
    final existing = _cart[key];
    final maxStock = variant.stockQuantity;
    if (maxStock <= 0) return;

    final nextQty = ((existing?.quantity ?? 0) + quantity).clamp(1, maxStock);
    setState(() {
      _cart[key] = _ShowcaseCartLine(
        key: key,
        product: product,
        variant: variant,
        quantity: nextQty,
        selectedSize: selectedSize,
        buyerNote: trimmedNote,
      );
    });
  }

  void _showVariantSelectorSheet(Product product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _VariantSelectorBottomSheet(
          product: product,
          idrFormat: _idrFormat,
          onConfirm: ({
            required ProductVariant variant,
            required int quantity,
            required String? selectedSize,
            required String buyerNote,
            required bool buyNow,
          }) {
            _addToGuestCart(
              product: product,
              variant: variant,
              quantity: quantity,
              selectedSize: selectedSize,
              buyerNote: buyerNote,
            );
            Navigator.pop(sheetContext);

            if (buyNow) {
              _showCartAndWhatsAppSheet();
            } else if (mounted) {
              final sizePart =
                  selectedSize != null && selectedSize.isNotEmpty
                      ? ' • No. $selectedSize'
                      : '';
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(
                      '${product.name} (${variant.colorPattern}$sizePart) ×$quantity masuk keranjang.',
                    ),
                    backgroundColor: const Color(0xFF047857),
                    behavior: SnackBarBehavior.floating,
                    action: SnackBarAction(
                      label: 'Lihat',
                      textColor: const Color(0xFFFCD34D),
                      onPressed: _showCartAndWhatsAppSheet,
                    ),
                  ),
                );
            }
          },
        );
      },
    );
  }

  void _showCartAndWhatsAppSheet() {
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
            final lines = _cart.values.toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.78,
              minChildSize: 0.48,
              maxChildSize: 0.94,
              builder: (context, scrollController) {
                return SafeArea(
                  top: false,
                  child: Column(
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
                        padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Keranjang & Pesan WA',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF064E3B),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(sheetContext),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          padding: const EdgeInsets.all(16),
                          children: [
                            if (lines.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: const Column(
                                  children: [
                                    Icon(
                                      Icons.shopping_bag_outlined,
                                      size: 36,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Keranjang masih kosong',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Ketuk salah satu produk untuk memilih varian & ukuran.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else ...[
                              ...lines.map((line) {
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: _AssetThumb(
                                          path: line.variant.imagePath,
                                          width: 56,
                                          height: 56,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              line.product.name,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF0F172A),
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              line.selectedSize != null &&
                                                      line
                                                          .selectedSize!
                                                          .isNotEmpty
                                                  ? '${line.variant.colorPattern} • No. ${line.selectedSize}'
                                                  : line.variant.colorPattern,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Color(0xFF047857),
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (line.buyerNote.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 2,
                                                ),
                                                child: Text(
                                                  'Catatan: ${line.buyerNote}',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    color: Color(0xFF64748B),
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                                ),
                                              ),
                                            const SizedBox(height: 6),
                                            Wrap(
                                              spacing: 8,
                                              runSpacing: 4,
                                              alignment:
                                                  WrapAlignment.spaceBetween,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  _idrFormat.format(
                                                    line.subtotal,
                                                  ),
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: Color(0xFF064E3B),
                                                  ),
                                                ),
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    _MiniQtyBtn(
                                                      icon:
                                                          Icons.remove_rounded,
                                                      onTap: () {
                                                        setState(() {
                                                          if (line.quantity <=
                                                              1) {
                                                            _cart.remove(
                                                              line.key,
                                                            );
                                                          } else {
                                                            _cart[line
                                                                .key] = line
                                                                .copyWith(
                                                                  quantity:
                                                                      line.quantity -
                                                                      1,
                                                                );
                                                          }
                                                        });
                                                        setSheetState(() {});
                                                      },
                                                    ),
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 8,
                                                          ),
                                                      child: Text(
                                                        '${line.quantity}',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                    _MiniQtyBtn(
                                                      icon: Icons.add_rounded,
                                                      onTap:
                                                          line.quantity <
                                                                  line
                                                                      .variant
                                                                      .stockQuantity
                                                              ? () {
                                                                setState(() {
                                                                  _cart[line
                                                                      .key] = line.copyWith(
                                                                    quantity:
                                                                        line.quantity +
                                                                        1,
                                                                  );
                                                                });
                                                                setSheetState(
                                                                  () {},
                                                                );
                                                              }
                                                              : null,
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFA7F3D0),
                                  ),
                                ),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      'Total ($_totalCartPcs pcs)',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF065F46),
                                      ),
                                    ),
                                    Text(
                                      _idrFormat.format(_totalCartAmount),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF064E3B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextField(
                                controller: _buyerNameController,
                                decoration: InputDecoration(
                                  labelText: 'Nama Pembeli (Opsional)',
                                  hintText: 'Contoh: Kak Ahmad',
                                  prefixIcon: const Icon(Icons.person_outline),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFC),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                children:
                                    _PickupMethod.values.map((method) {
                                      final selected = _pickupMethod == method;
                                      return ChoiceChip(
                                        label: Text(method.label),
                                        selected: selected,
                                        selectedColor: const Color(0xFF064E3B),
                                        labelStyle: TextStyle(
                                          color:
                                              selected
                                                  ? Colors.white
                                                  : const Color(0xFF064E3B),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                        showCheckmark: false,
                                        onSelected: (_) {
                                          setState(
                                            () => _pickupMethod = method,
                                          );
                                          setSheetState(() {});
                                        },
                                      );
                                    }).toList(),
                              ),
                            ],
                            const SizedBox(height: 14),
                            // Official Bank BRI copyable card (always visible)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFBFDBFE),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1D4ED8),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Text(
                                          'BANK BRI',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Expanded(
                                        child: Text(
                                          'a.n. $_storeBankAccountOwner',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF1E3A8A),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      const Text(
                                        _storeBankAccountNumber,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF0F172A),
                                          letterSpacing: 0.6,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () {
                                          Clipboard.setData(
                                            const ClipboardData(
                                              text: _storeBankAccountNumber,
                                            ),
                                          );
                                          ScaffoldMessenger.of(this.context)
                                            ..hideCurrentSnackBar()
                                            ..showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Nomor rekening BRI $_storeBankAccountNumber berhasil disalin!',
                                                ),
                                                backgroundColor: Color(
                                                  0xFF047857,
                                                ),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                              ),
                                            );
                                        },
                                        icon: const Icon(
                                          Icons.copy_rounded,
                                          size: 15,
                                        ),
                                        label: const Text('Salin Rekening'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(
                                            0xFF1D4ED8,
                                          ),
                                          side: const BorderSide(
                                            color: Color(0xFF93C5FD),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'WA Resmi Owner: $_storeWhatsAppDisplay • Bebas Biaya Admin 0%',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF475569),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed:
                                lines.isEmpty
                                    ? null
                                    : () => _sendOrderToWhatsApp(lines),
                            icon: const Icon(Icons.chat_rounded, size: 19),
                            label: const FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Pesan & Kirim Bukti Transfer ke WA Owner',
                                maxLines: 1,
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF059669),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _sendOrderToWhatsApp(List<_ShowcaseCartLine> lines) async {
    final buyerName =
        _buyerNameController.text.trim().isEmpty
            ? 'Pelanggan'
            : _buyerNameController.text.trim();
    final itemLines = lines
        .map((line) {
          final sizePart =
              line.selectedSize != null && line.selectedSize!.isNotEmpty
                  ? ' (No. ${line.selectedSize})'
                  : '';
          final notePart =
              line.buyerNote.isNotEmpty ? '\n   Catatan: ${line.buyerNote}' : '';
          return '- ${line.product.name} — ${line.variant.colorPattern}$sizePart ×${line.quantity} = ${_idrFormat.format(line.subtotal)}$notePart';
        })
        .join('\n');

    final message = '''
Assalamu'alaikum Toko Libas Barokah, saya $buyerName ingin memesan:
$itemLines

Total: ${_idrFormat.format(_totalCartAmount)}
Metode: ${_pickupMethod.label}
Pembayaran: Transfer Bank BRI $_storeBankAccountNumber a.n. $_storeBankAccountOwner (Bebas Biaya Admin 0%)

Mohon info ketersediaan & konfirmasi ya Kak. Terima kasih!
'''.trim();

    final uri = Uri.parse(
      'https://wa.me/$_storeWhatsAppNumber?text=${Uri.encodeComponent(message)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka WhatsApp di perangkat ini.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _launchExternalStoreLink({
    required String label,
    required String rawUrl,
  }) async {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (trimmed.isEmpty || uri == null || !uri.hasScheme) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Tautan $label belum diisi di menu Pengaturan.'),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      return;
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka tautan $label di perangkat ini.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  Future<void> _launchOwnerWhatsAppChat(String rawPhone) async {
    final normalized = AppState.normalizeIndonesianPhone(rawPhone);
    if (normalized.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Nomor WhatsApp Owner belum diisi di menu Pengaturan.',
            ),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      return;
    }

    const intro =
        'Halo Toko Libas Barokah, saya mau tanya-tanya produk yang ready.';
    final uri = Uri.parse(
      'https://wa.me/$normalized?text=${Uri.encodeComponent(intro)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat membuka WhatsApp di perangkat ini.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final allProducts = appState.products;
    final tiktokUrl = appState.tiktokStoreUrl;
    final shopeeUrl = appState.shopeeStoreUrl;
    final ownerWa = appState.ownerWhatsAppNumber;
    final filteredProducts = _filterProducts(allProducts);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Color(0xFF064E3B),
                            ),
                            tooltip: 'Kembali',
                          ),
                          ClipOval(
                            child: Image.asset(
                              'assets/images/logo.png.jpeg',
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (_, __, ___) => const CircleAvatar(
                                    radius: 18,
                                    backgroundColor: Color(0xFF064E3B),
                                    child: Icon(
                                      Icons.storefront_rounded,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Katalog Toko Libas Barokah',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                                Text(
                                  'Pilih produk & varian • Direct WA 0% Fee',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged:
                                  (value) =>
                                      setState(() => _searchQuery = value),
                              style: const TextStyle(fontSize: 13.5),
                              decoration: InputDecoration(
                                hintText: 'Cari peci, sarung, motif...',
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: Color(0xFF064E3B),
                                ),
                                suffixIcon:
                                    _searchQuery.isNotEmpty
                                        ? IconButton(
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                          ),
                                        )
                                        : null,
                                filled: true,
                                fillColor: const Color(0xFFF4FBF7),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD1FAE5),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD1FAE5),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _showCartAndWhatsAppSheet,
                            icon: const Icon(
                              Icons.shopping_bag_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _totalCartPcs > 0
                                  ? 'Keranjang ($_totalCartPcs)'
                                  : 'Keranjang & WA',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF064E3B),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children:
                              _ShowcaseCategory.values.map((category) {
                                final selected = _selectedCategory == category;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(
                                      category.label,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            selected
                                                ? Colors.white
                                                : const Color(0xFF064E3B),
                                      ),
                                    ),
                                    selected: selected,
                                    showCheckmark: false,
                                    selectedColor: const Color(0xFF064E3B),
                                    backgroundColor: const Color(0xFFF4FBF7),
                                    side: BorderSide(
                                      color:
                                          selected
                                              ? const Color(0xFF064E3B)
                                              : const Color(0xFFD1FAE5),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    onSelected:
                                        (_) => setState(
                                          () => _selectedCategory = category,
                                        ),
                                  ),
                                );
                              }).toList(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'Kunjungi toko:',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            _MarketplaceLinkChip(
                              icon: Icons.music_note_rounded,
                              label: 'TikTok Shop',
                              bg: const Color(0xFF0F172A),
                              fg: Colors.white,
                              iconColor: const Color(0xFFFB7185),
                              onTap:
                                  () => _launchExternalStoreLink(
                                    label: 'TikTok Shop',
                                    rawUrl: tiktokUrl,
                                  ),
                            ),
                            _MarketplaceLinkChip(
                              icon: Icons.shopping_bag_rounded,
                              label: 'Shopee',
                              bg: const Color(0xFFFFF7ED),
                              fg: const Color(0xFF9A3412),
                              iconColor: const Color(0xFFEA580C),
                              borderColor: const Color(0xFFFDBA74),
                              onTap:
                                  () => _launchExternalStoreLink(
                                    label: 'Shopee',
                                    rawUrl: shopeeUrl,
                                  ),
                            ),
                            _MarketplaceLinkChip(
                              icon: Icons.chat_rounded,
                              label: 'Chat WA Owner',
                              bg: const Color(0xFFF0FDF4),
                              fg: const Color(0xFF166534),
                              iconColor: const Color(0xFF16A34A),
                              borderColor: const Color(0xFF86EFAC),
                              onTap: () => _launchOwnerWhatsAppChat(ownerWa),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Product Grid (1 card = 1 Parent Product ala TikTok Showcase)
                Expanded(
                  child:
                      filteredProducts.isEmpty
                          ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                'Produk tidak ditemukan. Coba kata kunci atau kategori lain.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFF64748B)),
                              ),
                            ),
                          )
                          : LayoutBuilder(
                            builder: (context, constraints) {
                              final width = constraints.maxWidth;
                              final crossAxisCount =
                                  width >= 960
                                      ? 4
                                      : width >= 660
                                      ? 3
                                      : 2;
                              final spacing = width < 380 ? 10.0 : 14.0;
                              final cardWidth =
                                  (width - spacing * (crossAxisCount + 1)) /
                                  crossAxisCount;
                              final mainAxisExtent =
                                  cardWidth + (width < 420 ? 182.0 : 168.0);

                              return GridView.builder(
                                padding: EdgeInsets.all(spacing),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: crossAxisCount,
                                      crossAxisSpacing: spacing,
                                      mainAxisSpacing: spacing,
                                      mainAxisExtent: mainAxisExtent,
                                    ),
                                itemCount: filteredProducts.length,
                                itemBuilder: (context, index) {
                                  final product = filteredProducts[index];
                                  return _ShowcaseProductCard(
                                    product: product,
                                    idrFormat: _idrFormat,
                                    onTap:
                                        () =>
                                            _showVariantSelectorSheet(product),
                                  );
                                },
                              );
                            },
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

class _ShowcaseProductCard extends StatelessWidget {
  const _ShowcaseProductCard({
    required this.product,
    required this.idrFormat,
    required this.onTap,
  });

  final Product product;
  final NumberFormat idrFormat;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final price = product.minPrice;
    final originalPrice = product.minOriginalPrice;
    final discountPercent =
        originalPrice != null && originalPrice > price
            ? (((originalPrice - price) / originalPrice) * 100).round()
            : 0;
    final totalStock = product.totalStock;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cover Image
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(15),
                        ),
                        child: _AssetThumb(
                          path: product.coverImagePath,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    if (discountPercent > 0)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE11D48),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '-$discountPercent%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    if (product.galleryImages.length > 1)
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.collections_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '${product.galleryImages.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: [
                          if (product.productType.isNotEmpty)
                            _TagBadge(
                              label: product.productType,
                              bg: const Color(0xFFECFDF5),
                              fg: const Color(0xFF065F46),
                            ),
                          if (product.materialLabel.isNotEmpty)
                            _TagBadge(
                              label: product.materialLabel,
                              bg: const Color(0xFFF1F5F9),
                              fg: const Color(0xFF334155),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        idrFormat.format(price),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF064E3B),
                        ),
                      ),
                      if (originalPrice != null && originalPrice > price)
                        Text(
                          idrFormat.format(originalPrice),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF94A3B8),
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        '${product.variants.length} varian • ${totalStock > 0 ? 'Stok $totalStock' : 'Habis'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color:
                              totalStock > 0
                                  ? const Color(0xFF047857)
                                  : const Color(0xFFDC2626),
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
  }
}

class _VariantSelectorBottomSheet extends StatefulWidget {
  const _VariantSelectorBottomSheet({
    required this.product,
    required this.idrFormat,
    required this.onConfirm,
  });

  final Product product;
  final NumberFormat idrFormat;
  final void Function({
    required ProductVariant variant,
    required int quantity,
    required String? selectedSize,
    required String buyerNote,
    required bool buyNow,
  })
  onConfirm;

  @override
  State<_VariantSelectorBottomSheet> createState() =>
      _VariantSelectorBottomSheetState();
}

class _VariantSelectorBottomSheetState
    extends State<_VariantSelectorBottomSheet> {
  final TextEditingController _noteController = TextEditingController();
  late ProductVariant _selectedVariant;
  String? _selectedSize;
  int _quantity = 1;
  bool _showGalleryMode = false;
  int _galleryIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedVariant =
        widget.product.variants.firstWhere(
          (v) => v.stockQuantity > 0,
          orElse: () => widget.product.variants.first,
        );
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
                    child: _AssetThumb(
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
                        _TagBadge(
                          label:
                              maxStock > 0
                                  ? 'Sisa $maxStock saja'
                                  : 'Stok habis',
                          bg:
                              maxStock > 2
                                  ? const Color(0xFFECFDF5)
                                  : const Color(0xFFFEF2F2),
                          fg:
                              maxStock > 2
                                  ? const Color(0xFF047857)
                                  : const Color(0xFFB91C1C),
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
                    // Peci Rotan gallery slide preview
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
                                  child: _AssetThumb(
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

                    // Variant Color/Motif Thumbnail Grid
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
                                                  child: _AssetThumb(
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

                    // Peci Rotan Sizes + Size Guide + Buyer Note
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
                    // Quantity Stepper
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
                            _MiniQtyBtn(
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
                            _MiniQtyBtn(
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
                                buyNow: false,
                              ),
                      icon: const Icon(
                        Icons.shopping_cart_outlined,
                        size: 17,
                      ),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('+ Keranjang'),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF064E3B),
                        side: const BorderSide(color: Color(0xFF064E3B)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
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
                                buyNow: true,
                              ),
                      icon: const Icon(Icons.flash_on_rounded, size: 17),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Beli Sekarang'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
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

class _MarketplaceLinkChip extends StatelessWidget {
  const _MarketplaceLinkChip({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.iconColor,
    required this.onTap,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final Color iconColor;
  final Color? borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border:
                borderColor != null ? Border.all(color: borderColor!) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13.5, color: iconColor),
              const SizedBox(width: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: fg,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 3),
              Icon(Icons.open_in_new_rounded, size: 11, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssetThumb extends StatelessWidget {
  const _AssetThumb({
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

class _TagBadge extends StatelessWidget {
  const _TagBadge({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _MiniQtyBtn extends StatelessWidget {
  const _MiniQtyBtn({required this.icon, required this.onTap});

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
