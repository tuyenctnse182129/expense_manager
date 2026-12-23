import 'package:drift/native.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/features/notebook/presentation/pages/notebook_mini_app_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('new recipe saves a platform video URL on first save', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const RecipeEditorPage(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tên công thức *'),
      'Công thức video',
    );
    await tester.scrollUntilVisible(
      find.text('Thêm URL'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Thêm URL'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'URL http(s)'),
      'https://youtu.be/recipe-video',
    );
    await tester.tap(find.text('Thêm').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Lưu công thức'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Lưu công thức'));
    await tester.pumpAndSettle();
    final rows = await db.customSelect(
      '''SELECT m.media_type,m.remote_url FROM recipe_media rm
      JOIN media_assets m ON m.id=rm.media_id''',
    ).get();
    expect(rows.single.read<String>('media_type'), 'video');
    expect(
      rows.single.read<String>('remote_url'),
      'https://youtu.be/recipe-video',
    );
  });

  testWidgets('unit picker selects a group then saves only the unit ID', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const RecipeEditorPage(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tên công thức *'),
      'Đo đơn vị',
    );
    await tester.scrollUntilVisible(
      find.text('Nguyên liệu 1'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nguyên liệu 1'),
      'Bột',
    );
    await tester.scrollUntilVisible(
      find.text('Chọn đơn vị'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Chọn đơn vị'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đơn vị khối lượng'));
    await tester.pumpAndSettle();
    expect(find.text('Mililit'), findsNothing);
    await tester.tap(find.text('Gam'));
    await tester.pumpAndSettle();
    expect(find.text('Gam'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lưu công thức'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Lưu công thức'));
    await tester.pumpAndSettle();
    final row = await db
        .customSelect('SELECT unit_id FROM recipe_ingredients LIMIT 1')
        .getSingle();
    final unit = await db
        .customSelect(
          'SELECT name FROM measurement_units WHERE id=?',
          variables: [Variable.withString(row.read<String>('unit_id'))],
        )
        .getSingle();
    expect(unit.read<String>('name'), 'Gam');
  });
}
