import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/customer.dart';
import '../services/app_providers.dart';

class CustomerDirectoryScreen extends StatefulWidget {
  const CustomerDirectoryScreen({super.key});

  @override
  State<CustomerDirectoryScreen> createState() =>
      _CustomerDirectoryScreenState();
}

class _CustomerDirectoryScreenState extends State<CustomerDirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final customers = appState.customers;
    final query = _searchController.text.trim().toLowerCase();

    final filteredCustomers =
        customers.where((customer) {
          if (query.isEmpty) return true;
          return customer.name.toLowerCase().contains(query) ||
              customer.phone.toLowerCase().contains(query) ||
              customer.type.label.toLowerCase().contains(query);
        }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Customer Directory',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF064E3B),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _showAddCustomerDialog(context),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: 'Cari nama, nomor, atau tipe customer',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),
              Expanded(
                child:
                    filteredCustomers.isEmpty
                        ? const Center(
                          child: Text(
                            'Tidak ada customer yang sesuai pencarian.',
                          ),
                        )
                        : ListView.separated(
                          itemCount: filteredCustomers.length,
                          separatorBuilder:
                              (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final customer = filteredCustomers[index];
                            final isSelected =
                                appState.selectedCustomer?.id == customer.id;

                            return Card(
                              elevation: 0,
                              color:
                                  isSelected
                                      ? const Color(0xFFE6F9F0)
                                      : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: BorderSide(
                                  color:
                                      isSelected
                                          ? const Color(0xFF059669)
                                          : Colors.green.shade100,
                                ),
                              ),
                              child: ListTile(
                                title: Text(
                                  customer.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(customer.phone),
                                    Text('Tipe: ${customer.type.label}'),
                                  ],
                                ),
                                trailing:
                                    isSelected
                                        ? const Chip(
                                          label: Text('Dipilih'),
                                          backgroundColor: Color(0xFFDCFCE7),
                                          labelStyle: TextStyle(
                                            color: Color(0xFF065F46),
                                          ),
                                        )
                                        : const Icon(
                                          Icons.chevron_right_rounded,
                                        ),
                                onTap: () {
                                  appState.setSelectedCustomer(customer);
                                },
                              ),
                            );
                          },
                        ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAddCustomerDialog(BuildContext context) async {
    final appState = context.read<AppState>();
    final messenger = ScaffoldMessenger.maybeOf(context);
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
                      decoration: const InputDecoration(
                        labelText: 'Tipe Customer',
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

    if (added == true) {
      if (!mounted) return;
      if (messenger != null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Customer baru berhasil disimpan.')),
        );
      }
    }
  }
}
