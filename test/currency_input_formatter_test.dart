import 'package:expense_manager/core/utils/currency_input_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final formatter = CurrencyInputFormatter();

  test('formats initial amounts and parses exact integers', () {
    expect(CurrencyInputFormatter.format(1000000), '1.000.000');
    expect(CurrencyInputFormatter.parse('1.500.000'), 1500000);
  });

  test('typing in the middle preserves the cursor near the edit', () {
    const old = TextEditingValue(
      text: '1.234',
      selection: TextSelection.collapsed(offset: 2),
    );
    const edited = TextEditingValue(
      text: '1.9234',
      selection: TextSelection.collapsed(offset: 3),
    );
    final result = formatter.formatEditUpdate(old, edited);
    expect(result.text, '19.234');
    expect(result.selection.baseOffset, 2);
  });

  test('backspacing over a separator deletes the adjacent digit', () {
    const old = TextEditingValue(
      text: '1.234',
      selection: TextSelection.collapsed(offset: 2),
    );
    const edited = TextEditingValue(
      text: '1234',
      selection: TextSelection.collapsed(offset: 1),
    );
    final result = formatter.formatEditUpdate(old, edited);
    expect(result.text, '234');
    expect(result.selection.baseOffset, 0);
  });

  test('forward deletion at a separator deletes the next digit', () {
    const old = TextEditingValue(
      text: '1.234',
      selection: TextSelection.collapsed(offset: 1),
    );
    const edited = TextEditingValue(
      text: '1234',
      selection: TextSelection.collapsed(offset: 1),
    );
    final result = formatter.formatEditUpdate(old, edited);
    expect(result.text, '134');
    expect(result.selection.baseOffset, 1);
  });
}
