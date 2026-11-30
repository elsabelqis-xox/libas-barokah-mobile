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
      find.text('Laravel Sanctum Token Encrypted • v1.0.0'),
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
}
