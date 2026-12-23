import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/data/repositories/notebook_repository.dart';
import 'package:expense_manager/data/repositories/recipe_media_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'edit and duplicate preserve decimal ingredients and media links',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = NotebookRepository(db);
      final recipe = <String, dynamic>{
        'id': 'recipe-test',
        'title': 'Món thử',
        'servings': 2.0,
      };
      final groups = <Map<String, dynamic>>[
        {'id': 'group-test', 'name': 'Nguyên liệu'},
      ];
      final ingredients = <Map<String, dynamic>>[
        {
          'id': 'ingredient-test',
          'group_id': 'group-test',
          'name': 'Ba rọi',
          'quantity': 1.25,
          'dm1_id': 'catalog-0',
          'dm2_id': 'catalog-0-1',
          'dm3_id': 'catalog-0-1-0',
        },
      ];
      await repo.saveRecipe(recipe, groups, ingredients, [], []);
      ingredients.first['quantity'] = 2.75;
      await repo.saveRecipe(recipe, groups, ingredients, [], []);
      final edited = await repo.recipeDetail('recipe-test');
      expect((edited!['ingredients'] as List).single['quantity'], 2.75);
      expect((edited['ingredients'] as List).single['dm3_id'], 'catalog-0-1-0');
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
        'INSERT INTO media_assets(id,uri,created_at,updated_at,source,media_type) VALUES(?,?,?,?,?,?)',
        [
          'media-test',
          'https://example.com/video.mp4',
          now,
          now,
          'url',
          'video',
        ],
      );
      await db.customStatement(
        'INSERT INTO recipe_media(recipe_id,media_id,sort_order,created_at) VALUES(?,?,0,?)',
        ['recipe-test', 'media-test', now],
      );
      await repo.duplicateRecipe('recipe-test', 'recipe-copy');
      final copy = await repo.recipeDetail('recipe-copy');
      expect((copy!['ingredients'] as List).single['quantity'], 2.75);
      expect((copy['ingredients'] as List).single['dm3_id'], 'catalog-0-1-0');
      await repo.deleteRecipe('recipe-test');
      expect(
        (await db
                .customSelect(
                  'SELECT * FROM recipe_media WHERE recipe_id=?',
                  variables: [Variable.withString('recipe-copy')],
                )
                .get())
            .length,
        1,
      );
      await repo.deleteRecipe('recipe-copy');
      expect(
        (await db
            .customSelect(
              'SELECT * FROM media_assets WHERE id=?',
              variables: [Variable.withString('media-test')],
            )
            .get()),
        isEmpty,
      );
    },
  );
  test('cover crop writes a managed 4:3 PNG', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final root = await Directory.systemTemp.createTemp('recipe-cover-test');
    addTearDown(() async {
      await db.close();
      await root.delete(recursive: true);
    });
    final folder = Directory('${root.path}/momoji/notebook_media');
    await folder.create(recursive: true);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xFF8C63DA), ui.BlendMode.src);
    final source = await recorder.endRecording().toImage(200, 100);
    final bytes = await source.toByteData(format: ui.ImageByteFormat.png);
    source.dispose();
    final file = File('${folder.path}/original.png');
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'INSERT INTO media_assets(id,uri,created_at,updated_at,source,media_type,local_path) VALUES(?,?,?,?,?,?,?)',
      [
        'crop-test',
        'momoji/notebook_media/original.png',
        now,
        now,
        'local',
        'image',
        'momoji/notebook_media/original.png',
      ],
    );
    final repo = RecipeMediaRepository(db, supportDirectory: root);
    final result = await repo.cropCover(
      const PickedMedia(
        id: 'crop-test',
        mediaType: 'image',
        name: 'original.png',
        source: 'local',
        localPath: 'momoji/notebook_media/original.png',
      ),
      horizontal: 1,
      vertical: 0,
    );
    final cropped = await repo.localFile(result);
    expect(cropped, isNotNull);
    expect(await file.exists(), isFalse);
    final codec = await ui.instantiateImageCodec(await cropped!.readAsBytes());
    final frame = await codec.getNextFrame();
    expect(frame.image.width, 1200);
    expect(frame.image.height, 900);
    frame.image.dispose();
    codec.dispose();
  });
  test(
    'local media survives deleting the original until the copy is removed',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final root = await Directory.systemTemp.createTemp(
        'recipe-copy-media-test',
      );
      addTearDown(() async {
        await db.close();
        await root.delete(recursive: true);
      });
      final file = File('${root.path}/momoji/notebook_media/clip.mp4');
      await file.parent.create(recursive: true);
      await file.writeAsBytes([1, 2, 3]);
      final media = RecipeMediaRepository(db, supportDirectory: root);
      final repo = NotebookRepository(db, mediaRepository: media);
      await repo.saveRecipe(
        {'id': 'original', 'title': 'Món gốc'},
        [],
        [],
        [],
        [],
      );
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
        'INSERT INTO media_assets(id,uri,created_at,updated_at,source,media_type,local_path) VALUES(?,?,?,?,?,?,?)',
        [
          'clip',
          'momoji/notebook_media/clip.mp4',
          now,
          now,
          'local',
          'video',
          'momoji/notebook_media/clip.mp4',
        ],
      );
      await media.attachToRecipe('original', 'clip');
      await repo.duplicateRecipe('original', 'copy');
      await repo.deleteRecipe('original');
      expect(await file.exists(), isTrue);
      await repo.deleteRecipe('copy');
      expect(await file.exists(), isFalse);
    },
  );
  test('source links require HTTP and support ordinary pages', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final media = RecipeMediaRepository(db);
    final page = await media.addUrl(
      url: 'https://example.com/recipe',
      mediaType: 'link',
    );
    expect(page.remoteUrl, 'https://example.com/recipe');
    await expectLater(
      media.addUrl(url: 'javascript:alert(1)', mediaType: 'link'),
      throwsFormatException,
    );
    await media.discardPicked(page.id);
  });
  test(
    'shared local path remains until its final media record is removed',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final root = await Directory.systemTemp.createTemp(
        'momoji-shared-video-',
      );
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/momoji/notebook_media/shared.mp4');
      await file.parent.create(recursive: true);
      await file.writeAsBytes([0, 1, 2]);
      final media = RecipeMediaRepository(db, supportDirectory: root);
      final repo = NotebookRepository(db, mediaRepository: media);
      for (final id in ['first', 'second']) {
        await repo.saveRecipe({'id': id, 'title': id}, [], [], [], []);
        await db.customStatement(
          'INSERT INTO media_assets(id,uri,created_at,updated_at,source,media_type,local_path) VALUES(?,?,?,?,?,?,?)',
          [
            'media-$id',
            'momoji/notebook_media/shared.mp4',
            1,
            1,
            'local',
            'video',
            'momoji/notebook_media/shared.mp4',
          ],
        );
        await media.attachToRecipe(id, 'media-$id');
      }
      await media.removeFromRecipe('first', 'media-first');
      expect(await file.exists(), isTrue);
      await media.removeFromRecipe('second', 'media-second');
      expect(await file.exists(), isFalse);
    },
  );
}
