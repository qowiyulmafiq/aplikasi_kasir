import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/layout/cashier_breakpoints.dart';
import '../../providers/printer_service_provider.dart';
import '../../providers/printer_settings_provider.dart';
import '../../providers/store_settings_provider.dart';
import '../../services/printer/printer_device.dart';
import '../../services/printer/receipt_builder.dart';
import '../../widgets/section_header.dart';

class PrinterSettingsScreen extends ConsumerStatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  ConsumerState<PrinterSettingsScreen> createState() =>
      _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends ConsumerState<PrinterSettingsScreen> {
  bool _scanningBluetooth = false;
  bool _scanningUsb = false;
  bool _testing = false;
  List<PrinterDevice> _bluetoothDevices = const [];
  List<PrinterDevice> _usbDevices = const [];
  String? _bluetoothError;
  String? _usbError;

  void _showSnack(String message, {bool error = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: error ? scheme.error : null,
        ),
      );
  }

  Future<void> _scanBluetooth() async {
    setState(() {
      _scanningBluetooth = true;
      _bluetoothError = null;
    });
    try {
      final devices =
          await ref.read(printerServiceProvider).discoverBluetooth();
      if (!mounted) return;
      setState(() {
        _bluetoothDevices = devices;
        _scanningBluetooth = false;
      });
      if (devices.isEmpty) {
        _showSnack(
          'Tidak ada printer Bluetooth yang dipasangkan. Pasangkan printer '
          'lewat Pengaturan Bluetooth HP terlebih dahulu.',
        );
      }
    } on PrinterException catch (e) {
      if (!mounted) return;
      setState(() {
        _scanningBluetooth = false;
        _bluetoothDevices = const [];
        _bluetoothError = e.message;
      });
      _showSnack(e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      const message = 'Gagal mencari printer Bluetooth.';
      setState(() {
        _scanningBluetooth = false;
        _bluetoothDevices = const [];
        _bluetoothError = message;
      });
      _showSnack(message, error: true);
    }
  }

  Future<void> _scanUsb() async {
    setState(() {
      _scanningUsb = true;
      _usbError = null;
    });
    try {
      final devices = await ref.read(printerServiceProvider).discoverUsb();
      if (!mounted) return;
      setState(() {
        _usbDevices = devices;
        _scanningUsb = false;
      });
      if (devices.isEmpty) {
        _showSnack(
          'Tidak ada printer USB terdeteksi. Pastikan kabel USB OTG '
          'terpasang dan printer menyala.',
        );
      }
    } on PrinterException catch (e) {
      if (!mounted) return;
      setState(() {
        _scanningUsb = false;
        _usbDevices = const [];
        _usbError = e.message;
      });
      _showSnack(e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      const message = 'Gagal mencari printer USB.';
      setState(() {
        _scanningUsb = false;
        _usbDevices = const [];
        _usbError = message;
      });
      _showSnack(message, error: true);
    }
  }

  Future<void> _selectPrinter(PrinterDevice device) async {
    await ref.read(printerSettingsNotifierProvider.notifier).selectPrinter(device);
    if (!mounted) return;
    _showSnack('Printer "${device.name}" dipilih.');
  }

  Future<void> _clearPrinter() async {
    await ref.read(printerSettingsNotifierProvider.notifier).clearPrinter();
    if (!mounted) return;
    _showSnack('Pilihan printer dihapus.');
  }

  Future<void> _testPrint(PrinterDevice device) async {
    setState(() => _testing = true);
    try {
      final store = ref.read(storeSettingsNotifierProvider);
      final bytes = buildTestPrintBytes(
        namaToko: store.namaToko,
        alamat: store.alamat,
        telepon: store.telepon,
        pesanFooter: store.pesanFooter,
        ukuranKertas: store.ukuranKertas,
      );
      await ref.read(printerServiceProvider).printBytes(device, bytes);
      if (!mounted) return;
      _showSnack('Perintah cetak tes berhasil dikirim ke printer.');
    } on PrinterException catch (e) {
      if (!mounted) return;
      _showSnack(e.message, error: true);
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal mencetak: $e', error: true);
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPrinter = ref.watch(printerSettingsNotifierProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan Printer'),
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxFormWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
          const SectionHeader(title: 'Printer Terpilih'),
          _buildSelectedCard(selectedPrinter, scheme),
          const SizedBox(height: 8),
          const SectionHeader(title: 'Printer Bluetooth'),
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pastikan printer sudah dipasangkan (paired) di pengaturan '
                    'Bluetooth HP. Aplikasi menampilkan perangkat yang sudah '
                    'dipasangkan.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _scanningBluetooth ? null : _scanBluetooth,
                      icon: _scanningBluetooth
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.bluetooth_searching),
                      label: Text(
                        _scanningBluetooth
                            ? 'Mencari printer Bluetooth...'
                            : 'Cari Printer Bluetooth',
                      ),
                    ),
                  ),
                  if (_bluetoothError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _bluetoothError!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.error,
                          ),
                    ),
                  ],
                  if (_bluetoothDevices.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Divider(),
                    ..._bluetoothDevices
                        .map((device) => _buildDeviceTile(device, selectedPrinter, scheme)),
                  ],
                ],
              ),
            ),
          ),
          const SectionHeader(title: 'Printer USB'),
          Card(
            margin: const EdgeInsets.only(bottom: 24),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sambungkan printer ke HP lewat kabel USB OTG, lalu tekan '
                    'tombol di bawah. Izin akses USB akan diminta saat pertama '
                    'kali mencetak.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _scanningUsb ? null : _scanUsb,
                      icon: _scanningUsb
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.usb),
                      label: Text(
                        _scanningUsb
                            ? 'Mencari printer USB...'
                            : 'Cari Printer USB',
                      ),
                    ),
                  ),
                  if (_usbError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _usbError!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.error,
                          ),
                    ),
                  ],
                  if (_usbDevices.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Divider(),
                    ..._usbDevices
                        .map((device) => _buildDeviceTile(device, selectedPrinter, scheme)),
                  ],
                ],
              ),
            ),
          ),
                ],
              ),
            ),
          ),
        ),
      );
  }

  Widget _buildSelectedCard(PrinterDevice? selected, ColorScheme scheme) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: selected == null
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.print_disabled_outlined, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Belum ada printer dipilih. Cari printer Bluetooth atau '
                      'USB di bawah, lalu ketuk "Pilih".',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        selected.type == PrinterConnectionType.usb
                            ? Icons.usb
                            : Icons.bluetooth,
                        color: scheme.primary,
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selected.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _deviceAddressLabel(selected),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus pilihan',
                        onPressed: _testing ? null : _clearPrinter,
                        icon: const Icon(Icons.link_off),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: _testing ? null : () => _testPrint(selected),
                      icon: _testing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.receipt_long),
                      label: Text(_testing ? 'Mengirim...' : 'Tes Cetak'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildDeviceTile(
    PrinterDevice device,
    PrinterDevice? selected,
    ColorScheme scheme,
  ) {
    final isSelected = selected == device;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        device.type == PrinterConnectionType.usb
            ? Icons.usb
            : Icons.bluetooth,
        color: scheme.primary,
      ),
      title: Text(
        device.name,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(_deviceAddressLabel(device)),
      trailing: isSelected
          ? Icon(Icons.check_circle, color: scheme.primary)
          : TextButton(
              onPressed: () => _selectPrinter(device),
              child: const Text('Pilih'),
            ),
      onTap: () => _selectPrinter(device),
    );
  }

  String _deviceAddressLabel(PrinterDevice device) {
    if (device.type == PrinterConnectionType.bluetooth) {
      return 'Bluetooth • ${device.address}';
    }
    final vendorId = device.vendorId;
    final productId = device.productId;
    if (vendorId != null && productId != null) {
      return 'USB • ${_hex4(vendorId)}:${_hex4(productId)}';
    }
    return 'USB • ${device.address}';
  }

  String _hex4(int value) =>
      value.toRadixString(16).toUpperCase().padLeft(4, '0');
}
