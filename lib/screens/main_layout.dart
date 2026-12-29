import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/layout/cashier_breakpoints.dart';
import '../core/theme/app_theme.dart';
import '../providers/cart_provider.dart';
import '../providers/system_settings_provider.dart';
import '../widgets/custom_bottom_nav.dart';

class MainLayout extends ConsumerWidget {
  final Widget child;

  const MainLayout({super.key, required this.child});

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

  List<NavigationRailDestination> _buildRailDestinations(
    int cartCount,
    AppSemanticColors semantic, {
    required bool compact,
  }) {
    final itemPadding = compact
        ? EdgeInsets.zero
        : const EdgeInsets.symmetric(vertical: AppSpacing.xs);

    Widget wrapCartBadge(Widget icon) {
      return Badge(
        isLabelVisible: cartCount > 0,
        backgroundColor: semantic.success,
        textColor: semantic.onSuccess,
        label: Text(
          cartCount > 99 ? '99+' : '$cartCount',
          style: AppTypography.tabular(
            const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
          ),
        ),
        child: icon,
      );
    }

    return [
      NavigationRailDestination(
        padding: itemPadding,
        icon: wrapCartBadge(const Icon(Icons.point_of_sale_outlined)),
        selectedIcon: wrapCartBadge(const Icon(Icons.point_of_sale)),
        label: const Text('Kasir'),
      ),
      NavigationRailDestination(
        padding: itemPadding,
        icon: const Icon(Icons.receipt_long_outlined),
        selectedIcon: const Icon(Icons.receipt_long),
        label: const Text('Riwayat'),
      ),
      NavigationRailDestination(
        padding: itemPadding,
        icon: const Icon(Icons.inventory_2_outlined),
        selectedIcon: const Icon(Icons.inventory_2),
        label: const Text('Inventaris'),
      ),
      NavigationRailDestination(
        padding: itemPadding,
        icon: const Icon(Icons.person_outline),
        selectedIcon: const Icon(Icons.person),
        label: const Text('Profil'),
      ),
    ];
  }

  Widget _buildBrandHeader(
    BuildContext context,
    ColorScheme scheme,
    AppSemanticColors semantic,
    Color navSurface,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      key: const ValueKey('railBrandMark'),
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? scheme.surfaceContainerHigh : scheme.primary,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isDark
                        ? scheme.outline.withValues(alpha: 0.45)
                        : scheme.primary,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.storefront_rounded,
                  size: 22,
                  color: isDark ? scheme.primary : scheme.onPrimary,
                ),
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: semantic.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: navSurface, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: 32,
            child: Divider(height: 1, color: scheme.outlineVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildRailFooter(
    BuildContext context,
    WidgetRef ref,
    ColorScheme scheme,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tooltip = isDark ? 'Beralih ke Mode Terang' : 'Beralih ke Mode Gelap';

    return Expanded(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Tooltip(
            message: tooltip,
            child: Material(
              key: const ValueKey('railThemeToggle'),
              color:
                  isDark ? scheme.surfaceContainer : scheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  ref
                      .read(systemSettingsNotifierProvider.notifier)
                      .updateSettings(themeMode: isDark ? 'light' : 'dark');
                },
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final semantic = AppSemanticColors.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final navSurface =
        isDark ? scheme.surfaceContainerLow : scheme.surfaceContainerLowest;

    final location = GoRouterState.of(context).uri.path;
    final cashierMode = ref.watch(systemSettingsNotifierProvider).cashierMode;
    final cartCount = ref.watch(cartProvider).fold<int>(
          0,
          (sum, item) => sum + item.kuantitas,
        );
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
                ColoredBox(
                  color: navSurface,
                  child: SafeArea(
                    right: false,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final showChrome = constraints.maxHeight >= 480;
                        return NavigationRail(
                          backgroundColor: navSurface,
                          selectedIndex: currentIndex,
                          onDestinationSelected: (index) =>
                              _onDestinationSelected(context, index),
                          labelType: NavigationRailLabelType.all,
                          leading: showChrome
                              ? _buildBrandHeader(
                                  context,
                                  scheme,
                                  semantic,
                                  navSurface,
                                )
                              : null,
                          trailing: showChrome
                              ? _buildRailFooter(context, ref, scheme)
                              : null,
                          destinations: _buildRailDestinations(
                            cartCount,
                            semantic,
                            compact: !showChrome,
                          ),
                        );
                      },
                    ),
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
