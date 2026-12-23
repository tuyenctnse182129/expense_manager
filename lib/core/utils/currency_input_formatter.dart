import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat('#,###', 'vi_VN');
  final bool allowNegative;

  CurrencyInputFormatter({this.allowNegative = false});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final isNegative = allowNegative && newValue.text.trim().startsWith('-');
    final cleanDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanDigits.isEmpty) {
      if (isNegative) {
        return const TextEditingValue(
          text: '-',
          selection: TextSelection.collapsed(offset: 1),
        );
      }
      return newValue.copyWith(text: '');
    }

    final number = int.tryParse(cleanDigits) ?? 0;
    final formatted = '${isNegative ? '-' : ''}${_formatter.format(number)}';

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  static int parse(String text) {
    final isNegative = text.trim().startsWith('-');
    final cleanDigits = text.replaceAll(RegExp(r'[^0-9]'), '');
    final val = int.tryParse(cleanDigits) ?? 0;
    return isNegative ? -val : val;
  }
}
