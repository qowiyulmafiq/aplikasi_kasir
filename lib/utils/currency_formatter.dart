import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyFormatter {
  static final _formatterWithSymbol =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  static final _formatterNoSymbol = NumberFormat.decimalPattern('id_ID');

  /// Format angka menjadi format Rupiah Indonesia dengan titik pemisah ribuan.
  /// Contoh: 46500 -> "Rp 46.500", 16000 -> "Rp 16.000"
  static String formatRupiah(num number, {bool withSymbol = true}) {
    return withSymbol
        ? _formatterWithSymbol.format(number).trim()
        : _formatterNoSymbol.format(number);
  }
}

/// Formatter input angka rupiah yang otomatis menyisipkan pemisah ribuan
/// Indonesia (mis. `250000` -> `250.000`) saat mengetik.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue();
    }
    final normalized = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final value = int.tryParse(normalized);
    if (value == null) {
      return oldValue;
    }
    final text = CurrencyFormatter.formatRupiah(value, withSymbol: false);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

