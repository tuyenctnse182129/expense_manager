import 'package:expense_manager/core/utils/expense_category.dart';
import 'package:expense_manager/data/repositories/expense_category_repository.dart';
import 'package:expense_manager/features/expense/presentation/widgets/add_expense_bottom_sheet.dart';
import 'package:expense_manager/features/expense/presentation/widgets/expense_category_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('picker uses two columns and puts Khác last', (tester) async {
    final defaults = ExpenseCategory.values;
    final other = defaults.singleWhere((category) => category.key == 'custom');
    final drink = defaults.singleWhere((category) => category.key == 'drink');
    final snack = defaults.singleWhere((category) => category.key == 'snack');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseCategoriesProvider.overrideWith(
            (ref) async => [other, drink, snack],
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: AddExpenseBottomSheet(
              cycleId: 1,
              initialDate: DateTime(2026),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(drink.label).first);
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
    expect(
      tester.getTopLeft(find.text(other.label)).dx,
      greaterThan(tester.getTopLeft(find.text(snack.label)).dx),
    );
    expect(
      tester.getTopLeft(find.text(snack.label)).dy,
      greaterThan(tester.getTopLeft(find.text(drink.label).last).dy),
    );
    final selectedTile = find.byWidgetPredicate(
      (widget) =>
          widget is Container &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == const Color(0xFFEAF4FF),
    );
    expect(selectedTile, findsOneWidget);
    final selectedDecoration =
        (tester.widget<Container>(selectedTile).decoration as BoxDecoration);
    expect(selectedDecoration.border?.top.color, const Color(0xFF8C63DA));

    await tester.tap(find.text(snack.label));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsNothing);
    expect(find.text(snack.label), findsNWidgets(2));
    await tester.tap(find.text(snack.label).first);
    await tester.pumpAndSettle();
    final highlighted = find.ancestor(
      of: find.text(snack.label).last,
      matching: selectedTile,
    );
    expect(highlighted, findsOneWidget);
    expect(selectedTile, findsOneWidget);
  });

  testWidgets('long category names fit on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final drink = ExpenseCategory.values.first;
    final longCategory = ExpenseCategory(
      key: 'long_name',
      label: 'Danh mục chi tiêu có tên rất dài để kiểm tra',
      emoji: '📚',
      icon: Icons.book,
      color: Colors.blue,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          expenseCategoriesProvider.overrideWith(
            (ref) async => [drink, longCategory],
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: AddExpenseBottomSheet(
              cycleId: 1,
              initialDate: DateTime(2026),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(drink.label).first);
    await tester.pumpAndSettle();
    final label = tester.widget<Text>(find.text(longCategory.label));
    expect(label.maxLines, 2);
    expect(label.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
  });

  testWidgets('picker highlights a saved category when editing', (
    tester,
  ) async {
    final drink = ExpenseCategory.values.firstWhere(
      (item) => item.key == 'drink',
    );
    final snack = ExpenseCategory.values.firstWhere(
      (item) => item.key == 'snack',
    );
    ExpenseCategory? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async => result = await showExpenseCategoryPicker(
                context: context,
                categories: [drink, snack],
                selectedKey: snack.key,
                maxHeightFactor: 0.8,
              ),
              child: const Text('Chọn danh mục'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Chọn danh mục'));
    await tester.pumpAndSettle();
    final highlighted = find.ancestor(
      of: find.text(snack.label),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                const Color(0xFFEAF4FF),
      ),
    );
    expect(highlighted, findsOneWidget);
    await tester.tap(find.text(drink.label));
    await tester.pumpAndSettle();
    expect(result?.key, drink.key);
  });
}
