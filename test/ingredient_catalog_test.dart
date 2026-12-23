import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/core/database/ingredient_catalog.dart';

void main() {
  test(
    'catalog seeds all levels once and keeps parent relationships',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      Future<int> count(int level) async =>
          (await db
                  .customSelect(
                    'SELECT COUNT(*) AS n FROM ingredient_categories WHERE level=?',
                    variables: [Variable.withInt(level)],
                  )
                  .getSingle())
              .read<int>('n');
      expect(await count(1), 13);
      expect(await count(2), greaterThan(50));
      expect(await count(3), greaterThan(200));
      final last = await db
          .customSelect(
            "SELECT name FROM ingredient_categories WHERE id='catalog-12-3-4'",
          )
          .getSingle();
      expect(last.read<String>('name'), 'Giò thủ');
      final others = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM ingredient_categories WHERE name='Khác' AND level=3",
          )
          .getSingle();
      expect(others.read<int>('n'), greaterThan(50));
      final before = await count(3);
      await seedIngredientCatalog(db);
      expect(await count(3), before);
      final invalid = await db.customSelect('''
      SELECT c.id FROM ingredient_categories c
      LEFT JOIN ingredient_categories p ON p.id=c.parent_id
      WHERE (c.level=1 AND c.parent_id IS NOT NULL)
         OR (c.level>1 AND (p.id IS NULL OR p.level!=c.level-1))
    ''').get();
      expect(invalid, isEmpty);
    },
  );
}
