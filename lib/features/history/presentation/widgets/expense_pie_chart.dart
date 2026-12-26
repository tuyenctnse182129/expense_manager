import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/expense_category.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../../data/repositories/expense_category_repository.dart';

class CategoryExpenseItem {
  final ExpenseCategory category;
  final int totalAmount;
  final double percentage;

  CategoryExpenseItem({
    required this.category,
    required this.totalAmount,
    required this.percentage,
  });
}

class ExpensePieChart extends ConsumerStatefulWidget {
  final int cycleId;

  const ExpensePieChart({super.key, required this.cycleId});

  @override
  ConsumerState<ExpensePieChart> createState() => _ExpensePieChartState();
}

class _ExpensePieChartState extends ConsumerState<ExpensePieChart>
    with TickerProviderStateMixin {
  int? _selectedIndex;

  late AnimationController _revealController;
  late Animation<double> _revealAnim;

  late AnimationController _selectController;
  late Animation<double> _selectAnim;

  @override
  void initState() {
    super.initState();
    // Entry fan-out reveal animation - slowed down to 1600ms for a smooth reveal
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _revealAnim = CurvedAnimation(
      parent: _revealController,
      curve: Curves.easeOutCubic,
    );
    _revealController.forward();

    // Tap selection animation
    _selectController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _selectAnim = CurvedAnimation(
      parent: _selectController,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _revealController.dispose();
    _selectController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(expenseCategoriesProvider).valueOrNull ??
        ExpenseCategory.values;
    final expensesAsync = ref.watch(cycleExpensesProvider(widget.cycleId));
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return expensesAsync.when(
      data: (expenses) {
        if (expenses.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.pie_chart_outline,
                    size: 72,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 16),
                  const Text('Chi tiêu', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Chưa có chi tiêu nào trong chu kỳ này.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Calculate total amount per category
        final Map<String, int> categoryTotals = {};
        int grandTotal = 0;

        for (var e in expenses) {
          grandTotal += e.amount;
          categoryTotals[e.categoryKey] =
              (categoryTotals[e.categoryKey] ?? 0) + e.amount;
        }

        if (grandTotal <= 0) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.pie_chart_outline,
                    size: 72,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 16),
                  const Text('Chi tiêu', style: AppTextStyles.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Chưa có chi tiêu nào trong chu kỳ này.',
                    style: AppTextStyles.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Only include categories with amount > 0
        final List<CategoryExpenseItem> categoryItems = [];
        for (var entry in categoryTotals.entries) {
          if (entry.value > 0) {
            final cat = categories.firstWhere(
              (c) => c.key == entry.key,
              orElse: () => ExpenseCategory.values.last,
            );
            final percentage = (entry.value / grandTotal) * 100;
            categoryItems.add(
              CategoryExpenseItem(
                category: cat,
                totalAmount: entry.value,
                percentage: percentage,
              ),
            );
          }
        }

        // Sort descending by total amount
        categoryItems.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Title
              // const Center(
              //   child: Text('Chi tiêu', style: AppTextStyles.titleLarge),
              // ),
              // const SizedBox(height: 12),

              // Pie Chart Card with Compact Canvas Height
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final canvasWidth = constraints.maxWidth;
                        const canvasHeight = 265.0;
                        final center = Offset(
                          canvasWidth / 2,
                          canvasHeight / 2,
                        );

                        return GestureDetector(
                          onTapUp: (details) {
                            final localPos = details.localPosition;
                            final dx = localPos.dx - center.dx;
                            final dy = localPos.dy - center.dy;
                            final dist = sqrt(dx * dx + dy * dy);

                            if (dist >= 15 && dist <= 135) {
                              double angle = atan2(dy, dx);
                              if (angle < -pi / 2) {
                                angle += 2 * pi;
                              }

                              double currentStart = -pi / 2;
                              int? tappedIndex;

                              for (int i = 0; i < categoryItems.length; i++) {
                                final sweep =
                                    (categoryItems[i].percentage / 100) *
                                    2 *
                                    pi;
                                final currentEnd = currentStart + sweep;

                                if (angle >= currentStart &&
                                    angle < currentEnd) {
                                  tappedIndex = i;
                                  break;
                                }
                                currentStart = currentEnd;
                              }

                              setState(() {
                                if (_selectedIndex == tappedIndex) {
                                  _selectedIndex = null;
                                } else {
                                  _selectedIndex = tappedIndex;
                                  _selectController.forward(from: 0.0);
                                }
                              });
                            } else {
                              if (_selectedIndex != null) {
                                setState(() {
                                  _selectedIndex = null;
                                });
                              }
                            }
                          },
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _revealAnim,
                              _selectAnim,
                            ]),
                            builder: (context, child) {
                              return SizedBox(
                                height: canvasHeight,
                                width: double.infinity,
                                child: CustomPaint(
                                  painter: _PieChartPainter(
                                    items: categoryItems,
                                    selectedIndex: _selectedIndex,
                                    revealValue: _revealAnim.value,
                                    selectAnimValue: _selectAnim.value,
                                  ),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Tổng chi tiêu',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${currencyFormat.format(grandTotal)} đ',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Total Summary Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Tổng số tiền chi tiêu',
                      style: AppTextStyles.titleMedium,
                    ),
                    Text(
                      '${currencyFormat.format(grandTotal)} đ',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // List of Categories
              const Text('Danh mục chi tiêu', style: AppTextStyles.titleMedium),
              const SizedBox(height: 8),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: categoryItems.length,
                itemBuilder: (context, index) {
                  final item = categoryItems[index];
                  final pctStr = '${item.percentage.toStringAsFixed(1)}%';
                  final isItemSelected = _selectedIndex == index;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: isItemSelected
                          ? item.category.color.withValues(alpha: 0.15)
                          : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: isItemSelected
                          ? Border.all(color: item.category.color, width: 1.5)
                          : null,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: item.category.color.withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          item.category.emoji,
                          style: const TextStyle(fontSize: 20),
                        ),
                      ),
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              item.category.label,
                              style: AppTextStyles.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${currencyFormat.format(item.totalAmount)} đ',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: item.category.color.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                pctStr,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.chevron_right,
                          color: AppColors.textHint,
                        ),
                        onPressed: () {
                          _showCategoryDetailSheet(
                            context,
                            expenses,
                            item.category,
                            currencyFormat,
                            dateFormat,
                          );
                        },
                      ),
                      onTap: () {
                        setState(() {
                          if (_selectedIndex == index) {
                            _selectedIndex = null;
                          } else {
                            _selectedIndex = index;
                            _selectController.forward(from: 0.0);
                          }
                        });
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
      error: (err, _) => Center(child: Text('Lỗi: $err')),
    );
  }

  void _showCategoryDetailSheet(
    BuildContext context,
    List<Expense> allExpenses,
    ExpenseCategory category,
    NumberFormat currencyFormat,
    DateFormat dateFormat,
  ) {
    final catExpenses = allExpenses
        .where((e) => e.categoryKey == category.key)
        .toList();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: category.color.withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          category.emoji,
                          style: const TextStyle(fontSize: 24),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Chi tiết: ${category.label}',
                        style: AppTextStyles.titleLarge,
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  Expanded(
                    child: catExpenses.isEmpty
                        ? const Center(
                            child: Text(
                              'Không có chi tiêu nào trong danh mục này.',
                              style: AppTextStyles.bodyMedium,
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: catExpenses.length,
                            itemBuilder: (context, index) {
                              final expense = catExpenses[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          expense.note ?? 'Chi tiêu',
                                          style: AppTextStyles.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          dateFormat.format(expense.date),
                                          style: AppTextStyles.bodyMedium,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '- ${currencyFormat.format(expense.amount)} đ',
                                      style: const TextStyle(
                                        color: AppColors.negative,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PieChartPainter extends CustomPainter {
  final List<CategoryExpenseItem> items;
  final int? selectedIndex;
  final double revealValue;
  final double selectAnimValue;

  _PieChartPainter({
    required this.items,
    this.selectedIndex,
    this.revealValue = 1.0,
    this.selectAnimValue = 1.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = min(size.width, size.height) / 2;
    // Optimized radius for compact card display space while keeping chart large
    final pieRadius = baseRadius * 0.78;
    final strokeWidth = pieRadius * 0.42;
    final outerRadius = pieRadius - strokeWidth / 2;

    double startAngle = -pi / 2;
    final totalSweepLimit = 2 * pi * revealValue;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    double currentAccumulated = 0.0;

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final fullSweep = (item.percentage / 100) * 2 * pi;

      if (currentAccumulated >= totalSweepLimit) {
        break;
      }

      double actualSweep = fullSweep;
      if (currentAccumulated + fullSweep > totalSweepLimit) {
        actualSweep = totalSweepLimit - currentAccumulated;
      }

      final midAngle = startAngle + actualSweep / 2;
      final isSelected = selectedIndex == i;

      arcPaint.color = item.category.color;

      // Pop-out offset for selected slice with smooth animation
      Offset sliceCenter = center;
      if (isSelected) {
        final offsetDist = 8.0 * selectAnimValue;
        sliceCenter =
            center + Offset(cos(midAngle), sin(midAngle)) * offsetDist;
        arcPaint.strokeWidth = strokeWidth + 4.0 * selectAnimValue;
      } else {
        arcPaint.strokeWidth = strokeWidth;
      }

      canvas.drawArc(
        Rect.fromCircle(center: sliceCenter, radius: outerRadius),
        startAngle,
        max(0.0, actualSweep - 0.03), // Small gap between slices
        false,
        arcPaint,
      );

      // ONLY draw Leader Line & Label if this slice is the selectedIndex AND reveal animation is mostly complete
      if (isSelected && revealValue >= 0.9) {
        final isRight = cos(midAngle) >= 0;

        final lineStart =
            sliceCenter + Offset(cos(midAngle), sin(midAngle)) * pieRadius;

        // Angle elbow outwards
        final isTop = sin(midAngle) < 0;
        final double dyElbow = (isTop ? -10.0 : 10.0) * selectAnimValue;

        final lineElbow =
            sliceCenter +
            Offset(
              cos(midAngle) * (pieRadius + 18 * selectAnimValue),
              sin(midAngle) * (pieRadius + 18 * selectAnimValue) + dyElbow,
            );

        // Prepare Text Painter to measure label size
        final labelText =
            '${item.category.label} ${item.percentage.toStringAsFixed(1)}%';
        final textSpan = TextSpan(
          text: labelText,
          style: TextStyle(
            color: AppColors.textPrimary.withValues(alpha: selectAnimValue),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        );

        final textPainter = TextPainter(
          text: textSpan,
          textDirection: ui.TextDirection.ltr,
        );
        textPainter.layout();

        const badgePaddingH = 8.0;
        const badgePaddingV = 4.0;
        final badgeWidth = textPainter.width + badgePaddingH * 2;
        final badgeHeight = textPainter.height + badgePaddingV * 2;

        // Clear 12px gap between elbow extension and badge box
        const gap = 12.0;

        final double candidateX = isRight
            ? lineElbow.dx + gap
            : lineElbow.dx - gap - badgeWidth;

        final double maxAllowedX = max(10.0, size.width - badgeWidth - 10.0);
        final double badgeX = candidateX.clamp(10.0, maxAllowedX);
        final double badgeY = (lineElbow.dy - badgeHeight / 2).clamp(
          4.0,
          size.height - badgeHeight - 4.0,
        );

        // Line endpoint stops 4px before badge box boundary
        final double adjustedEndX = isRight
            ? badgeX - 4.0
            : badgeX + badgeWidth + 4.0;
        final double adjustedEndY = badgeY + badgeHeight / 2;
        final adjustedLineEnd = Offset(adjustedEndX, adjustedEndY);

        // Draw leader line path
        final linePaint = Paint()
          ..color = item.category.color.withValues(alpha: selectAnimValue)
          ..strokeWidth = 1.5
          ..style = PaintingStyle.stroke;

        final path = Path()
          ..moveTo(lineStart.dx, lineStart.dy)
          ..lineTo(lineElbow.dx, lineElbow.dy)
          ..lineTo(adjustedLineEnd.dx, adjustedLineEnd.dy);

        canvas.drawPath(path, linePaint);

        // Draw background pill badge behind text
        final badgeRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(badgeX, badgeY, badgeWidth, badgeHeight),
          const Radius.circular(8),
        );
        final badgeBgPaint = Paint()
          ..color = AppColors.surface.withValues(alpha: 0.95 * selectAnimValue)
          ..style = PaintingStyle.fill;
        final badgeBorderPaint = Paint()
          ..color = item.category.color.withValues(alpha: 0.6 * selectAnimValue)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;

        canvas.drawRRect(badgeRect, badgeBgPaint);
        canvas.drawRRect(badgeRect, badgeBorderPaint);

        // Draw label text inside pill badge
        textPainter.paint(
          canvas,
          Offset(badgeX + badgePaddingH, badgeY + badgePaddingV),
        );
      }

      startAngle += actualSweep;
      currentAccumulated += actualSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PieChartPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.revealValue != revealValue ||
        oldDelegate.selectAnimValue != selectAnimValue;
  }
}
