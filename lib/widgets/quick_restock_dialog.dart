import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../data/database/app_database.dart';
import '../providers/database_provider.dart';

class QuickRestockDialog extends ConsumerStatefulWidget {
  final BarangData barang;

  const QuickRestockDialog({super.key, required this.barang});

  static Future<void> show(BuildContext context, BarangData barang) {
    return showDialog<void>(
      context: context,
      useRootNavigator: true,
      builder: (_) => QuickRestockDialog(barang: barang),
    );
  }

  @override
  ConsumerState<QuickRestockDialog> createState() =>
      _QuickRestockDialogState();
}

class _QuickRestockDialogState extends ConsumerState<QuickRestockDialog> {
  final TextEditingController _qtyController = TextEditingController(text: '10');
  bool _isAdding = true;
  bool _saving = false;

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  Future<void> _apply(int delta) async {
    if (_saving || delta == 0) return;
    setState(() => _saving = true);
    final nextStok = await ref
        .read(appDatabaseProvider)
        .quickAdjustStock(widget.barang.id, delta);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    if (nextStok != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Stok "${widget.barang.nama}" diperbarui: $nextStok'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rawQty = int.tryParse(_qtyController.text.trim()) ?? 0;
    final effectiveDelta = _isAdding ? rawQty : -rawQty;

    return AlertDialog(
      title: Text(
        'Quick Restock',
        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.barang.nama,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          Text(
            'Stok saat ini: ${widget.barang.stok}',
            style: AppTypography.tabular(
              theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Tambah (+)')),
              ButtonSegment(value: false, label: Text('Kurangi (-)')),
            ],
            selected: {_isAdding},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _isAdding = s.first),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('quickRestockQtyField'),
            controller: _qtyController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Jumlah Perubahan'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            children: [5, 10, 25, 50].map((preset) {
              return ActionChip(
                label: Text('${_isAdding ? '+' : '-'}$preset'),
                onPressed: () {
                  _qtyController.text = '$preset';
                  setState(() {});
                },
              );
            }).toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const ValueKey('quickRestockSaveButton'),
          onPressed: (_saving || rawQty <= 0) ? null : () => _apply(effectiveDelta),
          child: const Text('Simpan Stok'),
        ),
      ],
    );
  }
}
