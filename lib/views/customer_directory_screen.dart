import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/customer.dart';
import '../models/transaction.dart';
import '../services/app_providers.dart';

enum _CustomerFilter {
  all('Semua'),
  reguler('Reguler'),
  santri('Santri'),
  reseller('Reseller');

  const _CustomerFilter(this.label);
  final String label;
}

class CustomerDirectoryScreen extends StatefulWidget {
  const CustomerDirectoryScreen({super.key});

  @override
  State<CustomerDirectoryScreen> createState() =>
      _CustomerDirectoryScreenState();
}

class _CustomerDirectoryScreenState extends State<CustomerDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  final NumberFormat _idrFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  _CustomerFilter _selectedFilter = _CustomerFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static String _initialsFor(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'LB';
    if (parts.length == 1) {
      final word = parts.first;
      return word.length >= 2
          ? word.substring(0, 2).toUpperCase()
          : word.toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  static ({Color bg, Color fg, Color border}) _typeColors(CustomerType type) {
    switch (type) {
      case CustomerType.reguler:
        return (
          bg: const Color(0xFFEFF6FF),
          fg: const Color(0xFF1D4ED8),
          border: const Color(0xFFBFDBFE),
        );
      case CustomerType.santri:
        return (
          bg: const Color(0xFFECFDF5),
          fg: const Color(0xFF047857),
          border: const Color(0xFFA7F3D0),
        );
      case CustomerType.reseller:
        return (
          bg: const Color(0xFFFFFBEB),
          fg: const Color(0xFFB45309),
          border: const Color(0xFFFDE68A),
        );
    }
  }

  bool _matchesFilter(Customer customer, _CustomerFilter filter) {
    switch (filter) {
      case _CustomerFilter.all:
        return true;
      case _CustomerFilter.reguler:
        return customer.type == CustomerType.reguler;
      case _CustomerFilter.santri:
        return customer.type == CustomerType.santri;
      case _CustomerFilter.reseller:
        return customer.type == CustomerType.reseller;
    }
  }

  Future<void> _openWhatsApp(Customer customer) async {
    final normalized = AppState.normalizeIndonesianPhone(customer.phone);
    if (normalized.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Nomor WhatsApp ${customer.name} belum tersedia.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    final message =
        "Assalamu'alaikum Kak ${customer.name}, ada koleksi & promo terbaru dari Toko Libas Barokah. Ada yang sedang dicari hari ini?";
    final uri = Uri.parse(
      'https://wa.me/$normalized?text=${Uri.encodeComponent(message)}',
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

  void _selectForPos(Customer customer) {
    context.read<AppState>().setSelectedCustomer(customer);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${customer.name} dipilih sebagai customer POS.'),
          backgroundColor: const Color(0xFF047857),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _confirmDeleteCustomer(
    Customer customer, {
    BuildContext? sheetContextToClose,
  }) async {
    final state = context.read<AppState>();
    final isSelected = state.selectedCustomer?.id == customer.id;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hapus Pelanggan?',
                  style: TextStyle(
                    color: Color(0xFF991B1B),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            isSelected
                ? 'Hapus "${customer.name}" dari direktori? Karena sedang aktif di POS, pilihan customer POS akan otomatis dikosongkan.'
                : 'Hapus "${customer.name}" secara permanen dari direktori pelanggan?',
            style: const TextStyle(color: Color(0xFF334155), height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    if (sheetContextToClose != null && sheetContextToClose.mounted) {
      Navigator.pop(sheetContextToClose);
    }

    state.deleteCustomer(customer.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Pelanggan "${customer.name}" berhasil dihapus.'),
          backgroundColor: const Color(0xFF0F172A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
  }

  Future<void> _showCustomerFormDialog({Customer? existing}) async {
    final appState = context.read<AppState>();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phone ?? '');
    final typeController = ValueNotifier(existing?.type ?? CustomerType.reguler);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            existing == null ? 'Tambah Pelanggan Baru' : 'Edit Pelanggan',
            style: const TextStyle(
              color: Color(0xFF064E3B),
              fontWeight: FontWeight.w800,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama Pelanggan',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp',
                    hintText: '0812-3456-7890',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                ValueListenableBuilder<CustomerType>(
                  valueListenable: typeController,
                  builder: (context, type, _) {
                    return DropdownButtonFormField<CustomerType>(
                      value: type,
                      decoration: const InputDecoration(
                        labelText: 'Tipe Pelanggan',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      items:
                          CustomerType.values
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value.label),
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
                if (existing == null) {
                  appState.addCustomer(
                    name: name,
                    phone: phone,
                    type: typeController.value,
                  );
                } else {
                  appState.updateCustomer(
                    id: existing.id,
                    name: name,
                    phone: phone,
                    type: typeController.value,
                  );
                }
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

    nameController.dispose();
    phoneController.dispose();
    typeController.dispose();

    if (saved == true && mounted && messenger != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              existing == null
                  ? 'Pelanggan baru berhasil disimpan.'
                  : 'Data pelanggan berhasil diperbarui.',
            ),
            backgroundColor: const Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  void _showCustomerDetailSheet(Customer customer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Consumer<AppState>(
          builder: (context, state, _) {
            final current = state.customers.firstWhere(
              (c) => c.id == customer.id,
              orElse: () => customer,
            );
            final isSelected = state.selectedCustomer?.id == current.id;
            final colors = _typeColors(current.type);
            final history =
                state.transactions
                    .where(
                      (t) =>
                          t.customerName.trim().toLowerCase() ==
                          current.name.trim().toLowerCase(),
                    )
                    .toList();
            final totalSpent = history.fold<double>(
              0,
              (sum, tx) => sum + tx.grossTotal,
            );

            return SafeArea(
              top: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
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
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Profile Header
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: colors.bg,
                                  child: Text(
                                    _initialsFor(current.name),
                                    style: TextStyle(
                                      color: colors.fg,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        current.name,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        current.phone,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          color: Color(0xFF475569),
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          _TypeBadge(type: current.type),
                                          if (isSelected)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFDCFCE7),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: const Text(
                                                'Aktif di POS',
                                                style: TextStyle(
                                                  color: Color(0xFF065F46),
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
                            const SizedBox(height: 16),

                            // Actions
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed:
                                    isSelected
                                        ? null
                                        : () => _selectForPos(current),
                                icon: Icon(
                                  isSelected
                                      ? Icons.check_circle_rounded
                                      : Icons.point_of_sale_rounded,
                                  size: 18,
                                ),
                                label: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    isSelected
                                        ? 'Sudah Dipilih di POS'
                                        : 'Pilih sebagai Customer POS',
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF064E3B),
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: const Color(
                                    0xFFD1FAE5,
                                  ),
                                  disabledForegroundColor: const Color(
                                    0xFF065F46,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  textStyle: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () => _openWhatsApp(current),
                                  icon: const Icon(
                                    Icons.chat_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Chat WhatsApp'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF16A34A),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.pop(sheetContext);
                                    _showCustomerFormDialog(existing: current);
                                  },
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Edit'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF064E3B),
                                    side: const BorderSide(
                                      color: Color(0xFF064E3B),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      () => _confirmDeleteCustomer(
                                        current,
                                        sheetContextToClose: sheetContext,
                                      ),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                  ),
                                  label: const Text('Hapus'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFFDC2626),
                                    side: const BorderSide(
                                      color: Color(0xFFFCA5A5),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 18),
                            const Divider(height: 1),
                            const SizedBox(height: 14),

                            // Transaction Summary
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                const Text(
                                  'Riwayat Transaksi',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                                Text(
                                  '${history.length} transaksi • ${_idrFormat.format(totalSpent)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF047857),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            if (history.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: const Column(
                                  children: [
                                    Icon(
                                      Icons.receipt_long_outlined,
                                      size: 28,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Belum ada riwayat transaksi untuk pelanggan ini.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ...history.take(5).map((tx) {
                                final totalQty = tx.items.fold<int>(
                                  0,
                                  (sum, item) => sum + item.quantity,
                                );
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF4FBF7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFD1FAE5),
                                    ),
                                  ),
                                  child: Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            DateFormat(
                                              'dd/MM/yyyy HH:mm',
                                            ).format(tx.createdAt),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                          Text(
                                            '${tx.channelType.label} • $totalQty pcs',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: Color(0xFF64748B),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        _idrFormat.format(tx.grossTotal),
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF064E3B),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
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
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final customers = appState.customers;
    final query = _searchController.text.trim().toLowerCase();

    final regulerCount =
        customers.where((c) => c.type == CustomerType.reguler).length;
    final santriCount =
        customers.where((c) => c.type == CustomerType.santri).length;
    final resellerCount =
        customers.where((c) => c.type == CustomerType.reseller).length;

    final filteredCustomers =
        customers.where((customer) {
          if (!_matchesFilter(customer, _selectedFilter)) return false;
          if (query.isEmpty) return true;
          return customer.name.toLowerCase().contains(query) ||
              customer.phone.toLowerCase().contains(query) ||
              customer.type.label.toLowerCase().contains(query);
        }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Direktori Pelanggan',
                            style: Theme.of(
                              context,
                            ).textTheme.headlineSmall?.copyWith(
                              color: const Color(0xFF064E3B),
                              fontWeight: FontWeight.w800,
                              fontSize: 21,
                            ),
                          ),
                          const Text(
                            'Mini-CRM • Sapa WA & pilih cepat ke POS',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed: () => _showCustomerFormDialog(),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Tambah'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF064E3B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Summary Stats Strip
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SummaryPill(
                        label: 'Total',
                        count: customers.length,
                        bg: const Color(0xFF064E3B),
                        fg: Colors.white,
                      ),
                      _SummaryPill(
                        label: 'Reguler',
                        count: regulerCount,
                        bg: const Color(0xFFEFF6FF),
                        fg: const Color(0xFF1D4ED8),
                        borderColor: const Color(0xFFBFDBFE),
                      ),
                      _SummaryPill(
                        label: 'Santri',
                        count: santriCount,
                        bg: const Color(0xFFECFDF5),
                        fg: const Color(0xFF047857),
                        borderColor: const Color(0xFFA7F3D0),
                      ),
                      _SummaryPill(
                        label: 'Reseller',
                        count: resellerCount,
                        bg: const Color(0xFFFFFBEB),
                        fg: const Color(0xFFB45309),
                        borderColor: const Color(0xFFFDE68A),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Search Field
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 13.5),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF064E3B),
                      ),
                      suffixIcon:
                          _searchController.text.isNotEmpty
                              ? IconButton(
                                tooltip: 'Hapus pencarian',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              )
                              : null,
                      hintText: 'Cari nama, nomor WA, atau tipe pelanggan',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFFD1FAE5)),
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
                  const SizedBox(height: 10),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children:
                          _CustomerFilter.values.map((filter) {
                            final selected = _selectedFilter == filter;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(
                                  filter.label,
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
                                      () => _selectedFilter = filter,
                                    ),
                              ),
                            );
                          }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Customer List
                  Expanded(
                    child:
                        filteredCustomers.isEmpty
                            ? Center(
                              child: Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFE2E8F0),
                                  ),
                                ),
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.people_outline_rounded,
                                      size: 36,
                                      color: Color(0xFF94A3B8),
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Tidak ada pelanggan yang sesuai filter.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFF64748B),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            : ListView.separated(
                              itemCount: filteredCustomers.length,
                              separatorBuilder:
                                  (_, __) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final customer = filteredCustomers[index];
                                final isSelected =
                                    appState.selectedCustomer?.id ==
                                    customer.id;
                                final colors = _typeColors(customer.type);

                                return Material(
                                  color:
                                      isSelected
                                          ? const Color(0xFFF0FDF4)
                                          : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(18),
                                    onTap:
                                        () =>
                                            _showCustomerDetailSheet(customer),
                                    child: Container(
                                      padding: const EdgeInsets.all(13),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color:
                                              isSelected
                                                  ? const Color(0xFF059669)
                                                  : const Color(0xFFD1FAE5),
                                          width: isSelected ? 1.6 : 1,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFF064E3B,
                                            ).withValues(alpha: 0.04),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.center,
                                            children: [
                                              CircleAvatar(
                                                radius: 23,
                                                backgroundColor: colors.bg,
                                                child: Text(
                                                  _initialsFor(customer.name),
                                                  style: TextStyle(
                                                    color: colors.fg,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 11),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      customer.name,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 14.5,
                                                        color: Color(
                                                          0xFF0F172A,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      customer.phone,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 12.5,
                                                        color: Color(
                                                          0xFF64748B,
                                                        ),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        fontFeatures: [
                                                          FontFeature.tabularFigures(),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              IconButton(
                                                onPressed:
                                                    () =>
                                                        _openWhatsApp(customer),
                                                tooltip: 'Chat WhatsApp',
                                                icon: const Icon(
                                                  Icons.chat_rounded,
                                                  color: Color(0xFF16A34A),
                                                  size: 20,
                                                ),
                                                style: IconButton.styleFrom(
                                                  backgroundColor: const Color(
                                                    0xFFF0FDF4,
                                                  ),
                                                  padding: const EdgeInsets.all(
                                                    7,
                                                  ),
                                                  minimumSize: const Size(
                                                    34,
                                                    34,
                                                  ),
                                                  tapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              IconButton(
                                                onPressed:
                                                    () =>
                                                        _confirmDeleteCustomer(
                                                          customer,
                                                        ),
                                                tooltip: 'Hapus Pelanggan',
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: Color(0xFFDC2626),
                                                  size: 19,
                                                ),
                                                style: IconButton.styleFrom(
                                                  backgroundColor: const Color(
                                                    0xFFFEF2F2,
                                                  ),
                                                  padding: const EdgeInsets.all(
                                                    7,
                                                  ),
                                                  minimumSize: const Size(
                                                    34,
                                                    34,
                                                  ),
                                                  tapTargetSize:
                                                      MaterialTapTargetSize
                                                          .shrinkWrap,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Wrap(
                                            alignment:
                                                WrapAlignment.spaceBetween,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            spacing: 8,
                                            runSpacing: 6,
                                            children: [
                                              _TypeBadge(type: customer.type),
                                              InkWell(
                                                onTap:
                                                    () =>
                                                        _selectForPos(customer),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        isSelected
                                                            ? const Color(
                                                              0xFF064E3B,
                                                            )
                                                            : const Color(
                                                              0xFFECFDF5,
                                                            ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    border: Border.all(
                                                      color:
                                                          isSelected
                                                              ? const Color(
                                                                0xFF064E3B,
                                                              )
                                                              : const Color(
                                                                0xFFA7F3D0,
                                                              ),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        isSelected
                                                            ? Icons
                                                                .check_circle_rounded
                                                            : Icons
                                                                .point_of_sale_rounded,
                                                        size: 13.5,
                                                        color:
                                                            isSelected
                                                                ? Colors.white
                                                                : const Color(
                                                                  0xFF064E3B,
                                                                ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        isSelected
                                                            ? 'Dipilih'
                                                            : 'Pilih ke POS',
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              isSelected
                                                                  ? Colors.white
                                                                  : const Color(
                                                                    0xFF064E3B,
                                                                  ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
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

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.count,
    required this.bg,
    required this.fg,
    this.borderColor,
  });

  final String label;
  final int count;
  final Color bg;
  final Color fg;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              color: fg,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.type});

  final CustomerType type;

  @override
  Widget build(BuildContext context) {
    final colors = _CustomerDirectoryScreenState._typeColors(type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        type.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: colors.fg,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
