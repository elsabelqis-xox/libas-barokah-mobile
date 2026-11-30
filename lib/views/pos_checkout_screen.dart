import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/customer.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import '../services/app_providers.dart';
import '../widgets/store_logo_avatar.dart';

class PosCheckoutScreen extends StatefulWidget {
  const PosCheckoutScreen({super.key});

  @override
  State<PosCheckoutScreen> createState() => _PosCheckoutScreenState();
}

class _PosCheckoutScreenState extends State<PosCheckoutScreen> {
  static const String _tiktokStoreUrl =
      'https://www.tiktok.com/@libasbarokah?_r=1&_t=ZS-9B5AV2xTZDC';
  static const String _shopeeStoreUrl = 'https://id.shp.ee/Kzwym7k4';

  final NumberFormat currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final TextEditingController _tiktokOrderController = TextEditingController();
  final TextEditingController _shopeeOrderController = TextEditingController();

  ChannelType get selectedChannel => context.watch<AppState>().channel;

  AppState get appState => context.read<AppState>();

  Customer? get selectedCustomer => context.watch<AppState>().selectedCustomer;

  List<Map<String, dynamic>> get _cart => context.watch<AppState>().cart;

  Transaction get currentTransaction {
    final items =
        _cart.map((item) {
          final variant = item['variant'] as ProductVariant;
          final quantity = item['quantity'] as int;
          return TransactionItem(variant: variant, quantity: quantity);
        }).toList();

    return Transaction(
      items: items,
      channelType: selectedChannel,
      createdAt: DateTime.now(),
      customerName: selectedCustomer?.name ?? 'Customer Walk-in',
    );
  }

  @override
  void dispose() {
    _tiktokOrderController.dispose();
    _shopeeOrderController.dispose();
    super.dispose();
  }

  void _updateQuantity(ProductVariant variant, int delta) {
    context.read<AppState>().updateCartQuantity(variant, delta);
  }

  Future<void> _launchStoreLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _launchWhatsAppDraft() async {
    var customerName = selectedCustomer?.name;
    var customerPhone = selectedCustomer?.phone;

    if (customerName == null || customerPhone == null) {
      final result = await showDialog<Map<String, String>>(
        context: context,
        builder: (dialogContext) {
          final nameController = TextEditingController();
          final phoneController = TextEditingController();
          return AlertDialog(
            title: const Text('Tambah Pelanggan untuk WA Draft'),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Pelanggan',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  final phone = phoneController.text.trim();
                  if (name.isEmpty || phone.isEmpty) {
                    return;
                  }
                  appState.addCustomer(name: name, phone: phone);
                  Navigator.pop(dialogContext, {'name': name, 'phone': phone});
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      );

      if (result == null || !mounted) {
        return;
      }
      customerName = result['name'];
      customerPhone = result['phone'];
    }

    final transaction = currentTransaction;
    final normalizedPhone = (customerPhone ?? '6287866141966').replaceAll(
      RegExp(r'\D'),
      '',
    );
    final message = '''
Assalamu'alaikum Kak $customerName, terima kasih telah berbelanja di Toko Libas Barokah:
${transaction.items.map((item) => '- ${item.variant.colorPattern} ${item.variant.sizeNumber} x${item.quantity} = ${currencyFormatter.format(item.grossTotal)}').join('\n')}

Total tagihan: ${currencyFormatter.format(transaction.grossTotal - transaction.marketplaceFee)}
Bebas Biaya Admin.
Rekening pembayaran resmi toko:
Bank BRI • 646501013284536 • a.n. Toko Libas Barokah
WhatsApp Resmi Owner: +62 878-6614-1966

Terima kasih atas kepercayaan Anda.
''';

    final uri = Uri.parse(
      'https://wa.me/$normalizedPhone?text=${Uri.encodeComponent(message.trim())}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tidak dapat membuka WhatsApp di perangkat ini.'),
        ),
      );
    }
  }

  Future<void> _applyStockDeduction() async {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keranjang kosong, tidak ada transaksi.')),
      );
      return;
    }

    final transaction = currentTransaction;
    context.read<AppState>().completeTransaction(transaction);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Transaksi Berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Channel: ${selectedChannel.label}'),
              Text('Customer: ${transaction.customerName}'),
              const SizedBox(height: 8),
              Text(
                'Gross: ${currencyFormatter.format(transaction.grossTotal)}',
              ),
              Text(
                'Fee Marketplace: ${currencyFormatter.format(transaction.marketplaceFee)}',
              ),
              if (appState.isOwner)
                Text(
                  'Net Profit: ${currencyFormatter.format(transaction.netProfit)}',
                ),
              const SizedBox(height: 8),
              const Text(
                'Stok fisik berhasil dipotong dan cart otomatis dibersihkan.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showAddCustomerDialog() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final typeController = ValueNotifier(CustomerType.reguler);

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tambah Customer Baru'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Nama Customer'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp',
                  ),
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<CustomerType>(
                  valueListenable: typeController,
                  builder: (context, type, _) {
                    return DropdownButtonFormField<CustomerType>(
                      value: type,
                      decoration: const InputDecoration(labelText: 'Tipe'),
                      items:
                          CustomerType.values
                              .map(
                                (customerType) => DropdownMenuItem(
                                  value: customerType,
                                  child: Text(customerType.label),
                                ),
                              )
                              .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          typeController.value = value;
                        }
                      },
                    );
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final phone = phoneController.text.trim();
                if (name.isEmpty || phone.isEmpty) {
                  return;
                }
                appState.addCustomer(
                  name: name,
                  phone: phone,
                  type: typeController.value,
                );
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Customer berhasil ditambahkan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final transaction = currentTransaction;
    final isOwner = appState.isOwner;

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
                  StoreLogoAvatar(42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Omnichannel POS',
                          style: Theme.of(
                            context,
                          ).textTheme.headlineSmall?.copyWith(
                            color: const Color(0xFF064E3B),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Toko Libas Barokah • @libasbarokah',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SegmentedButton<ChannelType>(
                segments: const [
                  ButtonSegment<ChannelType>(
                    value: ChannelType.offlineStore,
                    icon: Icon(Icons.store),
                    label: Text('Toko Offline'),
                  ),
                  ButtonSegment<ChannelType>(
                    value: ChannelType.tiktokLive,
                    icon: Icon(Icons.music_note),
                    label: Text('TikTok Live'),
                  ),
                  ButtonSegment<ChannelType>(
                    value: ChannelType.shopeeOrder,
                    icon: Icon(Icons.shopping_bag),
                    label: Text('Shopee'),
                  ),
                  ButtonSegment<ChannelType>(
                    value: ChannelType.whatsappDirect,
                    icon: Icon(Icons.chat),
                    label: Text('Direct WA'),
                  ),
                ],
                selected: {selectedChannel},
                onSelectionChanged: (selection) {
                  context.read<AppState>().setChannel(selection.first);
                },
              ),
              if (selectedChannel == ChannelType.tiktokLive) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(
                            Icons.music_note_rounded,
                            size: 18,
                            color: Color(0xFFFCD34D),
                          ),
                          SizedBox(width: 8),
                          Text(
                            '@libasbarokah',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _launchStoreLink(_tiktokStoreUrl),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Kunjungi Profil TikTok Toko ↗'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFCD34D),
                            foregroundColor: const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _tiktokOrderController,
                        decoration: const InputDecoration(
                          labelText: 'ID Pesanan / Nama Akun Penonton Live',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (selectedChannel == ChannelType.shopeeOrder) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFF59E0B)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: const [
                          Icon(
                            Icons.shopping_bag_rounded,
                            size: 18,
                            color: Color(0xFFEA580C),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Official Shopee Store',
                            style: TextStyle(
                              color: Color(0xFF7C2D12),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () => _launchStoreLink(_shopeeStoreUrl),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Buka Toko Shopee ↗'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEA580C),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _shopeeOrderController,
                        decoration: const InputDecoration(
                          labelText: 'No. Pesanan / Resi Shopee',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Customer aktif',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            selectedCustomer == null
                                ? 'Walk-in customer'
                                : '${selectedCustomer!.name} • ${selectedCustomer!.phone}',
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<Customer>(
                        value: selectedCustomer,
                        hint: const Text('Pilih customer'),
                        items:
                            appState.customers
                                .map(
                                  (customer) => DropdownMenuItem(
                                    value: customer,
                                    child: Text(customer.name),
                                  ),
                                )
                                .toList(),
                        onChanged: (customer) {
                          appState.setSelectedCustomer(customer);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _showAddCustomerDialog,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      tooltip: 'Tambah customer',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<ProductVariant>(
                          isExpanded: true,
                          value: null,
                          hint: const Text(' + Tambah Item ke Keranjang'),
                          items:
                              appState.products
                                  .expand((product) => product.variants)
                                  .map(
                                    (variant) => DropdownMenuItem(
                                      value: variant,
                                      child: Text(
                                        '${productNameForVariant(variant)} • ${variant.sizeNumber} • ${variant.stockQuantity} stok',
                                      ),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (variant) {
                            if (variant != null) {
                              appState.addToCart(variant, quantity: 1);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${variant.sizeNumber} ditambahkan ke keranjang.',
                                  ),
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Keranjang',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF064E3B),
                    ),
                  ),
                  Text(
                    '${transaction.items.length} item',
                    style: const TextStyle(color: Color(0xFF64748B)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_cart.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Keranjang masih kosong. Pilih produk untuk checkout.',
                    ),
                  ),
                )
              else
                ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: _cart.length,
                  separatorBuilder:
                      (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = _cart[index];
                    final variant = item['variant'] as ProductVariant;
                    final quantity = item['quantity'] as int;

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${variant.colorPattern} • ${variant.sizeNumber}',
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 6),
                                if (isOwner)
                                  Text(
                                    'HPP: ${currencyFormatter.format(variant.purchasePrice)}',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 12,
                                    ),
                                  ),
                                if (isOwner) const SizedBox(height: 4),
                                Text(
                                  '${currencyFormatter.format(variant.sellingPrice)} / pcs',
                                  style: const TextStyle(
                                    color: Color(0xFF064E3B),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    onPressed:
                                        () => _updateQuantity(variant, -1),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                  Text('$quantity'),
                                  IconButton(
                                    onPressed:
                                        () => _updateQuantity(variant, 1),
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                currencyFormatter.format(
                                  variant.sellingPrice * quantity,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              const SizedBox(height: 20),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                child: Container(
                  key: ValueKey(
                    '${selectedChannel.name}-${transaction.grossTotal}-${transaction.marketplaceFee}-${transaction.netProfit}',
                  ),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOwner ? 'Ringkasan Margin' : 'Ringkasan Penjualan',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildFeeRow('Subtotal Kotor', transaction.grossTotal),
                      _buildFeeRow(
                        'Potongan Fee Marketplace',
                        transaction.marketplaceFee,
                        isSubtraction: true,
                      ),
                      if (isOwner) ...[
                        const Divider(color: Colors.white24, thickness: 1),
                        _buildFeeRow(
                          'Estimasi Keuntungan Bersih Toko',
                          transaction.netProfit,
                          highlight: true,
                        ),
                      ] else
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: Text(
                            'Mode kasir: HPP dan margin disembunyikan untuk mengurangi akses intelijen biaya.',
                            style: TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _launchWhatsAppDraft,
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('DRAFT NOTA DIRECT WA (0% FEE)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 17),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _applyStockDeduction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'BAYAR & POTONG STOK FISIK',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String productNameForVariant(ProductVariant variant) {
    final product = appState.products.firstWhere(
      (item) => item.variants.any((candidate) => candidate.id == variant.id),
      orElse:
          () => const Product(
            id: 0,
            name: 'Produk',
            brand: '',
            categoryId: 0,
            description: '',
            thumbnailUrl: '',
            variants: [],
          ),
    );
    return product.name;
  }

  Widget _buildFeeRow(
    String label,
    double value, {
    bool highlight = false,
    bool isSubtraction = false,
  }) {
    final color = highlight ? const Color(0xFFFBBF24) : Colors.white;
    final prefix = isSubtraction ? '-' : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFFE2E8F0),
              fontWeight: highlight ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            '$prefix${currencyFormatter.format(value)}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
