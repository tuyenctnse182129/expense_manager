import 'package:intl/intl.dart';

class VndFormatter {
  VndFormatter._();

  static final NumberFormat _formatter = NumberFormat('#,###', 'vi_VN');

  static String format(int amount) {
    final formatted = _formatter.format(amount.abs());
    if (amount > 0) {
      return '+$formatted ₫';
    } else if (amount < 0) {
      return '-$formatted ₫';
    } else {
      return '0 ₫';
    }
  }

  static String formatExpense(int amount) {
    final formatted = _formatter.format(amount.abs());
    return '-$formatted ₫';
  }

  static String formatSimple(int amount) {
    return '${_formatter.format(amount)} ₫';
  }
}
