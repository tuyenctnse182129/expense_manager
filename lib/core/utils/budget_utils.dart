class BudgetUtils {
  BudgetUtils._();

  /// Calculates daily budgets from total budget and date range with exact remainder distribution.
  static List<int> calculateDailyBudgets(
    int totalBudget,
    DateTime startDate,
    DateTime endDate,
  ) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);

    final differenceDays = end.difference(start).inDays + 1;
    if (differenceDays <= 0) return [];

    final baseAmount = totalBudget ~/ differenceDays;
    final remainder = totalBudget % differenceDays;

    List<int> dailyBudgets = [];
    for (int i = 0; i < differenceDays; i++) {
      final amount = baseAmount + (i < remainder ? 1 : 0);
      dailyBudgets.add(amount);
    }

    return dailyBudgets;
  }

  /// Distributes a total amount equally among a given count of members,
  /// assigning 1-unit remainders to the first elements so the sum is exact.
  static List<int> distributeAmountEqually(int totalAmount, int count) {
    if (count <= 0) return [];
    final baseAmount = totalAmount ~/ count;
    final remainder = totalAmount % count;

    return List.generate(count, (i) => baseAmount + (i < remainder ? 1 : 0));
  }
}
