import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/features/notebook/presentation/pages/body_measurement_page.dart';
import 'package:expense_manager/features/notebook/presentation/pages/measurement_analytics_page.dart';

void main() {
  testWidgets('measurement detail actions and guide fit narrow width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
    expect(find.text('Hướng dẫn'), findsOneWidget);
    expect(find.text('Thêm lần đo'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Hướng dẫn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Đặt cân trên mặt phẳng cứng'), findsOneWidget);
  });

  testWidgets('three overview tags fit narrow width', (tester) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: Scaffold(body: MeasurementAnalyticsPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Phiên đo'), findsOneWidget);
    expect(find.text('Đang theo dõi'), findsOneWidget);
    expect(find.text('Đo gần nhất'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('time filter remains available with empty statistics', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(
          home: MetricAnalyticsPage(
            metric: {
              'id': 'metric-height',
              'name': 'Chiều cao',
              'icon': '📏',
              'unit': 'cm',
              'precision': 1,
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Lọc theo:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
