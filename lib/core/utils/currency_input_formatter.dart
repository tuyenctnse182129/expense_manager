import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class CurrencyInputFormatter extends TextInputFormatter {
  final NumberFormat _formatter = NumberFormat('#,###', 'vi_VN');
  final bool allowNegative;

  CurrencyInputFormatter({this.allowNegative = false});

  static String format(int amount) =>
      NumberFormat('#,###', 'vi_VN').format(amount);

  static int _digitsBefore(String text, int offset) {
    if (offset < 0) return -1;
    return RegExp(r'[0-9]')
        .allMatches(text.substring(0, offset.clamp(0, text.length)))
        .length;
  }

  static int _offsetAfterDigits(String text, int count) {
    if (count < 0) return -1;
    if (count == 0) return text.startsWith('-') ? 1 : 0;
    var seen = 0;
    for (var i = 0; i < text.length; i++) {
      if (RegExp(r'[0-9]').hasMatch(text[i])) seen++;
      if (seen == count) return i + 1;
    }
    return text.length;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    final isNegative = allowNegative && newValue.text.trim().startsWith('-');
    var cleanDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    var baseDigits = _digitsBefore(
      newValue.text,
      newValue.selection.baseOffset,
    );
    var extentDigits = _digitsBefore(
      newValue.text,
      newValue.selection.extentOffset,
    );
    // Deleting only a separator would otherwise immediately insert it again.
    if (oldValue.text.length == newValue.text.length + 1 &&
        oldValue.text.replaceAll(RegExp(r'[^0-9]'), '') == cleanDigits &&
        oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed) {
      final removedAt = newValue.selection.baseOffset;
      if (removedAt >= 0 &&
          removedAt < oldValue.text.length &&
          oldValue.text[removedAt] == '.') {
        final backspace = oldValue.selection.baseOffset > removedAt;
        final digitIndex = backspace ? baseDigits - 1 : baseDigits;
        if (digitIndex >= 0 && digitIndex < cleanDigits.length) {
          cleanDigits = cleanDigits.replaceRange(
            digitIndex,
            digitIndex + 1,
            '',
          );
          if (backspace) {
            baseDigits--;
            extentDigits--;
          }
        }
      }
    }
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
      selection: TextSelection(
        baseOffset: _offsetAfterDigits(formatted, baseDigits),
        extentOffset: _offsetAfterDigits(formatted, extentDigits),
      ),
    );
  }

  static int parse(String text) {
    final isNegative = text.trim().startsWith('-');
    final cleanDigits = text.replaceAll(RegExp(r'[^0-9]'), '');
    final val = int.tryParse(cleanDigits) ?? 0;
    return isNegative ? -val : val;
  }
}
