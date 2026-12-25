import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:expense_manager/features/notebook/presentation/widgets/measurement_chart.dart';
import 'package:expense_manager/features/notebook/presentation/widgets/measurement_history.dart';

void main() {
  final rows = [
    for (var i = 5; i >= 0; i--)
      <String, dynamic>{
        'id': 'value-$i',
        'value': 10.0,
        'measured_at': 1700000000000 + i * 86400000,
      },
  ];

  testWidgets('single point chart paints at both detail heights', (
    tester,
  ) async {
    for (final height in [180.0, 220.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: MeasurementChart(
                points: [rows.first],
                precision: 1,
                height: height,
              ),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(MeasurementChart)).height, height);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('unequal axis labels fit a narrow chart and keep selection', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: MeasurementChart(
              points: [
                {'id': 'minimum', 'value': 48.0, 'measured_at': 1700000000000},
                {
                  'id': 'maximum',
                  'value': 1234.0,
                  'measured_at': 1700086400000,
                },
              ],
              precision: 1,
              height: 220,
              onSelected: (id) => selected = id,
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tapAt(
      tester.getTopLeft(find.byType(MeasurementChart)) + const Offset(91, 178),
    );
    expect(selected, 'minimum');
  });

  testWidgets('chart selects records by id even when all values match', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: MeasurementChart(
                points: rows.reversed.toList(),
                precision: 1,
                onSelected: (id) => selected = id,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(
      tester.getTopLeft(find.byType(MeasurementChart)) + const Offset(78, 93),
    );
    expect(selected, 'value-0');
    await tester.tapAt(
      tester.getTopLeft(find.byType(MeasurementChart)) + const Offset(302, 93),
    );
    expect(selected, 'value-5');
  });

  testWidgets('dense chart fits a narrow screen and can select every record', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final denseRows = [
      for (var i = 0; i < 100; i++)
        <String, dynamic>{
          'id': 'dense-$i',
          'value': 10.0 + i / 10,
          'measured_at': 1700000000000 + i * 86400000,
        },
    ];
    String? selected = 'dense-0';
    Widget chart() => MaterialApp(
      home: Scaffold(
        body: MeasurementChart(
          points: denseRows,
          precision: 1,
          selectedId: selected,
          onSelected: (id) => selected = id,
        ),
      ),
    );
    await tester.pumpWidget(chart());
    expect(tester.getSize(find.byType(MeasurementChart)).width, 320);
    expect(find.byType(SingleChildScrollView), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Lần đo sau'));
    expect(selected, 'dense-1');
    selected = 'dense-99';
    await tester.pumpWidget(chart());
    expect(find.text('100/100 · 19.9'), findsOneWidget);
  });

  testWidgets(
    'history expands for selected older record and collapses outside',
    (tester) async {
      String? selected;
      Widget page() => MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              const SizedBox(height: 300),
              MeasurementHistory(
                rows: rows,
                limit: 4,
                title: 'Lịch sử đo',
                selectedId: selected,
                itemBuilder: (_, row) =>
                    ListTile(title: Text(row['id'] as String)),
              ),
              const SizedBox(height: 300),
            ],
          ),
        ),
      );
      await tester.pumpWidget(page());
      expect(find.text('value-0'), findsNothing);
      final more = find.text('<<Xem thêm>>');
      expect(tester.getCenter(more).dx, closeTo(400, 1));
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text('value-0'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('value-0'), findsNothing);
      selected = 'value-0';
      await tester.pumpWidget(page());
      await tester.pumpAndSettle();
      expect(find.text('value-0'), findsOneWidget);
      expect(find.byType(ColoredBox), findsWidgets);
    },
  );
}
