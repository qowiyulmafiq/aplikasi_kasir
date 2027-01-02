import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../services/secure_storage_service.dart';

class OwnerPinState {
  final String pin;
  final bool isLoaded;

  const OwnerPinState({this.pin = '', this.isLoaded = false});

  bool get isEnabled => pin.isNotEmpty;
}

class OwnerPinNotifier extends StateNotifier<OwnerPinState> {
  static const _kPinKey = 'owner_security_pin_v1';
  final Ref _ref;
  bool _hasMutation = false;

  OwnerPinNotifier(this._ref) : super(const OwnerPinState()) {
    _load();
  }

  Future<void> _load() async {
    final stored =
        await _ref.read(secureStorageServiceProvider).read(_kPinKey) ?? '';
    if (!mounted || _hasMutation) return;
    state = OwnerPinState(pin: stored, isLoaded: true);
  }

  Future<void> setPin(String newPin) async {
    final clean = newPin.trim();
    _hasMutation = true;
    await _ref.read(secureStorageServiceProvider).write(_kPinKey, clean);
    if (!mounted) return;
    state = OwnerPinState(pin: clean, isLoaded: true);
  }

  Future<void> clearPin() async {
    _hasMutation = true;
    await _ref.read(secureStorageServiceProvider).delete(_kPinKey);
    if (!mounted) return;
    state = const OwnerPinState(pin: '', isLoaded: true);
  }

  bool verify(String candidate) =>
      state.isEnabled && candidate.trim() == state.pin;
}

final ownerPinProvider =
    StateNotifierProvider<OwnerPinNotifier, OwnerPinState>((ref) {
  return OwnerPinNotifier(ref);
});

/// Meminta verifikasi PIN Pemilik jika fitur PIN sedang aktif.
/// Mengembalikan `true` bila PIN nonaktif atau PIN yang dimasukkan benar.
Future<bool> verifyOwnerPinIfEnabled(
  BuildContext context,
  WidgetRef ref, {
  String actionLabel = 'melanjutkan aksi ini',
}) async {
  final pinState = ref.read(ownerPinProvider);
  if (!pinState.isEnabled) return true;

  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    builder: (_) => _OwnerPinVerifyDialog(actionLabel: actionLabel),
  );
  return result == true;
}

/// Membuka dialog untuk mengatur atau mengubah PIN Pemilik (4–6 digit).
Future<bool> showSetupOwnerPinDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final result = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    builder: (_) => const _OwnerPinSetupDialog(),
  );
  return result == true;
}

class _OwnerPinVerifyDialog extends ConsumerStatefulWidget {
  final String actionLabel;

  const _OwnerPinVerifyDialog({required this.actionLabel});

  @override
  ConsumerState<_OwnerPinVerifyDialog> createState() =>
      _OwnerPinVerifyDialogState();
}

class _OwnerPinVerifyDialogState extends ConsumerState<_OwnerPinVerifyDialog> {
  final TextEditingController _pinController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  void _submit() {
    final ok = ref.read(ownerPinProvider.notifier).verify(_pinController.text);
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      HapticFeedback.vibrate();
      setState(() => _error = 'PIN tidak sesuai. Silakan coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.lock_outline, color: scheme.primary),
          const SizedBox(width: AppSpacing.sm),
          const Expanded(child: Text('Verifikasi PIN Pemilik')),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masukkan PIN pemilik untuk ${widget.actionLabel}.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('ownerPinVerifyField'),
            controller: _pinController,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'PIN (4-6 digit)',
              counterText: '',
              errorText: _error,
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const ValueKey('ownerPinVerifySubmit'),
          onPressed: _submit,
          child: const Text('Verifikasi'),
        ),
      ],
    );
  }
}

class _OwnerPinSetupDialog extends ConsumerStatefulWidget {
  const _OwnerPinSetupDialog();

  @override
  ConsumerState<_OwnerPinSetupDialog> createState() =>
      _OwnerPinSetupDialogState();
}

class _OwnerPinSetupDialogState extends ConsumerState<_OwnerPinSetupDialog> {
  final TextEditingController _pinController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();
    if (pin.length < 4 || pin.length > 6) {
      setState(() => _error = 'PIN wajib terdiri dari 4 hingga 6 digit.');
      return;
    }
    if (pin != confirm) {
      setState(() => _error = 'Konfirmasi PIN tidak sama.');
      return;
    }
    await ref.read(ownerPinProvider.notifier).setPin(pin);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Atur PIN Pemilik'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('ownerPinNewField'),
            controller: _pinController,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'PIN Baru (4-6 digit)',
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('ownerPinConfirmField'),
            controller: _confirmController,
            obscureText: true,
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Ulangi PIN Baru',
              counterText: '',
              errorText: _error,
            ),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const ValueKey('ownerPinSaveButton'),
          onPressed: _save,
          child: const Text('Simpan PIN'),
        ),
      ],
    );
  }
}
