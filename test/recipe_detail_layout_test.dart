import 'package:drift/native.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/data/repositories/notebook_repository.dart';
import 'package:expense_manager/features/notebook/presentation/pages/notebook_mini_app_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'detail shows category, calculated time and video-only empty state',
    (tester) async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = NotebookRepository(db);
      final unit = await db
          .customSelect(
            "SELECT id FROM measurement_units WHERE name='Gam' LIMIT 1",
          )
          .getSingle();
      await repo.saveRecipe(
        {
          'id': 'detail-test',
          'title': 'Súp nấm',
          'category_id': 'v20-dish-3-1',
          'servings': 2.0,
          'description': 'Mô tả còn lại',
        },
        [],
        [
          {
            'id': 'mushroom',
            'name': 'Nấm rơm',
            'quantity': 200.0,
            'unit_id': unit.read<String>('id'),
            'note': 'Nấm mới',
          },
        ],
        [
          {
            'id': 'step-work',
            'title': 'Sơ chế',
            'instruction': 'Rửa nấm',
            'time_type': 'work',
            'time_value': 30.0,
            'time_unit': 'minute',
          },
          {
            'id': 'step-wait',
            'title': 'Chờ',
            'instruction': 'Để nguội',
            'time_type': 'wait',
            'time_value': 50.0,
            'time_unit': 'minute',
          },
        ],
        [],
      );
      await db.customStatement(
        '''INSERT INTO media_assets
      (id,uri,created_at,updated_at,source,media_type,remote_url)
      VALUES(?,?,?,?,?,?,?)''',
        [
          'image-only',
          'https://example.com/photo.png',
          1,
          1,
          'url',
          'image',
          'https://example.com/photo.png',
        ],
      );
      await db.customStatement(
        'INSERT INTO recipe_media(recipe_id,media_id) VALUES(?,?)',
        ['detail-test', 'image-only'],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [databaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            home: Scaffold(
              body: RecipeDetailSheet(
                recipe: {'id': 'detail-test'},
                onEdit: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Tổng thời gian: 1h 20 phút'), findsOneWidget);
      expect(find.text('Thời gian thao tác 30 phút'), findsOneWidget);
      expect(find.text('Thời gian chờ 50 phút'), findsOneWidget);
      expect(
        find.textContaining('Nấm rơm - 200 Gam - Nấm mới'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Video công thức'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Video công thức'), findsOneWidget);
      expect(find.text('Chưa có video công thức.'), findsOneWidget);
      expect(find.textContaining('Ghi chú:'), findsNothing);
      final title = tester.widget<Text>(find.text('Súp nấm').first);
      expect(title.style?.fontWeight, FontWeight.bold);
      expect(title.style?.color, const Color(0xFFFC8F8A));
    },
  );
}
