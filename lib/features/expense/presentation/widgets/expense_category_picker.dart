import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/expense_category.dart';

Future<ExpenseCategory?> showExpenseCategoryPicker({
  required BuildContext context,
  required List<ExpenseCategory> categories,
  required String selectedKey,
  double maxHeightFactor = 0.62,
}) {
  final ordered = [
    ...categories.where((category) => category.key != 'custom'),
    ...categories.where((category) => category.key == 'custom'),
  ];
  final rowCount = (ordered.length + 1) ~/ 2;
  final displayOrder = List<ExpenseCategory>.generate(ordered.length, (index) {
    final row = index ~/ 2;
    return ordered[index.isEven ? row : row + rowCount];
  });
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<ExpenseCategory>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      final height = math.min(
        MediaQuery.sizeOf(sheetContext).height * maxHeightFactor,
        90.0 + rowCount * 66.0,
      );
      return SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Danh mục chi tiêu',
                  style: AppTextStyles.titleLarge,
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 8,
                    mainAxisExtent: 58,
                  ),
                  itemCount: displayOrder.length,
                  itemBuilder: (context, index) {
                    final category = displayOrder[index];
                    final isSelected = category.key == selectedKey;
                    return InkWell(
                      onTap: () => Navigator.pop(sheetContext, category),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFEAF4FF)
                              : AppColors.background,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(
                                  color: const Color(0xFF8C63DA),
                                  width: 2,
                                )
                              : null,
                        ),
                        child: Row(
                          children: [
                            ExpenseCategoryAvatar(category: category),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                category.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
