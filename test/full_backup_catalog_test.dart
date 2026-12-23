import 'dart:io';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/core/database/recipe_catalog_v20.dart';
import 'package:expense_manager/core/database/legacy_catalog_cleanup_v21.dart';
import 'package:expense_manager/core/utils/full_backup_service.dart';
import 'package:expense_manager/core/utils/backup_service.dart';
import 'package:expense_manager/data/repositories/notebook_repository.dart';
import 'package:expense_manager/data/repositories/notebook_backup_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:expense_manager/features/notebook/presentation/pages/notebook_mini_app_page.dart';

void main() {
  test(
    'custom legacy ingredient under old group survives catalog cleanup',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement('''INSERT INTO ingredient_groups
        (id,name,icon,is_active,created_at,updated_at,sort_order)
        VALUES('meat','Thịt','🥩',1,1,1,0)''');
      await db.customStatement(
        '''INSERT INTO ingredients
      (id,group_id,name,icon,is_active,created_at,updated_at,sort_order)
      VALUES(?,?,?,?,1,?,?,0)''',
        ['custom-old', 'meat', 'Nguyên liệu riêng', '🥩', 1, 1],
      );
      await upgradeRecipeCatalogV20(db);
      await cleanupLegacyCatalogV21(db);
      final group = await db
          .customSelect(
            "SELECT is_active FROM ingredient_categories WHERE id='legacy-group-meat'",
          )
          .getSingle();
      expect(group.read<int>('is_active'), 1);
      final child = await NotebookRepository(db)
          .ingredientCategories('legacy-group-meat');
      expect(
        child.any((row) => row['id'] == 'legacy-ingredient-custom-old'),
        isTrue,
      );
    },
  );

  testWidgets('selecting All actually clears the group menu filter', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = NotebookRepository(db);
    await repo.saveRecipe(
      {'id': 'ui-a', 'title': 'Canh thử', 'category_id': 'v20-dish-0-0'},
      [],
      [],
      [],
      [],
    );
    await repo.saveRecipe(
      {'id': 'ui-b', 'title': 'Bánh thử', 'category_id': 'v20-dish-5-0'},
      [],
      [],
      [],
      [],
    );
    await repo.setRecipeFlag('ui-a', 'is_favorite', true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: RecipeListPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nhóm món'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is PopupMenuItem<String> && w.value == 'v20-dish-0',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bánh thử'), findsNothing);
    await tester.tap(find.byTooltip('Nhóm món'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tất cả').last);
    await tester.pumpAndSettle();
    expect(find.text('Bánh thử'), findsOneWidget);
    await tester.tap(find.text('Yêu thích'));
    await tester.pumpAndSettle();
    expect(find.text('Canh thử'), findsOneWidget);
    expect(find.text('Bánh thử'), findsNothing);
  });

  test('backup covers every application SQLite table', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final exported =
        jsonDecode(await BackupService(db).exportAllToJson()) as Map;
    final main = (exported['data'] as Map).keys.toSet();
    final covered = {...main, ...NotebookBackupService.tables};
    final tables = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    expect(
      tables.map((row) => row.read<String>('name')).toSet().difference(covered),
      isEmpty,
    );
  });

  test('legacy ingredient links migrate into the shared hierarchy', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement('''INSERT INTO ingredients
      (id,name,icon,is_active,created_at,updated_at,sort_order)
      VALUES('ing-pork','Thịt heo','🥩',1,1,1,0)''');
    final repo = NotebookRepository(db);
    await repo.saveRecipe(
      {'id': 'legacy-recipe', 'title': 'Món cũ'},
      [],
      [
        {'id': 'legacy-line', 'ingredient_id': 'ing-pork', 'name': 'Thịt heo'},
      ],
      [],
      [],
    );
    await upgradeRecipeCatalogV20(db);
    await cleanupLegacyCatalogV21(db);
    final detail = await repo.recipeDetail('legacy-recipe');
    final line =
        (detail!['ingredients'] as List).single as Map<String, dynamic>;
    expect(line['dm2_id'], 'legacy-ingredient-ing-pork');
    expect(line['dm1_id'], 'legacy-ungrouped');
    expect(line['dm2_icon'], isNotEmpty);
    expect(
      (await db
              .customSelect(
                "SELECT is_active FROM ingredient_categories WHERE id='legacy-ingredient-ing-pork'",
              )
              .getSingle())
          .read<int>('is_active'),
      0,
    );
  });

  test('obsolete categories are deleted or hidden without breaking recipes', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customStatement('''INSERT INTO recipe_categories
      (id,name,icon,is_active,created_at,updated_at,sort_order)
      VALUES('cake-cold','Bánh lạnh','🧊',1,1,1,0),
            ('cake-mousse','Bánh mousse','🍮',1,1,1,0),
            ('cat-asian','Món Á đã sửa','🍣',1,1,2,0)''');
    final repo = NotebookRepository(db);
    await repo.saveRecipe(
      {'id': 'unmapped', 'title': 'Món cũ', 'category_id': 'cake-cold'},
      [],
      [],
      [],
      [],
    );
    await cleanupLegacyCatalogV21(db);
    expect((await repo.recipeDetail('unmapped'))?['category_id'], 'cake-cold');
    expect(
      (await db
              .customSelect(
                "SELECT is_active FROM recipe_categories WHERE id='cake-cold'",
              )
              .getSingle())
          .read<int>('is_active'),
      0,
    );
    expect(
      (await db
              .customSelect(
                "SELECT count(*) AS n FROM recipe_categories WHERE id='cake-mousse'",
              )
              .getSingle())
          .read<int>('n'),
      0,
    );
    expect(
      (await db
              .customSelect(
                "SELECT is_active FROM recipe_categories WHERE id='cat-asian'",
              )
              .getSingle())
          .read<int>('is_active'),
      1,
    );
  });

  test(
    'legacy budget backup preserves event records absent from file',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customStatement(
        '''INSERT INTO events
      (name,category_key,start_date,budget_type,created_at,updated_at)
      VALUES(?,?,?,?,?,?)''',
        ['Sự kiện cũ', 'other', 1, 'fixed', 1, 1],
      );
      final old = jsonEncode({
        'backupVersion': 1,
        'data': {'budget_cycles': [], 'daily_budgets': [], 'expenses': []},
      });
      expect(await BackupService(db).restoreFromJson(old), isTrue);
      expect(
        (await db.customSelect('SELECT count(*) AS n FROM events').getSingle())
            .read<int>('n'),
        1,
      );
    },
  );

  test(
    'management hierarchy uses the same IDs and parent validation as recipes',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = NotebookRepository(db);
      await repo.saveIngredientCategory(
        id: 'custom-root',
        name: 'Nhóm thử',
        icon: '🥕',
      );
      await repo.saveIngredientCategory(
        id: 'custom-child',
        name: 'Loại thử',
        icon: '🥬',
        parentId: 'custom-root',
      );
      await repo.saveIngredientCategory(
        id: 'custom-leaf',
        name: 'Phần thử',
        icon: '•',
        parentId: 'custom-child',
      );
      expect(
        (await repo.ingredientCategories('custom-root')).single['id'],
        'custom-child',
      );
      expect(
        (await repo.ingredientCategories('custom-child')).single['id'],
        'custom-leaf',
      );
      await expectLater(
        repo.saveIngredientCategory(
          id: 'bad',
          name: 'Sai',
          icon: '•',
          parentId: 'missing',
        ),
        throwsFormatException,
      );
      await repo.saveIngredientCategory(
        id: 'custom-child',
        name: 'Tên mới',
        icon: '🐟',
        parentId: 'custom-root',
      );
      expect(
        (await repo.ingredientCategories('custom-root')).single['icon'],
        '🐟',
      );
    },
  );

  test('group filter can clear while favorite remains active', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = NotebookRepository(db);
    for (final recipe in [
      {'id': 'a', 'title': 'Canh', 'category_id': 'v20-dish-0-0'},
      {'id': 'b', 'title': 'Bánh', 'category_id': 'v20-dish-5-0'},
    ]) {
      await repo.saveRecipe(recipe, [], [], [], []);
      await repo.setRecipeFlag(recipe['id']!, 'is_favorite', true);
    }
    expect(
      (await repo.searchRecipes(
        parentCategoryId: 'v20-dish-0',
        favorite: true,
      )).length,
      1,
    );
    expect(
      (await repo.searchRecipes(parentCategoryId: null, favorite: true)).length,
      2,
    );
  });

  test(
    'catalog migration maps old recipe IDs and does not duplicate defaults',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = NotebookRepository(db);
      await db.customStatement('''INSERT INTO recipe_categories
        (id,name,icon,is_active,created_at,updated_at,sort_order)
        VALUES('meal-soup','Món canh','🍜',1,1,1,0),
              ('drink-milk','Trà sữa tự sửa','🧋',1,1,2,0)''');
      await repo.saveRecipe(
        {'id': 'r1', 'title': 'Canh', 'category_id': 'meal-soup'},
        [],
        [],
        [],
        [],
      );
      await repo.saveRecipe(
        {'id': 'r2', 'title': 'Trà', 'category_id': 'drink-milk'},
        [],
        [],
        [],
        [],
      );
      await upgradeRecipeCatalogV20(db);
      final detail = await repo.recipeDetail('r1');
      expect(detail?['category_id'], 'v20-dish-0-0');
      expect((await repo.recipeDetail('r2'))?['category_id'], 'drink-milk');
      final before = await db
          .customSelect('SELECT count(*) AS n FROM recipe_categories')
          .getSingle();
      await upgradeRecipeCatalogV20(db);
      final after = await db
          .customSelect('SELECT count(*) AS n FROM recipe_categories')
          .getSingle();
      expect(after.read<int>('n'), before.read<int>('n'));
      expect((await repo.categories()).length, greaterThanOrEqualTo(10));
    },
  );

  test(
    'full archive contains both data portions and rejects corruption',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final root = await Directory.systemTemp.createTemp('momoji-full-test');
      addTearDown(() => root.delete(recursive: true));
      final cover = File('${root.path}/book-cover.png');
      await cover.writeAsBytes([1, 2, 3, 4]);
      await db.customStatement(
        'INSERT INTO books(title,cover_image_path,created_at,updated_at) VALUES(?,?,?,?)',
        ['Sách thử', cover.path, 1, 1],
      );
      await db.customStatement(
        '''INSERT INTO budget_cycles
        (start_date,end_date,total_budget,base_daily_budget,total_spent,
         remaining_budget,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?)''',
        [1, 2, 100, 50, 0, 100, 1, 1],
      );
      await db.customStatement(
        '''INSERT INTO events
        (name,category_key,start_date,budget_type,created_at,updated_at)
        VALUES(?,?,?,?,?,?)''',
        ['Sự kiện thử', 'other', 1, 'fixed', 1, 1],
      );
      await NotebookRepository(
        db,
      ).saveRecipe({'id': 'backup-recipe', 'title': 'Món thử'}, [], [], [], []);
      final media = File('${root.path}/momoji/notebook_media/photo.png');
      await media.parent.create(recursive: true);
      await media.writeAsBytes([7, 8, 9]);
      await db.customStatement(
        '''INSERT INTO media_assets
      (id,uri,created_at,updated_at,source,media_type,local_path)
      VALUES(?,?,?,?,?,?,?)''',
        [
          'media-1',
          'momoji/notebook_media/photo.png',
          1,
          1,
          'local',
          'image',
          'momoji/notebook_media/photo.png',
        ],
      );
      await db.customStatement(
        'INSERT INTO recipe_media(recipe_id,media_id) VALUES(?,?)',
        ['backup-recipe', 'media-1'],
      );
      final service = FullBackupService(db, supportDirectory: root);
      final bytes = await service.create();
      final checked = await service.inspect(bytes);
      expect(checked.main, contains('budget_cycles'));
      expect(checked.notebook, isNotEmpty);
      await db.customStatement('DELETE FROM books');
      await db.customStatement('DELETE FROM events');
      await db.customStatement('DELETE FROM budget_cycles');
      await db.customStatement('DELETE FROM recipes');
      await cover.delete();
      await media.delete();
      await service.restore(bytes);
      expect(
        (await db.customSelect('SELECT count(*) AS n FROM books').getSingle())
            .read<int>('n'),
        1,
      );
      expect(
        (await db.customSelect('SELECT count(*) AS n FROM events').getSingle())
            .read<int>('n'),
        1,
      );
      expect(
        (await db
                .customSelect('SELECT count(*) AS n FROM budget_cycles')
                .getSingle())
            .read<int>('n'),
        1,
      );
      final restoredBook = await db
          .customSelect('SELECT cover_image_path FROM books LIMIT 1')
          .getSingle();
      expect(
        await File(restoredBook.read<String>('cover_image_path')).exists(),
        isTrue,
      );
      expect(
        await NotebookRepository(db).recipeDetail('backup-recipe'),
        isNotNull,
      );
      final restored = await db
          .customSelect(
            "SELECT local_path FROM media_assets WHERE id='media-1'",
          )
          .getSingle();
      expect(
        await File('${root.path}/${restored.read<String>('local_path')}')
            .exists(),
        isTrue,
      );
      bytes[bytes.length ~/ 2] ^= 1;
      await expectLater(
        service.inspect(bytes),
        throwsA(isA<FormatException>()),
      );
    },
  );
}
