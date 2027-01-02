import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../providers/cart_provider.dart';
import '../../../providers/held_orders_provider.dart';
import '../../../providers/operational_settings_provider.dart';
import '../../../providers/user_profile_provider.dart';
import '../../../utils/cart_helpers.dart';
import '../../../utils/currency_formatter.dart';
import '../../../utils/dialog_helper.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/transaction_success_dialog.dart';

class CartBottomSheet extends ConsumerStatefulWidget {
  const CartBottomSheet({
    super.key,
    this.isDialog = false,
    this.keyboardInset,
  });

  /// Screens at least this wide present the checkout as a centered dialog.
  /// Narrower screens keep the existing modal bottom sheet.
  static const double dialogBreakpoint = 600;
  static const double dialogMaxWidth = 520;
  static const double dialogHeightFactor = 0.85;
  static const double sheetHeightFactor = 0.9;

  /// Whether this instance is rendered inside the wide-screen dialog.
  /// The same content/business logic is shared by both presentations.
  final bool isDialog;

  /// Live keyboard inset forwarded by `show()` for the dialog variant, because
  /// Dialog removes bottom view insets from the MediaQuery seen by its child.
  final double? keyboardInset;

  /// Shared entry point for normal POS and Cashier Mode.
  ///
  /// Phone / narrow screens (< 600dp) keep the scroll-controlled bottom sheet
  /// capped at ~90% of the screen. Wide screens (>= 600dp) open the exact same
  /// content as a centered dialog capped at 520dp wide / 85% tall.
  static Future<void> show(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size.width >= dialogBreakpoint) {
      return showDialog<void>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        builder: (dialogContext) {
          final media = MediaQuery.of(dialogContext);
          return Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            // Keep the keyboard resize atomic so the layout swap between the
            // regular footer and keyboard mode cannot be squeezed mid-animation.
            insetAnimationDuration: Duration.zero,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 12,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: dialogMaxWidth,
                maxHeight: media.size.height * dialogHeightFactor,
              ),
              child: CartBottomSheet(
                isDialog: true,
                keyboardInset: media.viewInsets.bottom,
              ),
            ),
          );
        },
      );
    }
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      constraints: BoxConstraints(
        maxHeight: size.height * sheetHeightFactor,
      ),
      builder: (context) => const CartBottomSheet(),
    );
  }

  @override
  ConsumerState<CartBottomSheet> createState() => _CartBottomSheetState();
}

enum MetodePembayaran { tunai, qris }

class _CartBottomSheetState extends ConsumerState<CartBottomSheet> {
  static const double _kHorizontalInset = 20;
  static const double _kDenseHorizontalInset = 12;

  final TextEditingController _bayarController = TextEditingController();
  final TextEditingController _diskonController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();
  final FocusNode _bayarFocusNode = FocusNode();
  final FocusNode _diskonFocusNode = FocusNode();
  final FocusNode _catatanFocusNode = FocusNode();

  /// Stable key so the cash field element (and its focus/text input
  /// connection) is reparented, not rebuilt, when the sheet switches between
  /// the normal layout and keyboard mode.
  final GlobalKey _bayarFieldKey = GlobalKey();

  MetodePembayaran _metodePembayaran = MetodePembayaran.tunai;
  bool _isDiskonPercent = false;
  bool _showExtras = false;
  bool _isSubmitting = false;
  String? _checkoutError;

  @override
  void initState() {
    super.initState();
    _bayarFocusNode.addListener(_onInputFocusChanged);
    _diskonFocusNode.addListener(_onInputFocusChanged);
    _catatanFocusNode.addListener(_onInputFocusChanged);
  }

  void _onInputFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _bayarFocusNode.removeListener(_onInputFocusChanged);
    _diskonFocusNode.removeListener(_onInputFocusChanged);
    _catatanFocusNode.removeListener(_onInputFocusChanged);
    _bayarController.dispose();
    _diskonController.dispose();
    _catatanController.dispose();
    _bayarFocusNode.dispose();
    _diskonFocusNode.dispose();
    _catatanFocusNode.dispose();
    super.dispose();
  }

  int _computeDiskonAmount(int subtotal) {
    final digits = _diskonController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final raw = int.tryParse(digits) ?? 0;
    if (raw <= 0 || subtotal <= 0) return 0;
    if (_isDiskonPercent) {
      final pct = raw.clamp(0, 100);
      return ((subtotal * pct) / 100).round().clamp(0, subtotal);
    }
    return raw.clamp(0, subtotal);
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);
    final opSettings = ref.watch(operationalSettingsNotifierProvider);
    final scheme = Theme.of(context).colorScheme;

    final subtotal = cartNotifier.subtotal;
    final diskonAmount =
        opSettings.enableDiscount ? _computeDiskonAmount(subtotal) : 0;
    final taxAmount = cartNotifier.getTaxAmount(opSettings, diskon: diskonAmount);
    final grandTotal = cartNotifier.getGrandTotal(opSettings, diskon: diskonAmount);

    // Menghitung uang yang dimasukkan (jika QRIS, otomatis uang pas = grandTotal)
    final int uangDibayar = _metodePembayaran == MetodePembayaran.qris
        ? grandTotal
        : (int.tryParse(_bayarController.text
                .replaceAll('.', '')
                .replaceAll(',', '')) ??
            0);

    final int kembalian = uangDibayar - grandTotal;
    final bool isKurang = _metodePembayaran == MetodePembayaran.tunai &&
        _bayarController.text.isNotEmpty &&
        kembalian < 0;

    final isDialog = widget.isDialog;
    final media = MediaQuery.of(context);
    // Dialog removes the view inset from the MediaQuery it gives its child,
    // because Dialog itself shifts above the keyboard. Use the live inset
    // forwarded from `show()` so the dialog content still knows when the
    // keyboard is open.
    final viewInsetsBottom = isDialog
        ? (widget.keyboardInset ?? media.viewInsets.bottom)
        : media.viewInsets.bottom;
    // The sheet is capped at 90% (dialog: 85%) of the screen. On a phone the
    // keyboard padding is applied *inside* that cap, so the usable content
    // height is the cap minus the inset. The dialog is already moved above the
    // keyboard by Dialog, so its own height must only fit above the keyboard.
    final sheetMaxHeight = media.size.height *
        (isDialog
            ? CartBottomSheet.dialogHeightFactor
            : CartBottomSheet.sheetHeightFactor);
    final maxHeight = isDialog
        ? math.max(
            0.0,
            math.min(sheetMaxHeight, media.size.height - viewInsetsBottom),
          )
        : (sheetMaxHeight - viewInsetsBottom).clamp(0.0, sheetMaxHeight);
    final isShortLandscape =
        media.size.width > media.size.height && media.size.height < 480;
    final keyboardOpen = viewInsetsBottom > 0;
    final heightAboveKeyboard = media.size.height - viewInsetsBottom;
    // "Keyboard mode" only when the soft keyboard leaves too little room for
    // the regular footer (landscape phones / short portrait) and the cashier
    // is entering cash rather than editing discount/note extras.
    final isEditingExtras =
        _diskonFocusNode.hasFocus || _catatanFocusNode.hasFocus;
    final keyboardMode =
        keyboardOpen && heightAboveKeyboard < 480 && !isEditingExtras;
    // With very little room left (keyboard open on a short phone) the sheet
    // switches to dense chrome so the pinned confirm button still fits.
    final isDense = maxHeight < 240;
    final totalQuantity =
        cart.fold<int>(0, (sum, item) => sum + item.kuantitas);

    final confirmButton = _buildConfirmButton(
      context: context,
      opSettings: opSettings,
      cartNotifier: cartNotifier,
      cartIsEmpty: cart.isEmpty,
      grandTotal: grandTotal,
      subtotal: subtotal,
      diskonAmount: diskonAmount,
      taxAmount: taxAmount,
      uangDibayar: uangDibayar,
      isKurang: isKurang,
      dense: isDense,
    );

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetSurface = isDark
        ? (isDialog ? scheme.surfaceContainer : scheme.surfaceContainerLow)
        : scheme.surfaceContainerLowest;

    return Padding(
      // Reserve the keyboard inset on the phone sheet so the content always
      // sits right above the soft keyboard. The dialog is already padded above
      // the keyboard by Dialog itself, so it must not reserve the inset twice.
      padding: EdgeInsets.only(bottom: isDialog ? 0 : viewInsetsBottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        clipBehavior: isDialog ? Clip.antiAlias : Clip.none,
        decoration: BoxDecoration(
          color: sheetSurface,
          borderRadius: isDialog
              ? BorderRadius.circular(AppRadius.lg)
              : const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.xl),
                ),
        ),
        foregroundDecoration: isDialog
            ? BoxDecoration(
                border: Border.all(color: scheme.outlineVariant),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              )
            : null,
        child: keyboardMode
            ? _buildKeyboardModeBody(
                context: context,
                grandTotal: grandTotal,
                kembalian: kembalian,
                isKurang: isKurang,
              )
            : Column(
                children: [
                  _buildHeader(
                    context,
                    cart,
                    cartNotifier,
                    scheme,
                    totalQuantity: totalQuantity,
                    dense: isDense,
                    isDialog: isDialog,
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: isShortLandscape && !isDialog
                        ? LayoutBuilder(
                            builder: (context, constraints) {
                              final paymentWidth = (constraints.maxWidth * 0.42)
                                  .clamp(300.0, 360.0);
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: _buildItemList(
                                      context,
                                      cart,
                                      cartNotifier,
                                    ),
                                  ),
                                  const VerticalDivider(width: 1),
                                  SizedBox(
                                    width: paymentWidth,
                                    child: _buildFooter(
                                      context: context,
                                      opSettings: opSettings,
                                      grandTotal: grandTotal,
                                      subtotal: subtotal,
                                      diskonAmount: diskonAmount,
                                      taxAmount: taxAmount,
                                      kembalian: kembalian,
                                      isKurang: isKurang,
                                      confirmButton: confirmButton,
                                      compact: true,
                                      dense: isDense,
                                      keyboardOpen: keyboardOpen,
                                    ),
                                  ),
                                ],
                              );
                            },
                          )
                        : LayoutBuilder(
                            builder: (context, constraints) {
                              return Column(
                                children: [
                                  Expanded(
                                    child: _buildItemList(
                                      context,
                                      cart,
                                      cartNotifier,
                                    ),
                                  ),
                                  const Divider(height: 1),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxHeight: constraints.maxHeight * 0.75,
                                    ),
                                    child: _buildFooter(
                                      context: context,
                                      opSettings: opSettings,
                                      grandTotal: grandTotal,
                                      subtotal: subtotal,
                                      diskonAmount: diskonAmount,
                                      taxAmount: taxAmount,
                                      kembalian: kembalian,
                                      isKurang: isKurang,
                                      confirmButton: confirmButton,
                                      compact: isShortLandscape,
                                      dense: isDense,
                                      keyboardOpen: keyboardOpen,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }

  /// Compact right column used only while the soft keyboard is open on a
  /// short screen. The item list, payment-method toggle, quick chips and the
  /// confirm button are hidden so the cash field and the live change line fit
  /// right above the keyboard. The view-inset `Padding` in `build` already
  /// reserves `viewInsets.bottom`; the scroll view is a fallback for very
  /// short screens so no RenderFlex overflow can happen.
  Widget _buildKeyboardModeBody({
    required BuildContext context,
    required int grandTotal,
    required int kembalian,
    required bool isKurang,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final hasInput = _bayarController.text.isNotEmpty;
    final showKurang = hasInput && isKurang;
    final liveAmount = hasInput ? kembalian.abs() : 0;

    return SingleChildScrollView(
      key: const ValueKey('checkoutKeyboardScroll'),
      padding: const EdgeInsets.fromLTRB(
        _kHorizontalInset,
        12,
        _kHorizontalInset,
        16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Total to pay: one small line.
          Row(
            key: const ValueKey('keyboardModeTotal'),
            children: [
              Text(
                'Total',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.formatRupiah(grandTotal),
                    maxLines: 1,
                    style: AppTypography.tabular(
                      Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                            height: 1.1,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_metodePembayaran == MetodePembayaran.tunai)
            _buildCashField(compact: true),
          const SizedBox(height: 8),
          // Live change / short line reusing the existing calculation.
          Text(
            '${showKurang ? 'Kurang' : 'Kembalian'} '
            '${CurrencyFormatter.formatRupiah(liveAmount)}',
            key: const ValueKey('keyboardChangeLine'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabular(
              Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: showKurang ? scheme.error : scheme.primary,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  /// The single cash field, shared by the normal and keyboard-mode layouts.
  /// The controller and focus node live in `State`; the global key lets the
  /// element move between layouts without losing focus or typed text.
  Widget _buildCashField({bool compact = false}) {
    final showPrefix =
        _bayarFocusNode.hasFocus || _bayarController.text.isNotEmpty;
    return CustomTextField(
      key: _bayarFieldKey,
      label: compact ? null : 'Uang Dibayar Pelanggan',
      controller: _bayarController,
      focusNode: _bayarFocusNode,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => _finishCashEntry(),
      hintText: compact ? 'Uang dibayar' : '0',
      prefixText: showPrefix ? 'Rp ' : null,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        const ThousandsSeparatorInputFormatter(),
      ],
      suffixIcon: _bayarController.text.isNotEmpty
          ? IconButton(
              icon: const Icon(Icons.clear, size: 18),
              onPressed: () {
                setState(() {
                  _bayarController.clear();
                  _checkoutError = null;
                });
              },
            )
          : null,
      onChanged: (val) {
        setState(() {
          _checkoutError = null;
        }); // Refresh kalkulasi kembalian
      },
    );
  }

  /// Done on the soft keyboard: drop focus, close the keyboard and let the
  /// sheet return to the normal layout with the entered amount.
  void _finishCashEntry() {
    _bayarFocusNode.unfocus();
    setState(() {});
  }

  Widget _buildHeader(
    BuildContext context,
    List<CartItem> cart,
    Cart cartNotifier,
    ColorScheme scheme, {
    required int totalQuantity,
    bool dense = false,
    bool isDialog = false,
  }) {
    final width = isDialog
        ? CartBottomSheet.dialogMaxWidth
        : MediaQuery.sizeOf(context).width;
    // Keep the text label only when there is room for it; on a phone or in the
    // 520dp dialog the clear action stays as an icon with a tooltip so nothing overflows.
    final showClearLabel = !dense && width >= 560;

    // Trailing IconButton (close or icon-only clear) has ~10dp built-in visual
    // padding around its glyph, so inset the right edge by 10dp to align the
    // visible icon flush with the 20dp horizontal grid.
    final trailingIsIconButton = isDialog || !showClearLabel;
    final rightInset =
        trailingIsIconButton ? _kHorizontalInset - 10 : _kHorizontalInset;

    return Padding(
      padding: dense
          ? const EdgeInsets.fromLTRB(
              _kDenseHorizontalInset,
              2,
              _kDenseHorizontalInset,
              2,
            )
          : EdgeInsets.fromLTRB(
              _kHorizontalInset,
              AppSpacing.md,
              rightInset,
              AppSpacing.sm,
            ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!dense && !isDialog) ...[
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Row(
            children: [
              Icon(
                Icons.shopping_bag_outlined,
                color: scheme.primary,
                size: dense ? 18 : 22,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Keranjang',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              if (!dense && cart.isNotEmpty)
                IconButton(
                  key: const ValueKey('holdOrderAction'),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Tahan Pesanan',
                  onPressed: () => _holdCurrentCart(context, cart, cartNotifier),
                  icon: Icon(
                    Icons.pause_circle_outline,
                    size: 18,
                    color: scheme.primary,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              // Count + clear are one compact group pinned to the
              // top-right corner instead of stretching into the middle.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: width * 0.55),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Container(
                        key: const ValueKey('itemCountChip'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${cart.length} jenis · $totalQuantity pcs',
                            maxLines: 1,
                            style: AppTypography.tabular(
                              (dense
                                      ? Theme.of(context).textTheme.labelSmall
                                      : Theme.of(context).textTheme.labelMedium)
                                  ?.copyWith(
                                color: scheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (showClearLabel)
                      TextButton.icon(
                        key: const ValueKey('clearCartAction'),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                          textStyle: Theme.of(context).textTheme.labelMedium,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: cart.isEmpty
                            ? null
                            : () => _confirmClearCart(context, cartNotifier),
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Kosongkan'),
                      )
                    else
                      IconButton(
                        key: const ValueKey('clearCartAction'),
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Kosongkan Keranjang',
                        onPressed: cart.isEmpty
                            ? null
                            : () => _confirmClearCart(context, cartNotifier),
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: cart.isEmpty ? null : scheme.error,
                        ),
                      ),
                  ],
                ),
              ),
              if (isDialog) ...[
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  key: const ValueKey('checkoutDialogClose'),
                  tooltip: 'Tutup',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _holdCurrentCart(
    BuildContext context,
    List<CartItem> cart,
    Cart cartNotifier,
  ) async {
    final labelCtrl = TextEditingController();
    final label = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (ctx) => AlertDialog(
        title: const Text('Tahan Pesanan'),
        content: TextField(
          key: const ValueKey('holdOrderLabelField'),
          controller: labelCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama / Meja / Antrean (Opsional)',
            hintText: 'Contoh: Meja 3 / Bu Sari',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const ValueKey('confirmHoldOrderButton'),
            onPressed: () => Navigator.of(ctx).pop(labelCtrl.text),
            child: const Text('Simpan Antrean'),
          ),
        ],
      ),
    );
    labelCtrl.dispose();
    if (label == null || !mounted) return;

    final held = await ref.read(heldOrdersProvider.notifier).holdCart(
          cart,
          label: label,
        );
    cartNotifier.clearCart();
    _bayarController.clear();
    _diskonController.clear();
    _catatanController.clear();
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(content: Text('Pesanan "${held.label}" ditahan.')),
    );
  }

  void _confirmClearCart(BuildContext context, Cart cartNotifier) {
    DialogHelper.showDeleteConfirm(
      context: context,
      title: 'Kosongkan Keranjang',
      itemName: 'semua item di keranjang',
      onConfirm: () {
        _bayarController.clear();
        _diskonController.clear();
        _catatanController.clear();
        cartNotifier.clearCart();
      },
    );
  }

  Widget _buildItemList(
    BuildContext context,
    List<CartItem> cart,
    Cart cartNotifier,
  ) {
    if (cart.isEmpty) {
      // Scrollable supaya keranjang yang dikosongkan saat sheet sedang
      // mengecil (mis. setelah checkout sebelum sheet ditutup) tidak overflow.
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.remove_shopping_cart_outlined,
                size: 60,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              const SizedBox(height: 12),
              Text(
                'Keranjang masih kosong',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final scheme = Theme.of(context).colorScheme;

    return ListView.separated(
      key: const ValueKey('cartItemList'),
      padding: const EdgeInsets.symmetric(
        horizontal: _kHorizontalInset,
        vertical: 4,
      ),
      itemCount: cart.length,
      separatorBuilder: (context, index) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = cart[index];
        return Container(
          key: ValueKey('cartItemRow_$index'),
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.barang.nama,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      CurrencyFormatter.formatRupiah(item.barang.harga),
                      style: AppTypography.tabular(
                        Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: scheme.onSurface,
                            ),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Kontrol kuantitas: setiap tombol punya target sentuh 40dp.
              Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                clipBehavior: Clip.antiAlias,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _quantityButton(
                      icon: Icons.remove,
                      color: scheme.error,
                      semanticLabel: 'Kurangi ${item.barang.nama}',
                      onTap: () {
                        if (item.kuantitas == 1) {
                          DialogHelper.showDeleteConfirm(
                            context: context,
                            title: 'Hapus Item',
                            itemName: item.barang.nama,
                            onConfirm: () {
                              cartNotifier.decreaseItem(item.barang);
                            },
                          );
                        } else {
                          cartNotifier.decreaseItem(item.barang);
                        }
                      },
                    ),
                    Container(
                      constraints: const BoxConstraints(minWidth: 28),
                      alignment: Alignment.center,
                      child: Text(
                        '${item.kuantitas}',
                        style: AppTypography.tabular(
                          Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ),
                    _quantityButton(
                      icon: Icons.add,
                      color: scheme.primary,
                      semanticLabel: 'Tambah ${item.barang.nama}',
                      onTap: () {
                        addBarangToCart(context, ref, item.barang);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Subtotal
              SizedBox(
                width: 64,
                child: FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyFormatter.formatRupiah(item.subtotal),
                    textAlign: TextAlign.right,
                    style: AppTypography.tabular(
                      Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _quantityButton({
    required IconData icon,
    required Color color,
    required String semanticLabel,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox(
        width: 44,
        height: 44,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }

  Widget _buildFooter({
    required BuildContext context,
    required OperationalSettings opSettings,
    required int grandTotal,
    required int subtotal,
    int diskonAmount = 0,
    required int taxAmount,
    required int kembalian,
    required bool isKurang,
    required Widget confirmButton,
    required bool compact,
    bool dense = false,
    bool keyboardOpen = false,
  }) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      color: scheme.surfaceContainerLow,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // TOTAL is pinned: it never participates in the scrollable area.
            _buildPinnedTotal(
              context,
              grandTotal: grandTotal,
              subtotal: subtotal,
              diskonAmount: diskonAmount,
              taxAmount: taxAmount,
              opSettings: opSettings,
              compact: compact,
              dense: dense,
            ),
            Divider(height: 1, color: scheme.outlineVariant),
            // Field, quick amounts and change scroll independently so the
            // confirm button below stays pinned above the keyboard.
            Flexible(
              child: SingleChildScrollView(
                key: const ValueKey('checkoutPaymentScroll'),
                padding: EdgeInsets.fromLTRB(
                  dense ? _kDenseHorizontalInset : _kHorizontalInset,
                  dense ? 4 : (compact ? 6 : 8),
                  dense ? _kDenseHorizontalInset : _kHorizontalInset,
                  dense ? 4 : (compact ? 6 : 8),
                ),
                child: _buildPaymentDetails(
                  context: context,
                  opSettings: opSettings,
                  grandTotal: grandTotal,
                  kembalian: kembalian,
                  isKurang: isKurang,
                  compact: compact,
                  dense: dense,
                  showQuickAmounts: !keyboardOpen && !dense,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                dense ? _kDenseHorizontalInset : _kHorizontalInset,
                dense ? 4 : 6,
                dense ? _kDenseHorizontalInset : _kHorizontalInset,
                dense ? 6 : (compact ? 8 : 16),
              ),
              child: confirmButton,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPinnedTotal(
    BuildContext context, {
    required int grandTotal,
    required int subtotal,
    int diskonAmount = 0,
    required int taxAmount,
    required OperationalSettings opSettings,
    required bool compact,
    required bool dense,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final amount = Text(
      CurrencyFormatter.formatRupiah(grandTotal),
      maxLines: 1,
      style: AppTypography.tabular(
        (dense
                ? Theme.of(context).textTheme.titleLarge
                : (compact
                    ? Theme.of(context).textTheme.headlineSmall
                    : Theme.of(context).textTheme.headlineMedium))
            ?.copyWith(
          fontWeight: FontWeight.w800,
          color: scheme.primary,
          height: 1.1,
        ),
      ),
    );

    if (dense) {
      // Very short sheet (keyboard open in landscape): one compact line.
      return Padding(
        key: const ValueKey('pinnedTotal'),
        padding: const EdgeInsets.fromLTRB(
          _kDenseHorizontalInset,
          2,
          _kDenseHorizontalInset,
          2,
        ),
        child: Row(
          children: [
            Text(
              'Total',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: amount,
              ),
            ),
          ],
        ),
      );
    }

    final hasExtrasContent =
        diskonAmount > 0 || _catatanController.text.trim().isNotEmpty;
    final extrasActive = _showExtras || hasExtrasContent;
    final extrasLabel = opSettings.enableDiscount
        ? (compact ? 'Diskon' : 'Diskon & Catatan')
        : 'Catatan';

    return Padding(
      key: const ValueKey('pinnedTotal'),
      padding: EdgeInsets.fromLTRB(
        _kHorizontalInset,
        compact ? 6 : 8,
        _kHorizontalInset,
        compact ? 6 : 8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Pembayaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              InkWell(
                key: const ValueKey('toggleCheckoutExtras'),
                borderRadius: BorderRadius.circular(AppRadius.full),
                onTap: () => setState(() => _showExtras = !_showExtras),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: extrasActive
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        opSettings.enableDiscount
                            ? Icons.discount_outlined
                            : Icons.note_alt_outlined,
                        size: 14,
                        color: extrasActive
                            ? scheme.onPrimaryContainer
                            : scheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        extrasLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: extrasActive
                                  ? scheme.onPrimaryContainer
                                  : scheme.primary,
                            ),
                      ),
                      Icon(
                        _showExtras ? Icons.expand_less : Icons.expand_more,
                        size: 16,
                        color: extrasActive
                            ? scheme.onPrimaryContainer
                            : scheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: amount,
            ),
          ),
          if (opSettings.enableTax || diskonAmount > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              [
                'Subtotal ${CurrencyFormatter.formatRupiah(subtotal)}',
                if (diskonAmount > 0)
                  'Diskon -${CurrencyFormatter.formatRupiah(diskonAmount)}',
                if (opSettings.enableTax)
                  'Pajak ${CurrencyFormatter.formatRupiah(taxAmount)}',
              ].join('  •  '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabular(
                Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentDetails({
    required BuildContext context,
    required OperationalSettings opSettings,
    required int grandTotal,
    required int kembalian,
    required bool isKurang,
    required bool compact,
    required bool dense,
    required bool showQuickAmounts,
  }) {
    final scheme = Theme.of(context).colorScheme;

    final paymentToggle = SegmentedButton<MetodePembayaran>(
      segments: compact
          ? const [
              ButtonSegment(
                value: MetodePembayaran.tunai,
                label: Text('Tunai'),
              ),
              ButtonSegment(
                value: MetodePembayaran.qris,
                label: Text('QRIS'),
              ),
            ]
          : const [
              ButtonSegment(
                value: MetodePembayaran.tunai,
                label: Text('Tunai (Cash)'),
                icon: Icon(Icons.payments_outlined),
              ),
              ButtonSegment(
                value: MetodePembayaran.qris,
                label: Text('QRIS / Transfer'),
                icon: Icon(Icons.qr_code_2),
              ),
            ],
      selected: {_metodePembayaran},
      onSelectionChanged: (Set<MetodePembayaran> newSelection) {
        setState(() {
          _metodePembayaran = newSelection.first;
          _checkoutError = null;
          // Bersihkan input tunai jika pindah ke QRIS
          if (_metodePembayaran == MetodePembayaran.qris) {
            _bayarController.clear();
            FocusScope.of(context).unfocus(); // Tutup keyboard
          }
        });
      },
      style: SegmentedButton.styleFrom(
        visualDensity: compact ? VisualDensity.compact : null,
        backgroundColor: scheme.surfaceContainerHighest,
        selectedForegroundColor: scheme.onPrimary,
        selectedBackgroundColor: scheme.primary,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_showExtras) ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark
                  ? scheme.surfaceContainer
                  : scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (opSettings.enableDiscount) ...[
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          key: const ValueKey('checkoutDiskonField'),
                          label: _isDiskonPercent ? 'Diskon (%)' : 'Diskon (Rp)',
                          controller: _diskonController,
                          focusNode: _diskonFocusNode,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.done,
                          hintText: '0',
                          prefixText: _isDiskonPercent ? null : 'Rp ',
                          suffixText: _isDiskonPercent ? '%' : null,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            if (!_isDiskonPercent)
                              const ThousandsSeparatorInputFormatter(),
                          ],
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: false, label: Text('Rp')),
                            ButtonSegment(value: true, label: Text('%')),
                          ],
                          selected: {_isDiskonPercent},
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onSelectionChanged: (sel) {
                            setState(() {
                              _isDiskonPercent = sel.first;
                              _diskonController.clear();
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                CustomTextField(
                  key: const ValueKey('checkoutCatatanField'),
                  label: 'Catatan Transaksi (Opsional)',
                  controller: _catatanController,
                  focusNode: _catatanFocusNode,
                  textInputAction: TextInputAction.done,
                  hintText: 'Contoh: Tanpa es / pelanggan langganan',
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          SizedBox(height: dense ? 6 : 8),
        ],

        // PILIHAN METODE PEMBAYARAN
        if (compact)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: paymentToggle,
          )
        else
          SizedBox(
            width: double.infinity,
            child: paymentToggle,
          ),
        SizedBox(height: dense ? 6 : 8),

        // INPUT NOMINAL & KEMBALIAN (Hanya Tampil Jika Tunai)
        if (_metodePembayaran == MetodePembayaran.tunai) ...[
          _buildCashField(),
          if (showQuickAmounts) ...[
            const SizedBox(height: 8),
            // Equal-width chips: never clipped, never off-screen.
            Row(
              children: [
                _quickAmountChip(
                  context,
                  label: 'Uang pas',
                  highlighted: true,
                  onTap: () => _setBayarValue(grandTotal),
                ),
                const SizedBox(width: 8),
                _quickAmountChip(
                  context,
                  label: '20rb',
                  onTap: () => _setBayarValue(20000),
                ),
                const SizedBox(width: 8),
                _quickAmountChip(
                  context,
                  label: '50rb',
                  onTap: () => _setBayarValue(50000),
                ),
                const SizedBox(width: 8),
                _quickAmountChip(
                  context,
                  label: '100rb',
                  onTap: () => _setBayarValue(100000),
                ),
              ],
            ),
          ],
          if (_bayarController.text.isNotEmpty) ...[
            SizedBox(height: dense ? AppSpacing.sm : AppSpacing.md),
            // KEMBALIAN ATAU PERINGATAN KURANG
            Builder(builder: (context) {
              final semantic = AppSemanticColors.of(context);
              return Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: dense ? AppSpacing.xs : AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: isKurang
                      ? scheme.errorContainer
                      : semantic.successContainer,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isKurang ? scheme.error : semantic.success,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isKurang ? 'Uang kurang' : 'Kembalian',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: (dense
                                ? Theme.of(context).textTheme.labelMedium
                                : Theme.of(context).textTheme.titleSmall)
                            ?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isKurang
                              ? scheme.onErrorContainer
                              : semantic.onSuccessContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          CurrencyFormatter.formatRupiah(kembalian.abs()),
                          maxLines: 1,
                          style: AppTypography.tabular(
                            (dense
                                    ? Theme.of(context).textTheme.titleSmall
                                    : Theme.of(context).textTheme.titleMedium)
                                ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: isKurang
                                  ? scheme.onErrorContainer
                                  : semantic.onSuccessContainer,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],

        // TAMPILAN INSTRUKSI JIKA QRIS
        if (_metodePembayaran == MetodePembayaran.qris) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: scheme.primary),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.qr_code_scanner,
                  size: 40,
                  color: scheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Arahkan pelanggan untuk men-scan QRIS pada meja kasir.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pastikan uang senilai ${CurrencyFormatter.formatRupiah(grandTotal)} masuk sebelum menekan tombol Selesai.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        if (_checkoutError != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            key: const ValueKey('checkoutInlineError'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: scheme.errorContainer,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: scheme.error.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  size: 18,
                  color: scheme.onErrorContainer,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    _checkoutError!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _quickAmountChip(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final unselectedBg = theme.brightness == Brightness.dark
        ? scheme.surfaceContainerLow
        : scheme.surfaceContainerLowest;

    return Expanded(
      child: Material(
        key: ValueKey('quickAmount_$label'),
        color: highlighted ? scheme.primaryContainer : unselectedBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          side: BorderSide(
            color: highlighted ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppTypography.tabular(
                  Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: highlighted
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _setBayarValue(int value) {
    final text = CurrencyFormatter.formatRupiah(value, withSymbol: false);
    _bayarController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    setState(() {
      _checkoutError = null;
    });
  }

  Widget _buildConfirmButton({
    required BuildContext context,
    required OperationalSettings opSettings,
    required Cart cartNotifier,
    required bool cartIsEmpty,
    required int grandTotal,
    required int subtotal,
    int diskonAmount = 0,
    required int taxAmount,
    required int uangDibayar,
    required bool isKurang,
    bool dense = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final disabled = cartIsEmpty || isKurang || _isSubmitting;
    return SizedBox(
      width: double.infinity,
      height: dense ? 44 : 52,
      child: FilledButton.icon(
        onPressed: disabled
            ? null
            : () => _processCheckout(
                  opSettings: opSettings,
                  cartNotifier: cartNotifier,
                  grandTotal: grandTotal,
                  subtotal: subtotal,
                  diskonAmount: diskonAmount,
                  taxAmount: taxAmount,
                  uangDibayar: uangDibayar,
                ),
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        icon: _isSubmitting
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.onSurfaceVariant,
                ),
              )
            : const Icon(Icons.point_of_sale),
        label: Text(
          _isSubmitting ? 'Memproses...' : 'Selesaikan Transaksi',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  Future<void> _processCheckout({
    required OperationalSettings opSettings,
    required Cart cartNotifier,
    required int grandTotal,
    required int subtotal,
    int diskonAmount = 0,
    required int taxAmount,
    required int uangDibayar,
  }) async {
    if (_isSubmitting) return;
    if (_metodePembayaran == MetodePembayaran.tunai) {
      if (_bayarController.text.isEmpty) {
        setState(() {
          _checkoutError = 'Masukkan nominal uang yang dibayar terlebih dahulu.';
        });
        HapticFeedback.vibrate();
        return;
      }
      if (uangDibayar < grandTotal) {
        setState(() {
          _checkoutError = 'Nominal uang yang dibayar masih kurang.';
        });
        HapticFeedback.vibrate();
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _checkoutError = null;
    });

    final nominalBayarAkhir =
        _metodePembayaran == MetodePembayaran.qris || uangDibayar == 0
            ? grandTotal
            : uangDibayar;
    final kembalianAkhir = nominalBayarAkhir - grandTotal;

    int? transactionId;
    try {
      transactionId = await cartNotifier.checkout(
        opSettings,
        metodePembayaran: _metodePembayaran.name,
        nominalBayar: nominalBayarAkhir,
        kembalian: kembalianAkhir,
        namaKasir: ref.read(userProfileNotifierProvider).namaKasir,
        diskon: diskonAmount,
        catatan: _catatanController.text,
      );
    } on InsufficientStockException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _checkoutError = e.message;
      });
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _checkoutError = 'Gagal menyimpan transaksi: $e';
      });
      return;
    }

    if (!mounted) return;
    if (transactionId == null) {
      setState(() => _isSubmitting = false);
      return;
    }
    HapticFeedback.mediumImpact();
    Navigator.pop(context);

    // Dialog memakai snapshot transaksi yang baru tersimpan; auto-print dan
    // tombol "Cetak Struk" membaca ulang dari database lewat ReceiptPrintService.
    TransactionSuccessDialog.show(
      context,
      transactionId: transactionId,
      metodePembayaran: _metodePembayaran.name,
      enableTax: opSettings.enableTax,
      taxPercentage: opSettings.taxPercentage,
      subtotal: subtotal,
      diskon: diskonAmount,
      taxAmount: taxAmount,
      grandTotal: grandTotal,
      nominalBayar: nominalBayarAkhir,
      kembalian: kembalianAkhir,
      catatan: _catatanController.text.trim(),
      autoPrint: opSettings.autoPrintReceipt,
    );
  }
}
