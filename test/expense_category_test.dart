import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/data/repositories/expense_category_repository.dart';
import 'package:expense_manager/core/utils/backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'categories persist edits and preserve referenced expenses on delete',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = ExpenseCategoryRepository(db);

      final defaults = await repo.list();
      expect(defaults.any((item) => item.key == 'drink'), isTrue);

      await repo.save(label: 'Thú cưng', emoji: '🐈');
      final added = (await repo.list()).last;
      expect(added.label, 'Thú cưng');
      await repo.save(key: added.key, label: 'Mèo', emoji: '🐱');
      expect((await repo.list()).last.emoji, '🐱');

      await repo.save(label: 'Tạm', emoji: '🧾');
      final unused = (await repo.list()).last;
      expect(await repo.delete(unused.key), isTrue);
      expect(
        (await repo.list()).any((item) => item.key == unused.key),
        isFalse,
      );

      await db.customStatement('''
      INSERT INTO budget_cycles (id, start_date, end_date, total_budget,
        base_daily_budget, total_spent, remaining_budget, created_at, updated_at)
      VALUES (1, 0, 1, 100, 100, 0, 100, 0, 0)
    ''');
      await db.customStatement('''
      INSERT INTO daily_budgets (id, budget_cycle_id, date, base_budget,
        planned_budget, created_at, updated_at)
      VALUES (1, 1, 0, 100, 100, 0, 0)
    ''');
      await db.customStatement(
        'INSERT INTO expenses (daily_budget_id, date, amount, category_key, created_at, updated_at) VALUES (1, 0, 10, ?, 0, 0)',
        [added.key],
      );

      expect(await repo.delete(added.key), isFalse);
      final hidden = (await repo.list()).singleWhere(
        (item) => item.key == added.key,
      );
      expect(hidden.isActive, isFalse);
      expect(hidden.label, 'Mèo');
      expect(
        await db
            .customSelect('SELECT COUNT(*) AS n FROM expenses')
            .getSingle()
            .then((r) => r.read<int>('n')),
        1,
      );
    },
  );

  test('backup restores categories and old backup restores defaults', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final temp = await Directory.systemTemp.createTemp('momoji-category-test-');
    addTearDown(() => temp.delete(recursive: true));
    final repo = ExpenseCategoryRepository(db);
    await repo.save(key: 'drink', label: 'Nước', emoji: '🥤');
    final backup = await BackupService(
      db,
      documentsDirectory: temp,
    ).exportAllToJson();
    expect(
      BackupService(db, documentsDirectory: temp).validateJsonBackup(backup),
      isTrue,
    );
    await repo.save(key: 'drink', label: 'Đổi', emoji: '🍵');
    expect(
      await BackupService(db, documentsDirectory: temp).restoreFromJson(backup),
      isTrue,
    );
    expect((await repo.list()).first.label, 'Nước');

    final old = jsonDecode(backup) as Map<String, dynamic>;
    old['backupVersion'] = 5;
    (old['data'] as Map<String, dynamic>).remove('expense_categories');
    expect(
      await BackupService(
        db,
        documentsDirectory: temp,
      ).restoreFromJson(jsonEncode(old)),
      isTrue,
    );
    expect((await repo.list()).first.label, isNot('Nước'));
  });
}
