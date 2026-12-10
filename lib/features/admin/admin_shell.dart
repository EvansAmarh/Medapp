import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../services/auth_service.dart';
import '../settings/settings_screen.dart';
import '../verify/verify_screen.dart';
import 'dashboard_screen.dart';
import 'product_filter.dart';
import 'products_screen.dart';

/// The app for signed-in admins.
class AdminShell extends StatefulWidget {
  const AdminShell({super.key, required this.profile});

  final AdminProfile profile;

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  final ValueNotifier<ProductFilter> _filter =
      ValueNotifier(ProductFilter.all);

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  void _openProducts(ProductFilter filter) {
    _filter.value = filter;
    setState(() => _index = 1);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(profile: widget.profile, onOpenProducts: _openProducts),
          ProductsScreen(profile: widget.profile, filter: _filter),
          const VerifyScreen(),
          SettingsScreen(admin: widget.profile),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.space_dashboard_outlined),
            selectedIcon: const Icon(Icons.space_dashboard),
            label: s.navDashboard,
          ),
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            selectedIcon: const Icon(Icons.inventory_2),
            label: s.navProducts,
          ),
          NavigationDestination(
            icon: const Icon(Icons.verified_user_outlined),
            selectedIcon: const Icon(Icons.verified_user),
            label: s.navVerify,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
