import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/layout/cashier_breakpoints.dart';
import '../providers/system_settings_provider.dart';
import '../widgets/custom_bottom_nav.dart';

class MainLayout extends ConsumerWidget {
  final Widget child;

  const MainLayout({super.key, required this.child});

  static const _railDestinations = [
    NavigationRailDestination(
      icon: Icon(Icons.point_of_sale_outlined),
      selectedIcon: Icon(Icons.point_of_sale),
      label: Text('Kasir'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.receipt_long_outlined),
      selectedIcon: Icon(Icons.receipt_long),
      label: Text('Riwayat'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.inventory_2_outlined),
      selectedIcon: Icon(Icons.inventory_2),
      label: Text('Inventaris'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: Text('Profil'),
    ),
  ];

  void _onDestinationSelected(BuildContext context, int index) {
    if (index == 0) {
      context.go('/pos');
    } else if (index == 1) {
      context.go('/history');
    } else if (index == 2) {
      context.go('/inventory');
    } else if (index == 3) {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final cashierMode = ref.watch(systemSettingsNotifierProvider).cashierMode;
    int currentIndex = 0;

    if (location.startsWith('/history')) {
      currentIndex = 1;
    } else if (location.startsWith('/inventory')) {
      currentIndex = 2;
    } else if (location.startsWith('/profile')) {
      currentIndex = 3;
    }

    // Cashier Mode hides the nav only on /pos; management tabs keep it so
    // there is always a visible way back.
    final hideNav = cashierMode && location.startsWith('/pos');
    final showRail = !hideNav && useNavigationRail(MediaQuery.sizeOf(context));

    return Scaffold(
      body: showRail
          ? Row(
              children: [
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    selectedIndex: currentIndex,
                    onDestinationSelected: (index) =>
                        _onDestinationSelected(context, index),
                    labelType: NavigationRailLabelType.all,
                    destinations: _railDestinations,
                  ),
                ),
                const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: (hideNav || showRail)
          ? null
          : CustomBottomNav(
              currentIndex: currentIndex,
              onTap: (index) => _onDestinationSelected(context, index),
            ),
    );
  }
}
