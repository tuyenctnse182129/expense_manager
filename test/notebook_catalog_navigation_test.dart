import 'package:drift/native.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/data/repositories/notebook_repository.dart';
import 'package:expense_manager/data/repositories/recipe_media_repository.dart';
import 'package:expense_manager/features/notebook/presentation/pages/notebook_catalog_management_page.dart';
import 'package:expense_manager/features/notebook/presentation/widgets/recipe_media_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'ingredient management opens children by parent ID and goes back',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: NotebookCatalogManagementPage(
                  table: 'ingredient_categories',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thịt').first);
      await tester.pumpAndSettle();
      expect(find.text('Heo'), findsOneWidget);
      expect(find.text('Cá nước ngọt'), findsNothing);
      await tester.tap(find.text('Heo'));
      await tester.pumpAndSettle();
      expect(find.text('Ba rọi'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back).first);
      await tester.pumpAndSettle();
      expect(find.text('Heo'), findsOneWidget);
    },
  );

  test('legacy video links are recognized without including cover images', () {
    const video = PickedMedia(
      id: 'video',
      mediaType: 'link',
      name: 'YouTube',
      source: 'url',
      remoteUrl: 'https://youtu.be/abc',
    );
    const cover = PickedMedia(
      id: 'cover',
      mediaType: 'image',
      name: 'Cover',
      source: 'url',
      remoteUrl: 'https://example.com/cover.png',
    );
    expect(video.isRecipeVideo, isTrue);
    expect(video.isDirectVideoUrl, isFalse);
    expect(cover.isRecipeVideo, isFalse);
  });

  testWidgets('recipe and unit groups open only their own children', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    Future<void> show(String table) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: NotebookCatalogManagementPage(
                  key: ValueKey(table),
                  table: table,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show('recipe_categories');
    await tester.tap(find.text('Món súp').first);
    await tester.pumpAndSettle();
    expect(find.text('Súp nấm'), findsOneWidget);
    expect(find.text('Phở'), findsNothing);

    await show('measurement_unit_groups');
    await tester.tap(find.text('Đơn vị khối lượng').first);
    await tester.pumpAndSettle();
    expect(find.text('Gam'), findsOneWidget);
    expect(find.text('Mililit'), findsNothing);

    final repo = NotebookRepository(db);
    final units = await repo.unitsForPicker(null);
    expect(
      units.where((u) => u['name'] == 'Gam').single['group_name'],
      'Đơn vị khối lượng',
    );
    final unitId =
        units.where((u) => u['name'] == 'Gam').single['id'] as String;
    await repo.saveUnitGroup('weight', 'Khối lượng đã đổi tên', 1);
    expect(
      (await repo.unitsForPicker(null))
          .where((u) => u['id'] == unitId)
          .single['group_name'],
      'Khối lượng đã đổi tên',
    );
    await repo.archive('measurement_units', unitId);
    expect(
      (await repo.unitsForPicker(null)).any((u) => u['id'] == unitId),
      isFalse,
    );
    expect(
      (await repo.unitsForPicker(unitId)).any((u) => u['id'] == unitId),
      isTrue,
    );
  });

  testWidgets('video area displays saved URL without its cover', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final recipes = NotebookRepository(db);
    final media = RecipeMediaRepository(db);
    await recipes.saveRecipe(
      {'id': 'video-recipe', 'title': 'Video'},
      [],
      [],
      [],
      [],
    );
    final link = await media.addUrl(
      url: 'https://youtu.be/abc',
      mediaType: 'link',
    );
    final cover = await media.addUrl(
      url: 'https://example.com/cover.png',
      mediaType: 'image',
    );
    await media.attachToRecipe('video-recipe', link.id);
    await media.attachToRecipe('video-recipe', cover.id, cover: true);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: Scaffold(
            body: RecipeMediaGallery(
              recipeId: 'video-recipe',
              videoOnly: true,
              readOnly: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Video công thức'), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline), findsOneWidget);
    expect(find.text('Chưa có video công thức.'), findsNothing);
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: Scaffold(
            body: RecipeMediaGallery(recipeId: 'video-recipe', videoOnly: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thêm ảnh'), findsNothing);
    expect(find.text('Thêm video'), findsOneWidget);
  });
}
