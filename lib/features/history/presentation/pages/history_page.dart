import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/expense_category_repository.dart';

import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../core/utils/expense_category.dart';
import '../../../../core/utils/vnd_formatter.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../widgets/expense_pie_chart.dart';

enum HistoryFilter { all, expenses, adjustments }

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  HistoryFilter _filter = HistoryFilter.all;

  void _refreshAllBudgetProviders(int cycleId) {
    ref.invalidate(historyFeedProvider(cycleId));
    ref.invalidate(cycleExpensesProvider(cycleId));
    ref.invalidate(dailyBudgetsProvider(cycleId));
    ref.invalidate(walletBalanceProvider(cycleId));
    ref.invalidate(activeBudgetCycleProvider);
    ref.invalidate(currentOrSelectedBudgetCycleProvider);
  }

  void _showAdjustmentDetail(
    BuildContext context,
    HistoryItem item,
    int cycleId,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final amountAbsStr = '${currencyFormat.format(item.amount.abs())} ₫';
    final amountColor = item.amount >= 0
        ? AppColors.positive
        : AppColors.negative;
    final noteContent =
        item.note ?? (item.amount >= 0 ? 'Phân bổ dư' : 'Phân bổ thiếu');

    String targetDateText = 'Đưa vào ví chung';
    if (item.targetDateStr != null && item.targetDateStr!.isNotEmpty) {
      targetDateText = item.targetDateStr!;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Chi tiết điều chỉnh',
          style: AppTextStyles.titleLarge,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Loại', item.title),
            const SizedBox(height: 8),
            _buildDetailRow(
              'Thời gian',
              dateFormat.format(item.date.toLocal()),
            ),
            const SizedBox(height: 8),
            _buildDetailRow('Số tiền', amountAbsStr, valueColor: amountColor),
            const SizedBox(height: 8),
            _buildDetailRow('Nội dung', noteContent),
            const SizedBox(height: 8),
            _buildDetailRow('Ngày phân bổ', targetDateText),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDeleteAdjustment(context, item, cycleId);
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.negative),
            child: const Text('Xóa'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showEditAdjustmentDialog(context, item, cycleId);
            },
            child: const Text('Sửa'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAdjustment(
    BuildContext context,
    HistoryItem item,
    int cycleId,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Xác nhận xóa'),
        content: const Text(
          'Bạn có chắc chắn muốn xóa khoản điều chỉnh này? Các số liệu liên quan sẽ được tự động cập nhật.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                final repo = ref.read(budgetRepositoryProvider);
                await repo.deleteAdjustmentTransaction(item.id, cycleId);
                _refreshAllBudgetProviders(cycleId);

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã xóa khoản điều chỉnh.')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Lỗi khi xóa: $e')));
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.negative,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  void _showEditAdjustmentDialog(
    BuildContext context,
    HistoryItem item,
    int cycleId,
  ) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final amountController = TextEditingController(
      text: currencyFormat.format(item.amount.abs()),
    );
    final noteController = TextEditingController(text: item.note ?? item.title);
    bool isPositive = item.amount >= 0;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Sửa khoản điều chỉnh'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Thêm vào (+)'),
                          selected: isPositive,
                          selectedColor: AppColors.positive.withValues(
                            alpha: 0.2,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => isPositive = true);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Trừ bớt (-)'),
                          selected: !isPositive,
                          selectedColor: AppColors.negative.withValues(
                            alpha: 0.2,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => isPositive = false);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyInputFormatter()],
                    decoration: InputDecoration(
                      labelText: 'Số tiền (đ)',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      labelText: 'Ghi chú / Nội dung',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final parsedAmount = CurrencyInputFormatter.parse(
                    amountController.text,
                  );
                  if (parsedAmount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Vui lòng nhập số tiền hợp lệ.'),
                      ),
                    );
                    return;
                  }

                  final finalAmount = isPositive ? parsedAmount : -parsedAmount;
                  final noteText = noteController.text.trim();

                  Navigator.pop(ctx);

                  try {
                    final repo = ref.read(budgetRepositoryProvider);
                    await repo.updateAdjustmentTransaction(
                      transactionId: item.id,
                      cycleId: cycleId,
                      newAmount: finalAmount,
                      newNote: noteText.isEmpty
                          ? (finalAmount >= 0
                                ? 'Điều chỉnh cộng'
                                : 'Điều chỉnh trừ')
                          : noteText,
                    );

                    _refreshAllBudgetProviders(cycleId);

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã cập nhật khoản điều chỉnh.'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Lỗi khi cập nhật: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddAdjustmentDialog(BuildContext context, int cycleId) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    bool isPositive = true;
    int? selectedDayId; // null = Ví điều chỉnh chung

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          final daysAsync = ref.watch(dailyBudgetsProvider(cycleId));

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Text('Thêm khoản điều chỉnh'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Thêm vào (+)'),
                          selected: isPositive,
                          selectedColor: AppColors.positive.withValues(
                            alpha: 0.2,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => isPositive = true);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Trừ bớt (-)'),
                          selected: !isPositive,
                          selectedColor: AppColors.negative.withValues(
                            alpha: 0.2,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => isPositive = false);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [CurrencyInputFormatter()],
                    decoration: InputDecoration(
                      labelText: 'Số tiền (đ)',
                      hintText: '0 đ',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteController,
                    decoration: InputDecoration(
                      labelText: 'Ghi chú / Nội dung',
                      hintText: 'Ví dụ: Điều chỉnh ví, Thưởng...',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Phân bổ cho:', style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 6),
                  daysAsync.when(
                    data: (days) {
                      final openDays = days.where((d) => !d.isClosed).toList();
                      final dateFormat = DateFormat('dd/MM');

                      return DropdownButtonFormField<int?>(
                        initialValue: selectedDayId,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('Ví điều chỉnh chung'),
                          ),
                          ...openDays.map(
                            (d) => DropdownMenuItem<int?>(
                              value: d.id,
                              child: Text('Ngày ${dateFormat.format(d.date)}'),
                            ),
                          ),
                        ],
                        onChanged: (val) {
                          setState(() {
                            selectedDayId = val;
                          });
                        },
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final parsedAmount = CurrencyInputFormatter.parse(
                    amountController.text,
                  );
                  if (parsedAmount <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Vui lòng nhập số tiền hợp lệ.'),
                      ),
                    );
                    return;
                  }

                  final finalAmount = isPositive ? parsedAmount : -parsedAmount;
                  final noteText = noteController.text.trim();

                  Navigator.pop(ctx);

                  try {
                    final repo = ref.read(budgetRepositoryProvider);
                    await repo.addAdjustmentTransaction(
                      cycleId: cycleId,
                      amount: finalAmount,
                      note: noteText.isEmpty
                          ? (finalAmount >= 0
                                ? 'Điều chỉnh cộng ví'
                                : 'Điều chỉnh trừ ví')
                          : noteText,
                      sourceDailyBudgetId: selectedDayId,
                    );

                    _refreshAllBudgetProviders(cycleId);

                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Đã thêm khoản điều chỉnh.'),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Lỗi khi thêm: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Thêm'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodyMedium),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.titleMedium.copyWith(
              fontSize: 14,
              color: valueColor,
            ),
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            maxLines: 3,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        ref.watch(expenseCategoriesProvider).valueOrNull ??
        ExpenseCategory.values;
    final cycleAsync = ref.watch(currentOrSelectedBudgetCycleProvider);
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch sử giao dịch')),
      body: cycleAsync.when(
        data: (cycle) {
          if (cycle == null) {
            return const Center(
              child: Text(
                'Chưa có chu kỳ ngân sách nào.',
                style: AppTextStyles.bodyMedium,
              ),
            );
          }

          final historyFeedAsync = ref.watch(historyFeedProvider(cycle.id));

          return Column(
            children: [
              // Filter Tabs
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildFilterTab('Biểu đồ', HistoryFilter.all),
                      ),
                      Expanded(
                        child: _buildFilterTab(
                          'Chi tiêu',
                          HistoryFilter.expenses,
                        ),
                      ),
                      Expanded(
                        child: _buildFilterTab(
                          'Điều chỉnh',
                          HistoryFilter.adjustments,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _filter == HistoryFilter.all
                    ? ExpensePieChart(cycleId: cycle.id)
                    : historyFeedAsync.when(
                        data: (items) {
                          final filtered = items.where((item) {
                            if (_filter == HistoryFilter.expenses) {
                              return item.type == 'expense';
                            }
                            if (_filter == HistoryFilter.adjustments) {
                              return item.type == 'adjustment';
                            }
                            return true;
                          }).toList();

                          if (filtered.isEmpty) {
                            return const Center(
                              child: Text(
                                'Không có lịch sử giao dịch nào.',
                                style: AppTextStyles.bodyMedium,
                              ),
                            );
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              final isExpense = item.type == 'expense';
                              final category = categories.firstWhere(
                                (cat) => cat.key == item.categoryKey,
                                orElse: () => ExpenseCategory.values.last,
                              );
                              final emoji = isExpense ? category.emoji : '⚙️';
                              final color = isExpense
                                  ? category.color
                                  : AppColors.positive;

                              return InkWell(
                                onTap: isExpense
                                    ? null
                                    : () => _showAdjustmentDetail(
                                        context,
                                        item,
                                        cycle.id,
                                      ),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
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
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: color.withValues(
                                                  alpha: 0.2,
                                                ),
                                                shape: BoxShape.circle,
                                              ),
                                              child: isExpense
                                                  ? Text(
                                                      emoji,
                                                      style: const TextStyle(
                                                        fontSize: 18,
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons.tune,
                                                      color: AppColors.positive,
                                                      size: 20,
                                                    ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.title,
                                                    style: AppTextStyles
                                                        .titleMedium,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    dateFormat.format(
                                                      item.date.toLocal(),
                                                    ),
                                                    style: AppTextStyles
                                                        .bodyMedium,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        VndFormatter.format(item.amount),
                                        style: TextStyle(
                                          color: item.amount >= 0
                                              ? AppColors.positive
                                              : AppColors.negative,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        loading: () => const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                        error: (err, _) => Center(child: Text('Lỗi: $err')),
                      ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(child: Text('Lỗi: $err')),
      ),
      floatingActionButton: _filter == HistoryFilter.adjustments
          ? cycleAsync.when(
              data: (cycle) {
                if (cycle == null) return null;
                return FloatingActionButton.extended(
                  onPressed: () => _showAddAdjustmentDialog(context, cycle.id),
                  backgroundColor: AppColors.primary,
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text(
                    'Thêm điều chỉnh',
                    style: TextStyle(color: Colors.white),
                  ),
                );
              },
              loading: () => null,
              error: (_, _) => null,
            )
          : null,
    );
  }

  Widget _buildFilterTab(String label, HistoryFilter filter) {
    final isSelected = _filter == filter;
    return GestureDetector(
      onTap: () => setState(() => _filter = filter),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
