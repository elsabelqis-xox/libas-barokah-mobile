import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_providers.dart';
import '../widgets/store_logo_avatar.dart';
import '../widgets/store_tagline.dart';
import 'catalog_inventory_screen.dart';
import 'customer_directory_screen.dart';
import 'live_assistant_screen.dart';
import 'pos_checkout_screen.dart';
import 'settings_profile_screen.dart';
import 'velocity_analytics_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key, this.ownerMode = false});

  final bool ownerMode;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AppState>().role;
    final isOwner = widget.ownerMode || role == UserRole.owner;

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
      'Pelanggan',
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
      appBar: AppBar(
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
        toolbarHeight: 74,
        title: Row(
          children: [
            StoreLogoAvatar(34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Toko Libas Barokah',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFF064E3B),
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: 2),
                  StoreTagline(
                    spacing: 1,
                    primaryMaxLines: 2,
                    secondaryMaxLines: 1,
                    primaryStyle: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                    secondaryStyle: TextStyle(
                      color: Color(0xFF0F766E),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
