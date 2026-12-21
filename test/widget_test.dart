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
import 'package:libas_barokah_mobile/services/app_providers.dart';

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
}
