import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/customer.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import '../services/app_providers.dart';
import '../widgets/product_variant_picker_sheet.dart';
import '../widgets/store_logo_avatar.dart';

enum _PosCategoryFilter {
  all('Semua'),
  sarung('Sarung'),
  peci('Peci Rotan');

  const _PosCategoryFilter(this.label);
  final String label;
}

class PosCheckoutScreen extends StatefulWidget {
  const PosCheckoutScreen({super.key});

  /// Normalisasi nomor HP Indonesia untuk tautan `https://wa.me/`.
  /// Menghapus spasi, strip, tanda `+`, serta karakter non-digit lainnya,
  /// lalu mengubah awalan `0` menjadi `62` (contoh: `08123456789` -> `628123456789`).
  static String normalizeIndonesianPhone(String rawPhone) {
    final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return '';
    }
    if (digits.startsWith('0')) {
      return '62${digits.substring(1)}';
    }
    return digits;
  }

  @override
  State<PosCheckoutScreen> createState() => _PosCheckoutScreenState();
}

class _PosCheckoutScreenState extends State<PosCheckoutScreen> {
  static const String _storeBankAccountNumber = '646501013284536';
  static const String _storeBankAccountOwner = 'Toko Libas Barokah';
  static const String _storeWhatsAppNumber = '6287866141966';
  static const String _storeWhatsAppDisplay = '+62 878-6614-1966';

  final NumberFormat currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  final TextEditingController _tiktokOrderController = TextEditingController();
  final TextEditingController _shopeeOrderController = TextEditingController();
  final TextEditingController _productSearchController =
      TextEditingController();
  final TextEditingController _amountPaidController = TextEditingController();
  final TextEditingController _customerWaController = TextEditingController();

  String _productSearchQuery = '';
  _PosCategoryFilter _selectedCategory = _PosCategoryFilter.all;
  double _amountPaid = 0;

  AppState get appState => context.read<AppState>();

  Transaction _buildTransaction({
    required List<Map<String, dynamic>> cart,
    required ChannelType channel,
    required Customer? customer,
  }) {
    final items =
        cart.map((item) {
          final variant = item['variant'] as ProductVariant;
          final quantity = item['quantity'] as int;
          return TransactionItem(variant: variant, quantity: quantity);
        }).toList();

    return Transaction(
      items: items,
      channelType: channel,
      createdAt: DateTime.now(),
      customerName: customer?.name ?? 'Customer Walk-in',
    );
  }

  @override
  void dispose() {
    _tiktokOrderController.dispose();
    _shopeeOrderController.dispose();
    _productSearchController.dispose();
    _amountPaidController.dispose();
    _customerWaController.dispose();
    super.dispose();
  }

  bool _matchesCategoryFilter(Product product, _PosCategoryFilter filter) {
    switch (filter) {
      case _PosCategoryFilter.all:
        return true;
      case _PosCategoryFilter.sarung:
        return !product.isPeciRotan;
      case _PosCategoryFilter.peci:
        return product.isPeciRotan;
    }
  }

  void _openPosVariantPicker(Product product) {
    ProductVariantPickerSheet.show(
      context: context,
      product: product,
      idrFormat: currencyFormatter,
      showSecondaryButton: false,
      primaryLabel: 'Tambah ke Keranjang POS',
      onConfirm: ({
        required ProductVariant variant,
        required int quantity,
        required String? selectedSize,
        required String buyerNote,
        required bool isPrimaryAction,
      }) {
        final state = context.read<AppState>();
        final liveVariant = state.findVariantById(variant.id) ?? variant;
        final currentInCart = _cartQuantityForVariant(state.cart, variant.id);
        final available = liveVariant.stockQuantity;

        if (available <= 0) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Stok "${product.name} (${variant.name})" sedang habis.',
                ),
                backgroundColor: const Color(0xFFB91C1C),
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }

        final remaining = available - currentInCart;
        if (remaining <= 0) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Maksimal stok tersedia ($available pcs) untuk "${product.name} (${variant.name})".',
                ),
                backgroundColor: const Color(0xFFB45309),
                behavior: SnackBarBehavior.floating,
              ),
            );
          return;
        }

        final addedQty = quantity.clamp(1, remaining);
        final chosenVariant =
            selectedSize != null && selectedSize.isNotEmpty
                ? liveVariant.copyWith(sizeNumber: selectedSize)
                : liveVariant;
        state.addToCart(chosenVariant, quantity: addedQty);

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
                '${product.name} (${variant.name}$sizeInfo) ×$addedQty masuk keranjang POS$noteInfo.',
              ),
              backgroundColor: const Color(0xFF047857),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
      },
    );
  }

  int _cartQuantityForVariant(List<Map<String, dynamic>> cart, String id) {
    for (final item in cart) {
      final variant = item['variant'] as ProductVariant;
      if (variant.id == id) {
        return item['quantity'] as int;
      }
    }
    return 0;
  }

  void _setAmountPaid(double amount) {
    final rounded = amount.round();
    final formatted = rounded > 0 ? rounded.toString() : '';
    setState(() {
      _amountPaid = rounded.toDouble();
      _amountPaidController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  void _updateQuantity(ProductVariant variant, int delta) {
    final state = context.read<AppState>();
    if (delta > 0) {
      final liveVariant = state.findVariantById(variant.id) ?? variant;
      final currentInCart = _cartQuantityForVariant(state.cart, variant.id);
      if (currentInCart >= liveVariant.stockQuantity) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Jumlah tidak boleh melebihi stok tersedia (${liveVariant.stockQuantity} pcs).',
              ),
              backgroundColor: const Color(0xFFB45309),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        return;
      }
    }
    state.updateCartQuantity(variant, delta);
  }

  void _removeCartItem(ProductVariant variant, int currentQuantity) {
    context.read<AppState>().updateCartQuantity(variant, -currentQuantity);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${productNameForVariant(variant)} dihapus dari keranjang.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  void _copyBankAccount() {
    Clipboard.setData(const ClipboardData(text: _storeBankAccountNumber));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No. Rekening BRI $_storeBankAccountNumber disalin.',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF047857),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
  }

  Future<void> _launchStoreLink(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openWhatsAppWithText({
    required String rawPhone,
    required String text,
  }) async {
    final normalizedPhone = PosCheckoutScreen.normalizeIndonesianPhone(
      rawPhone,
    );
    final hasCustomerPhone = normalizedPhone.isNotEmpty;
    final targetPhone =
        hasCustomerPhone ? normalizedPhone : _storeWhatsAppNumber;

    if (!hasCustomerPhone && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'No. WA customer belum diisi — mengarahkan ke WA Owner ($_storeWhatsAppDisplay).',
            ),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 3),
          ),
        );
    }

    final uri = Uri.parse(
      'https://wa.me/$targetPhone?text=${Uri.encodeComponent(text)}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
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

  Future<void> _launchWhatsAppDraft() async {
    final state = context.read<AppState>();
    final customerName = state.selectedCustomer?.name ?? 'Kak';
    final typedPhone = _customerWaController.text.trim();
    final rawPhone =
        typedPhone.isNotEmpty
            ? typedPhone
            : (state.selectedCustomer?.phone ?? '');

    final transaction = _buildTransaction(
      cart: state.cart,
      channel: state.channel,
      customer: state.selectedCustomer,
    );
    final itemsText =
        transaction.items.isEmpty
            ? '- (Keranjang masih kosong)'
            : transaction.items
                .map(
                  (item) =>
                      '- ${item.variant.colorPattern} ${item.variant.sizeNumber} x${item.quantity} = ${currencyFormatter.format(item.grossTotal)}',
                )
                .join('\n');
    final message = '''
Assalamu'alaikum Kak $customerName, terima kasih telah berbelanja di Toko Libas Barokah:
$itemsText

Total tagihan: ${currencyFormatter.format(transaction.grossTotal - transaction.marketplaceFee)}
Bebas Biaya Admin.
Rekening pembayaran resmi toko:
Bank BRI • $_storeBankAccountNumber • a.n. $_storeBankAccountOwner
WhatsApp Resmi Owner: $_storeWhatsAppDisplay

Terima kasih atas kepercayaan Anda.
''';

    await _openWhatsAppWithText(rawPhone: rawPhone, text: message.trim());
  }

  Future<void> _applyStockDeduction() async {
    final state = context.read<AppState>();
    if (state.cart.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Keranjang kosong, tidak ada transaksi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final isOwner = state.isOwner;
    final channel = state.channel;
    final customer = state.selectedCustomer;
    final transaction = _buildTransaction(
      cart: state.cart,
      channel: channel,
      customer: customer,
    );
    final totalDue = transaction.grossTotal;

    if (_amountPaid > 0 && _amountPaid < totalDue) {
      final shortage = totalDue - _amountPaid;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Uang diterima kurang ${currencyFormatter.format(shortage)} dari total bayar.',
            ),
            backgroundColor: const Color(0xFFB91C1C),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final paidAmount = _amountPaid >= totalDue ? _amountPaid : totalDue;
    final changeAmount = (paidAmount - totalDue).clamp(0, double.infinity);
    final invoiceNumber =
        'LB-${DateFormat('yyyyMMdd-HHmmss').format(transaction.createdAt)}';
    final timestampLabel = DateFormat(
      'dd/MM/yyyy HH:mm',
    ).format(transaction.createdAt);

    // Snapshot product names before completing transaction
    final itemLabels =
        transaction.items
            .map(
              (item) => (
                name: productNameForVariant(item.variant),
                item: item,
              ),
            )
            .toList();

    final receiptText = '''
STRUK TRANSAKSI - TOKO LIBAS BAROKAH
No. Nota : $invoiceNumber
Tanggal  : $timestampLabel
Channel  : ${channel.label}
Customer : ${transaction.customerName}
----------------------------------------
${itemLabels.map((entry) => '${entry.name} (${_formatSizeLabel(entry.item.variant.sizeNumber)})\n  ${entry.item.quantity} x ${currencyFormatter.format(entry.item.variant.sellingPrice)} = ${currencyFormatter.format(entry.item.grossTotal)}').join('\n')}
----------------------------------------
Total Bayar   : ${currencyFormatter.format(totalDue)}
Uang Diterima : ${currencyFormatter.format(paidAmount)}
Kembalian     : ${currencyFormatter.format(changeAmount)}

Rekening Resmi Toko:
Bank BRI • $_storeBankAccountNumber • a.n. $_storeBankAccountOwner
WhatsApp Resmi Owner: $_storeWhatsAppDisplay
Terima kasih atas kepercayaan Anda!
'''.trim();

    // Snapshot customer WA phone before resetting state
    final typedPhone = _customerWaController.text.trim();
    final rawCustomerPhone =
        typedPhone.isNotEmpty ? typedPhone : (customer?.phone ?? '');

    // Deduct stock in provider & reset cart
    state.completeTransaction(transaction);
    if (mounted) {
      setState(() {
        _amountPaid = 0;
        _amountPaidController.clear();
        _customerWaController.clear();
        _tiktokOrderController.clear();
        _shopeeOrderController.clear();
      });
    }

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          title: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: Color(0xFFECFDF5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Color(0xFF059669),
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Struk Transaksi',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF064E3B),
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Toko Libas Barokah',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildReceiptMetaRow('No. Nota', invoiceNumber),
                        _buildReceiptMetaRow('Tanggal', timestampLabel),
                        _buildReceiptMetaRow('Channel', channel.label),
                        _buildReceiptMetaRow(
                          'Customer',
                          transaction.customerName,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Rincian Belanja',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...itemLabels.map((entry) {
                    final item = entry.item;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.name} (${_formatSizeLabel(item.variant.sizeNumber)})',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  '${item.quantity} × ${currencyFormatter.format(item.variant.sellingPrice)}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            currencyFormatter.format(item.grossTotal),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 20),
                  _buildReceiptMetaRow(
                    'Subtotal Kotor',
                    currencyFormatter.format(transaction.grossTotal),
                  ),
                  _buildReceiptMetaRow(
                    'Total Bayar',
                    currencyFormatter.format(totalDue),
                    bold: true,
                    valueColor: const Color(0xFF064E3B),
                  ),
                  _buildReceiptMetaRow(
                    'Uang Diterima',
                    currencyFormatter.format(paidAmount),
                  ),
                  _buildReceiptMetaRow(
                    'Kembalian',
                    currencyFormatter.format(changeAmount),
                    bold: true,
                    valueColor: const Color(0xFF059669),
                  ),
                  if (isOwner) ...[
                    const Divider(height: 18),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFBEB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFFDE68A)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ringkasan Internal Owner',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                            ),
                          ),
                          const SizedBox(height: 4),
                          _buildReceiptMetaRow(
                            'Total HPP',
                            currencyFormatter.format(
                              transaction.costOfGoodsSold,
                            ),
                          ),
                          _buildReceiptMetaRow(
                            'Fee (${(channel.feeRate * 100).round()}%)',
                            '-${currencyFormatter.format(transaction.marketplaceFee)}',
                          ),
                          _buildReceiptMetaRow(
                            'Net Profit',
                            currencyFormatter.format(transaction.netProfit),
                            bold: true,
                            valueColor: const Color(0xFF047857),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFA7F3D0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF059669),
                          size: 16,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Stok fisik berhasil dipotong & keranjang direset.',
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
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          actions: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: receiptText));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Nota transaksi disalin ke clipboard.'),
                          backgroundColor: Color(0xFF047857),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: const Text('Salin Nota'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF064E3B),
                    side: const BorderSide(color: Color(0xFF064E3B)),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    _openWhatsAppWithText(
                      rawPhone: rawCustomerPhone,
                      text: receiptText,
                    );
                  },
                  icon: const Icon(Icons.chat_rounded, size: 17),
                  label: const Text('Kirim WA'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                  ),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildReceiptMetaRow(
    String label,
    String value, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: const Color(0xFF64748B),
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: bold ? 13 : 12,
                color: valueColor ?? const Color(0xFF0F172A),
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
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
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
              ),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Customer berhasil ditambahkan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showQuickAddProductSheet() async {
    final state = context.read<AppState>();
    final allEntries =
        state.products
            .expand(
              (product) => product.variants.map(
                (variant) => (product: product, variant: variant),
              ),
            )
            .toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final filtered =
                allEntries.where((entry) {
                  if (query.isEmpty) return true;
                  final haystack =
                      '${entry.product.name} ${entry.product.brand} ${entry.variant.colorPattern} ${entry.variant.sizeNumber} ${entry.variant.sku}'
                          .toLowerCase();
                  return haystack.contains(query.toLowerCase());
                }).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              minChildSize: 0.45,
              maxChildSize: 0.92,
              builder: (context, scrollController) {
                return SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
                    child: Column(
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
                            const Expanded(
                              child: Text(
                                'Tambah Produk Cepat',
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
                        const SizedBox(height: 8),
                        TextField(
                          onChanged: (val) => setSheetState(() => query = val),
                          decoration: InputDecoration(
                            hintText: 'Cari nama, motif, ukuran, atau SKU...',
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: Color(0xFF064E3B),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF4FBF7),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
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
                        const SizedBox(height: 12),
                        Expanded(
                          child:
                              filtered.isEmpty
                                  ? const Center(
                                    child: Text(
                                      'Produk tidak ditemukan.',
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  )
                                  : ListView.separated(
                                    controller: scrollController,
                                    itemCount: filtered.length,
                                    separatorBuilder:
                                        (_, __) => const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      final item = filtered[index];
                                      final variant = item.variant;
                                      final hasStock =
                                          variant.stockQuantity > 0;
                                      return Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                          border: Border.all(
                                            color: const Color(0xFFE2E8F0),
                                          ),
                                        ),
                                        child: ListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 4,
                                              ),
                                          title: Text(
                                            item.product.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                            ),
                                          ),
                                          subtitle: Padding(
                                            padding: const EdgeInsets.only(
                                              top: 4,
                                            ),
                                            child: Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                _TinyPill(
                                                  label: variant.colorPattern,
                                                  bg: const Color(0xFFF1F5F9),
                                                  fg: const Color(0xFF334155),
                                                ),
                                                _TinyPill(
                                                  label: _formatSizeLabel(
                                                    variant.sizeNumber,
                                                  ),
                                                  bg: const Color(0xFFECFDF5),
                                                  fg: const Color(0xFF065F46),
                                                ),
                                                _TinyPill(
                                                  label:
                                                      'Stok ${variant.stockQuantity}',
                                                  bg:
                                                      hasStock
                                                          ? const Color(
                                                            0xFFEFF6FF,
                                                          )
                                                          : const Color(
                                                            0xFFFEF2F2,
                                                          ),
                                                  fg:
                                                      hasStock
                                                          ? const Color(
                                                            0xFF1D4ED8,
                                                          )
                                                          : const Color(
                                                            0xFFB91C1C,
                                                          ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          trailing: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                currencyFormatter.format(
                                                  variant.sellingPrice,
                                                ),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF064E3B),
                                                  fontSize: 13,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                hasStock ? '+ Tambah' : 'Habis',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color:
                                                      hasStock
                                                          ? const Color(
                                                            0xFF047857,
                                                          )
                                                          : const Color(
                                                            0xFF94A3B8,
                                                          ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          enabled: hasStock,
                                          onTap: () {
                                            state.addToCart(
                                              variant,
                                              quantity: 1,
                                            );
                                            Navigator.pop(sheetContext);
                                            if (!mounted) return;
                                            ScaffoldMessenger.of(this.context)
                                              ..hideCurrentSnackBar()
                                              ..showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    '${item.product.name} (${_formatSizeLabel(variant.sizeNumber)}) ditambahkan ke keranjang.',
                                                  ),
                                                  behavior:
                                                      SnackBarBehavior.floating,
                                                  duration: const Duration(
                                                    seconds: 2,
                                                  ),
                                                ),
                                              );
                                          },
                                        ),
                                      );
                                    },
                                  ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  String _formatSizeLabel(String rawSize) {
    final trimmed = rawSize.trim();
    if (trimmed.isEmpty) return 'All Size';
    if (RegExp(r'^\d+$').hasMatch(trimmed)) return 'No. $trimmed';
    return trimmed;
  }

  String _formatFabricLabel(String fabricMaterial) {
    switch (fabricMaterial.toLowerCase()) {
      case 'full_sutra_basah':
        return 'Full Sutra';
      case 'mesres':
        return 'Mesres';
      case 'rayon':
        return 'Rayon';
      default:
        return fabricMaterial;
    }
  }

  String productNameForVariant(ProductVariant variant) {
    final product = context.read<AppState>().products.firstWhere(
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

  // ---------------------------------------------------------------------------
  // Modular UI Sections
  // ---------------------------------------------------------------------------

  Widget _buildHeader({required bool isOwner, required bool isWide}) {
    return Container(
      padding: EdgeInsets.all(isWide ? 18 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          StoreLogoAvatar(isWide ? 46 : 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Omnichannel POS',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFF064E3B),
                        fontWeight: FontWeight.w800,
                        fontSize: isWide ? 22 : 19,
                      ),
                    ),
                    const _TinyPill(
                      label: 'Margin Protector',
                      bg: Color(0xFFECFDF5),
                      fg: Color(0xFF047857),
                      borderColor: Color(0xFFA7F3D0),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Toko Libas Barokah • @libasbarokah',
                  style: TextStyle(
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          if (isWide) ...[
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color:
                    isOwner ? const Color(0xFFFFFBEB) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color:
                      isOwner
                          ? const Color(0xFFFCD34D)
                          : const Color(0xFFCBD5E1),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isOwner
                        ? Icons.admin_panel_settings_rounded
                        : Icons.lock_outline_rounded,
                    size: 16,
                    color:
                        isOwner
                            ? const Color(0xFFB45309)
                            : const Color(0xFF475569),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isOwner ? 'Mode Owner' : 'Mode Kasir',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color:
                          isOwner
                              ? const Color(0xFF92400E)
                              : const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChannelSelectorCard(ChannelType activeChannel) {
    const channels = [
      (
        type: ChannelType.offlineStore,
        label: 'Toko Offline',
        feeLabel: 'Fee 0%',
        icon: Icons.store_rounded,
        activeBg: Color(0xFF064E3B),
        accentColor: Color(0xFF064E3B),
        badgeBg: Color(0xFF10B981),
      ),
      (
        type: ChannelType.tiktokLive,
        label: 'TikTok Live',
        feeLabel: 'Fee 8%',
        icon: Icons.music_note_rounded,
        activeBg: Color(0xFF0F172A),
        accentColor: Color(0xFFE11D48),
        badgeBg: Color(0xFFE11D48),
      ),
      (
        type: ChannelType.shopeeOrder,
        label: 'Shopee',
        feeLabel: 'Fee 8%',
        icon: Icons.shopping_bag_rounded,
        activeBg: Color(0xFFEA580C),
        accentColor: Color(0xFFEA580C),
        badgeBg: Color(0xFF9A3412),
      ),
      (
        type: ChannelType.whatsappDirect,
        label: 'Direct WA',
        feeLabel: 'Fee 0%',
        icon: Icons.chat_rounded,
        activeBg: Color(0xFF16A34A),
        accentColor: Color(0xFF16A34A),
        badgeBg: Color(0xFF15803D),
      ),
    ];

    Widget buildTile(int index) {
      final item = channels[index];
      return _ChannelSelectorTile(
        label: item.label,
        feeLabel: item.feeLabel,
        icon: item.icon,
        isSelected: activeChannel == item.type,
        activeBackground: item.activeBg,
        accentColor: item.accentColor,
        activeBadgeBackground: item.badgeBg,
        onTap: () => context.read<AppState>().setChannel(item.type),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.hub_rounded, size: 17, color: Color(0xFF064E3B)),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Pilih Channel Penjualan',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 500) {
                return Row(
                  children: [
                    for (var i = 0; i < channels.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: buildTile(i)),
                    ],
                  ],
                );
              }

              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: buildTile(0)),
                      const SizedBox(width: 8),
                      Expanded(child: buildTile(1)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: buildTile(2)),
                      const SizedBox(width: 8),
                      Expanded(child: buildTile(3)),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: _buildChannelBanner(activeChannel),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChannelBanner(ChannelType channel) {
    switch (channel) {
      case ChannelType.tiktokLive:
        return Container(
          key: const ValueKey<String>('banner_tiktok'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFFF43F5E).withValues(alpha: 0.55),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.music_note_rounded,
                        size: 18,
                        color: Color(0xFFFB7185),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'TikTok Live • @libasbarokah',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  const _TinyPill(
                    label: 'Fee 8%',
                    bg: Color(0xFFE11D48),
                    fg: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      () => _launchStoreLink(
                        context.read<AppState>().tiktokStoreUrl,
                      ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Kunjungi Profil TikTok Toko ↗'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF43F5E),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _tiktokOrderController,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: 'ID Pesanan / Nama Akun Penonton Live',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
        );
      case ChannelType.shopeeOrder:
        return Container(
          key: const ValueKey<String>('banner_shopee'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7ED),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFB923C)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shopping_bag_rounded,
                        size: 18,
                        color: Color(0xFFEA580C),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Official Shopee Store',
                        style: TextStyle(
                          color: Color(0xFF7C2D12),
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                  _TinyPill(
                    label: 'Fee 8%',
                    bg: Color(0xFFEA580C),
                    fg: Colors.white,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      () => _launchStoreLink(
                        context.read<AppState>().shopeeStoreUrl,
                      ),
                  icon: const Icon(Icons.open_in_new_rounded, size: 17),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Buka Toko Shopee ↗'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEA580C),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _shopeeOrderController,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: 'No. Pesanan / Resi Shopee',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFFED7AA)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFFED7AA)),
                  ),
                ),
              ),
            ],
          ),
        );
      case ChannelType.whatsappDirect:
        return Container(
          key: const ValueKey<String>('banner_wa'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF86EFAC)),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.verified_rounded,
                size: 18,
                color: Color(0xFF16A34A),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Direct WA aktif • Bebas biaya admin marketplace (0% Fee).',
                  style: TextStyle(
                    color: Color(0xFF166534),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      case ChannelType.offlineStore:
        return Container(
          key: const ValueKey<String>('banner_offline'),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.storefront_rounded,
                size: 18,
                color: Color(0xFF064E3B),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Penjualan Toko Offline • Tanpa potongan fee (0% Fee).',
                  style: TextStyle(
                    color: Color(0xFF064E3B),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  Widget _buildQuickAddCard(AppState state) {
    final normalizedQuery = _productSearchQuery.trim().toLowerCase();
    final filteredProducts =
        state.products
            .where((p) => _matchesCategoryFilter(p, _selectedCategory))
            .where((product) {
              if (normalizedQuery.isEmpty) return true;
              final haystack = [
                product.name,
                product.brand,
                product.productType,
                product.materialLabel,
                ...product.variants.map(
                  (v) => '${v.colorPattern} ${v.sizeNumber} ${v.sku}',
                ),
              ].join(' ').toLowerCase();
              return haystack.contains(normalizedQuery);
            })
            .toList();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.grid_view_rounded,
                    size: 18,
                    color: Color(0xFF064E3B),
                  ),
                  SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'Katalog Produk Cepat',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF064E3B),
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TinyPill(
                    label: '${filteredProducts.length} produk',
                    bg: const Color(0xFFECFDF5),
                    fg: const Color(0xFF065F46),
                    borderColor: const Color(0xFFA7F3D0),
                  ),
                  const SizedBox(width: 6),
                  TextButton.icon(
                    onPressed: _showQuickAddProductSheet,
                    icon: const Icon(Icons.open_in_full_rounded, size: 14),
                    label: const Text('Semua'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF047857),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _productSearchController,
            onChanged: (value) {
              setState(() {
                _productSearchQuery = value;
              });
            },
            style: const TextStyle(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: 'Cari produk, motif, ukuran, atau SKU...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF064E3B),
                size: 20,
              ),
              suffixIcon:
                  _productSearchQuery.isNotEmpty
                      ? IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: () {
                          _productSearchController.clear();
                          setState(() {
                            _productSearchQuery = '';
                          });
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                      : null,
              filled: true,
              fillColor: const Color(0xFFF4FBF7),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF047857),
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in _PosCategoryFilter.values) ...[
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        cat.label,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color:
                              _selectedCategory == cat
                                  ? Colors.white
                                  : const Color(0xFF064E3B),
                        ),
                      ),
                      selected: _selectedCategory == cat,
                      showCheckmark: false,
                      selectedColor: const Color(0xFF064E3B),
                      backgroundColor: const Color(0xFFF4FBF7),
                      side: BorderSide(
                        color:
                            _selectedCategory == cat
                                ? const Color(0xFF064E3B)
                                : const Color(0xFFD1FAE5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (filteredProducts.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.search_off_rounded,
                    size: 28,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Produk tidak ditemukan untuk filter ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns = constraints.maxWidth >= 420;
                const spacing = 10.0;
                final cardWidth =
                    twoColumns
                        ? (constraints.maxWidth - spacing) / 2
                        : constraints.maxWidth;

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children:
                      filteredProducts.map((product) {
                        final totalStock = product.totalStock;
                        final isOutOfStock = totalStock <= 0;
                        final qtyInCart = product.variants.fold<int>(
                          0,
                          (sum, v) =>
                              sum + _cartQuantityForVariant(state.cart, v.id),
                        );

                        return SizedBox(
                          width: cardWidth,
                          child: Material(
                            color:
                                isOutOfStock
                                    ? const Color(0xFFF8FAFC)
                                    : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              onTap: () => _openPosVariantPicker(product),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color:
                                        qtyInCart > 0
                                            ? const Color(0xFF047857)
                                            : const Color(0xFFE2E8F0),
                                    width: qtyInCart > 0 ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          child: ProductAssetImage(
                                            path: product.coverImagePath,
                                            width: 62,
                                            height: 62,
                                          ),
                                        ),
                                        if (qtyInCart > 0)
                                          Positioned(
                                            top: 3,
                                            right: 3,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 1.5,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF064E3B),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '×$qtyInCart',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            product.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  isOutOfStock
                                                      ? const Color(0xFF94A3B8)
                                                      : const Color(0xFF0F172A),
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Wrap(
                                            spacing: 4,
                                            runSpacing: 4,
                                            children: [
                                              if (product
                                                  .productType
                                                  .isNotEmpty)
                                                _TinyPill(
                                                  label: product.productType,
                                                  bg: const Color(0xFFECFDF5),
                                                  fg: const Color(0xFF065F46),
                                                ),
                                              if (product
                                                  .materialLabel
                                                  .isNotEmpty)
                                                _TinyPill(
                                                  label: product.materialLabel,
                                                  bg: const Color(0xFFF1F5F9),
                                                  fg: const Color(0xFF334155),
                                                ),
                                              _TinyPill(
                                                label:
                                                    isOutOfStock
                                                        ? 'Habis'
                                                        : 'Stok $totalStock',
                                                bg:
                                                    isOutOfStock
                                                        ? const Color(
                                                          0xFFFEF2F2,
                                                        )
                                                        : const Color(
                                                          0xFFEFF6FF,
                                                        ),
                                                fg:
                                                    isOutOfStock
                                                        ? const Color(
                                                          0xFFB91C1C,
                                                        )
                                                        : const Color(
                                                          0xFF1D4ED8,
                                                        ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  currencyFormatter.format(
                                                    product.minPrice,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color:
                                                        isOutOfStock
                                                            ? const Color(
                                                              0xFF94A3B8,
                                                            )
                                                            : const Color(
                                                              0xFF064E3B,
                                                            ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                isOutOfStock
                                                    ? Icons.block_rounded
                                                    : Icons.add_circle_rounded,
                                                size: 20,
                                                color:
                                                    isOutOfStock
                                                        ? const Color(
                                                          0xFFCBD5E1,
                                                        )
                                                        : const Color(
                                                          0xFF047857,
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
                          ),
                        );
                      }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCartSection({
    required AppState state,
    required List<Map<String, dynamic>> cart,
    required bool isOwner,
  }) {
    final totalPcs = cart.fold<int>(
      0,
      (sum, item) => sum + (item['quantity'] as int),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            const Text(
              'Keranjang Belanja',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: Color(0xFF064E3B),
              ),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                if (cart.isNotEmpty)
                  TextButton.icon(
                    onPressed: state.clearCart,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 17),
                    label: const Text('Kosongkan'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                _TinyPill(
                  label: '${cart.length} item • $totalPcs pcs',
                  bg: const Color(0xFFECFDF5),
                  fg: const Color(0xFF065F46),
                  borderColor: const Color(0xFFA7F3D0),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child:
              cart.isEmpty
                  ? _buildEmptyCartCard()
                  : ListView.separated(
                    key: const ValueKey<String>('cart_list'),
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: cart.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = cart[index];
                      final variant = item['variant'] as ProductVariant;
                      final quantity = item['quantity'] as int;
                      final liveVariant =
                          state.findVariantById(variant.id) ?? variant;

                      return _buildCartItemCard(
                        variant: variant,
                        quantity: quantity,
                        maxStock: liveVariant.stockQuantity,
                        isOwner: isOwner,
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildEmptyCartCard() {
    return Container(
      key: const ValueKey<String>('empty_cart'),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD1FAE5), width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Color(0xFFECFDF5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shopping_cart_outlined,
              size: 30,
              color: Color(0xFF047857),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Keranjang masih kosong',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tambahkan Peci Rotan Gorontalo atau Sarung Tenun untuk memulai perhitungan otomatis.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _showQuickAddProductSheet,
            icon: const Icon(Icons.add_shopping_cart_rounded, size: 19),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('+ Tambah Produk Cepat'),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF064E3B),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItemCard({
    required ProductVariant variant,
    required int quantity,
    required int maxStock,
    required bool isOwner,
  }) {
    final name = productNameForVariant(variant);
    final lineTotal = variant.sellingPrice * quantity;
    final canIncrement = quantity < maxStock;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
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
                      name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _TinyPill(
                          label: _formatSizeLabel(variant.sizeNumber),
                          bg: const Color(0xFFECFDF5),
                          fg: const Color(0xFF065F46),
                          borderColor: const Color(0xFFA7F3D0),
                        ),
                        _TinyPill(
                          label: _formatFabricLabel(variant.fabricMaterial),
                          bg: const Color(0xFFF1F5F9),
                          fg: const Color(0xFF334155),
                        ),
                        if (variant.colorPattern.trim().isNotEmpty)
                          _TinyPill(
                            label: variant.colorPattern,
                            bg: const Color(0xFFF8FAFC),
                            fg: const Color(0xFF475569),
                            borderColor: const Color(0xFFE2E8F0),
                          ),
                        if (isOwner)
                          _TinyPill(
                            label:
                                'HPP ${currencyFormatter.format(variant.purchasePrice)}',
                            bg: const Color(0xFFFFFBEB),
                            fg: const Color(0xFF92400E),
                            borderColor: const Color(0xFFFDE68A),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: () => _removeCartItem(variant, quantity),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFDC2626),
                  size: 20,
                ),
                tooltip: 'Hapus item',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFEF2F2),
                  padding: const EdgeInsets.all(7),
                  minimumSize: const Size(34, 34),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${currencyFormatter.format(variant.sellingPrice)} / pcs',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    currencyFormatter.format(lineTotal),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF064E3B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4FBF7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFD1FAE5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StepperIconButton(
                      icon: Icons.remove_rounded,
                      onTap: () => _updateQuantity(variant, -1),
                      tooltip: 'Kurangi jumlah',
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 32),
                      child: Text(
                        '$quantity',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: Color(0xFF064E3B),
                        ),
                      ),
                    ),
                    _StepperIconButton(
                      icon: Icons.add_rounded,
                      onTap:
                          canIncrement
                              ? () => _updateQuantity(variant, 1)
                              : null,
                      tooltip: 'Tambah jumlah',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCard(AppState state, Customer? activeCustomer) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFF064E3B),
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Customer Aktif',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      activeCustomer == null
                          ? 'Walk-in customer'
                          : '${activeCustomer.name} • ${activeCustomer.phone}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF0F172A),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: _showAddCustomerDialog,
                icon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: Color(0xFF064E3B),
                  size: 20,
                ),
                tooltip: 'Tambah customer',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFECFDF5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Customer?>(
                isExpanded: true,
                value: activeCustomer,
                hint: const Text(
                  'Pilih customer tersimpan',
                  style: TextStyle(fontSize: 13),
                ),
                items: [
                  const DropdownMenuItem<Customer?>(
                    value: null,
                    child: Text(
                      'Walk-in customer (Umum)',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                  ...state.customers.map(
                    (customer) => DropdownMenuItem<Customer?>(
                      value: customer,
                      child: Text(
                        '${customer.name} (${customer.type.label})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ),
                ],
                onChanged: (customer) {
                  state.setSelectedCustomer(customer);
                  setState(() {
                    _customerWaController.text = customer?.phone ?? '';
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _customerWaController,
            keyboardType: TextInputType.phone,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0F172A),
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: 'No. WhatsApp Customer (Opsional)',
              hintText: 'Cth: 0812-3456-7890',
              prefixIcon: const Icon(
                Icons.phone_outlined,
                color: Color(0xFF16A34A),
                size: 19,
              ),
              suffixIcon:
                  _customerWaController.text.isNotEmpty
                      ? IconButton(
                        tooltip: 'Hapus nomor WA',
                        onPressed: () {
                          _customerWaController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                      : null,
              helperText:
                  _customerWaController.text.trim().isNotEmpty
                      ? 'Format WA: ${PosCheckoutScreen.normalizeIndonesianPhone(_customerWaController.text)}'
                      : 'Kosong → fallback otomatis ke WA Owner',
              helperStyle: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color:
                    _customerWaController.text.trim().isNotEmpty
                        ? const Color(0xFF047857)
                        : const Color(0xFF64748B),
              ),
              filled: true,
              fillColor: const Color(0xFFF4FBF7),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF16A34A),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard({
    required Transaction transaction,
    required ChannelType channel,
    required bool isOwner,
  }) {
    final feePercent = (channel.feeRate * 100).round();
    final marginPercent =
        transaction.grossTotal > 0
            ? (transaction.netProfit / transaction.grossTotal) * 100
            : 0.0;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      child: Container(
        key: ValueKey(
          '${channel.name}-$isOwner-${transaction.grossTotal}-${transaction.marketplaceFee}-${transaction.netProfit}',
        ),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F172A), Color(0xFF064E3B)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF064E3B).withValues(alpha: 0.22),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  isOwner ? 'Ringkasan Margin' : 'Ringkasan Penjualan',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        feePercent == 0
                            ? const Color(0xFF10B981).withValues(alpha: 0.22)
                            : const Color(0xFFF43F5E).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color:
                          feePercent == 0
                              ? const Color(0xFF34D399)
                              : const Color(0xFFFB7185),
                    ),
                  ),
                  child: Text(
                    '${channel.label} • $feePercent%',
                    style: TextStyle(
                      color:
                          feePercent == 0
                              ? const Color(0xFFA7F3D0)
                              : const Color(0xFFFECDD3),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildFeeRow('Subtotal Kotor', transaction.grossTotal),
            if (isOwner) ...[
              _buildFeeRow(
                'Total HPP Produk',
                transaction.costOfGoodsSold,
                isSubtraction: true,
                subtle: true,
              ),
              _buildFeeRow(
                'Potongan Fee ($feePercent%)',
                transaction.marketplaceFee,
                isSubtraction: true,
                valueColor:
                    transaction.marketplaceFee > 0
                        ? const Color(0xFFFDA4AF)
                        : const Color(0xFFA7F3D0),
              ),
              const Divider(color: Colors.white24, height: 22, thickness: 1),
              _buildFeeRow(
                'Estimasi Net Profit',
                transaction.netProfit,
                highlight: true,
              ),
              if (transaction.grossTotal > 0)
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBBF24).withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: const Color(0xFFFBBF24).withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      'Margin ${marginPercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Color(0xFFFDE68A),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ] else ...[
              const Divider(color: Colors.white24, height: 22, thickness: 1),
              _buildFeeRow(
                'Total Bayar',
                transaction.grossTotal,
                highlight: true,
                valueColor: const Color(0xFF6EE7B7),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      color: Color(0xFFA7F3D0),
                      size: 16,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mode kasir: HPP, potongan fee marketplace & margin disembunyikan.',
                        style: TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 11.5,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard(Transaction transaction) {
    final totalDue = transaction.grossTotal;
    final hasItems = transaction.items.isNotEmpty;
    final hasPaidInput = _amountPaid > 0;
    final difference = _amountPaid - totalDue;
    final isShort = hasItems && hasPaidInput && difference < 0;
    final isSufficient = hasItems && hasPaidInput && difference >= 0;

    final quickNominals = [
      (label: 'Uang Pas', amount: totalDue),
      (label: 'Rp 50rb', amount: 50000.0),
      (label: 'Rp 100rb', amount: 100000.0),
      (label: 'Rp 200rb', amount: 200000.0),
      (label: 'Rp 500rb', amount: 500000.0),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD1FAE5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF064E3B).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 18,
                color: Color(0xFF064E3B),
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Pembayaran & Kembalian',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _amountPaidController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (raw) {
              setState(() {
                _amountPaid = double.tryParse(raw) ?? 0;
              });
            },
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: Color(0xFF0F172A),
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              labelText: 'Uang Diterima',
              prefixText: 'Rp ',
              hintText: '0',
              suffixIcon:
                  _amountPaidController.text.isNotEmpty
                      ? IconButton(
                        tooltip: 'Reset nominal',
                        onPressed: () => _setAmountPaid(0),
                        icon: const Icon(Icons.close_rounded, size: 18),
                      )
                      : null,
              filled: true,
              fillColor: const Color(0xFFF4FBF7),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF047857),
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children:
                quickNominals.map((item) {
                  final disabled = item.amount <= 0;
                  final isExact = item.label == 'Uang Pas';
                  return ActionChip(
                    onPressed:
                        disabled ? null : () => _setAmountPaid(item.amount),
                    label: Text(
                      item.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color:
                            disabled
                                ? const Color(0xFF94A3B8)
                                : isExact
                                ? Colors.white
                                : const Color(0xFF064E3B),
                      ),
                    ),
                    backgroundColor:
                        disabled
                            ? const Color(0xFFF1F5F9)
                            : isExact
                            ? const Color(0xFF064E3B)
                            : const Color(0xFFECFDF5),
                    side: BorderSide(
                      color:
                          disabled
                              ? const Color(0xFFE2E8F0)
                              : isExact
                              ? const Color(0xFF064E3B)
                              : const Color(0xFFA7F3D0),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  );
                }).toList(),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color:
                  isSufficient
                      ? const Color(0xFFECFDF5)
                      : isShort
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color:
                    isSufficient
                        ? const Color(0xFF6EE7B7)
                        : isShort
                        ? const Color(0xFFFCA5A5)
                        : const Color(0xFFE2E8F0),
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  !hasItems
                      ? 'Status Pembayaran'
                      : isShort
                      ? 'Kurang Bayar'
                      : isSufficient
                      ? 'Kembalian'
                      : 'Nominal Cepat',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color:
                        isSufficient
                            ? const Color(0xFF065F46)
                            : isShort
                            ? const Color(0xFF991B1B)
                            : const Color(0xFF64748B),
                  ),
                ),
                Text(
                  !hasItems
                      ? 'Keranjang kosong'
                      : isShort
                      ? currencyFormatter.format(difference.abs())
                      : isSufficient
                      ? currencyFormatter.format(difference)
                      : 'Pilih nominal / ketik',
                  style: TextStyle(
                    fontSize: (isSufficient || isShort) ? 14.5 : 12,
                    fontWeight: FontWeight.w800,
                    color:
                        isSufficient
                            ? const Color(0xFF047857)
                            : isShort
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF64748B),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBankBriBadge() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1D4ED8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'BRI',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bank BRI Resmi Toko',
                  style: TextStyle(
                    color: Color(0xFF1E3A8A),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _storeBankAccountNumber,
                  style: TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'WA Owner: $_storeWhatsAppDisplay',
                  style: TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _copyBankAccount,
            tooltip: 'Salin nomor rekening',
            icon: const Icon(
              Icons.copy_rounded,
              color: Color(0xFF1D4ED8),
              size: 18,
            ),
            style: IconButton.styleFrom(
              backgroundColor: Colors.white,
              padding: const EdgeInsets.all(8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCtaButtons() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _launchWhatsAppDraft,
            icon: const Icon(Icons.chat_rounded, size: 20),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'DRAFT NOTA DIRECT WA (0% FEE)',
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF059669),
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 54,
          child: ElevatedButton.icon(
            onPressed: _applyStockDeduction,
            icon: const Icon(Icons.point_of_sale_rounded, size: 20),
            label: const FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'BAYAR & POTONG STOK FISIK',
                maxLines: 1,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F172A),
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeeRow(
    String label,
    double value, {
    bool highlight = false,
    bool isSubtraction = false,
    bool subtle = false,
    Color? valueColor,
  }) {
    final color =
        valueColor ??
        (highlight
            ? const Color(0xFFFBBF24)
            : subtle
            ? const Color(0xFFCBD5E1)
            : Colors.white);
    final prefix = isSubtraction && value > 0 ? '-' : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color:
                    subtle ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
                fontSize: highlight ? 14 : 13,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$prefix${currencyFormatter.format(value)}',
            style: TextStyle(
              color: color,
              fontSize: highlight ? 17 : 13.5,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build (Responsive 2-Column Split on >= 800px, Single Stack on Mobile)
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final channel = state.channel;
    final customer = state.selectedCustomer;
    final cart = state.cart;
    final isOwner = state.isOwner;
    final transaction = _buildTransaction(
      cart: cart,
      channel: channel,
      customer: customer,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 800;
            final outerPadding =
                constraints.maxWidth < 400
                    ? 14.0
                    : isWide
                    ? 24.0
                    : 18.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child:
                    isWide
                        ? Padding(
                          padding: EdgeInsets.all(outerPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(isOwner: isOwner, isWide: true),
                              const SizedBox(height: 18),
                              Expanded(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.only(
                                          bottom: 24,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            _buildChannelSelectorCard(channel),
                                            const SizedBox(height: 16),
                                            _buildQuickAddCard(state),
                                            const SizedBox(height: 18),
                                            _buildCartSection(
                                              state: state,
                                              cart: cart,
                                              isOwner: isOwner,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 22),
                                    Expanded(
                                      flex: 2,
                                      child: SingleChildScrollView(
                                        padding: const EdgeInsets.only(
                                          bottom: 24,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            _buildCustomerCard(state, customer),
                                            const SizedBox(height: 14),
                                            _buildSummaryCard(
                                              transaction: transaction,
                                              channel: channel,
                                              isOwner: isOwner,
                                            ),
                                            const SizedBox(height: 14),
                                            _buildPaymentCard(transaction),
                                            const SizedBox(height: 14),
                                            _buildBankBriBadge(),
                                            const SizedBox(height: 14),
                                            _buildCtaButtons(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                        : SingleChildScrollView(
                          padding: EdgeInsets.all(outerPadding),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeader(isOwner: isOwner, isWide: false),
                              const SizedBox(height: 14),
                              _buildChannelSelectorCard(channel),
                              const SizedBox(height: 14),
                              _buildCustomerCard(state, customer),
                              const SizedBox(height: 14),
                              _buildQuickAddCard(state),
                              const SizedBox(height: 18),
                              _buildCartSection(
                                state: state,
                                cart: cart,
                                isOwner: isOwner,
                              ),
                              const SizedBox(height: 18),
                              _buildSummaryCard(
                                transaction: transaction,
                                channel: channel,
                                isOwner: isOwner,
                              ),
                              const SizedBox(height: 14),
                              _buildPaymentCard(transaction),
                              const SizedBox(height: 14),
                              _buildBankBriBadge(),
                              const SizedBox(height: 14),
                              _buildCtaButtons(),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ChannelSelectorTile extends StatelessWidget {
  const _ChannelSelectorTile({
    required this.label,
    required this.feeLabel,
    required this.icon,
    required this.isSelected,
    required this.activeBackground,
    required this.accentColor,
    required this.activeBadgeBackground,
    required this.onTap,
  });

  final String label;
  final String feeLabel;
  final IconData icon;
  final bool isSelected;
  final Color activeBackground;
  final Color accentColor;
  final Color activeBadgeBackground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fgColor = isSelected ? Colors.white : const Color(0xFF0F172A);
    final iconColor = isSelected ? Colors.white : accentColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label $feeLabel',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? activeBackground : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color:
                    isSelected
                        ? accentColor
                        : const Color(0xFFE2E8F0),
                width: isSelected ? 1.6 : 1,
              ),
              boxShadow:
                  isSelected
                      ? [
                        BoxShadow(
                          color: activeBackground.withValues(alpha: 0.24),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ]
                      : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20, color: iconColor),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color:
                        isSelected
                            ? activeBadgeBackground
                            : accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    feeLabel,
                    maxLines: 1,
                    style: TextStyle(
                      color: isSelected ? Colors.white : accentColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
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

class _StepperIconButton extends StatelessWidget {
  const _StepperIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: enabled ? Colors.white : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(
              icon,
              size: 18,
              color:
                  enabled ? const Color(0xFF064E3B) : const Color(0xFF94A3B8),
            ),
          ),
        ),
      ),
    );
  }
}

class _TinyPill extends StatelessWidget {
  const _TinyPill({
    required this.label,
    required this.bg,
    required this.fg,
    this.borderColor,
  });

  final String label;
  final Color bg;
  final Color fg;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
