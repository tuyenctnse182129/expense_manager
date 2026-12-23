import 'package:expense_manager/features/notebook/domain/recipe_calculations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('step duration formats hours minutes and seconds', () {
    for (final (value, unit, expected) in [
      (30.0, 'minute', '30 phút'),
      (60.0, 'minute', '1h'),
      (80.0, 'minute', '1h 20 phút'),
      (130.0, 'minute', '2h 10 phút'),
      (3600.0, 'second', '1h'),
      (3661.0, 'second', '1h 1 phút 1 giây'),
    ]) {
      final seconds = RecipeCalculations.totalDurationSeconds([
        {'time_value': value, 'time_unit': unit},
      ]);
      expect(RecipeCalculations.formatDuration(seconds), expected);
    }
    expect(
      RecipeCalculations.formatDuration(
        RecipeCalculations.totalDurationSeconds([
          {'time_value': -2, 'time_unit': 'minute'},
          {'time_value': 2, 'time_unit': 'unknown'},
        ]),
      ),
      'Chưa có thời gian',
    );
  });
  test(
    'serving adjustment preserves decimals and invalid base leaves original',
    () {
      expect(
        RecipeCalculations.scaleQuantity(
          quantity: 1.25,
          originalServings: 2,
          newServings: 3,
        ),
        1.875,
      );
      expect(
        RecipeCalculations.scaleQuantity(
          quantity: 1.25,
          originalServings: 0,
          newServings: 3,
        ),
        1.25,
      );
    },
  );
}
