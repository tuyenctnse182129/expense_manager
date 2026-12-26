import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/expense_category_repository.dart';

import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../core/utils/expense_category.dart';
import '../controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../expense/presentation/widgets/add_expense_bottom_sheet.dart';
import '../../../expense/presentation/widgets/expense_category_picker.dart';
import '../widgets/close_day_dialog.dart';

class DailyDetailPage extends ConsumerWidget {
  final DailyBudget dailyBudget;
  final int cycleId;

  const DailyDetailPage({
    super.key,
    required this.dailyBudget,
    required this.cycleId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories =
        ref.watch(expenseCategoriesProvider).valueOrNull ??
        ExpenseCategory.values;
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');
    final dateTimeFormat = DateFormat('dd/MM/yyyy • HH:mm');
    final expensesAsync = ref.watch(cycleExpensesProvider(cycleId));
    final walletBalanceAsync = ref.watch(walletBalanceProvider(cycleId));
    final dailyBudgetsAsync = ref.watch(dailyBudgetsProvider(cycleId));

    DailyBudget currentDailyBudget = dailyBudget;
    dailyBudgetsAsync.whenData((days) {
      for (var d in days) {
        if (d.id == dailyBudget.id ||
            (d.date.year == dailyBudget.date.year &&
                d.date.month == dailyBudget.date.month &&
                d.date.day == dailyBudget.date.day)) {
          currentDailyBudget = d;
          break;
        }
      }
    });

    final remaining =
        currentDailyBudget.plannedBudget - currentDailyBudget.actualSpent;
    final isOverBudget = remaining < 0;
    final diffColor = isOverBudget ? AppColors.negative : AppColors.positive;
    final diffText =
        '${remaining >= 0 ? '+' : ''}${currencyFormat.format(remaining)} đ';

    final adjColor = currentDailyBudget.adjustment > 0
        ? AppColors.positive
        : (currentDailyBudget.adjustment < 0
              ? AppColors.negative
              : AppColors.textSecondary);
    final adjText =
        '${currentDailyBudget.adjustment >= 0 ? '+' : ''}${currencyFormat.format(currentDailyBudget.adjustment)} đ';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Chi tiết ngày ${dateFormat.format(currentDailyBudget.date)}',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Action Buttons: Điều chỉnh (left) & Chốt ngày (right)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                walletBalanceAsync.when(
                  data: (wallet) {
                    final canAdjust =
                        !currentDailyBudget.isClosed && wallet != 0;
                    return OutlinedButton(
                      onPressed: canAdjust
                          ? () => _showWalletAllocationDialog(
                              context,
                              ref,
                              wallet,
                              currentDailyBudget,
                            )
                          : null,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: canAdjust
                            ? const Color(0xFFFC8F8A)
                            : Colors.white,
                        foregroundColor: canAdjust
                            ? Colors.white
                            : const Color(0xFFFC8F8A),
                        disabledBackgroundColor: Colors.white,
                        disabledForegroundColor: const Color(0xFFFC8F8A),
                        side: const BorderSide(color: Color(0xFFFC8F8A)),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Điều chỉnh',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                currentDailyBudget.isClosed
                    ? OutlinedButton.icon(
                        onPressed: null,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF8C63DA),
                          disabledBackgroundColor: Colors.white,
                          disabledForegroundColor: const Color(0xFF8C63DA),
                          side: const BorderSide(color: Color(0xFF8C63DA)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        icon: const Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Color(0xFF8C63DA),
                        ),
                        label: const Text(
                          'Đã chốt',
                          style: TextStyle(
                            color: Color(0xFF8C63DA),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      )
                    : ElevatedButton(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => CloseDayDialog(
                              dailyBudget: currentDailyBudget,
                              cycleId: cycleId,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8C63DA),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Chốt ngày',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
              ],
            ),
            const SizedBox(height: 16),
            // Summary Card for the Day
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Ngân sách', style: AppTextStyles.bodyMedium),
                      Text(
                        '${currencyFormat.format(currentDailyBudget.baseBudget)} đ',
                        style: AppTextStyles.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Điều chỉnh', style: AppTextStyles.bodyMedium),
                      Text(
                        adjText,
                        style: TextStyle(
                          color: adjColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ngân sách hôm nay',
                        style: AppTextStyles.bodyMedium,
                      ),
                      Text(
                        '${currencyFormat.format(currentDailyBudget.plannedBudget)} đ',
                        style: AppTextStyles.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Đã chi', style: AppTextStyles.bodyMedium),
                      Text(
                        '${currencyFormat.format(currentDailyBudget.actualSpent)} đ',
                        style: AppTextStyles.titleMedium,
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: AppColors.divider),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Còn lại', style: AppTextStyles.titleMedium),
                      Text(
                        diffText,
                        style: TextStyle(
                          color: diffColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Add Expense Button & List Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Danh sách chi tiêu',
                  style: AppTextStyles.titleLarge,
                ),
                ElevatedButton(
                  onPressed: currentDailyBudget.isClosed
                      ? null
                      : () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => AddExpenseBottomSheet(
                              cycleId: cycleId,
                              initialDate: currentDailyBudget.date,
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dailyBudget.isClosed
                        ? AppColors.textHint
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Thêm chi tiêu'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            expensesAsync.when(
              data: (expenses) {
                final dayExpenses = expenses
                    .where(
                      (e) =>
                          e.date.year == currentDailyBudget.date.year &&
                          e.date.month == currentDailyBudget.date.month &&
                          e.date.day == currentDailyBudget.date.day,
                    )
                    .toList();

                if (dayExpenses.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Center(
                      child: Text(
                        'Chưa có chi tiêu nào trong ngày này.',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dayExpenses.length,
                  itemBuilder: (context, index) {
                    final expense = dayExpenses[index];
                    final category = categories.firstWhere(
                      (cat) => cat.key == expense.categoryKey,
                      orElse: () => ExpenseCategory.values.last,
                    );
                    final emoji = category.emoji;
                    final color = category.color;

                    return InkWell(
                      onTap: () {
                        if (currentDailyBudget.isClosed) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Ngày này đã chốt, không thể chỉnh sửa chi tiêu.',
                              ),
                            ),
                          );
                        } else {
                          _showEditExpenseDialog(
                            context,
                            ref,
                            expense,
                            cycleId,
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      expense.note ?? 'Chi tiêu',
                                      style: AppTextStyles.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Cập nhật: ${dateTimeFormat.format(expense.updatedAt.toLocal())}',
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        fontSize: 11,
                                        color: AppColors.textHint,
                                      ),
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
                                    if (currentDailyBudget.isClosed) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Ngày này đã chốt, không thể xóa chi tiêu.',
                                              ),
                                            ),
                                          );
                                    } else {
                                      await ref
                                          .read(
                                            budgetCycleNotifierProvider
                                                .notifier,
                                          )
                                          .deleteExpense(expense.id, cycleId);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (err, _) => Center(child: Text('Lỗi: $err')),
            ),
          ],
        ),
      ),
    );
  }

  void _showWalletAllocationDialog(
    BuildContext context,
    WidgetRef ref,
    int walletBalance,
    DailyBudget currentDailyBudget,
  ) {
    final controller = TextEditingController();
    final currencyFormat = NumberFormat('#,###', 'vi_VN');

    final Color walletColor = walletBalance > 0
        ? AppColors.positive
        : (walletBalance < 0 ? AppColors.negative : AppColors.textSecondary);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Phân bổ từ Ví điều chỉnh'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: 'Số dư ví: ',
                style: AppTextStyles.bodyMedium,
                children: [
                  TextSpan(
                    text: '${currencyFormat.format(walletBalance.abs())} ₫',
                    style: TextStyle(
                      color: walletColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              autofocus: true,
              inputFormatters: [CurrencyInputFormatter(allowNegative: true)],
              decoration: const InputDecoration(
                labelText: 'Nhập số tiền muốn phân bổ (đ)',
                hintText: 'Ví dụ: 20.000 hoặc -20.000',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              final amount = CurrencyInputFormatter.parse(controller.text);

              if (amount == 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Vui lòng nhập số tiền phân bổ.'),
                  ),
                );
                return;
              }

              if (walletBalance < 0 && amount > 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ví điều chỉnh đang âm, chỉ có thể phân bổ số tiền âm.',
                    ),
                  ),
                );
                return;
              }

              if (walletBalance > 0 && amount < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Ví điều chỉnh đang dương, chỉ có thể phân bổ số tiền dương.',
                    ),
                  ),
                );
                return;
              }

              if (amount.abs() > walletBalance.abs()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Số tiền nhập vượt quá số dư ví điều chỉnh.'),
                  ),
                );
                return;
              }

              if (currentDailyBudget.plannedBudget + amount < 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ngân sách sau phân bổ không được âm.'),
                  ),
                );
                return;
              }

              try {
                final repo = ref.read(budgetRepositoryProvider);
                await repo.allocateWalletFundsToDay(
                  cycleId,
                  currentDailyBudget.id,
                  amount,
                );

                ref.invalidate(activeBudgetCycleProvider);
                ref.invalidate(dailyBudgetsProvider(cycleId));
                ref.invalidate(walletBalanceProvider(cycleId));

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Phân bổ quỹ thành công!')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  final cleanMsg = e.toString().replaceFirst('Exception: ', '');
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(cleanMsg)));
                }
              }
            },
            child: const Text('Phân bổ'),
          ),
        ],
      ),
    );
  }

  void _showEditExpenseDialog(
    BuildContext context,
    WidgetRef ref,
    Expense expense,
    int cycleId,
  ) {
    final amountController = TextEditingController(
      text: CurrencyInputFormatter.format(expense.amount),
    );
    final noteController = TextEditingController(text: expense.note ?? '');
    String categoryKey = expense.categoryKey;
    final categories =
        (ref.read(expenseCategoriesProvider).valueOrNull ??
                ExpenseCategory.values)
            .where((cat) => cat.isActive || cat.key == categoryKey)
            .toList();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Chỉnh sửa chi tiêu'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: categories.isEmpty
                      ? null
                      : () async {
                          final selected = await showExpenseCategoryPicker(
                            context: context,
                            categories: categories,
                            selectedKey: categoryKey,
                            maxHeightFactor: 0.8,
                          );
                          if (selected != null && context.mounted) {
                            setStateModal(() => categoryKey = selected.key);
                          }
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.divider),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        if (categories.isNotEmpty)
                          ExpenseCategoryAvatar(
                            category: categories.firstWhere(
                              (cat) => cat.key == categoryKey,
                              orElse: () => categories.first,
                            ),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            categories.isEmpty
                                ? 'Chưa có danh mục chi tiêu'
                                : categories
                                      .firstWhere(
                                        (cat) => cat.key == categoryKey,
                                        orElse: () => categories.first,
                                      )
                                      .label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  decoration: const InputDecoration(labelText: 'Số tiền (đ)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (tùy chọn)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () async {
                final amount = CurrencyInputFormatter.parse(
                  amountController.text,
                );
                if (amount <= 0) return;

                final repo = ref.read(budgetRepositoryProvider);
                await repo.updateExpense(
                  expenseId: expense.id,
                  cycleId: cycleId,
                  amount: amount,
                  note: noteController.text.trim().isEmpty
                      ? null
                      : noteController.text.trim(),
                  categoryKey: categoryKey,
                );

                ref.invalidate(activeBudgetCycleProvider);
                ref.invalidate(allBudgetCyclesProvider);
                ref.invalidate(currentOrSelectedBudgetCycleProvider);
                ref.invalidate(dailyBudgetsProvider(cycleId));
                ref.invalidate(cycleExpensesProvider(cycleId));
                ref.invalidate(historyFeedProvider(cycleId));

                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}
