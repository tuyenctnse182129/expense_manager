import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/expense_category_repository.dart';

import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../core/utils/expense_category.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../budget/presentation/pages/create_budget_cycle_page.dart';
import '../../../budget/presentation/widgets/close_day_dialog.dart';
import '../../../expense/presentation/widgets/add_expense_bottom_sheet.dart';
import '../../../../data/repositories/budget_repository.dart';

List<Expense> recentHomeExpenses(Iterable<Expense> expenses) {
  final sorted = [...expenses]
    ..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      final byCreated = b.createdAt.compareTo(a.createdAt);
      return byCreated != 0 ? byCreated : b.id.compareTo(a.id);
    });
  return sorted.take(5).toList();
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(expenseCategoriesProvider).valueOrNull ??
        ExpenseCategory.values;
    final activeCycleAsync = ref.watch(currentOrSelectedBudgetCycleProvider);
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Tổng quan ngân sách')),
      body: activeCycleAsync.when(
        data: (cycle) {
          if (cycle == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 80,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Chưa có chu kỳ ngân sách nào',
                      style: AppTextStyles.titleLarge,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Hãy tạo chu kỳ ngân sách đầu tiên để bắt đầu quản lý chi tiêu hiệu quả.',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CreateBudgetCyclePage(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Tạo chu kỳ ngân sách'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final dailyBudgetsAsync = ref.watch(dailyBudgetsProvider(cycle.id));
          final expensesAsync = ref.watch(cycleExpensesProvider(cycle.id));

          final formattedTotal =
              '${currencyFormat.format(cycle.totalBudget)} đ';
          final formattedRemaining =
              '${currencyFormat.format(cycle.remainingBudget)} đ';
          final formattedSpent = '${currencyFormat.format(cycle.totalSpent)} đ';

          final now = DateTime.now();
          final todayNormalized = DateTime(now.year, now.month, now.day);
          final totalDays =
              cycle.endDate.difference(cycle.startDate).inDays + 1;
          final daysRemaining = cycle.endDate
              .difference(todayNormalized)
              .inDays
              .clamp(0, totalDays);
          final progress = (cycle.totalSpent / cycle.totalBudget).clamp(
            0.0,
            1.0,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Card: Remaining Budget & Progress with Edit Total Budget action
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24.0),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Ngân sách còn lại',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Còn $daysRemaining ngày',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.white70,
                                  size: 18,
                                ),
                                onPressed: () {
                                  bool putDifferenceInWallet = false;
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      final budgetController =
                                          TextEditingController(
                                            text: CurrencyInputFormatter.format(
                                              cycle.totalBudget,
                                            ),
                                          );
                                      return StatefulBuilder(
                                        builder: (context, setDialogState) => AlertDialog(
                                          title: const Text(
                                            'Chỉnh sửa tổng ngân sách',
                                          ),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              TextField(
                                                controller: budgetController,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  CurrencyInputFormatter(),
                                                ],
                                                decoration:
                                                    const InputDecoration(
                                                      labelText: 'Tổng ngân sách mới (đ)',
                                                    ),
                                              ),
                                              SwitchListTile(
                                                contentPadding: EdgeInsets.zero,
                                                title: const Text(
                                                  'Đưa vào ví điều chỉnh',
                                                ),
                                                value: putDifferenceInWallet,
                                                activeTrackColor:
                                                    AppColors.primary,
                                                onChanged: (value) =>
                                                    setDialogState(
                                                      () =>
                                                          putDifferenceInWallet =
                                                              value,
                                                    ),
                                              ),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Hủy'),
                                            ),
                                            TextButton(
                                              onPressed: () async {
                                                final newTotal =
                                                    CurrencyInputFormatter.parse(
                                                      budgetController.text,
                                                    );
                                                if (newTotal <= 0) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'Vui lòng nhập số tiền tổng ngân sách hợp lệ.',
                                                          ),
                                                        ),
                                                      );
                                                  return;
                                                }
                                                final success = await ref
                                                    .read(
                                                      budgetCycleNotifierProvider
                                                          .notifier,
                                                    )
                                                    .updateTotalBudget(
                                                      cycle.id,
                                                      newTotal,
                                                      putDifferenceInWallet:
                                                          putDifferenceInWallet,
                                                    );
                                                if (success &&
                                                    context.mounted) {
                                                  Navigator.pop(context);
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            'Cập nhật tổng ngân sách thành công!',
                                                          ),
                                                        ),
                                                      );
                                                } else if (!success &&
                                                    context.mounted) {
                                                  final state = ref.read(
                                                    budgetCycleNotifierProvider,
                                                  );
                                                  final err = state.error;
                                                  final cleanMsg = err != null
                                                      ? err
                                                            .toString()
                                                            .replaceFirst(
                                                              'Exception: ',
                                                              '',
                                                            )
                                                      : 'Lỗi cập nhật ngân sách';
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(cleanMsg),
                                                    ),
                                                  );
                                                }
                                              },
                                              child: const Text('Lưu'),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formattedRemaining,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.white24,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildSummaryItem(
                            'Tổng ngân sách',
                            formattedTotal,
                            Colors.white,
                          ),
                          _buildSummaryItem(
                            'Đã tiêu',
                            formattedSpent,
                            Colors.white70,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Today Card
                dailyBudgetsAsync.when(
                  data: (days) {
                    DailyBudget? todayBudget;
                    for (var d in days) {
                      if (d.date.year == todayNormalized.year &&
                          d.date.month == todayNormalized.month &&
                          d.date.day == todayNormalized.day) {
                        todayBudget = d;
                        break;
                      }
                    }

                    if (todayBudget == null && days.isNotEmpty) {
                      todayBudget = days.first;
                    }

                    if (todayBudget == null) return const SizedBox.shrink();

                    final isOverBudget =
                        todayBudget.actualSpent > todayBudget.plannedBudget;
                    final diffColor = isOverBudget
                        ? AppColors.negative
                        : AppColors.positive;
                    final diffText = isOverBudget
                        ? '- ${currencyFormat.format(todayBudget.actualSpent - todayBudget.plannedBudget)} đ'
                        : '+ ${currencyFormat.format(todayBudget.difference)} đ';

                    int maxDay = days.isNotEmpty
                        ? days
                              .map((e) => e.plannedBudget)
                              .reduce((a, b) => a > b ? a : b)
                        : 0;
                    int minDay = days.isNotEmpty
                        ? days
                              .map((e) => e.plannedBudget)
                              .reduce((a, b) => a < b ? a : b)
                        : 0;
                    int avgDay = days.isNotEmpty
                        ? (cycle.totalBudget ~/ days.length)
                        : 0;

                    return Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'HÔM NAY',
                                    style: AppTextStyles.titleMedium,
                                  ),
                                  Text(
                                    dateFormat.format(todayBudget.date),
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ],
                              ),
                              const Divider(
                                height: 24,
                                color: AppColors.divider,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildTodayMetric(
                                    'Ngân sách hôm nay',
                                    '${currencyFormat.format(todayBudget.plannedBudget)} đ',
                                    AppColors.textPrimary,
                                  ),
                                  _buildTodayMetric(
                                    'Đã tiêu',
                                    '${currencyFormat.format(todayBudget.actualSpent)} đ',
                                    AppColors.textPrimary,
                                  ),
                                  _buildTodayMetric(
                                    'Còn lại',
                                    diffText,
                                    diffColor,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (!todayBudget.isClosed)
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (context) => CloseDayDialog(
                                          dailyBudget: todayBudget!,
                                          cycleId: cycle.id,
                                        ),
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 18,
                                    ),
                                    label: const Text('Chốt ngày'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      side: const BorderSide(
                                        color: AppColors.primary,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const Center(
                                  child: Padding(
                                    padding: EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      'Đã chốt ngày',
                                      style: TextStyle(
                                        color: AppColors.positive,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Quick Stats Row
                        Row(
                          children: [
                            Expanded(
                              child: _buildStatCard(
                                'TB ngày',
                                '${currencyFormat.format(avgDay)} đ',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                'Cao nhất',
                                '${currencyFormat.format(maxDay)} đ',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildStatCard(
                                'Thấp nhất',
                                '${currencyFormat.format(minDay)} đ',
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: LinearProgressIndicator(color: AppColors.primary),
                  ),
                  error: (err, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 24),

                // 3. CTA & five most recent expenses for the selected cycle.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Giao dịch gần đây',
                      style: AppTextStyles.titleLarge,
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => AddExpenseBottomSheet(
                            cycleId: cycle.id,
                            initialDate: DateTime.now(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm chi tiêu'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                expensesAsync.when(
                  data: (expenses) {
                    final displayExpenses = recentHomeExpenses(expenses);

                    if (displayExpenses.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Center(
                          child: Text(
                            'Chưa có giao dịch chi tiêu.',
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: displayExpenses.length,
                          itemBuilder: (context, index) {
                            final expense = displayExpenses[index];
                            final category = categories.firstWhere(
                              (cat) => cat.key == expense.categoryKey,
                              orElse: () => ExpenseCategory.values.last,
                            );
                            final emoji = category.emoji;
                            final color = category.color;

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
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          emoji,
                                          style: const TextStyle(fontSize: 18),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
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
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        '- ${currencyFormat.format(expense.amount)} đ',
                                        style: const TextStyle(
                                          color: AppColors.negative,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: AppColors.textHint,
                                        ),
                                        onPressed: () async {
                                          await ref
                                              .read(
                                                budgetCycleNotifierProvider
                                                    .notifier,
                                              )
                                              .deleteExpense(
                                                expense.id,
                                                cycle.id,
                                              );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (err, _) => Center(child: Text('Lỗi: $err')),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, stack) => Center(child: Text('Lỗi: $err')),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildTodayMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.bodyMedium),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
