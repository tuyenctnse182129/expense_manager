import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/expense_category.dart';

class ExpenseCategoryRepository {
  ExpenseCategoryRepository(this.db);
  final AppDatabase db;

  Future<List<ExpenseCategory>> list() async {
    final rows = await db
        .customSelect('SELECT * FROM expense_categories ORDER BY rowid')
        .get();
    return rows.map((row) => ExpenseCategory.fromRow(row.data)).toList();
  }

  Future<void> save({
    String? key,
    required String label,
    required String emoji,
  }) async {
    final name = label.trim();
    final symbol = emoji.trim();
    if (name.isEmpty || symbol.isEmpty) {
      throw ArgumentError('Tên và icon không được để trống');
    }
    if (key == null) {
      final newKey = 'user_${DateTime.now().microsecondsSinceEpoch}';
      await db.customInsert(
        'INSERT INTO expense_categories '
        '(key, label, emoji, icon_code, color_value, is_active) '
        'VALUES (?, ?, ?, ?, ?, 1)',
        variables: [
          Variable.withString(newKey),
          Variable.withString(name),
          Variable.withString(symbol),
          Variable.withInt(0xe8b0),
          Variable.withInt(0xFFB0BEC5),
        ],
      );
    } else {
      await db.customUpdate(
        'UPDATE expense_categories SET label = ?, emoji = ? WHERE key = ?',
        variables: [
          Variable.withString(name),
          Variable.withString(symbol),
          Variable.withString(key),
        ],
      );
    }
  }

  Future<bool> delete(String key) async {
    return db.transaction(() async {
      final active = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM expense_categories WHERE is_active = 1',
          )
          .getSingle();
      if (active.read<int>('n') <= 1) {
        throw StateError('Cần giữ ít nhất một danh mục chi tiêu');
      }
      final row = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM expenses WHERE category_key = ?',
            variables: [Variable.withString(key)],
          )
          .getSingle();
      if (row.read<int>('n') > 0) {
        await db.customUpdate(
          'UPDATE expense_categories SET is_active = 0 WHERE key = ?',
          variables: [Variable.withString(key)],
        );
        return false;
      }
      await db.customStatement('DELETE FROM expense_categories WHERE key = ?', [
        key,
      ]);
      return true;
    });
  }
}

final expenseCategoryRepositoryProvider = Provider<ExpenseCategoryRepository>(
  (ref) => ExpenseCategoryRepository(ref.watch(databaseProvider)),
);

final expenseCategoriesProvider = FutureProvider<List<ExpenseCategory>>(
  (ref) => ref.watch(expenseCategoryRepositoryProvider).list(),
);
