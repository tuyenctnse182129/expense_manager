import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../controllers/budget_controller.dart';

class SelectDaysAdjustmentPage extends ConsumerStatefulWidget {
  final int cycleId;
  final int difference;
  final DateTime fromDate;

  const SelectDaysAdjustmentPage({
    super.key,
    required this.cycleId,
    required this.difference,
    required this.fromDate,
  });

  @override
  ConsumerState<SelectDaysAdjustmentPage> createState() =>
      _SelectDaysAdjustmentPageState();
}

class _SelectDaysAdjustmentPageState
    extends ConsumerState<SelectDaysAdjustmentPage> {
  final Set<int> _selectedDayIds = {};
  bool _isPerDayMode = false; // false: Tổng số tiền, true: Số tiền mỗi ngày
  late TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    _amountController = TextEditingController(
      text: widget.difference != 0
          ? currencyFormat.format(widget.difference)
          : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final openDaysAsync = ref.watch(dailyBudgetsProvider(widget.cycleId));
    final dateFormat = DateFormat('dd/MM/yyyy');
    final currencyFormat = NumberFormat('#,###', 'vi_VN');

    return Scaffold(
      appBar: AppBar(title: const Text('Chọn ngày phân bổ')),
      body: openDaysAsync.when(
        data: (days) {
          final normalizedFrom = DateTime(
            widget.fromDate.year,
            widget.fromDate.month,
            widget.fromDate.day,
          );
          final openFutureDays = days
              .where((d) => !d.date.isBefore(normalizedFrom) && !d.isClosed)
              .toList();

          if (openFutureDays.isEmpty) {
            return const Center(
              child: Text(
                'Không có ngày mở nào để phân bổ.',
                style: AppTextStyles.bodyMedium,
              ),
            );
          }

          final allSelected = openFutureDays.every(
            (d) => _selectedDayIds.contains(d.id),
          );

          return Column(
            children: [
              // Header & Configuration Form
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(20),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        'Số dư ví: ${widget.difference >= 0 ? '+' : ''}${currencyFormat.format(widget.difference)} đ',
                        style: TextStyle(
                          color: widget.difference >= 0
                              ? AppColors.positive
                              : AppColors.negative,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Mode Switcher Tabs
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () =>
                                  setState(() => _isPerDayMode = false),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: !_isPerDayMode
                                      ? AppColors.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Tổng số tiền',
                                  style: TextStyle(
                                    color: !_isPerDayMode
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _isPerDayMode = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _isPerDayMode
                                      ? AppColors.primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Số tiền mỗi ngày',
                                  style: TextStyle(
                                    color: _isPerDayMode
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Horizontal Row: Input Field (2/3 width) & Select All Button (1/3 width)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                              signed: true,
                            ),
                            inputFormatters: [
                              CurrencyInputFormatter(allowNegative: true),
                            ],
                            decoration: InputDecoration(
                              labelText: _isPerDayMode
                                  ? 'Số tiền mỗi ngày (đ)'
                                  : 'Tổng số tiền phân bổ (đ)',
                              hintText: widget.difference < 0
                                  ? 'Ví dụ: -20.000'
                                  : 'Ví dụ: 20.000',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 1,
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () {
                                setState(() {
                                  if (allSelected) {
                                    _selectedDayIds.clear();
                                  } else {
                                    _selectedDayIds.addAll(
                                      openFutureDays.map((d) => d.id),
                                    );
                                  }
                                });
                              },
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                side: const BorderSide(
                                  color: AppColors.primary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                allSelected ? 'Bỏ chọn' : 'Chọn tất cả',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Days List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: openFutureDays.length,
                  itemBuilder: (context, index) {
                    final day = openFutureDays[index];
                    final isSelected = _selectedDayIds.contains(day.id);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: CheckboxListTile(
                        title: Text(
                          'Ngày ${dateFormat.format(day.date)}',
                          style: AppTextStyles.titleMedium,
                        ),
                        subtitle: Text(
                          'Ngân sách hiện tại: ${currencyFormat.format(day.plannedBudget)} đ',
                          style: AppTextStyles.bodyMedium,
                        ),
                        value: isSelected,
                        activeColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onChanged: (bool? value) {
                          setState(() {
                            if (value == true) {
                              _selectedDayIds.add(day.id);
                            } else {
                              _selectedDayIds.remove(day.id);
                            }
                          });
                        },
                      ),
                    );
                  },
                ),
              ),

              // Confirm Button
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _selectedDayIds.isEmpty
                        ? null
                        : () async {
                            final inputAmount = CurrencyInputFormatter.parse(
                              _amountController.text,
                            );

                            if (inputAmount == 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Vui lòng nhập số tiền phân bổ.',
                                  ),
                                ),
                              );
                              return;
                            }

                            // Validation: negative wallet -> negative input; positive wallet -> positive input
                            if (widget.difference < 0 && inputAmount > 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Ví điều chỉnh đang âm, chỉ được phân bổ số âm.',
                                  ),
                                ),
                              );
                              return;
                            }

                            if (widget.difference > 0 && inputAmount < 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Ví điều chỉnh đang dương, chỉ được phân bổ số dương.',
                                  ),
                                ),
                              );
                              return;
                            }

                            try {
                              final repo = ref.read(budgetRepositoryProvider);
                              await repo.distributeAdjustmentToSelectedDays(
                                cycleId: widget.cycleId,
                                selectedDailyBudgetIds: _selectedDayIds
                                    .toList(),
                                amount: inputAmount,
                                isPerDay: _isPerDayMode,
                                saveHistory: true,
                                currentWalletBalance: widget.difference,
                              );

                              ref.invalidate(
                                dailyBudgetsProvider(widget.cycleId),
                              );
                              ref.invalidate(
                                walletBalanceProvider(widget.cycleId),
                              );
                              ref.invalidate(
                                historyFeedProvider(widget.cycleId),
                              );
                              ref.invalidate(activeBudgetCycleProvider);

                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Phân bổ thành công!'),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                final cleanMsg = e.toString().replaceFirst(
                                  'Exception: ',
                                  '',
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(cleanMsg)),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Xác nhận phân bổ (${_selectedDayIds.length} ngày)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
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
    );
  }
}
