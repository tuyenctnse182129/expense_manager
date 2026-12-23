import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/budget_utils.dart';
import '../../core/utils/vnd_formatter.dart';

class BudgetCycle {
  final int id;
  final DateTime startDate;
  final DateTime endDate;
  final int totalBudget;
  final int baseDailyBudget;
  final int totalSpent;
  final int remainingBudget;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String status;

  BudgetCycle({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.totalBudget,
    required this.baseDailyBudget,
    required this.totalSpent,
    required this.remainingBudget,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
  });

  factory BudgetCycle.fromRow(Map<String, dynamic> row) {
    return BudgetCycle(
      id: row['id'] as int,
      startDate: DateTime.fromMillisecondsSinceEpoch(row['start_date'] as int),
      endDate: DateTime.fromMillisecondsSinceEpoch(row['end_date'] as int),
      totalBudget: row['total_budget'] as int,
      baseDailyBudget: row['base_daily_budget'] as int,
      totalSpent: row['total_spent'] as int,
      remainingBudget: row['remaining_budget'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      status: row['status'] as String,
    );
  }
}

class DailyBudget {
  final int id;
  final int budgetCycleId;
  final DateTime date;
  final int baseBudget;
  final int adjustment;
  final int plannedBudget;
  final int actualSpent;
  final int difference;
  final bool isClosed;
  final DateTime createdAt;
  final DateTime updatedAt;

  DailyBudget({
    required this.id,
    required this.budgetCycleId,
    required this.date,
    required this.baseBudget,
    required this.adjustment,
    required this.plannedBudget,
    required this.actualSpent,
    required this.difference,
    required this.isClosed,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DailyBudget.fromRow(Map<String, dynamic> row) {
    return DailyBudget(
      id: row['id'] as int,
      budgetCycleId: row['budget_cycle_id'] as int,
      date: DateTime.fromMillisecondsSinceEpoch(row['date'] as int),
      baseBudget: row['base_budget'] as int,
      adjustment: row['adjustment'] as int,
      plannedBudget: row['planned_budget'] as int,
      actualSpent: row['actual_spent'] as int,
      difference: row['difference'] as int,
      isClosed: (row['is_closed'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }
}

class Expense {
  final int id;
  final int dailyBudgetId;
  final DateTime date;
  final int amount;
  final String? note;
  final String categoryKey;
  final DateTime createdAt;
  final DateTime updatedAt;

  Expense({
    required this.id,
    required this.dailyBudgetId,
    required this.date,
    required this.amount,
    this.note,
    required this.categoryKey,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Expense.fromRow(Map<String, dynamic> row) {
    return Expense(
      id: row['id'] as int,
      dailyBudgetId: row['daily_budget_id'] as int,
      date: DateTime.fromMillisecondsSinceEpoch(row['date'] as int),
      amount: row['amount'] as int,
      note: row['note'] as String?,
      categoryKey: row['category_key'] as String? ?? 'custom',
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }
}

class HistoryItem {
  final int id;
  final DateTime date;
  final int amount;
  final String title;
  final String type; // 'expense' or 'adjustment'
  final String? note;
  final String? categoryKey;
  final String? targetDateStr;

  HistoryItem({
    required this.id,
    required this.date,
    required this.amount,
    required this.title,
    required this.type,
    this.note,
    this.categoryKey,
    this.targetDateStr,
  });
}

class ShoppingTodo {
  final int id;
  final int? budgetCycleId;
  final String title;
  final String priority; // 'high', 'medium', 'low'
  final bool isPurchased;
  final DateTime? purchasedAt;
  final DateTime createdAt;

  ShoppingTodo({
    required this.id,
    this.budgetCycleId,
    required this.title,
    required this.priority,
    required this.isPurchased,
    this.purchasedAt,
    required this.createdAt,
  });

  factory ShoppingTodo.fromRow(Map<String, dynamic> row) {
    return ShoppingTodo(
      id: row['id'] as int,
      budgetCycleId: row['budget_cycle_id'] as int?,
      title: row['title'] as String,
      priority: row['priority'] as String? ?? 'medium',
      isPurchased: (row['is_purchased'] as int? ?? 0) == 1,
      purchasedAt: row['purchased_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['purchased_at'] as int)
          : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }
}

class TaskTodo {
  final int id;
  final int? budgetCycleId;
  final String title;
  final String priority; // 'high', 'medium', 'low'
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;

  TaskTodo({
    required this.id,
    this.budgetCycleId,
    required this.title,
    required this.priority,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
  });

  factory TaskTodo.fromRow(Map<String, dynamic> row) {
    return TaskTodo(
      id: row['id'] as int,
      budgetCycleId: row['budget_cycle_id'] as int?,
      title: row['title'] as String,
      priority: row['priority'] as String? ?? 'medium',
      isCompleted: (row['is_completed'] as int? ?? 0) == 1,
      completedAt: row['completed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['completed_at'] as int)
          : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }
}

class OtherMoneyEntry {
  final int id;
  final int? budgetCycleId;
  final String type; // 'income' or 'expense'
  final String category; // 'salary', 'allowance', 'saving', 'unexpected'
  final int amount;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  OtherMoneyEntry({
    required this.id,
    this.budgetCycleId,
    required this.type,
    required this.category,
    required this.amount,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory OtherMoneyEntry.fromRow(Map<String, dynamic> row) {
    return OtherMoneyEntry(
      id: row['id'] as int,
      budgetCycleId: row['budget_cycle_id'] as int?,
      type: row['type'] as String,
      category: row['category'] as String,
      amount: row['amount'] as int,
      note: row['note'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }

  String get categoryLabel {
    switch (category) {
      case 'salary':
        return 'Lương';
      case 'allowance':
        return 'Trợ cấp';
      case 'saving':
        return 'Tiết kiệm';
      case 'unexpected':
        return 'Phát sinh';
      default:
        return category;
    }
  }
}

class OtherMoneyEditHistoryItem {
  final int id;
  final int entryId;
  final DateTime changedAt;
  final String oldType;
  final String newType;
  final String oldCategory;
  final String newCategory;
  final int oldAmount;
  final int newAmount;
  final String? oldNote;
  final String? newNote;

  OtherMoneyEditHistoryItem({
    required this.id,
    required this.entryId,
    required this.changedAt,
    required this.oldType,
    required this.newType,
    required this.oldCategory,
    required this.newCategory,
    required this.oldAmount,
    required this.newAmount,
    this.oldNote,
    this.newNote,
  });

  factory OtherMoneyEditHistoryItem.fromRow(Map<String, dynamic> row) {
    return OtherMoneyEditHistoryItem(
      id: row['id'] as int,
      entryId: row['other_money_entry_id'] as int,
      changedAt: DateTime.fromMillisecondsSinceEpoch(row['changed_at'] as int),
      oldType: row['old_type'] as String,
      newType: row['new_type'] as String,
      oldCategory: row['old_category'] as String,
      newCategory: row['new_category'] as String,
      oldAmount: row['old_amount'] as int,
      newAmount: row['new_amount'] as int,
      oldNote: row['old_note'] as String?,
      newNote: row['new_note'] as String?,
    );
  }
}

class BudgetRepository {
  final AppDatabase _db;

  BudgetRepository(this._db);

  Future<BudgetCycle?> getActiveBudgetCycle() async {
    final results = await _db
        .customSelect(
          "SELECT * FROM budget_cycles WHERE status = 'active' LIMIT 1",
        )
        .get();

    if (results.isEmpty) return null;
    return BudgetCycle.fromRow(results.first.data);
  }

  Future<List<BudgetCycle>> getAllBudgetCycles() async {
    final results = await _db
        .customSelect('SELECT * FROM budget_cycles ORDER BY start_date DESC')
        .get();
    return results.map((r) => BudgetCycle.fromRow(r.data)).toList();
  }

  Future<int> createBudgetCycle({
    required DateTime startDate,
    required DateTime endDate,
    required int totalBudget,
  }) async {
    await _db.customStatement(
      "UPDATE budget_cycles SET status = 'closed', updated_at = ? WHERE status = 'active'",
      [DateTime.now().millisecondsSinceEpoch],
    );

    final now = DateTime.now().millisecondsSinceEpoch;
    final normalizedStart = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final normalizedEnd = DateTime(endDate.year, endDate.month, endDate.day);

    final dailyAmounts = BudgetUtils.calculateDailyBudgets(
      totalBudget,
      normalizedStart,
      normalizedEnd,
    );
    final baseDaily = dailyAmounts.isNotEmpty
        ? (totalBudget ~/ dailyAmounts.length)
        : 0;

    final cycleId = await _db.customInsert(
      '''
      INSERT INTO budget_cycles (start_date, end_date, total_budget, base_daily_budget, total_spent, remaining_budget, created_at, updated_at, status)
      VALUES (?, ?, ?, ?, 0, ?, ?, ?, 'active')
      ''',
      variables: [
        Variable.withInt(normalizedStart.millisecondsSinceEpoch),
        Variable.withInt(normalizedEnd.millisecondsSinceEpoch),
        Variable.withInt(totalBudget),
        Variable.withInt(baseDaily),
        Variable.withInt(totalBudget),
        Variable.withInt(now),
        Variable.withInt(now),
      ],
    );

    for (int i = 0; i < dailyAmounts.length; i++) {
      final currentDate = normalizedStart.add(Duration(days: i));
      final amount = dailyAmounts[i];

      await _db.customInsert(
        '''
        INSERT INTO daily_budgets (budget_cycle_id, date, base_budget, adjustment, planned_budget, actual_spent, difference, is_closed, created_at, updated_at)
        VALUES (?, ?, ?, 0, ?, 0, ?, 0, ?, ?)
        ''',
        variables: [
          Variable.withInt(cycleId),
          Variable.withInt(currentDate.millisecondsSinceEpoch),
          Variable.withInt(amount),
          Variable.withInt(amount),
          Variable.withInt(amount),
          Variable.withInt(now),
          Variable.withInt(now),
        ],
      );
    }

    return cycleId;
  }

  Future<List<DailyBudget>> getDailyBudgets(int cycleId) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM daily_budgets WHERE budget_cycle_id = ? ORDER BY date ASC',
          variables: [Variable.withInt(cycleId)],
        )
        .get();

    return results.map((row) => DailyBudget.fromRow(row.data)).toList();
  }

  Future<DailyBudget?> getDailyBudgetForDate(int cycleId, DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    final results = await _db
        .customSelect(
          'SELECT * FROM daily_budgets WHERE budget_cycle_id = ? AND date = ? LIMIT 1',
          variables: [
            Variable.withInt(cycleId),
            Variable.withInt(normalizedDate.millisecondsSinceEpoch),
          ],
        )
        .get();

    if (results.isEmpty) return null;
    return DailyBudget.fromRow(results.first.data);
  }

  Future<List<Expense>> getExpensesForCycle(int cycleId) async {
    final results = await _db
        .customSelect(
          '''
      SELECT e.* FROM expenses e
      JOIN daily_budgets d ON e.daily_budget_id = d.id
      WHERE d.budget_cycle_id = ?
      ORDER BY e.date DESC, e.created_at DESC
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();

    return results.map((row) => Expense.fromRow(row.data)).toList();
  }

  Future<List<HistoryItem>> getHistoryFeed(int cycleId) async {
    final expenses = await getExpensesForCycle(cycleId);
    final adjustments = await _db
        .customSelect(
          '''
          SELECT a.*, d.date as target_date
          FROM adjustment_transactions a
          LEFT JOIN daily_budgets d ON a.source_daily_budget_id = d.id
          WHERE a.budget_cycle_id = ?
          ORDER BY a.created_at DESC
          ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();

    List<HistoryItem> items = [];
    for (var e in expenses) {
      items.add(
        HistoryItem(
          id: e.id,
          date: e.date,
          amount: -e.amount,
          title: e.note ?? 'Chi tiêu',
          type: 'expense',
          note: e.note,
          categoryKey: e.categoryKey,
        ),
      );
    }

    for (var row in adjustments) {
      final data = row.data;
      final amt = data['amount'] as int;
      final t = data['type'] as String;
      final note = data['note'] as String?;
      final targetDateMs = data['target_date'] as int?;

      int displayAmount = amt;
      if (t == 'wallet_distributed') {
        displayAmount = -amt;
      }

      String? targetDateStr;
      if (note != null && note.contains('ngày')) {
        final match = RegExp(r'cho (\d+) ngày').firstMatch(note);
        if (match != null) {
          targetDateStr = 'Phân cho ${match.group(1)} ngày';
        }
      } else if (targetDateMs != null) {
        targetDateStr = 'Phân cho 1 ngày';
      }

      items.add(
        HistoryItem(
          id: data['id'] as int,
          date: DateTime.fromMillisecondsSinceEpoch(data['created_at'] as int),
          amount: displayAmount,
          title: t.contains('surplus')
              ? 'Điều chỉnh dư ngân sách'
              : (t.contains('deficit')
                    ? 'Điều chỉnh thiếu ngân sách'
                    : 'Điều chỉnh ví'),
          type: 'adjustment',
          note: note,
          targetDateStr: targetDateStr,
        ),
      );
    }

    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  Future<void> addExpense({
    required int cycleId,
    required DateTime date,
    required int amount,
    String? note,
    required String categoryKey,
  }) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);

    DailyBudget? daily = await getDailyBudgetForDate(cycleId, normalizedDate);

    if (daily == null) {
      final dailyList = await getDailyBudgets(cycleId);
      if (dailyList.isNotEmpty) {
        daily = dailyList.first;
      } else {
        return;
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    await _db.customInsert(
      '''
      INSERT INTO expenses (daily_budget_id, date, amount, note, category_key, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?)
      ''',
      variables: [
        Variable.withInt(daily.id),
        Variable.withInt(normalizedDate.millisecondsSinceEpoch),
        Variable.withInt(amount),
        Variable.withString(note ?? ''),
        Variable.withString(categoryKey),
        Variable.withInt(now),
        Variable.withInt(now),
      ],
    );

    final expensesForDay = await _db
        .customSelect(
          'SELECT SUM(amount) as total FROM expenses WHERE daily_budget_id = ?',
          variables: [Variable.withInt(daily.id)],
        )
        .get();
    final newActualSpent = (expensesForDay.first.data['total'] as int?) ?? 0;
    final newDifference = daily.plannedBudget - newActualSpent;

    await _db.customStatement(
      '''
      UPDATE daily_budgets
      SET actual_spent = ?, difference = ?, updated_at = ?
      WHERE id = ?
      ''',
      [newActualSpent, newDifference, now, daily.id],
    );

    final cycleExpenses = await _db
        .customSelect(
          '''
      SELECT SUM(e.amount) as total FROM expenses e
      JOIN daily_budgets d ON e.daily_budget_id = d.id
      WHERE d.budget_cycle_id = ?
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    final newCycleSpent = (cycleExpenses.first.data['total'] as int?) ?? 0;

    final cycleResult = await _db
        .customSelect(
          'SELECT total_budget FROM budget_cycles WHERE id = ?',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    final totalBudget = (cycleResult.first.data['total_budget'] as int);
    final newRemaining = totalBudget - newCycleSpent;

    await _db.customStatement(
      '''
      UPDATE budget_cycles
      SET total_spent = ?, remaining_budget = ?, updated_at = ?
      WHERE id = ?
      ''',
      [newCycleSpent, newRemaining, now, cycleId],
    );
  }

  Future<void> updateExpense({
    required int expenseId,
    required int cycleId,
    required int amount,
    String? note,
    required String categoryKey,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final oldResult = await _db
        .customSelect(
          'SELECT * FROM expenses WHERE id = ?',
          variables: [Variable.withInt(expenseId)],
        )
        .get();
    if (oldResult.isEmpty) return;
    final oldExpense = Expense.fromRow(oldResult.first.data);

    await _db.customStatement(
      'UPDATE expenses SET amount = ?, note = ?, category_key = ?, updated_at = ? WHERE id = ?',
      [amount, note ?? '', categoryKey, now, expenseId],
    );

    final dailyBudgetId = oldExpense.dailyBudgetId;
    final dailyResult = await _db
        .customSelect(
          'SELECT * FROM daily_budgets WHERE id = ?',
          variables: [Variable.withInt(dailyBudgetId)],
        )
        .get();
    if (dailyResult.isNotEmpty) {
      final plannedBudget = dailyResult.first.data['planned_budget'] as int;
      final expensesForDay = await _db
          .customSelect(
            'SELECT SUM(amount) as total FROM expenses WHERE daily_budget_id = ?',
            variables: [Variable.withInt(dailyBudgetId)],
          )
          .get();
      final newActualSpent = (expensesForDay.first.data['total'] as int?) ?? 0;
      final newDifference = plannedBudget - newActualSpent;

      await _db.customStatement(
        'UPDATE daily_budgets SET actual_spent = ?, difference = ?, updated_at = ? WHERE id = ?',
        [newActualSpent, newDifference, now, dailyBudgetId],
      );
    }

    final cycleExpenses = await _db
        .customSelect(
          '''
      SELECT SUM(e.amount) as total FROM expenses e
      JOIN daily_budgets d ON e.daily_budget_id = d.id
      WHERE d.budget_cycle_id = ?
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    final newCycleSpent = (cycleExpenses.first.data['total'] as int?) ?? 0;

    final cycleResult = await _db
        .customSelect(
          'SELECT total_budget FROM budget_cycles WHERE id = ?',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    if (cycleResult.isNotEmpty) {
      final totalBudget = cycleResult.first.data['total_budget'] as int;
      final newRemaining = totalBudget - newCycleSpent;

      await _db.customStatement(
        'UPDATE budget_cycles SET total_spent = ?, remaining_budget = ?, updated_at = ? WHERE id = ?',
        [newCycleSpent, newRemaining, now, cycleId],
      );
    }
  }

  Future<void> deleteExpense(int expenseId, int cycleId) async {
    final expenseResult = await _db
        .customSelect(
          'SELECT * FROM expenses WHERE id = ?',
          variables: [Variable.withInt(expenseId)],
        )
        .get();

    if (expenseResult.isEmpty) return;
    final dailyBudgetId = expenseResult.first.data['daily_budget_id'] as int;

    await _db.customStatement('DELETE FROM expenses WHERE id = ?', [expenseId]);

    final now = DateTime.now().millisecondsSinceEpoch;

    final dailyResult = await _db
        .customSelect(
          'SELECT * FROM daily_budgets WHERE id = ?',
          variables: [Variable.withInt(dailyBudgetId)],
        )
        .get();
    if (dailyResult.isNotEmpty) {
      final plannedBudget = dailyResult.first.data['planned_budget'] as int;
      final expensesForDay = await _db
          .customSelect(
            'SELECT SUM(amount) as total FROM expenses WHERE daily_budget_id = ?',
            variables: [Variable.withInt(dailyBudgetId)],
          )
          .get();
      final newActualSpent = (expensesForDay.first.data['total'] as int?) ?? 0;
      final newDifference = plannedBudget - newActualSpent;

      await _db.customStatement(
        '''
        UPDATE daily_budgets
        SET actual_spent = ?, difference = ?, updated_at = ?
        WHERE id = ?
        ''',
        [newActualSpent, newDifference, now, dailyBudgetId],
      );
    }

    final cycleExpenses = await _db
        .customSelect(
          '''
      SELECT SUM(e.amount) as total FROM expenses e
      JOIN daily_budgets d ON e.daily_budget_id = d.id
      WHERE d.budget_cycle_id = ?
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    final newCycleSpent = (cycleExpenses.first.data['total'] as int?) ?? 0;

    final cycleResult = await _db
        .customSelect(
          'SELECT total_budget FROM budget_cycles WHERE id = ?',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    final totalBudget = (cycleResult.first.data['total_budget'] as int);
    final newRemaining = totalBudget - newCycleSpent;

    await _db.customStatement(
      '''
      UPDATE budget_cycles
      SET total_spent = ?, remaining_budget = ?, updated_at = ?
      WHERE id = ?
      ''',
      [newCycleSpent, newRemaining, now, cycleId],
    );
  }

  Future<void> closeDailyBudget(int dailyBudgetId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE daily_budgets SET is_closed = 1, updated_at = ? WHERE id = ?',
      [now, dailyBudgetId],
    );
  }

  Future<List<DailyBudget>> getRemainingOpenDays(
    int cycleId,
    DateTime fromDate,
  ) async {
    final normalizedFrom = DateTime(
      fromDate.year,
      fromDate.month,
      fromDate.day,
    );
    final results = await _db
        .customSelect(
          'SELECT * FROM daily_budgets WHERE budget_cycle_id = ? AND date > ? AND is_closed = 0 ORDER BY date ASC',
          variables: [
            Variable.withInt(cycleId),
            Variable.withInt(normalizedFrom.millisecondsSinceEpoch),
          ],
        )
        .get();

    return results.map((row) => DailyBudget.fromRow(row.data)).toList();
  }

  Future<void> distributeAdjustmentEvenly(
    int cycleId,
    int difference,
    DateTime fromDate,
  ) async {
    final openDays = await getRemainingOpenDays(cycleId, fromDate);
    if (openDays.isEmpty) return;

    final count = openDays.length;
    final baseAmount = difference ~/ count;
    final remainder = difference % count;

    final now = DateTime.now().millisecondsSinceEpoch;

    for (int i = 0; i < count; i++) {
      final day = openDays[i];
      final share =
          baseAmount + (i < remainder ? (difference > 0 ? 1 : -1) : 0);
      final newAdjustment = day.adjustment + share;
      final newPlanned = day.baseBudget + newAdjustment;
      final newDifference = newPlanned - day.actualSpent;

      if (newPlanned < 0) continue;

      await _db.customStatement(
        '''
        UPDATE daily_budgets
        SET adjustment = ?, planned_budget = ?, difference = ?, updated_at = ?
        WHERE id = ?
        ''',
        [newAdjustment, newPlanned, newDifference, now, day.id],
      );
    }

    final noteStr =
        'Phân bổ ${difference >= 0 ? 'dư' : 'thiếu'} ${VndFormatter.formatSimple(difference.abs())} cho $count ngày';

    await _db.customInsert(
      '''
      INSERT INTO adjustment_transactions (budget_cycle_id, amount, type, created_at, note)
      VALUES (?, ?, ?, ?, ?)
      ''',
      variables: [
        Variable.withInt(cycleId),
        Variable.withInt(difference),
        Variable.withString(difference > 0 ? 'surplus_even' : 'deficit_even'),
        Variable.withInt(now),
        Variable.withString(noteStr),
      ],
    );
  }

  Future<void> distributeAdjustmentToSelectedDays({
    required int cycleId,
    required List<int> selectedDailyBudgetIds,
    required int amount,
    bool isPerDay = false,
    bool saveHistory = true,
    int? currentWalletBalance,
  }) async {
    if (selectedDailyBudgetIds.isEmpty) return;

    final count = selectedDailyBudgetIds.length;
    final walletBal = currentWalletBalance ?? await getWalletBalance(cycleId);

    // Calculate share per day and total amount
    List<int> shares = List.filled(count, 0);
    int totalAmount = 0;

    if (isPerDay) {
      shares = List.filled(count, amount);
      totalAmount = amount * count;
    } else {
      totalAmount = amount;
      final baseAmount = amount ~/ count;
      final remainder = amount % count;
      for (int i = 0; i < count; i++) {
        shares[i] =
            baseAmount + (i < remainder.abs() ? (amount > 0 ? 1 : -1) : 0);
      }
    }

    if (totalAmount == 0) {
      throw Exception('Vui lòng nhập số tiền phân bổ.');
    }

    // Validation against wallet balance if wallet is in use
    if (walletBal != 0) {
      if (walletBal < 0 && totalAmount > 0) {
        throw Exception(
          'Ví điều chỉnh đang âm, chỉ có thể phân bổ số tiền âm.',
        );
      }
      if (walletBal > 0 && totalAmount < 0) {
        throw Exception(
          'Ví điều chỉnh đang dương, chỉ có thể phân bổ số tiền dương.',
        );
      }
      if (totalAmount.abs() > walletBal.abs()) {
        throw Exception('Số tiền phân bổ vượt quá số dư ví điều chỉnh.');
      }
    }

    // Pre-check for negative day budgets
    for (int i = 0; i < count; i++) {
      final dayId = selectedDailyBudgetIds[i];
      final share = shares[i];
      final dayResult = await _db
          .customSelect(
            'SELECT * FROM daily_budgets WHERE id = ?',
            variables: [Variable.withInt(dayId)],
          )
          .get();

      if (dayResult.isNotEmpty) {
        final day = DailyBudget.fromRow(dayResult.first.data);
        final newPlanned = day.baseBudget + day.adjustment + share;
        if (newPlanned < 0) {
          throw Exception('Ngân sách dự kiến của ngày không được âm.');
        }
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;

    // Apply updates
    for (int i = 0; i < count; i++) {
      final dayId = selectedDailyBudgetIds[i];
      final share = shares[i];

      final dayResult = await _db
          .customSelect(
            'SELECT * FROM daily_budgets WHERE id = ?',
            variables: [Variable.withInt(dayId)],
          )
          .get();

      if (dayResult.isNotEmpty) {
        final day = DailyBudget.fromRow(dayResult.first.data);
        final newAdjustment = day.adjustment + share;
        final newPlanned = day.baseBudget + newAdjustment;
        final newDifference = newPlanned - day.actualSpent;

        await _db.customStatement(
          '''
          UPDATE daily_budgets
          SET adjustment = ?, planned_budget = ?, difference = ?, updated_at = ?
          WHERE id = ?
          ''',
          [newAdjustment, newPlanned, newDifference, now, day.id],
        );
      }
    }

    // Insert history transaction if saveHistory is true
    if (saveHistory) {
      final noteStr =
          'Phân bổ ${totalAmount >= 0 ? 'dư' : 'thiếu'} ${VndFormatter.formatSimple(totalAmount.abs())} cho $count ngày';

      await _db.customInsert(
        '''
        INSERT INTO adjustment_transactions (budget_cycle_id, source_daily_budget_id, amount, type, created_at, note)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        variables: [
          Variable.withInt(cycleId),
          Variable.withInt(count == 1 ? selectedDailyBudgetIds.first : 0),
          Variable.withInt(walletBal != 0 ? -totalAmount : totalAmount),
          Variable.withString(
            walletBal != 0
                ? 'wallet_distributed'
                : (totalAmount > 0 ? 'surplus_manual' : 'deficit_manual'),
          ),
          Variable.withInt(now),
          Variable.withString(noteStr),
        ],
      );
    }
  }

  Future<int> getWalletBalance(int cycleId) async {
    final result = await _db
        .customSelect(
          "SELECT SUM(amount) as total FROM adjustment_transactions WHERE budget_cycle_id = ? AND (type = 'wallet_unallocated' OR type = 'wallet_distributed' OR type = 'wallet_rebudget')",
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    return (result.first.data['total'] as int?) ?? 0;
  }

  Future<void> handleDayClosureLater(
    int cycleId,
    int dailyBudgetId,
    int difference,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await closeDailyBudget(dailyBudgetId);

    await _db.customInsert(
      '''
      INSERT INTO adjustment_transactions (budget_cycle_id, amount, type, created_at, note)
      VALUES (?, ?, 'wallet_unallocated', ?, ?)
      ''',
      variables: [
        Variable.withInt(cycleId),
        Variable.withInt(difference),
        Variable.withInt(now),
        Variable.withString('Đưa vào ví điều chỉnh (chờ phân bổ)'),
      ],
    );
  }

  Future<void> allocateWalletFundsToDay(
    int cycleId,
    int dailyBudgetId,
    int amount,
  ) async {
    await _db.transaction(() async {
      final walletBal = await getWalletBalance(cycleId);

      if (walletBal < 0 && amount > 0) {
        throw Exception(
          'Ví điều chỉnh đang âm, chỉ có thể phân bổ số tiền âm.',
        );
      }
      if (walletBal > 0 && amount < 0) {
        throw Exception(
          'Ví điều chỉnh đang dương, chỉ có thể phân bổ số tiền dương.',
        );
      }
      if (amount == 0) {
        throw Exception('Vui lòng nhập số tiền phân bổ.');
      }

      if (amount.abs() > walletBal.abs()) {
        throw Exception('Số tiền nhập vượt quá số dư ví điều chỉnh.');
      }

      final dayResult = await _db
          .customSelect(
            'SELECT * FROM daily_budgets WHERE id = ?',
            variables: [Variable.withInt(dailyBudgetId)],
          )
          .get();
      if (dayResult.isEmpty) {
        throw Exception('Không tìm thấy thông tin ngày.');
      }

      final day = DailyBudget.fromRow(dayResult.first.data);
      final newAdjustment = day.adjustment + amount;
      final newPlanned = day.baseBudget + newAdjustment;
      if (newPlanned < 0) {
        throw Exception('Ngân sách sau phân bổ không được âm.');
      }

      final now = DateTime.now().millisecondsSinceEpoch;

      await _db.customStatement(
        '''
        UPDATE daily_budgets
        SET adjustment = ?, planned_budget = ?, difference = ?, updated_at = ?
        WHERE id = ?
        ''',
        [newAdjustment, newPlanned, newPlanned - day.actualSpent, now, day.id],
      );

      final noteStr =
          'Phân bổ ${amount >= 0 ? 'dư' : 'thiếu'} ${VndFormatter.formatSimple(amount.abs())} cho 1 ngày';

      await _db.customInsert(
        '''
        INSERT INTO adjustment_transactions (budget_cycle_id, source_daily_budget_id, amount, type, created_at, note)
        VALUES (?, ?, ?, 'wallet_distributed', ?, ?)
        ''',
        variables: [
          Variable.withInt(cycleId),
          Variable.withInt(dailyBudgetId),
          Variable.withInt(-amount),
          Variable.withInt(now),
          Variable.withString(noteStr),
        ],
      );
    });
  }

  Future<void> addAdjustmentTransaction({
    required int cycleId,
    required int amount,
    required String note,
    int? sourceDailyBudgetId,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      if (sourceDailyBudgetId != null && sourceDailyBudgetId != 0) {
        final dayResult = await _db
            .customSelect(
              'SELECT * FROM daily_budgets WHERE id = ?',
              variables: [Variable.withInt(sourceDailyBudgetId)],
            )
            .get();
        if (dayResult.isNotEmpty) {
          final day = DailyBudget.fromRow(dayResult.first.data);
          final newAdjustment = day.adjustment + amount;
          final newPlanned = day.baseBudget + newAdjustment;
          final newDiff = newPlanned - day.actualSpent;
          await _db.customStatement(
            '''
            UPDATE daily_budgets
            SET adjustment = ?, planned_budget = ?, difference = ?, updated_at = ?
            WHERE id = ?
            ''',
            [newAdjustment, newPlanned, newDiff, now, day.id],
          );
        }
      }

      await _db.customInsert(
        '''
        INSERT INTO adjustment_transactions (budget_cycle_id, source_daily_budget_id, amount, type, created_at, note)
        VALUES (?, ?, ?, ?, ?, ?)
        ''',
        variables: [
          Variable.withInt(cycleId),
          Variable<int>(
            sourceDailyBudgetId != null && sourceDailyBudgetId != 0
                ? sourceDailyBudgetId
                : null,
          ),
          Variable.withInt(amount),
          Variable.withString(
            sourceDailyBudgetId != null && sourceDailyBudgetId != 0
                ? (amount >= 0 ? 'surplus_manual' : 'deficit_manual')
                : 'wallet_unallocated',
          ),
          Variable.withInt(now),
          Variable.withString(note),
        ],
      );
    });
  }

  Future<void> updateAdjustmentTransaction({
    required int transactionId,
    required int cycleId,
    required int newAmount,
    required String newNote,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.transaction(() async {
      final transResult = await _db
          .customSelect(
            'SELECT * FROM adjustment_transactions WHERE id = ?',
            variables: [Variable.withInt(transactionId)],
          )
          .get();
      if (transResult.isEmpty) return;

      final data = transResult.first.data;
      final oldAmount = data['amount'] as int;
      final type = data['type'] as String;
      final sourceDayId = data['source_daily_budget_id'] as int?;

      if (sourceDayId != null && sourceDayId != 0) {
        final dayResult = await _db
            .customSelect(
              'SELECT * FROM daily_budgets WHERE id = ?',
              variables: [Variable.withInt(sourceDayId)],
            )
            .get();
        if (dayResult.isNotEmpty) {
          final day = DailyBudget.fromRow(dayResult.first.data);

          int oldDayEffect = type == 'wallet_distributed'
              ? -oldAmount
              : oldAmount;
          int newDayEffect = type == 'wallet_distributed'
              ? -newAmount
              : newAmount;
          int diff = newDayEffect - oldDayEffect;

          final newAdjustment = day.adjustment + diff;
          final newPlanned = day.baseBudget + newAdjustment;
          final newDiff = newPlanned - day.actualSpent;

          await _db.customStatement(
            '''
            UPDATE daily_budgets
            SET adjustment = ?, planned_budget = ?, difference = ?, updated_at = ?
            WHERE id = ?
            ''',
            [newAdjustment, newPlanned, newDiff, now, day.id],
          );
        }
      }

      await _db.customStatement(
        '''
        UPDATE adjustment_transactions
        SET amount = ?, note = ?
        WHERE id = ?
        ''',
        [newAmount, newNote, transactionId],
      );
    });
  }

  Future<void> deleteAdjustmentTransaction(
    int transactionId,
    int cycleId,
  ) async {
    await _db.transaction(() async {
      final transResult = await _db
          .customSelect(
            'SELECT * FROM adjustment_transactions WHERE id = ?',
            variables: [Variable.withInt(transactionId)],
          )
          .get();
      if (transResult.isEmpty) return;

      final data = transResult.first.data;
      final oldAmount = data['amount'] as int;
      final type = data['type'] as String;
      final sourceDayId = data['source_daily_budget_id'] as int?;

      if (sourceDayId != null && sourceDayId != 0) {
        final dayResult = await _db
            .customSelect(
              'SELECT * FROM daily_budgets WHERE id = ?',
              variables: [Variable.withInt(sourceDayId)],
            )
            .get();
        if (dayResult.isNotEmpty) {
          final day = DailyBudget.fromRow(dayResult.first.data);

          int dayEffect = type == 'wallet_distributed' ? -oldAmount : oldAmount;
          final newAdjustment = day.adjustment - dayEffect;
          final newPlanned = day.baseBudget + newAdjustment;
          final newDiff = newPlanned - day.actualSpent;

          final now = DateTime.now().millisecondsSinceEpoch;
          await _db.customStatement(
            '''
            UPDATE daily_budgets
            SET adjustment = ?, planned_budget = ?, difference = ?, updated_at = ?
            WHERE id = ?
            ''',
            [newAdjustment, newPlanned, newDiff, now, day.id],
          );
        }
      }

      await _db.customStatement(
        'DELETE FROM adjustment_transactions WHERE id = ?',
        [transactionId],
      );
    });
  }

  Future<void> updateTotalBudget(
    int cycleId,
    int newTotalBudget, {
    bool putDifferenceInWallet = false,
  }) async {
    await _db.transaction(() async {
      final cycleResult = await _db
          .customSelect(
            'SELECT * FROM budget_cycles WHERE id = ?',
            variables: [Variable.withInt(cycleId)],
          )
          .get();
      if (cycleResult.isEmpty) return;

      final cycle = BudgetCycle.fromRow(cycleResult.first.data);
      if (newTotalBudget < cycle.totalSpent) {
        throw Exception(
          'Tổng ngân sách không thể nhỏ hơn số tiền đã chi (${cycle.totalSpent} đ)',
        );
      }

      final now = DateTime.now().millisecondsSinceEpoch;
      final remainingMoney = newTotalBudget - cycle.totalSpent;

      if (putDifferenceInWallet) {
        final difference = newTotalBudget - cycle.totalBudget;
        if (difference != 0) {
          await _db.customInsert(
            '''
            INSERT INTO adjustment_transactions (budget_cycle_id, amount, type, created_at, note)
            VALUES (?, ?, 'wallet_unallocated', ?, ?)
            ''',
            variables: [
              Variable.withInt(cycleId),
              Variable.withInt(difference),
              Variable.withInt(now),
              Variable.withString('Chênh lệch chỉnh sửa tổng ngân sách'),
            ],
          );
        }
        await _db.customStatement(
          '''
          UPDATE budget_cycles
          SET total_budget = ?, remaining_budget = ?, updated_at = ?
          WHERE id = ?
          ''',
          [newTotalBudget, remainingMoney, now, cycleId],
        );
        return;
      }

      final newDailyAmounts = BudgetUtils.calculateDailyBudgets(
        newTotalBudget,
        cycle.startDate,
        cycle.endDate,
      );

      final days = await getDailyBudgets(cycleId);
      int totalClosedDaysDiff = 0;

      for (int i = 0; i < days.length && i < newDailyAmounts.length; i++) {
        final day = days[i];
        final newBase = newDailyAmounts[i];

        if (day.isClosed) {
          final diff = newBase - day.baseBudget;
          totalClosedDaysDiff += diff;
        } else {
          final newPlanned = newBase + day.adjustment;
          final newDiff = newPlanned - day.actualSpent;

          await _db.customStatement(
            '''
            UPDATE daily_budgets
            SET base_budget = ?, planned_budget = ?, difference = ?, updated_at = ?
            WHERE id = ?
            ''',
            [newBase, newPlanned, newDiff, now, day.id],
          );
        }
      }

      if (totalClosedDaysDiff != 0) {
        await _db.customInsert(
          '''
          INSERT INTO adjustment_transactions (budget_cycle_id, amount, type, created_at, note)
          VALUES (?, ?, 'wallet_rebudget', ?, ?)
          ''',
          variables: [
            Variable.withInt(cycleId),
            Variable.withInt(totalClosedDaysDiff),
            Variable.withInt(now),
            Variable.withString(
              'Điều chỉnh tổng ngân sách cho các ngày đã chốt',
            ),
          ],
        );
      }

      await _db.customStatement(
        '''
        UPDATE budget_cycles
        SET total_budget = ?, remaining_budget = ?, updated_at = ?
        WHERE id = ?
        ''',
        [newTotalBudget, remainingMoney, now, cycleId],
      );
    });
  }

  Future<void> setActiveCycle(int cycleId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      "UPDATE budget_cycles SET status = 'closed', updated_at = ? WHERE status = 'active'",
      [now],
    );
    await _db.customStatement(
      "UPDATE budget_cycles SET status = 'active', updated_at = ? WHERE id = ?",
      [now, cycleId],
    );
  }

  Future<void> deleteBudgetCycle(int cycleId) async {
    await _db.transaction(() async {
      await _db.customStatement(
        '''
        DELETE FROM expenses
        WHERE daily_budget_id IN (
          SELECT id FROM daily_budgets WHERE budget_cycle_id = ?
        )
        ''',
        [cycleId],
      );

      await _db.customStatement(
        '''
        DELETE FROM other_money_edit_histories
        WHERE other_money_entry_id IN (
          SELECT id FROM other_money_entries WHERE budget_cycle_id = ?
        )
        ''',
        [cycleId],
      );

      await _db.customStatement(
        'DELETE FROM other_money_entries WHERE budget_cycle_id = ?',
        [cycleId],
      );

      await _db.customStatement(
        'DELETE FROM shopping_todos WHERE budget_cycle_id = ?',
        [cycleId],
      );

      await _db.customStatement(
        'DELETE FROM task_todos WHERE budget_cycle_id = ?',
        [cycleId],
      );

      await _db.customStatement(
        'DELETE FROM adjustment_transactions WHERE budget_cycle_id = ?',
        [cycleId],
      );

      await _db.customStatement(
        'DELETE FROM daily_budgets WHERE budget_cycle_id = ?',
        [cycleId],
      );

      await _db.customStatement('DELETE FROM budget_cycles WHERE id = ?', [
        cycleId,
      ]);
    });
  }

  // Shopping Todos (Unpurchased & Purchased)
  Future<List<ShoppingTodo>> getUnpurchasedShoppingTodos(int cycleId) async {
    final results = await _db
        .customSelect(
          '''
      SELECT * FROM shopping_todos 
      WHERE budget_cycle_id = ? AND is_purchased = 0
      ORDER BY CASE priority 
        WHEN 'high' THEN 1 
        WHEN 'medium' THEN 2 
        WHEN 'low' THEN 3 
        ELSE 4 
      END ASC, created_at DESC
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    return results.map((r) => ShoppingTodo.fromRow(r.data)).toList();
  }

  Future<List<ShoppingTodo>> getPurchasedShoppingTodos(int cycleId) async {
    final results = await _db
        .customSelect(
          '''
      SELECT * FROM shopping_todos 
      WHERE budget_cycle_id = ? AND is_purchased = 1
      ORDER BY purchased_at DESC, created_at DESC
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    return results.map((r) => ShoppingTodo.fromRow(r.data)).toList();
  }

  Future<void> addShoppingTodo(
    int cycleId,
    String title,
    String priority,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customInsert(
      'INSERT INTO shopping_todos (budget_cycle_id, title, priority, is_purchased, created_at) VALUES (?, ?, ?, 0, ?)',
      variables: [
        Variable.withInt(cycleId),
        Variable.withString(title),
        Variable.withString(priority),
        Variable.withInt(now),
      ],
    );
  }

  Future<void> updateShoppingTodo({
    required int id,
    required String title,
    required String priority,
  }) async {
    await _db.customStatement(
      'UPDATE shopping_todos SET title = ?, priority = ? WHERE id = ?',
      [title, priority, id],
    );
  }

  Future<void> markShoppingTodoAsPurchased(int id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE shopping_todos SET is_purchased = 1, purchased_at = ? WHERE id = ?',
      [now, id],
    );
  }

  Future<BudgetCycle?> getNextBudgetCycle(int currentCycleId) async {
    final currentResult = await _db
        .customSelect(
          'SELECT start_date FROM budget_cycles WHERE id = ?',
          variables: [Variable.withInt(currentCycleId)],
        )
        .get();
    if (currentResult.isEmpty) return null;
    final currentStart = currentResult.first.data['start_date'] as int;

    final results = await _db
        .customSelect(
          'SELECT * FROM budget_cycles WHERE start_date > ? ORDER BY start_date ASC LIMIT 1',
          variables: [Variable.withInt(currentStart)],
        )
        .get();

    if (results.isEmpty) return null;
    return BudgetCycle.fromRow(results.first.data);
  }

  Future<void> moveShoppingTodosToNextCycle(
    List<int> todoIds,
    int nextCycleId,
  ) async {
    if (todoIds.isEmpty) return;
    await _db.transaction(() async {
      for (var id in todoIds) {
        await _db.customStatement(
          'UPDATE shopping_todos SET budget_cycle_id = ? WHERE id = ?',
          [nextCycleId, id],
        );
      }
    });
  }

  Future<void> deleteShoppingTodo(int id) async {
    await _db.customStatement('DELETE FROM shopping_todos WHERE id = ?', [id]);
  }

  // Task Todos (Uncompleted & Completed)
  Future<List<TaskTodo>> getUncompletedTaskTodos(int cycleId) async {
    final results = await _db
        .customSelect(
          '''
      SELECT * FROM task_todos 
      WHERE budget_cycle_id = ? AND is_completed = 0
      ORDER BY CASE priority 
        WHEN 'high' THEN 1 
        WHEN 'medium' THEN 2 
        WHEN 'low' THEN 3 
        ELSE 4 
      END ASC, created_at DESC
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    return results.map((r) => TaskTodo.fromRow(r.data)).toList();
  }

  Future<List<TaskTodo>> getCompletedTaskTodos(int cycleId) async {
    final results = await _db
        .customSelect(
          '''
      SELECT * FROM task_todos 
      WHERE budget_cycle_id = ? AND is_completed = 1
      ORDER BY completed_at DESC, created_at DESC
      ''',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    return results.map((r) => TaskTodo.fromRow(r.data)).toList();
  }

  Future<void> addTaskTodo(int cycleId, String title, String priority) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customInsert(
      'INSERT INTO task_todos (budget_cycle_id, title, priority, is_completed, created_at) VALUES (?, ?, ?, 0, ?)',
      variables: [
        Variable.withInt(cycleId),
        Variable.withString(title),
        Variable.withString(priority),
        Variable.withInt(now),
      ],
    );
  }

  Future<void> updateTaskTodo({
    required int id,
    required String title,
    required String priority,
  }) async {
    await _db.customStatement(
      'UPDATE task_todos SET title = ?, priority = ? WHERE id = ?',
      [title, priority, id],
    );
  }

  Future<void> markTaskTodoAsCompleted(int id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE task_todos SET is_completed = 1, completed_at = ? WHERE id = ?',
      [now, id],
    );
  }

  Future<void> moveTaskTodosToNextCycle(
    List<int> todoIds,
    int nextCycleId,
  ) async {
    if (todoIds.isEmpty) return;
    await _db.transaction(() async {
      for (var id in todoIds) {
        await _db.customStatement(
          'UPDATE task_todos SET budget_cycle_id = ? WHERE id = ?',
          [nextCycleId, id],
        );
      }
    });
  }

  Future<void> deleteTaskTodo(int id) async {
    await _db.customStatement('DELETE FROM task_todos WHERE id = ?', [id]);
  }

  // Other Money Entries (filtered by cycleId)
  Future<List<OtherMoneyEntry>> getOtherMoneyEntries(int cycleId) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM other_money_entries WHERE budget_cycle_id = ? ORDER BY created_at DESC',
          variables: [Variable.withInt(cycleId)],
        )
        .get();
    return results.map((r) => OtherMoneyEntry.fromRow(r.data)).toList();
  }

  Future<void> addOtherMoneyEntry({
    required int cycleId,
    required String type,
    required String category,
    required int amount,
    String? note,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customInsert(
      'INSERT INTO other_money_entries (budget_cycle_id, type, category, amount, note, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      variables: [
        Variable.withInt(cycleId),
        Variable.withString(type),
        Variable.withString(category),
        Variable.withInt(amount),
        Variable.withString(note ?? ''),
        Variable.withInt(now),
        Variable.withInt(now),
      ],
    );
  }

  Future<void> editOtherMoneyEntry({
    required int id,
    required String type,
    required String category,
    required int amount,
    String? note,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final oldResult = await _db
        .customSelect(
          'SELECT * FROM other_money_entries WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .get();
    if (oldResult.isEmpty) return;
    final oldEntry = OtherMoneyEntry.fromRow(oldResult.first.data);

    await _db.customInsert(
      '''
      INSERT INTO other_money_edit_histories (other_money_entry_id, changed_at, old_type, new_type, old_category, new_category, old_amount, new_amount, old_note, new_note)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      variables: [
        Variable.withInt(id),
        Variable.withInt(now),
        Variable.withString(oldEntry.type),
        Variable.withString(type),
        Variable.withString(oldEntry.category),
        Variable.withString(category),
        Variable.withInt(oldEntry.amount),
        Variable.withInt(amount),
        Variable.withString(oldEntry.note ?? ''),
        Variable.withString(note ?? ''),
      ],
    );

    await _db.customStatement(
      'UPDATE other_money_entries SET type = ?, category = ?, amount = ?, note = ?, updated_at = ? WHERE id = ?',
      [type, category, amount, note ?? '', now, id],
    );
  }

  Future<void> deleteOtherMoneyEntry(int id) async {
    await _db.customStatement('DELETE FROM other_money_entries WHERE id = ?', [
      id,
    ]);
  }

  Future<List<OtherMoneyEditHistoryItem>> getOtherMoneyHistory(
    int entryId,
  ) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM other_money_edit_histories WHERE other_money_entry_id = ? ORDER BY changed_at DESC',
          variables: [Variable.withInt(entryId)],
        )
        .get();
    return results
        .map((r) => OtherMoneyEditHistoryItem.fromRow(r.data))
        .toList();
  }

  Future<void> deleteAllData() async {
    await _db.customStatement('DELETE FROM expenses');
    await _db.customStatement('DELETE FROM adjustment_transactions');
    await _db.customStatement('DELETE FROM daily_budgets');
    await _db.customStatement('DELETE FROM budget_cycles');
    await _db.customStatement('DELETE FROM shopping_todos');
    await _db.customStatement('DELETE FROM other_money_entries');
    await _db.customStatement('DELETE FROM other_money_edit_histories');
  }
}

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return BudgetRepository(db);
});
