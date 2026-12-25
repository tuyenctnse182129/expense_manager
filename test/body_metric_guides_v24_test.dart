import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/core/database/body_metric_guides_v24.dart';
import 'package:expense_manager/data/repositories/body_measurement_repository.dart';
import 'package:expense_manager/features/notebook/presentation/pages/body_measurement_page.dart';

void main() {
  test('seed is complete, stable by metric id, and preserves edits', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final repo = BodyMeasurementRepository(db);
    await db.customSelect('SELECT 1').get();
    expect(defaultBodyMetricGuides.length, 13);
    for (final entry in defaultBodyMetricGuides) {
      final guide = await repo.guide(entry.$1);
      expect(guide?['steps'], entry.$2, reason: entry.$1);
      expect(guide?['tips'], entry.$3, reason: entry.$1);
    }
    expect(await repo.guide('metric-height'), isNull);
    await repo.updateGuideText(
      metricId: 'metric-weight',
      steps: 'Đã sửa',
      tips: 'Lưu ý mới',
    );
    await seedBodyMetricGuides(db);
    expect((await repo.guide('metric-weight'))?['steps'], 'Đã sửa');
    expect((await repo.guide('metric-weight'))?['tips'], 'Lưu ý mới');
    final count = await db
        .customSelect('SELECT COUNT(*) AS n FROM body_metric_guides')
        .getSingle();
    expect(count.read<int>('n'), 13);
  });

  test(
    'migration keeps the newest legacy guide and enforces one per metric',
    () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      await db.customStatement('DROP INDEX idx_body_metric_guides_metric');
      await db.customStatement(
        'INSERT INTO body_metric_guides(id,metric_id,title,content,steps,tips,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?)',
        [
          'legacy-weight',
          'metric-weight',
          'Cân nặng',
          '',
          'Bản mới',
          'Lưu ý mới',
          1,
          9999999999999,
        ],
      );
      await upgradeBodyMetricGuidesV24(db);
      final guide = await BodyMeasurementRepository(db).guide('metric-weight');
      expect(guide?['id'], 'legacy-weight');
      expect(guide?['steps'], 'Bản mới');
      final rows = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM body_metric_guides WHERE metric_id='metric-weight'",
          )
          .getSingle();
      expect(rows.read<int>('n'), 1);
    },
  );

  testWidgets('guide button is hidden without a guide', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: MetricDetailPage(metricId: 'metric-height'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hướng dẫn'), findsNothing);
    expect(find.text('Thêm lần đo'), findsOneWidget);
  });

  testWidgets('guide dialog cancels and saves text', (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: MetricDetailPage(metricId: 'metric-weight'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hướng dẫn'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉnh sửa hướng dẫn'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Cách đo tạm');
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(find.text('Cách đo tạm'), findsNothing);
    await tester.tap(find.byTooltip('Chỉnh sửa hướng dẫn'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Cách đo mới');
    await tester.enterText(find.byType(TextField).at(1), 'Lưu ý mới');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(
      (await BodyMeasurementRepository(db).guide('metric-weight'))?['steps'],
      'Cách đo mới',
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && w.data == 'Cách đo mới',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hướng dẫn'));
    await tester.pumpAndSettle();
    expect(find.text('Cách đo mới'), findsOneWidget);
    expect(
      (await BodyMeasurementRepository(db).guide('metric-weight'))?['tips'],
      'Lưu ý mới',
    );
  });
}
