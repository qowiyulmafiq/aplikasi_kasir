import 'dart:ui';

/// App-wide responsive layout breakpoints and content width caps.
const double kTabletBreakpoint = 600.0;

/// Wide landscape threshold where [MainLayout] switches from bottom
/// [NavigationBar] to a left-side [NavigationRail].
const double kNavigationRailBreakpoint = 800.0;

/// Standard max width for form and settings content on wide screens.
const double kMaxFormWidth = 680.0;

/// Returns true when the viewport is a wide landscape screen suitable for a
/// left-side [NavigationRail] instead of a bottom navigation bar.
bool useNavigationRail(Size size) =>
    size.width >= kNavigationRailBreakpoint && size.width > size.height;

/// Layout variants for Cashier Mode.
enum CashierLayout { tablet, compactLandscape, compactPortrait }

/// Single source of truth for Cashier Mode sizing rules.
class CashierBreakpoints {
  static const double tabletMinWidth = 700;
  static const double tabletMinHeight = 520; // avoids "wide but 360 tall"
  static const double compactLandscapeMinWidth = 560;
  static const double suggestMinWidth = 600;
  static const double minTouch = 48;
  static const double primaryActionHeight = 56;
  static const double railWide = 96;
  static const double railCompact = 72;
  static const double orderPaneMin = 240;
  static const double orderPaneMax = 420;
  static const double orderPaneCompactMax = 320;
  static const double orderPaneTabletMin = 320;
  static const double orderPaneTabletMax = 380;
  static const double productCardMaxExtent = 220;
  static const double compactProductCardMaxExtent = 190;

  /// Catalog panes at least this wide use the responsive card grid.
  static const double wideCatalogMinWidth = 600;
  static const double productGridMaxCrossAxisExtent = 260;
  static const double productGridSpacing = 12;
  static const double productGridCardExtent = 188;
  static const double bottomSheetMaxWidth = 560;
}

CashierLayout resolveCashierLayout(Size size) {
  if (size.width >= CashierBreakpoints.tabletMinWidth &&
      size.height >= CashierBreakpoints.tabletMinHeight) {
    return CashierLayout.tablet;
  }
  if (size.width > size.height &&
      size.width >= CashierBreakpoints.compactLandscapeMinWidth) {
    return CashierLayout.compactLandscape;
  }
  return CashierLayout.compactPortrait;
}

bool shouldSuggestCashierMode(Size size) =>
    size.width >= CashierBreakpoints.suggestMinWidth ||
    size.width > size.height;
