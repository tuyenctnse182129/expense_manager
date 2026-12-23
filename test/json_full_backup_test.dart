import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/core/database/remove_dry_food_v22.dart';
import 'package:expense_manager/core/utils/json_full_backup_service.dart';
import 'package:expense_manager/data/repositories/notebook_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'JSON backup restores recipe and local media with original IDs',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final root = await Directory.systemTemp.createTemp('momoji-json-test');
      addTearDown(() => root.delete(recursive: true));
      await NotebookRepository(db).saveRecipe(
        {'id': 'recipe-json', 'title': 'Súp nấm 🍄'},
        [],
        [],
        [],
        [],
      );
      final file = File('${root.path}/momoji/notebook_media/video.mp4');
      await file.parent.create(recursive: true);
      await file.writeAsBytes([1, 2, 3, 4]);
      await db.customStatement(
        'INSERT INTO media_assets(id,uri,created_at,updated_at,source,media_type,local_path) VALUES(?,?,?,?,?,?,?)',
        [
          'video-json',
          'momoji/notebook_media/video.mp4',
          1,
          1,
          'local',
          'video',
          'momoji/notebook_media/video.mp4',
        ],
      );
      await db.customStatement(
        'INSERT INTO recipe_media(recipe_id,media_id) VALUES(?,?)',
        ['recipe-json', 'video-json'],
      );
      final service = JsonFullBackupService(db, supportDirectory: root);
      final source = await service.create();
      final decoded = jsonDecode(source) as Map<String, dynamic>;
      expect(decoded['format'], 'momoji-full-json');
      expect(decoded['notebook']['recipes'], isNotEmpty);
      expect(
        decoded['files']['momoji/notebook_media/video.mp4']['base64'],
        'AQIDBA==',
      );
      await service.inspect(source);
      await db.customStatement(
        "UPDATE recipes SET title='Changed' WHERE id='recipe-json'",
      );
      await file.delete();
      await service.restore(source);
      expect(
        (await NotebookRepository(db).recipeDetail('recipe-json'))?['title'],
        'Súp nấm 🍄',
      );
      final row = await db
          .customSelect(
            "SELECT local_path FROM media_assets WHERE id='video-json'",
          )
          .getSingle();
      expect(
        await File('${root.path}/${row.read<String>('local_path')}')
            .readAsBytes(),
        [1, 2, 3, 4],
      );
      decoded['files']['momoji/notebook_media/video.mp4']['base64'] = 'AAAA';
      await expectLater(
        service.restore(jsonEncode(decoded)),
        throwsFormatException,
      );
      expect(
        (await NotebookRepository(db).recipeDetail('recipe-json'))?['title'],
        'Súp nấm 🍄',
      );
    },
  );

  test(
    'dry food branch is deleted without deleting recipe ingredient text',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = NotebookRepository(db);
      await repo.saveRecipe(
        {'id': 'dry-recipe', 'title': 'Bánh'},
        [],
        [
          {'id': 'dry-ingredient', 'name': 'Bánh mì', 'quantity': 2.0},
        ],
        [],
        [],
      );
      await db.customStatement(
        'INSERT INTO ingredient_categories(id,parent_id,level,name,icon,created_at,updated_at) VALUES(?,?,?,?,?,?,?)',
        ['legacy-group-dry-food', null, 1, 'Bánh và thực phẩm khô', '🥖', 1, 1],
      );
      await db.customStatement(
        'INSERT INTO ingredient_categories(id,parent_id,level,name,icon,created_at,updated_at) VALUES(?,?,?,?,?,?,?)',
        ['legacy-dry-child', 'legacy-group-dry-food', 2, 'Bánh mì', '🥖', 1, 1],
      );
      await db.customStatement(
        "UPDATE recipe_ingredients SET dm1_id='legacy-group-dry-food',dm2_id='legacy-dry-child' WHERE id='dry-ingredient'",
      );
      await db.transaction(() => removeDryFoodBranchV22(db));
      expect(
        (await db
                .customSelect(
                  "SELECT COUNT(*) AS n FROM ingredient_categories WHERE id LIKE 'legacy%'",
                )
                .getSingle())
            .read<int>('n'),
        0,
      );
      final ingredient =
          (await repo.recipeDetail('dry-recipe'))!['ingredients'] as List;
      expect(ingredient.single['name'], 'Bánh mì');
      expect(ingredient.single['quantity'], 2.0);
    },
  );

  test('failed restore rolls back database and staged book covers', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final root = await Directory.systemTemp.createTemp('momoji-json-rollback');
    addTearDown(() => root.delete(recursive: true));
    final cover = File('${root.path}/original-book.png');
    await cover.writeAsBytes([4, 5, 6]);
    await db.customStatement(
      'INSERT INTO books(id,title,cover_image_path,created_at,updated_at) VALUES(?,?,?,?,?)',
      [1, 'Original', cover.path, 1, 1],
    );
    await NotebookRepository(
      db,
    ).saveRecipe({'id': 'rollback-recipe', 'title': 'Recipe'}, [], [], [], []);
    final service = JsonFullBackupService(db, supportDirectory: root);
    final source = await service.create();
    await db.customStatement("UPDATE books SET title='Current' WHERE id=1");
    await db.customStatement(
      '''CREATE TRIGGER reject_restore_recipe
      BEFORE INSERT ON recipes BEGIN SELECT RAISE(ABORT,'test rollback'); END''',
    );
    await expectLater(service.restore(source), throwsA(isA<Exception>()));
    final book = await db
        .customSelect('SELECT title FROM books WHERE id=1')
        .getSingle();
    expect(book.read<String>('title'), 'Current');
    final staged = Directory('${root.path}/book_covers');
    expect(await staged.exists() ? await staged.list().isEmpty : true, isTrue);
    expect(await cover.exists(), isTrue);
  });
}
