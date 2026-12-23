import 'package:expense_manager/data/repositories/budget_repository.dart';
import 'package:expense_manager/features/dashboard/presentation/pages/home_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Expense expense(int id, int day, int created) => Expense(
    id: id,
    dailyBudgetId: 1,
    date: DateTime(2026, 12, day),
    amount: 100,
    categoryKey: 'food',
    createdAt: DateTime.fromMillisecondsSinceEpoch(created),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(created),
  );

  test('home keeps only five newest expenses across dates', () {
    final input = [
      expense(1, 1, 1),
      expense(2, 4, 2),
      expense(3, 2, 3),
      expense(4, 7, 4),
      expense(5, 6, 5),
      expense(6, 5, 6),
      expense(7, 3, 7),
    ];
    expect(recentHomeExpenses(input).map((e) => e.id).toList(), [
      4,
      5,
      6,
      2,
      7,
    ]);
    expect(input.first.id, 1);
    expect(recentHomeExpenses(input.take(2)).length, 2);
  });

  test('same day sorts by creation time then stable ID', () {
    final input = [expense(1, 5, 10), expense(2, 5, 20), expense(3, 5, 20)];
    expect(recentHomeExpenses(input).map((e) => e.id).toList(), [3, 2, 1]);
  });
}
