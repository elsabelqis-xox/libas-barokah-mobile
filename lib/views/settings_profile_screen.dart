import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/product.dart';
import '../services/app_providers.dart';
import '../widgets/store_logo_avatar.dart';
import '../widgets/store_tagline.dart';

class SettingsProfileScreen extends StatelessWidget {
  const SettingsProfileScreen({super.key});

  Future<void> _showEditLinksDialog(BuildContext context) async {
    final state = context.read<AppState>();
    final tiktokController = TextEditingController(text: state.tiktokStoreUrl);
    final shopeeController = TextEditingController(text: state.shopeeStoreUrl);
    final waController = TextEditingController(text: state.ownerWhatsAppNumber);

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text(
            'Konfigurasi Tautan Toko',
            style: TextStyle(
              color: Color(0xFF064E3B),
              fontWeight: FontWeight.w800,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: tiktokController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL TikTok Shop / Profil',
                      hintText: 'https://www.tiktok.com/@...',
                      prefixIcon: Icon(Icons.music_note_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: shopeeController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL Shopee Store',
                      hintText: 'https://id.shp.ee/...',
                      prefixIcon: Icon(Icons.shopping_bag_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: waController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'No. WhatsApp Owner',
                      hintText: '0878-6614-1966',
                      prefixIcon: Icon(Icons.chat_rounded),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                state.updateStoreLinks(
                  tiktokUrl: tiktokController.text,
                  shopeeUrl: shopeeController.text,
                  ownerWhatsApp: waController.text,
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

    tiktokController.dispose();
    shopeeController.dispose();
    waController.dispose();

    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Konfigurasi TikTok, Shopee & WhatsApp Owner berhasil disimpan.',
            ),
            backgroundColor: Color(0xFF047857),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final role = appState.role;
    final tiktokUrl = appState.tiktokStoreUrl;
    final shopeeUrl = appState.shopeeStoreUrl;
    final ownerWa = appState.ownerWhatsAppNumber;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pengaturan & Profil',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: const Color(0xFF064E3B),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StoreLogoAvatar(64),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Toko Libas Barokah',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const StoreTagline(
                            spacing: 3,
                            primaryStyle: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                            secondaryStyle: TextStyle(
                              color: Color(0xFF0F766E),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            role == UserRole.owner
                                ? 'Owner / Pemilik • @libasbarokah'
                                : 'Kasir / Live Host • @libasbarokah',
                            style: const TextStyle(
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
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        const Text(
                          'Konfigurasi Tautan Katalog',
                          style: TextStyle(
                            color: Color(0xFF064E3B),
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showEditLinksDialog(context),
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: const Text('Ubah'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF047857),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tautan ini otomatis ditampilkan pada halaman Katalog Publik untuk pelanggan.',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ConfigLinkRow(
                      icon: Icons.music_note_rounded,
                      label: 'TikTok Shop',
                      value: tiktokUrl,
                      url: tiktokUrl,
                    ),
                    const Divider(height: 16, color: Color(0xFFE2E8F0)),
                    _ConfigLinkRow(
                      icon: Icons.shopping_bag_rounded,
                      label: 'Shopee Store',
                      value: shopeeUrl,
                      url: shopeeUrl,
                    ),
                    const Divider(height: 16, color: Color(0xFFE2E8F0)),
                    _ConfigLinkRow(
                      icon: Icons.chat_rounded,
                      label: 'WhatsApp Owner',
                      value: ownerWa.isNotEmpty ? '+$ownerWa' : '',
                      url: ownerWa.isNotEmpty ? 'https://wa.me/$ownerWa' : '',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Rekening Pembayaran Resmi',
                      style: TextStyle(
                        color: Color(0xFF064E3B),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1D4ED8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              Icons.account_balance_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bank BRI • 646501013284536',
                                  style: TextStyle(
                                    color: Color(0xFF0F172A),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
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
                          IconButton(
                            tooltip: 'Salin Rekening BRI',
                            onPressed: () async {
                              await Clipboard.setData(
                                const ClipboardData(text: '646501013284536'),
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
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
                            icon: const Icon(
                              Icons.copy_rounded,
                              color: Color(0xFF1D4ED8),
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informasi Kasir',
                      style: TextStyle(
                        color: Color(0xFF064E3B),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _InfoTile(
                      label: 'Nama Kasir',
                      value: 'Aisyah Ramadhani',
                    ),
                    _InfoTile(
                      label: 'Role',
                      value: role == UserRole.owner ? 'Owner' : 'Kasir',
                    ),
                    const _InfoTile(
                      label: 'Shift',
                      value: 'Pagi • 08:00 - 16:00',
                    ),
                    const _InfoTile(
                      label: 'Outlet',
                      value: 'Toko Libas Barokah (Pusat)',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.green.shade100),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Role Switcher',
                      style: TextStyle(
                        color: Color(0xFF064E3B),
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<UserRole>(
                      segments: const [
                        ButtonSegment<UserRole>(
                          value: UserRole.cashier,
                          icon: Icon(Icons.person_2_rounded),
                          label: Text('Kasir'),
                        ),
                        ButtonSegment<UserRole>(
                          value: UserRole.owner,
                          icon: Icon(Icons.admin_panel_settings_rounded),
                          label: Text('Owner'),
                        ),
                      ],
                      selected: {role},
                      onSelectionChanged: (selection) {
                        context.read<AppState>().setRole(selection.first);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.read<AppState>().setRole(UserRole.cashier);
                    Navigator.of(
                      context,
                    ).pushNamedAndRemoveUntil('/login', (route) => false);
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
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
      ),
    );
  }
}

class _ConfigLinkRow extends StatelessWidget {
  const _ConfigLinkRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.url,
  });

  final IconData icon;
  final String label;
  final String value;
  final String url;

  Future<void> _testOpenLink(BuildContext context) async {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (trimmed.isEmpty || uri == null || !uri.hasScheme) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Tautan $label belum diisi.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Tidak dapat membuka tautan $label.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = value.trim().isEmpty;

    return Row(
      children: [
        Icon(icon, color: const Color(0xFF047857), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isEmpty ? 'Belum diatur' : value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isEmpty
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                  fontSize: 12,
                  fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Tes buka $label',
          onPressed: () => _testOpenLink(context),
          icon: const Icon(
            Icons.open_in_new_rounded,
            size: 18,
            color: Color(0xFF047857),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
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