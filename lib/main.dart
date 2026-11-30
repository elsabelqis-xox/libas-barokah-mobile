import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'models/product.dart';
import 'services/app_providers.dart';
import 'views/catalog_inventory_screen.dart';
import 'views/customer_directory_screen.dart';
import 'views/live_assistant_screen.dart';
import 'views/login_screen.dart';
import 'views/main_navigation_shell.dart';
import 'views/pos_checkout_screen.dart';
import 'views/public_catalog_screen.dart';
import 'views/settings_profile_screen.dart';
import 'views/velocity_analytics_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) => AppState(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Libas Barokah Mobile',
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          primaryColor: const Color(0xFF064E3B),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF064E3B),
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.plusJakartaSansTextTheme(
            ThemeData.light().textTheme,
          ),
        ),
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginScreen(),
          '/': (context) => const LoginScreen(),
          '/public-catalog': (context) => const PublicCatalogScreen(),
          '/dashboard': (context) => const MainNavigationShell(),
          '/owner-dashboard':
              (context) => const MainNavigationShell(ownerMode: true),
        },
      ),
    );
  }
}

class AppDashboardShell extends StatefulWidget {
  const AppDashboardShell({super.key, this.ownerMode = false});

  final bool ownerMode;

  @override
  State<AppDashboardShell> createState() => _AppDashboardShellState();
}

class _AppDashboardShellState extends State<AppDashboardShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AppState>().role;
    final isOwner = role == UserRole.owner;

    final screens = <Widget>[
      const LiveAssistantScreen(),
      const PosCheckoutScreen(),
      if (isOwner) const CatalogInventoryScreen(),
      const CustomerDirectoryScreen(),
      if (isOwner) VelocityAnalyticsScreen(),
      const SettingsProfileScreen(),
    ];

    final labels = <String>[
      'Live Assistant',
      'POS Kasir',
      if (isOwner) 'Katalog Stok',
      'Customer',
      if (isOwner) 'Analitik',
      'Pengaturan',
    ];

    final icons = <IconData>[
      Icons.live_tv_rounded,
      Icons.point_of_sale_rounded,
      if (isOwner) Icons.inventory_2_rounded,
      Icons.people_alt_rounded,
      if (isOwner) Icons.analytics_rounded,
      Icons.settings_rounded,
    ];

    if (_currentIndex >= screens.length) {
      _currentIndex = screens.length - 1;
    }

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: [
          for (var i = 0; i < labels.length; i++)
            NavigationDestination(icon: Icon(icons[i]), label: labels[i]),
        ],
      ),
    );
  }
}
