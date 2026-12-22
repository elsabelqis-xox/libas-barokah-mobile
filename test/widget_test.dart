// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:libas_barokah_mobile/main.dart';
import 'package:libas_barokah_mobile/models/product.dart';
import 'package:libas_barokah_mobile/models/transaction.dart';
import 'package:libas_barokah_mobile/services/app_providers.dart';
import 'package:libas_barokah_mobile/views/catalog_inventory_screen.dart';
import 'package:libas_barokah_mobile/views/customer_directory_screen.dart';
import 'package:libas_barokah_mobile/views/live_assistant_screen.dart';
import 'package:libas_barokah_mobile/views/pos_checkout_screen.dart';
import 'package:libas_barokah_mobile/views/public_catalog_screen.dart';
import 'package:libas_barokah_mobile/views/velocity_analytics_screen.dart';

void main() {
  testWidgets('Login screen renders the Libas Barokah branding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('TOKO LIBAS BAROKAH'), findsOneWidget);
    expect(find.text('MASUK KE SISTEM'), findsOneWidget);
    expect(
      find.text('Sistem Informasi Omnichannel POS • v1.0.0'),
      findsOneWidget,
    );
  });

  testWidgets('Dashboard contains the full 5-tab navigation', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: const MaterialApp(home: AppDashboardShell()),
      ),
    );

    expect(find.text('Live Assistant'), findsOneWidget);
    expect(find.text('POS Kasir'), findsOneWidget);
    expect(find.text('Katalog Stok'), findsOneWidget);
    expect(find.text('Analitik'), findsOneWidget);
    expect(find.text('Pengaturan'), findsOneWidget);
  });

  testWidgets('3-way role selector switches form cleanly with no overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());

    expect(find.text('Kasir / Host'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Pelanggan'), findsOneWidget);
    expect(
      find.text('Lihat Katalog Pelanggan (Tanpa Login)'),
      findsNothing,
    );

    // Default owner role auto-fills owner email and shows login + biometric
    expect(find.text('owner@libasbarokah.id'), findsOneWidget);
    expect(find.text('MASUK KE SISTEM'), findsOneWidget);
    expect(find.text('Akses Cepat Biometrik'), findsOneWidget);

    // Switch to Kasir / Host
    await tester.tap(find.text('Kasir / Host'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('kasir@libasbarokah.id'), findsOneWidget);
    expect(find.text('MASUK KE SISTEM'), findsOneWidget);

    // Switch to Pelanggan
    await tester.tap(find.text('Pelanggan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Email'), findsNothing);
    expect(find.text('Password'), findsNothing);
    expect(find.text('Akses Cepat Biometrik'), findsNothing);
    expect(
      find.text('Selamat Datang di Katalog Libas Barokah'),
      findsOneWidget,
    );
    expect(find.text('Stok Real-Time'), findsOneWidget);
    expect(find.text('Bank BRI'), findsOneWidget);
    expect(find.text('Direct WA Owner'), findsOneWidget);
    expect(find.text('BUKA KATALOG PELANGGAN'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Guest can open PublicCatalogScreen TikTok Showcase without HPP', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());

    final customerTab = find.text('Pelanggan');
    expect(customerTab, findsOneWidget);
    await tester.ensureVisible(customerTab);
    await tester.tap(customerTab);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final openCatalogButton = find.text('BUKA KATALOG PELANGGAN');
    expect(openCatalogButton, findsOneWidget);
    await tester.ensureVisible(openCatalogButton);
    await tester.tap(openCatalogButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Katalog Toko Libas Barokah'), findsOneWidget);
    expect(find.text('Sarung Lamiri MST Rayon'), findsOneWidget);
    expect(find.textContaining('HPP'), findsNothing);
    expect(find.textContaining('Margin'), findsNothing);

    // Tap Peci Rotan card to open TikTok Showcase variant selector sheet
    await tester.tap(find.widgetWithText(ChoiceChip, 'Peci Rotan'));
    await tester.pumpAndSettle();
    final peciCard = find.text('Peci Rotan Gorontalo Standar');
    expect(peciCard, findsOneWidget);
    await tester.tap(peciCard);
    await tester.pumpAndSettle();

    expect(find.text('Panduan ukuran'), findsOneWidget);
    expect(find.text('No. 2'), findsOneWidget);
    expect(find.text('No. 12'), findsOneWidget);
    expect(find.text('Catatan Pembeli (Opsional)'), findsOneWidget);

    // Open size guide dialog
    await tester.tap(find.text('Panduan ukuran'));
    await tester.pumpAndSettle();
    expect(find.text('Panduan Ukuran Peci Rotan'), findsOneWidget);
    expect(find.text('≈ 52 cm'), findsOneWidget);
    expect(find.text('≈ 62 cm'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();

    // Tap Beli Sekarang -> opens Cart & WA sheet with Bank BRI card
    await tester.tap(find.text('Beli Sekarang'));
    await tester.pumpAndSettle();

    final cartList = find.byType(ListView).last;
    await tester.drag(cartList, const Offset(0, -400));
    await tester.pumpAndSettle();

    expect(find.text('BANK BRI'), findsOneWidget);
    expect(find.text('646501013284536'), findsOneWidget);
    expect(find.text('Salin Rekening'), findsOneWidget);
    expect(
      find.text('Pesan & Kirim Bukti Transfer ke WA Owner'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Seller Center inventory form renders cleanly on 320x740', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: CatalogInventoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('7 produk induk • Single Source of Truth'), findsOneWidget);
    await tester.tap(find.text('Tambah Produk / Stok'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Produk Baru'), findsOneWidget);
    expect(find.text('Info Dasar'), findsOneWidget);
    expect(find.text('Tambah Varian'), findsOneWidget);

    final addVariantBtn = find.text('Tambah Varian');
    await tester.ensureVisible(addVariantBtn);
    await tester.pumpAndSettle();
    await tester.tap(addVariantBtn);
    await tester.pumpAndSettle();
    expect(find.text('Varian (2)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PublicCatalogScreen shows all 7 parent products', (
    WidgetTester tester,
  ) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PublicCatalogScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(state.products.length, 7);
    expect(find.text('Sarung Lamiri MST Rayon'), findsOneWidget);
  });

  testWidgets('POS checkout renders desktop split layout and respects RBAC', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    state.setRole(UserRole.owner);
    final firstVariant = state.products.first.variants.first;

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PosCheckoutScreen()),
      ),
    );

    // Empty state & key elements
    expect(find.text('Keranjang masih kosong'), findsOneWidget);
    expect(find.text('+ Tambah Produk Cepat'), findsOneWidget);
    expect(find.text('646501013284536'), findsOneWidget);
    expect(find.text('DRAFT NOTA DIRECT WA (0% FEE)'), findsOneWidget);
    expect(find.text('BAYAR & POTONG STOK FISIK'), findsOneWidget);

    // Owner sees margin breakdown
    expect(find.text('Ringkasan Margin'), findsOneWidget);
    expect(find.text('Total HPP Produk'), findsOneWidget);
    expect(find.text('Estimasi Net Profit'), findsOneWidget);

    // Add item and switch channel to TikTok Live
    state.addToCart(firstVariant, quantity: 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Keranjang masih kosong'), findsNothing);

    await tester.tap(find.text('TikTok Live'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Kunjungi Profil TikTok Toko ↗'), findsOneWidget);
    expect(find.text('Potongan Fee (8%)'), findsOneWidget);

    // Switch role to Cashier: HPP, marketplace fee, and Net Profit must be hidden
    state.setRole(UserRole.cashier);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Ringkasan Penjualan'), findsOneWidget);
    expect(find.text('Total Bayar'), findsOneWidget);
    expect(find.text('Total HPP Produk'), findsNothing);
    expect(find.text('Estimasi Net Profit'), findsNothing);
    expect(find.textContaining('HPP Rp'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('POS checkout stacks cleanly on narrow mobile with no overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    state.setRole(UserRole.cashier);
    state.addToCart(state.products.first.variants.first, quantity: 1);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PosCheckoutScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Toko Offline'), findsOneWidget);
    expect(find.text('TikTok Live'), findsOneWidget);
    expect(find.text('Shopee'), findsOneWidget);
    expect(find.text('Direct WA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'POS interactive flows: search, category filter, stock limit, payment change, and receipt checkout',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = AppState();
      state.setRole(UserRole.cashier);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: PosCheckoutScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Category filter (no Batik & Lainnya) & real-time search
      expect(find.widgetWithText(ChoiceChip, 'Batik & Lainnya'), findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Peci Rotan'));
      await tester.pumpAndSettle();
      expect(find.text('Peci Rotan Gorontalo Super Premium'), findsOneWidget);
      expect(find.text('Sarung Lamiri MST Rayon'), findsNothing);

      final searchField = find.widgetWithText(
        TextField,
        'Cari produk, motif, ukuran, atau SKU...',
      );
      await tester.enterText(searchField, 'PRG-STD-CS');
      await tester.pumpAndSettle();
      // Only 1 parent product matches
      expect(find.text('1 produk'), findsOneWidget);

      // 2. Click product card -> opens Variant Picker Bottom Sheet -> add to cart POS
      await tester.tap(find.text('Peci Rotan Gorontalo Standar').first);
      await tester.pumpAndSettle();
      expect(find.text('Panduan ukuran'), findsOneWidget);
      expect(find.text('Catatan Pembeli (Opsional)'), findsOneWidget);
      await tester.tap(find.text('Tambah ke Keranjang POS'));
      await tester.pumpAndSettle();
      expect(state.cart.length, 1);
      expect(state.cart.first['quantity'], 1);

      // 3. Payment quick nominal & automatic change (150.000 price, pay 200.000 -> change 50.000)
      final chip200 = find.widgetWithText(ActionChip, 'Rp 200rb');
      await tester.ensureVisible(chip200);
      await tester.tap(chip200);
      await tester.pumpAndSettle();
      expect(find.text('Kembalian'), findsOneWidget);
      expect(find.text('Rp 50.000'), findsOneWidget);

      // Short payment blocks checkout
      final chip100 = find.widgetWithText(ActionChip, 'Rp 100rb');
      await tester.tap(chip100);
      await tester.pumpAndSettle();
      expect(find.text('Kurang Bayar'), findsOneWidget);

      // Dismiss snackbar before tapping bottom-right checkout button
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      final checkoutBtn = find.text('BAYAR & POTONG STOK FISIK');
      await tester.ensureVisible(checkoutBtn);
      await tester.tap(checkoutBtn);
      await tester.pumpAndSettle();
      expect(find.text('Struk Transaksi'), findsNothing);
      expect(find.textContaining('Uang diterima kurang'), findsOneWidget);

      // Dismiss short-payment snackbar, pay 200rb, and checkout
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();
      await tester.tap(chip200);
      await tester.pumpAndSettle();
      await tester.tap(checkoutBtn);
      await tester.pumpAndSettle();

      // 4. Receipt dialog shown with Copy & WA options, Cashier RBAC preserved
      expect(find.text('Struk Transaksi'), findsOneWidget);
      expect(find.text('Salin Nota'), findsOneWidget);
      expect(find.text('Kirim WA'), findsOneWidget);
      expect(find.text('Ringkasan Internal Owner'), findsNothing);

      // 5. Stock deducted from provider (6 -> 5) & cart reset
      expect(state.findVariantById('peci-std-coklat-spesial')?.stockQuantity, 5);
      expect(state.cart, isEmpty);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang masih kosong'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('normalizeIndonesianPhone converts Indonesian formats cleanly', () {
    expect(
      PosCheckoutScreen.normalizeIndonesianPhone('08123456789'),
      '628123456789',
    );
    expect(
      PosCheckoutScreen.normalizeIndonesianPhone('0812-3456-7890'),
      '6281234567890',
    );
    expect(
      PosCheckoutScreen.normalizeIndonesianPhone('+62 812 3456 789'),
      '628123456789',
    );
    expect(
      PosCheckoutScreen.normalizeIndonesianPhone('62878-6614-1966'),
      '6287866141966',
    );
    expect(PosCheckoutScreen.normalizeIndonesianPhone('   '), '');
  });

  testWidgets('POS customer WA field previews normalized number cleanly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PosCheckoutScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final waField = find.widgetWithText(
      TextField,
      'No. WhatsApp Customer (Opsional)',
    );
    expect(waField, findsOneWidget);
    await tester.ensureVisible(waField);
    await tester.enterText(waField, '+0812-3456 789');
    await tester.pumpAndSettle();
    expect(find.text('Format WA: 628123456789'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LiveAssistantScreen shows 3 Peci tiers, Sarung showcase, and no stale filters on 320x740', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: LiveAssistantScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // No stale filters
    expect(find.text('Semi Sutra'), findsNothing);
    expect(find.widgetWithText(ChoiceChip, 'Full Sutra'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Mesres'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Rayon'), findsOneWidget);

    // 3 Peci tiers displayed
    expect(find.text('Peci Rotan Gorontalo Standar'), findsOneWidget);
    expect(find.text('Peci Rotan Gorontalo Premium'), findsOneWidget);
    expect(find.text('Peci Rotan Gorontalo Super Premium'), findsOneWidget);

    // Open variant picker sheet from Peci card
    await tester.tap(find.text('Peci Rotan Gorontalo Standar'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah'), findsNothing);
    expect(find.text('Masukkan ke Keranjang POS'), findsOneWidget);
    await tester.tap(find.text('Masukkan ke Keranjang POS'));
    await tester.pumpAndSettle();
    expect(state.cart.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('VelocityAnalyticsScreen syncs 7 parent products live from AppState on 320x740', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(home: VelocityAnalyticsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // No stale name
    expect(find.textContaining('Peci Rotan Super No. 7'), findsNothing);

    // 7 parent products & live badges
    expect(find.text('7 produk induk • Live'), findsOneWidget);
    expect(find.text('Sarung Lamiri MST Rayon'), findsOneWidget);
    expect(find.text('Sarung Ketjubung Style SGD Gold'), findsOneWidget);
    expect(find.text('Fast-Moving'), findsWidgets);
    expect(find.text('Stable'), findsWidgets);
    expect(find.text('Slow-Moving'), findsOneWidget);
    expect(find.textContaining('/ week'), findsWidgets);
    expect(find.textContaining('Runway:'), findsWidgets);

    // Live stock sync: initial Peci Rotan Super Premium totalStock = 9 (4 + 5)
    expect(find.textContaining('9 pcs • Peci Rotan'), findsOneWidget);
    final superPremiumVariant = state.findVariantById('peci-sp-coklat-spesial')!;
    state.completeTransaction(
      Transaction(
        items: [TransactionItem(variant: superPremiumVariant, quantity: 2)],
        channelType: ChannelType.offlineStore,
        createdAt: DateTime.now(),
        customerName: 'Test',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('7 pcs • Peci Rotan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PublicCatalogScreen syncs TikTok, Shopee, and Chat WA Owner links on 320x740', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PublicCatalogScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TikTok Shop'), findsOneWidget);
    expect(find.text('Shopee'), findsOneWidget);
    expect(find.text('Chat WA Owner'), findsOneWidget);

    // Phone normalization in AppState
    state.updateStoreLinks(ownerWhatsApp: '0812-3456-7890');
    expect(state.ownerWhatsAppNumber, '6281234567890');

    // Clearing URL & WA in provider shows friendly SnackBars instead of crashing
    state.updateStoreLinks(tiktokUrl: '', shopeeUrl: '', ownerWhatsApp: '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('TikTok Shop'));
    await tester.pumpAndSettle();
    expect(
      find.text('Tautan TikTok Shop belum diisi di menu Pengaturan.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Chat WA Owner'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nomor WhatsApp Owner belum diisi di menu Pengaturan.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('CustomerDirectoryScreen mini-CRM flows cleanly on 320x740', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: CustomerDirectoryScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Direktori Pelanggan'), findsOneWidget);
    expect(find.text('RA'), findsOneWidget); // Rina Aulia initials
    expect(find.text('Rina Aulia'), findsOneWidget);
    expect(find.text('Ustadz Falah'), findsOneWidget);
    expect(find.text('Mitra Kosmetik Jaya'), findsOneWidget);

    // Filter chip Santri
    await tester.tap(find.widgetWithText(ChoiceChip, 'Santri'));
    await tester.pumpAndSettle();
    expect(find.text('Ustadz Falah'), findsOneWidget);
    expect(find.text('Rina Aulia'), findsNothing);

    // Tap card to open Detail Bottom Sheet
    await tester.tap(find.text('Ustadz Falah'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih sebagai Customer POS'), findsOneWidget);
    expect(find.text('Chat WhatsApp'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(
      find.text('Belum ada riwayat transaksi untuk pelanggan ini.'),
      findsOneWidget,
    );

    // Select for POS from bottom sheet
    await tester.tap(find.text('Pilih sebagai Customer POS'));
    await tester.pumpAndSettle();
    expect(state.selectedCustomer?.name, 'Ustadz Falah');
    expect(find.text('Sudah Dipilih di POS'), findsOneWidget);

    // Delete button inside bottom sheet clears selectedCustomer when confirmed
    expect(find.text('Hapus'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Pelanggan?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();
    expect(state.selectedCustomer, isNull);
    expect(find.text('Ustadz Falah'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('AppState persists added and deleted customers via SharedPreferences', () async {
    SharedPreferences.setMockInitialValues({});

    final state1 = AppState();
    await state1.customersLoaded;
    expect(state1.customers.length, 3);

    state1.addCustomer(name: 'Haji Yusuf', phone: '081299998888');
    // Wait a tick for async SharedPreferences write
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Simulate app restart with a fresh AppState reading from SharedPreferences
    final state2 = AppState();
    await state2.customersLoaded;
    expect(state2.customers.any((c) => c.name == 'Haji Yusuf'), isTrue);
    expect(state2.selectedCustomer?.name, 'Haji Yusuf');

    // Delete active customer and verify persistence + cleared POS selection
    final yusuf = state2.customers.firstWhere((c) => c.name == 'Haji Yusuf');
    state2.deleteCustomer(yusuf.id);
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final state3 = AppState();
    await state3.customersLoaded;
    expect(state3.customers.any((c) => c.name == 'Haji Yusuf'), isFalse);
    expect(state3.selectedCustomer, isNull);
  });
}
