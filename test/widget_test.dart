// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:libas_barokah_mobile/main.dart';
import 'package:libas_barokah_mobile/models/product.dart';
import 'package:libas_barokah_mobile/services/app_providers.dart';
import 'package:libas_barokah_mobile/views/pos_checkout_screen.dart';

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

  testWidgets('Guest can open PublicCatalogScreen and filter items without HPP', (
    WidgetTester tester,
  ) async {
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
    expect(find.text('Sarung Lamiri Ijo Premium'), findsWidgets);
    expect(find.textContaining('HPP'), findsNothing);
    expect(find.textContaining('Margin'), findsNothing);

    final addButton = find.text('+ Pesan').first;
    await tester.ensureVisible(addButton);
    await tester.pump();
    await tester.tap(addButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final cartButton = find.text('Keranjang & WA');
    expect(cartButton, findsOneWidget);
    await tester.tap(cartButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('BANK BRI'), findsOneWidget);
    expect(find.text('646501013284536'), findsOneWidget);
    expect(find.text('Salin Rekening'), findsOneWidget);
    expect(
      find.text('Pesan & Kirim Bukti Transfer ke WA Owner'),
      findsOneWidget,
    );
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

      // 1. Category filter & real-time search
      await tester.tap(find.widgetWithText(ChoiceChip, 'Peci / Songkok'));
      await tester.pumpAndSettle();
      expect(find.text('Peci Rotan Gorontalo Super Premium'), findsWidgets);
      expect(find.text('Sarung Lamiri Ijo Premium'), findsNothing);

      final searchField = find.widgetWithText(
        TextField,
        'Cari produk, motif, ukuran, atau SKU...',
      );
      await tester.enterText(searchField, 'PRG-SP-5');
      await tester.pumpAndSettle();
      // Only 1 variant matches (stockQuantity = 1, sellingPrice = 150000)
      expect(find.text('1 varian'), findsOneWidget);

      // 2. Click product card to add to cart; clicking again hits stock limit (1)
      await tester.tap(find.text('Peci Rotan Gorontalo Super Premium').first);
      await tester.pumpAndSettle();
      expect(state.cart.length, 1);
      expect(state.cart.first['quantity'], 1);

      await tester.tap(find.text('Peci Rotan Gorontalo Super Premium').first);
      await tester.pumpAndSettle();
      expect(state.cart.first['quantity'], 1);
      expect(find.textContaining('Maksimal stok tersedia'), findsOneWidget);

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

      // 5. Stock deducted from provider & cart reset
      expect(state.findVariantById('peci-super-5')?.stockQuantity, 0);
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
}
