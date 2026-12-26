import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../core/utils/expense_category.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../../data/repositories/expense_category_repository.dart';
import 'expense_category_picker.dart';

class AddExpenseBottomSheet extends ConsumerStatefulWidget {
  final int cycleId;
  final DateTime initialDate;

  const AddExpenseBottomSheet({
    super.key,
    required this.cycleId,
    required this.initialDate,
  });

  @override
  ConsumerState<AddExpenseBottomSheet> createState() =>
      _AddExpenseBottomSheetState();
}

class _AddExpenseBottomSheetState extends ConsumerState<AddExpenseBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  late DateTime _selectedDate;
  String _selectedCategoryKey = 'drink';

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate;
    _noteController.text = ExpenseCategory.getLabel(_selectedCategoryKey);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectCategory(List<ExpenseCategory> categories) async {
    final selected = await showExpenseCategoryPicker(
      context: context,
      categories: categories,
      selectedKey: _selectedCategoryKey,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _selectedCategoryKey = selected.key;
      _noteController.text = selected.label;
    });
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        (ref.watch(expenseCategoriesProvider).valueOrNull ??
                ExpenseCategory.values)
            .where((category) => category.isActive)
            .toList();
    if (categories.isNotEmpty &&
        _noteController.text ==
            ExpenseCategory.getLabel(_selectedCategoryKey)) {
      _noteController.text = categories
          .firstWhere(
            (category) => category.key == _selectedCategoryKey,
            orElse: () => categories.first,
          )
          .label;
    }
    if (categories.isNotEmpty &&
        !categories.any((category) => category.key == _selectedCategoryKey)) {
      _selectedCategoryKey = categories.first.key;
    }
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Thêm chi tiêu',
                      style: AppTextStyles.titleLarge,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Amount Input
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                autofocus: true,
                inputFormatters: [CurrencyInputFormatter()],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
                decoration: InputDecoration(
                  hintText: '0 đ',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
                validator: (value) => value == null || value.isEmpty
                    ? 'Vui lòng nhập số tiền'
                    : null,
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: categories.isEmpty
                    ? null
                    : () => _selectCategory(categories),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      if (categories.isNotEmpty)
                        ExpenseCategoryAvatar(
                          category: categories.firstWhere(
                            (category) => category.key == _selectedCategoryKey,
                            orElse: () => categories.first,
                          ),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          categories.isEmpty
                              ? 'Chưa có danh mục chi tiêu'
                              : categories
                                    .firstWhere(
                                      (category) =>
                                          category.key == _selectedCategoryKey,
                                      orElse: () => categories.first,
                                    )
                                    .label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyLarge,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Note Input
              TextFormField(
                controller: _noteController,
                decoration: InputDecoration(
                  hintText: 'Ghi chú',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 18,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Date Picker
              InkWell(
                onTap: () => _selectDate(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Ngày chi tiêu',
                          style: AppTextStyles.bodyMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          DateFormat('dd/MM/yyyy').format(_selectedDate),
                          style: AppTextStyles.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (_formKey.currentState!.validate()) {
                      final amount = CurrencyInputFormatter.parse(
                        _amountController.text,
                      );
                      if (amount <= 0) return;

                      final repo = ref.read(budgetRepositoryProvider);
                      await repo.addExpense(
                        cycleId: widget.cycleId,
                        date: _selectedDate,
                        amount: amount,
                        note: _noteController.text.trim().isEmpty
                            ? null
                            : _noteController.text.trim(),
                        categoryKey: _selectedCategoryKey,
                      );

                      ref.invalidate(activeBudgetCycleProvider);
                      ref.invalidate(allBudgetCyclesProvider);
                      ref.invalidate(currentOrSelectedBudgetCycleProvider);
                      ref.invalidate(dailyBudgetsProvider(widget.cycleId));
                      ref.invalidate(cycleExpensesProvider(widget.cycleId));
                      ref.invalidate(historyFeedProvider(widget.cycleId));

                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Thêm chi tiêu',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
