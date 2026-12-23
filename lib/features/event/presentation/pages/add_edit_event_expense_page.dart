import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/budget_utils.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../core/utils/event_category.dart';
import '../../../../data/repositories/event_repository.dart';
import '../controllers/event_controller.dart';
import '../../domain/models/event.dart';
import '../../domain/models/event_expense.dart';
import '../../domain/models/event_participant.dart';

class AddEditEventExpensePage extends ConsumerStatefulWidget {
  final Event event;
  final EventExpense? expense;

  const AddEditEventExpensePage({super.key, required this.event, this.expense});

  @override
  ConsumerState<AddEditEventExpensePage> createState() =>
      _AddEditEventExpensePageState();
}

class _AddEditEventExpensePageState
    extends ConsumerState<AddEditEventExpensePage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  bool _isContributionsLoaded = false;

  late DateTime _expenseDate;
  late String _selectedDm2Key;

  bool _isPersonal = false;
  bool _isGroup = false;

  int? _selectedOwnerParticipantId;
  final Set<int> _selectedGroupParticipantIds = {};

  List<EventParticipant> _allParticipants = [];
  final Map<int, TextEditingController> _contributionControllers = {};

  @override
  void initState() {
    super.initState();
    final isEdit = widget.expense != null;
    final exp = widget.expense;

    _expenseDate = exp?.date ?? DateTime.now();
    _titleController.text = exp?.title ?? '';
    _amountController.text = exp != null && exp.amount > 0
        ? NumberFormat('#,###', 'vi_VN').format(exp.amount)
        : '';

    final dm2List = EventCategory.getDm2Categories(widget.event.categoryKey);
    _selectedDm2Key =
        exp?.categoryKey ?? (dm2List.isNotEmpty ? dm2List.first.key : 'other');

    if (isEdit) {
      _isPersonal = exp!.isPersonal;
      _isGroup = exp.isGroup;
      _selectedOwnerParticipantId = exp.ownerParticipantId;
    }

    _amountController.addListener(_onAmountOrSelectionChanged);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    for (var ctrl in _contributionControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _onAmountOrSelectionChanged() {
    setState(() {});
  }

  String _calculateStatus(int paidAmount, int costShare) {
    if (costShare == 0) {
      return paidAmount == 0 ? 'full' : 'over';
    }
    if (paidAmount < costShare) return 'partial';
    if (paidAmount == costShare) return 'full';
    return 'over';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'partial':
        return Colors.orange;
      case 'over':
        return Colors.purple;
      default:
        return AppColors.positive;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'partial':
        return 'Thanh toán 1 phần';
      case 'over':
        return 'Thanh toán dư';
      default:
        return 'Thanh toán đủ';
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expenseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _expenseDate = picked;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final amount = CurrencyInputFormatter.parse(_amountController.text);

    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập số tiền chi tiêu lớn hơn 0.'),
        ),
      );
      return;
    }

    List<EventParticipant> participants = _allParticipants;
    if (participants.isEmpty) {
      final fetched = await ref.read(
        eventParticipantsProvider(widget.event.id).future,
      );
      if (!mounted) return;
      participants = fetched;
      _allParticipants = fetched;
    }

    String expenseType = 'general';
    if (participants.length <= 1) {
      expenseType = 'personal';
    } else if (_isPersonal) {
      expenseType = 'personal';
    } else if (_isGroup) {
      expenseType = 'group';
    }

    int? ownerId = _isPersonal ? _selectedOwnerParticipantId : null;
    if (participants.length <= 1 && participants.isNotEmpty) {
      ownerId = participants.first.id;
    }

    if (expenseType == 'personal' &&
        ownerId == null &&
        participants.isNotEmpty) {
      ownerId = participants.first.id;
    }

    if (expenseType == 'personal' && ownerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn người sở hữu khoản chi cá nhân.'),
        ),
      );
      return;
    }

    if (_isGroup && _selectedGroupParticipantIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng chọn ít nhất 1 người thuộc nhóm chi tiêu.'),
        ),
      );
      return;
    }

    List<Map<String, dynamic>> contributions = [];

    if (participants.length > 1) {
      if (expenseType == 'general') {
        final count = participants.isEmpty ? 1 : participants.length;
        final shares = BudgetUtils.distributeAmountEqually(amount, count);

        for (int i = 0; i < participants.length; i++) {
          final p = participants[i];
          final costShare = shares[i];
          final ctrl = _contributionControllers[p.id];
          final paid = ctrl != null
              ? CurrencyInputFormatter.parse(ctrl.text)
              : 0;
          final status = _calculateStatus(paid, costShare);

          contributions.add({
            'participantId': p.id,
            'costShare': costShare,
            'paidAmount': paid,
            'status': status,
          });
        }
      } else if (expenseType == 'group') {
        final selectedList = participants
            .where((p) => _selectedGroupParticipantIds.contains(p.id))
            .toList();
        final count = selectedList.isEmpty ? 1 : selectedList.length;
        final shares = BudgetUtils.distributeAmountEqually(amount, count);

        for (int i = 0; i < selectedList.length; i++) {
          final p = selectedList[i];
          final costShare = shares[i];
          final ctrl = _contributionControllers[p.id];
          final paid = ctrl != null
              ? CurrencyInputFormatter.parse(ctrl.text)
              : 0;
          final status = _calculateStatus(paid, costShare);

          contributions.add({
            'participantId': p.id,
            'costShare': costShare,
            'paidAmount': paid,
            'status': status,
          });
        }
      } else if (expenseType == 'personal') {
        if (ownerId != null && participants.any((p) => p.id == ownerId)) {
          final p = participants.firstWhere((p) => p.id == ownerId);
          final ctrl = _contributionControllers[p.id];
          final paid = ctrl != null
              ? CurrencyInputFormatter.parse(ctrl.text)
              : amount;
          final costShare = amount;
          final status = _calculateStatus(paid > 0 ? paid : amount, costShare);

          contributions.add({
            'participantId': p.id,
            'costShare': costShare,
            'paidAmount': paid > 0 ? paid : amount,
            'status': status,
          });
        }
      }
    }

    final repo = ref.read(eventRepositoryProvider);

    if (widget.expense == null) {
      await repo.createExpense(
        eventId: widget.event.id,
        title: title,
        categoryKey: _selectedDm2Key,
        amount: amount,
        date: _expenseDate,
        expenseType: expenseType,
        ownerParticipantId: ownerId,
        contributions: contributions,
      );
    } else {
      await repo.updateExpense(
        expenseId: widget.expense!.id,
        title: title,
        categoryKey: _selectedDm2Key,
        amount: amount,
        date: _expenseDate,
        expenseType: expenseType,
        ownerParticipantId: ownerId,
        contributions: contributions,
      );
    }

    ref.invalidate(eventExpensesProvider(widget.event.id));
    ref.invalidate(eventTotalExpenseProvider(widget.event.id));
    ref.invalidate(eventParticipantsProvider(widget.event.id));
    ref.invalidate(eventAllContributionsProvider(widget.event.id));

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');
    final customCategoriesAsync = ref.watch(
      customCategoriesProvider(
        EventCategoryFamilyKey(
          eventId: widget.event.id,
          dm1Key: widget.event.categoryKey,
        ),
      ),
    );
    final customCategories = customCategoriesAsync.valueOrNull ?? [];
    final dm2Categories = EventCategory.getDm2Categories(
      widget.event.categoryKey,
      customCategories: customCategories,
    );
    final participantsAsync = ref.watch(
      eventParticipantsProvider(widget.event.id),
    );
    final contribsAsync = widget.expense != null
        ? ref.watch(expenseContributionsProvider(widget.expense!.id))
        : null;

    final participants = participantsAsync.valueOrNull ?? [];
    _allParticipants = participants;

    if (participants.length <= 1) {
      _isPersonal = true;
      _isGroup = false;
      if (participants.isNotEmpty) {
        _selectedOwnerParticipantId = participants.first.id;
      }
    }

    for (var p in participants) {
      _contributionControllers.putIfAbsent(
        p.id,
        () => TextEditingController(text: '0'),
      );
    }

    if (widget.expense != null &&
        contribsAsync != null &&
        !_isContributionsLoaded) {
      contribsAsync.whenData((contribs) {
        for (var c in contribs) {
          if (_contributionControllers.containsKey(c.participantId)) {
            _contributionControllers[c.participantId]!.text = currencyFormat
                .format(c.paidAmount);
          }
          if (_isGroup) {
            _selectedGroupParticipantIds.add(c.participantId);
          }
        }
        _isContributionsLoaded = true;
      });
    }

    final amount = CurrencyInputFormatter.parse(_amountController.text);
    final isMultiMember = participants.length > 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.expense == null ? 'Thêm chi tiêu sự kiện' : 'Sửa chi tiêu',
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // DM2 Category Selection Grid
              const Text(
                'Danh mục chi tiêu (DM2)',
                style: AppTextStyles.titleMedium,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 85,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: dm2Categories.length + 1,
                  itemBuilder: (context, index) {
                    if (index == dm2Categories.length) {
                      return GestureDetector(
                        onTap: () => _showAddCustomCategoryDialog(context),
                        child: Container(
                          width: 80,
                          margin: const EdgeInsets.only(right: 12),
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_circle_outline,
                                color: AppColors.primary,
                                size: 24,
                              ),
                              SizedBox(height: 4),
                              Text(
                                '+ Thêm',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final cat = dm2Categories[index];
                    final isSelected = cat.key == _selectedDm2Key;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDm2Key = cat.key;
                        });
                      },
                      child: Container(
                        width: 80,
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.divider,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              cat.emoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              cat.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),

              // Title Input
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Tên khoản chi',
                  hintText: 'Ví dụ: Vé máy bay khứ hồi, Tiền khách sạn, Ăn hải sản...',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Vui lòng nhập tên khoản chi'
                    : null,
              ),
              const SizedBox(height: 16),

              // Expense Amount Input
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [CurrencyInputFormatter()],
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
                decoration: InputDecoration(
                  labelText: 'Số tiền chi tiêu (đ)',
                  hintText: '0 đ',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (val) {
                  if (val == null || val.isEmpty) {
                    return 'Vui lòng nhập số tiền';
                  }
                  if (CurrencyInputFormatter.parse(val) <= 0) {
                    return 'Số tiền phải lớn hơn 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Expense Date Picker
              InkWell(
                onTap: () => _selectDate(context),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Ngày chi tiêu',
                        style: AppTextStyles.bodyMedium,
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_month,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            dateFormat.format(_expenseDate),
                            style: AppTextStyles.titleMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Expense Type Toggles (if multi member)
              if (isMultiMember) ...[
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text(
                          'Chi tiêu cá nhân',
                          style: AppTextStyles.titleMedium,
                        ),
                        subtitle: const Text(
                          'Khoản chi riêng do 1 người tự trả',
                        ),
                        value: _isPersonal,
                        activeTrackColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() {
                            _isPersonal = val;
                            if (val) _isGroup = false;
                          });
                        },
                      ),
                      const Divider(height: 1, color: AppColors.divider),
                      SwitchListTile(
                        title: const Text(
                          'Chi tiêu nhóm riêng',
                          style: AppTextStyles.titleMedium,
                        ),
                        subtitle: const Text(
                          'Chỉ chia đều cho nhóm thành viên được chọn',
                        ),
                        value: _isGroup,
                        activeTrackColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() {
                            _isGroup = val;
                            if (val) _isPersonal = false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Expense Breakdown / Participant Handling
              if (_isPersonal && isMultiMember) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Chi tiêu của ai?',
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedOwnerParticipantId,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: participants.map((p) {
                          return DropdownMenuItem(
                            value: p.id,
                            child: Row(
                              children: [
                                Text(
                                  p.emojiAvatar,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(width: 8),
                                Text(p.name, style: AppTextStyles.bodyLarge),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: isMultiMember
                            ? (val) {
                                setState(() {
                                  _selectedOwnerParticipantId = val;
                                });
                              }
                            : null,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Lưu ý: Khoản chi cá nhân được ghi nhận cho người chọn và không tính vào Dashboard chung.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (_isGroup) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Chọn nhóm thành viên',
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: participants.map((p) {
                          final isSelected = _selectedGroupParticipantIds
                              .contains(p.id);
                          return FilterChip(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  p.emojiAvatar,
                                  style: const TextStyle(fontSize: 14),
                                ),
                                const SizedBox(width: 4),
                                Text(p.name),
                              ],
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                            onSelected: (val) {
                              setState(() {
                                if (val) {
                                  _selectedGroupParticipantIds.add(p.id);
                                } else {
                                  _selectedGroupParticipantIds.remove(p.id);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      if (_selectedGroupParticipantIds.isNotEmpty) ...[
                        (() {
                          final selectedList = participants
                              .where(
                                (p) =>
                                    _selectedGroupParticipantIds.contains(p.id),
                              )
                              .toList();
                          final count = selectedList.isEmpty
                              ? 1
                              : selectedList.length;
                          final shares = BudgetUtils.distributeAmountEqually(
                            amount,
                            count,
                          );
                          final costShare = shares.isNotEmpty
                              ? shares.first
                              : 0;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Khẩu phần nhóm (${selectedList.length} người): ${currencyFormat.format(costShare)} đ / người',
                                style: AppTextStyles.titleMedium.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                              const Divider(
                                height: 20,
                                color: AppColors.divider,
                              ),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: selectedList.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final p = selectedList[index];
                                  return _buildContributionRow(
                                    p,
                                    shares[index],
                                  );
                                },
                              ),
                            ],
                          );
                        })(),
                      ],
                    ],
                  ),
                ),
              ] else if (isMultiMember) ...[
                // General Expense Contribution Breakdown
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Chi tiêu chung',
                            style: AppTextStyles.titleMedium,
                          ),
                          participants.isNotEmpty
                              ? Text(
                                  'Khẩu phần: ${currencyFormat.format(amount ~/ participants.length)} đ / người',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ],
                      ),
                      const Divider(height: 20, color: AppColors.divider),
                      if (participants.isEmpty)
                        const Text('Chưa có thành viên trong sự kiện.')
                      else ...[
                        (() {
                          final count = participants.isEmpty
                              ? 1
                              : participants.length;
                          final shares = BudgetUtils.distributeAmountEqually(
                            amount,
                            count,
                          );

                          int totalPaid = 0;
                          for (var p in participants) {
                            final ctrl = _contributionControllers[p.id];
                            if (ctrl != null) {
                              totalPaid += CurrencyInputFormatter.parse(
                                ctrl.text,
                              );
                            }
                          }
                          final diff = totalPaid - amount;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: participants.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final p = participants[index];
                                  return _buildContributionRow(
                                    p,
                                    shares[index],
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Tổng tiền các thành viên đã góp:',
                                          style: AppTextStyles.bodyMedium,
                                        ),
                                        Text(
                                          '${currencyFormat.format(totalPaid)} đ',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (diff != 0 && amount > 0) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'Lệch so với khoản chi:',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.orange,
                                            ),
                                          ),
                                          Text(
                                            '${diff > 0 ? '+' : ''}${currencyFormat.format(diff)} đ',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.orange,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        })(),
                      ],
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 28),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    widget.expense == null
                        ? 'Lưu khoản chi tiêu'
                        : 'Cập nhật khoản chi',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContributionRow(EventParticipant participant, int costShare) {
    final ctrl = _contributionControllers[participant.id];
    final paid = ctrl != null ? CurrencyInputFormatter.parse(ctrl.text) : 0;
    final status = _calculateStatus(paid, costShare);
    final statusColor = _getStatusColor(status);
    final statusText = _getStatusText(status);

    return Row(
      children: [
        Text(participant.emojiAvatar, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                participant.name,
                style: AppTextStyles.titleMedium.copyWith(fontSize: 14),
              ),
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [CurrencyInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Đã góp (đ)',
              isDense: true,
            ),
            onChanged: (_) {
              setState(() {});
            },
          ),
        ),
      ],
    );
  }

  void _showCustomEmojiInputDialog(
    BuildContext ctx,
    Function(String) onEmojiEntered,
  ) {
    final customEmojiController = TextEditingController();
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Nhập Icon / Emoji tự chọn'),
        content: TextField(
          controller: customEmojiController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Nhập hoặc dán Emoji (VD: 🦄, 🌟, 🍣, 🤿)',
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              final input = customEmojiController.text.trim();
              if (input.isEmpty) {
                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                  const SnackBar(content: Text('Vui lòng nhập icon / emoji.')),
                );
                return;
              }
              Navigator.pop(dialogCtx);
              onEmojiEntered(input);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  void _showAddCustomCategoryDialog(BuildContext context) {
    final nameController = TextEditingController();
    String selectedEmoji = '🏷️';

    final emojiList = [
      '🏷️',
      '🎒',
      '🎟️',
      '🚗',
      '🍕',
      '🍺',
      '⛽',
      '📸',
      '🎁',
      '🛍️',
      '🏨',
      '💊',
      '🎨',
      '🎧',
      '⚽',
      '🎮',
      '👄',
      '💅',
      '🎏',
      '🕌',
      '🛫',
      '🛳',
      '⛵',
      '🚈',
      '🚂',
      '🎪',
      '🎄',
      '🌱',
      '📪',
      '🍒',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Thêm danh mục mới',
                    style: AppTextStyles.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Tên danh mục',
                      hintText: 'Ví dụ: Lặn biển, Vé xem phim...',
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Chọn Icon', style: AppTextStyles.titleMedium),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 48,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: emojiList.length + 1,
                      itemBuilder: (context, index) {
                        if (index == emojiList.length) {
                          return GestureDetector(
                            onTap: () {
                              _showCustomEmojiInputDialog(ctx, (customEmoji) {
                                setModalState(() {
                                  if (!emojiList.contains(customEmoji)) {
                                    emojiList.add(customEmoji);
                                  }
                                  selectedEmoji = customEmoji;
                                });
                              });
                            },
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 1.5,
                                ),
                              ),
                              child: const Icon(
                                Icons.add,
                                color: AppColors.primary,
                                size: 24,
                              ),
                            ),
                          );
                        }

                        final emoji = emojiList[index];
                        final isSelected = emoji == selectedEmoji;
                        return GestureDetector(
                          onTap: () {
                            setModalState(() {
                              selectedEmoji = emoji;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 8),
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.primary.withValues(alpha: 0.15)
                                  : AppColors.background,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final name = nameController.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Vui lòng nhập tên danh mục.'),
                            ),
                          );
                          return;
                        }

                        final repo = ref.read(eventRepositoryProvider);
                        final newCat = await repo.addCustomCategory(
                          eventId: widget.event.id,
                          dm1Key: widget.event.categoryKey,
                          label: name,
                          emoji: selectedEmoji,
                          iconCode: 58055,
                        );

                        if (newCat == null) {
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Tên danh mục đã tồn tại hoặc không hợp lệ.',
                                ),
                              ),
                            );
                          }
                          return;
                        }

                        ref.invalidate(
                          customCategoriesProvider(
                            EventCategoryFamilyKey(
                              eventId: widget.event.id,
                              dm1Key: widget.event.categoryKey,
                            ),
                          ),
                        );

                        if (mounted) {
                          setState(() {
                            _selectedDm2Key = newCat.key;
                          });
                        }
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Lưu danh mục',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
