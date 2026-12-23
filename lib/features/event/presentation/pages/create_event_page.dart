import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../../core/utils/event_category.dart';
import '../../../../data/repositories/event_repository.dart';
import '../controllers/event_controller.dart';
import 'event_mini_app_page.dart';

class ParticipantInput {
  final TextEditingController nameController;
  final TextEditingController budgetController;

  ParticipantInput({String name = '', String budget = ''})
    : nameController = TextEditingController(text: name),
      budgetController = TextEditingController(text: budget);

  void dispose() {
    nameController.dispose();
    budgetController.dispose();
  }
}

class CreateEventPage extends ConsumerStatefulWidget {
  const CreateEventPage({super.key});

  @override
  ConsumerState<CreateEventPage> createState() => _CreateEventPageState();
}

class _CreateEventPageState extends ConsumerState<CreateEventPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _totalBudgetController = TextEditingController();

  String _budgetType = 'fixed'; // 'fixed' or 'non_fixed'
  String _selectedCategoryKey = 'travel';
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;

  bool _hasMultipleParticipants = false;
  bool _isSplitEqually = false;
  final List<ParticipantInput> _participants = [];

  @override
  void initState() {
    super.initState();
    _totalBudgetController.addListener(_onTotalBudgetOrParticipantsChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _totalBudgetController.dispose();
    for (var p in _participants) {
      p.dispose();
    }
    super.dispose();
  }

  void _onTotalBudgetOrParticipantsChanged() {
    if (_budgetType == 'fixed' && _isSplitEqually && _participants.isNotEmpty) {
      final total = CurrencyInputFormatter.parse(_totalBudgetController.text);
      final perPerson = total ~/ _participants.length;
      final currencyFormat = NumberFormat('#,###', 'vi_VN');
      final formattedPerPerson = perPerson > 0
          ? currencyFormat.format(perPerson)
          : '0';

      setState(() {
        for (var p in _participants) {
          p.budgetController.text = formattedPerPerson;
        }
      });
    }
  }

  void _addParticipant() {
    setState(() {
      _participants.add(
        ParticipantInput(name: 'Người ${_participants.length + 1}'),
      );
      _onTotalBudgetOrParticipantsChanged();
    });
  }

  void _removeParticipant(int index) {
    setState(() {
      final p = _participants.removeAt(index);
      p.dispose();
      _onTotalBudgetOrParticipantsChanged();
    });
  }

  Future<void> _selectStartDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      });
    }
  }

  Future<void> _selectEndDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _endDate = picked;
      });
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_endDate != null && _endDate!.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ngày kết thúc không được trước ngày bắt đầu.'),
        ),
      );
      return;
    }

    final isFixed = _budgetType == 'fixed';
    final totalBudget = isFixed
        ? CurrencyInputFormatter.parse(_totalBudgetController.text)
        : 0;

    if (isFixed && totalBudget <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập tổng ngân sách lớn hơn 0.'),
        ),
      );
      return;
    }

    if (_hasMultipleParticipants) {
      if (_participants.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vui lòng thêm ít nhất 1 người tham gia.'),
          ),
        );
        return;
      }
      for (var p in _participants) {
        if (p.nameController.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tên người tham gia không được để trống.'),
            ),
          );
          return;
        }
      }
    }

    final participantData = _hasMultipleParticipants
        ? _participants.map((p) {
            final pBudget = isFixed
                ? CurrencyInputFormatter.parse(p.budgetController.text)
                : 0;
            return {
              'name': p.nameController.text.trim(),
              'personalBudget': pBudget,
            };
          }).toList()
        : null;

    final repo = ref.read(eventRepositoryProvider);
    final newEventId = await repo.createEvent(
      name: _nameController.text.trim(),
      categoryKey: _selectedCategoryKey,
      startDate: _startDate,
      endDate: _endDate,
      budgetType: _budgetType,
      totalBudget: totalBudget,
      hasMultipleParticipants: _hasMultipleParticipants,
      isSplitEqually: isFixed && _isSplitEqually,
      participants: participantData,
    );

    ref.invalidate(allEventsProvider);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => EventMiniAppPage(eventId: newEventId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final isFixed = _budgetType == 'fixed';

    return Scaffold(
      appBar: AppBar(title: const Text('Tạo sự kiện mới')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Budget Type Switcher Tabs
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _budgetType = 'fixed';
                            _onTotalBudgetOrParticipantsChanged();
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isFixed
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Ngân sách cố định',
                            style: TextStyle(
                              color: isFixed
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _budgetType = 'non_fixed';
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: !isFixed
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Ngân sách không cố định',
                            style: TextStyle(
                              color: !isFixed
                                  ? Colors.white
                                  : AppColors.textSecondary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Category DM1 Selection
              const Text('Danh mục sự kiện', style: AppTextStyles.titleMedium),
              const SizedBox(height: 8),
              SizedBox(
                height: 90,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: EventCategory.values.length,
                  itemBuilder: (context, index) {
                    final cat = EventCategory.values[index];
                    final isSelected = cat.key == _selectedCategoryKey;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategoryKey = cat.key;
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
                              style: const TextStyle(fontSize: 24),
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

              // Event Name Input
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Tên sự kiện',
                  hintText: 'Ví dụ: Du lịch Đà Lạt, Tiệc Sinh Nhật...',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Vui lòng nhập tên sự kiện'
                    : null,
              ),
              const SizedBox(height: 16),

              // Start & End Date Pickers
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _selectStartDate(context),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Bắt đầu',
                              style: AppTextStyles.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  dateFormat.format(_startDate),
                                  style: AppTextStyles.titleMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: InkWell(
                        onTap: () => _selectEndDate(context),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Kết thúc',
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                  if (_endDate != null)
                                    GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _endDate = null;
                                        });
                                      },
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: AppColors.textHint,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.event,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _endDate != null
                                          ? dateFormat.format(_endDate!)
                                          : 'Chưa chọn',
                                      style: _endDate != null
                                          ? AppTextStyles.titleMedium
                                          : AppTextStyles.bodyMedium.copyWith(
                                              color: AppColors.textHint,
                                            ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Total Budget (if Fixed Budget)
              if (isFixed) ...[
                TextFormField(
                  controller: _totalBudgetController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  decoration: InputDecoration(
                    labelText: 'Tổng ngân sách (đ)',
                    hintText: '0 đ',
                    filled: true,
                    fillColor: AppColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) {
                    if (isFixed && (value == null || value.isEmpty)) {
                      return 'Vui lòng nhập tổng ngân sách';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Multi Participants Option
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    SwitchListTile(
                      title: const Text(
                        'Nhiều người tham gia',
                        style: AppTextStyles.titleMedium,
                      ),
                      subtitle: const Text(
                        'Phù hợp cho chuyến đi nhóm, gia đình, công ty',
                      ),
                      value: _hasMultipleParticipants,
                      activeTrackColor: AppColors.primary,
                      onChanged: (val) {
                        setState(() {
                          _hasMultipleParticipants = val;
                          if (val && _participants.isEmpty) {
                            _addParticipant();
                          }
                        });
                      },
                    ),
                    if (_hasMultipleParticipants && isFixed) ...[
                      const Divider(height: 1, color: AppColors.divider),
                      CheckboxListTile(
                        title: const Text(
                          'Chia đều ngân sách',
                          style: AppTextStyles.bodyLarge,
                        ),
                        subtitle: const Text(
                          'Tự động chia đều tổng ngân sách cho từng người',
                        ),
                        value: _isSplitEqually,
                        activeColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() {
                            _isSplitEqually = val ?? false;
                            _onTotalBudgetOrParticipantsChanged();
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),

              // Participant List
              if (_hasMultipleParticipants) ...[
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Danh sách người tham gia (${_participants.length})',
                      style: AppTextStyles.titleMedium,
                    ),
                    OutlinedButton.icon(
                      onPressed: _addParticipant,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm người'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _participants.length,
                  itemBuilder: (context, index) {
                    final p = _participants[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: p.nameController,
                              decoration: const InputDecoration(
                                labelText: 'Tên thành viên',
                                isDense: true,
                              ),
                            ),
                          ),
                          if (isFixed) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: p.budgetController,
                                enabled: !_isSplitEqually,
                                keyboardType: TextInputType.number,
                                inputFormatters: [CurrencyInputFormatter()],
                                decoration: const InputDecoration(
                                  labelText: 'Ngân sách (đ)',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                          if (_participants.length > 1)
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                color: AppColors.negative,
                                size: 20,
                              ),
                              onPressed: () => _removeParticipant(index),
                            ),
                        ],
                      ),
                    );
                  },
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
                  child: const Text(
                    'Tạo sự kiện & Vào Mini App',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
}
