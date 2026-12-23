import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/utils/currency_input_formatter.dart';
import '../../../../../core/utils/event_category.dart';
import '../../../../../data/repositories/event_repository.dart';
import '../../controllers/event_controller.dart';
import '../../../domain/models/event.dart';

class EventOverviewTab extends ConsumerWidget {
  final Event event;

  const EventOverviewTab({super.key, required this.event});

  void _showAddParticipantDialog(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thêm thành viên mới'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Tên thành viên',
            hintText: 'Ví dụ: Anh Minh, Chị Hoa...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;

              Navigator.pop(context);

              final repo = ref.read(eventRepositoryProvider);
              final expenses = await repo.getEventExpenses(event.id);
              final generalExpenses = expenses
                  .where((e) => e.isGeneral)
                  .toList();

              bool recalculate = false;

              if (generalExpenses.isNotEmpty && context.mounted) {
                final choice = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Xử lý chi tiêu chung cũ'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sự kiện đã có ${generalExpenses.length} khoản chi chung cũ. Bạn muốn xử lý thế nào cho thành viên mới "$name"?',
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'A. Giữ nguyên chi tiêu cũ:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Thành viên mới chỉ tham gia vào các khoản chi tạo từ bây giờ.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                'B. Chia lại chi tiêu cũ:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.primary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Thêm thành viên mới vào tất cả khoản chi chung cũ và chia lại khẩu phần chi phí. Số tiền người cũ đã góp được giữ nguyên.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Giữ nguyên chi tiêu cũ'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                        child: const Text('Chia lại chi tiêu cũ'),
                      ),
                    ],
                  ),
                );

                if (choice == null) return;
                recalculate = choice;
              }

              await repo.addParticipantToEvent(
                eventId: event.id,
                name: name,
                recalculatePastGeneralExpenses: recalculate,
              );

              ref.invalidate(eventParticipantsProvider(event.id));
              ref.invalidate(eventExpensesProvider(event.id));
              ref.invalidate(eventTotalExpenseProvider(event.id));
              ref.invalidate(eventAllContributionsProvider(event.id));

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã thêm thành viên "$name" vào sự kiện.'),
                  ),
                );
              }
            },
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
  }

  void _showEditBudgetDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(
      text: NumberFormat('#,###', 'vi_VN').format(event.totalBudget),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chỉnh sửa ngân sách cố định'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Nhập số tiền ngân sách mới cho sự kiện:',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [CurrencyInputFormatter()],
              decoration: InputDecoration(
                labelText: 'Số tiền ngân sách (đ)',
                hintText: '0 đ',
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final newBudget = CurrencyInputFormatter.parse(controller.text);
              if (newBudget < 0) return;

              Navigator.pop(ctx);

              final repo = ref.read(eventRepositoryProvider);
              await repo.updateEventBudget(event.id, newBudget);

              ref.invalidate(eventDetailProvider(event.id));
              ref.invalidate(allEventsProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã cập nhật ngân sách sự kiện.'),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showEditDatesDialog(BuildContext context, WidgetRef ref) {
    DateTime selectedStartDate = event.startDate;
    DateTime? selectedEndDate = event.endDate;

    final dateFormat = DateFormat('dd/MM/yyyy');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Chỉnh sửa thời gian sự kiện'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thời gian bắt đầu:',
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedStartDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedStartDate = picked;
                        if (selectedEndDate != null &&
                            selectedEndDate!.isBefore(selectedStartDate)) {
                          selectedEndDate = selectedStartDate;
                        }
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dateFormat.format(selectedStartDate),
                          style: AppTextStyles.titleMedium,
                        ),
                        const Icon(
                          Icons.calendar_today,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Thời gian kết thúc:',
                      style: AppTextStyles.bodyMedium,
                    ),
                    if (selectedEndDate != null)
                      TextButton(
                        onPressed: () {
                          setState(() {
                            selectedEndDate = null;
                          });
                        },
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Xóa ngày kết thúc',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.negative,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedEndDate ?? selectedStartDate,
                      firstDate: selectedStartDate,
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) {
                      setState(() {
                        selectedEndDate = picked;
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          selectedEndDate != null
                              ? dateFormat.format(selectedEndDate!)
                              : 'Chưa xác định',
                          style: selectedEndDate != null
                              ? AppTextStyles.titleMedium
                              : AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textHint,
                                ),
                        ),
                        const Icon(
                          Icons.event,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (selectedEndDate != null &&
                      selectedEndDate!.isBefore(selectedStartDate)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Ngày kết thúc không được trước ngày bắt đầu.',
                        ),
                      ),
                    );
                    return;
                  }

                  Navigator.pop(ctx);

                  final repo = ref.read(eventRepositoryProvider);
                  await repo.updateEventDates(
                    eventId: event.id,
                    startDate: selectedStartDate,
                    endDate: selectedEndDate,
                  );

                  ref.invalidate(eventDetailProvider(event.id));
                  ref.invalidate(allEventsProvider);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã cập nhật thời gian sự kiện.'),
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Lưu'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final participantsAsync = ref.watch(eventParticipantsProvider(event.id));
    final totalExpenseAsync = ref.watch(eventTotalExpenseProvider(event.id));

    final emoji = EventCategory.getEmoji(event.categoryKey);
    final categoryLabel = EventCategory.getLabel(event.categoryKey);
    final categoryColor = EventCategory.getColor(event.categoryKey);

    final isOngoing = event.status == 'ongoing';

    // Total days calculation
    final startNorm = DateTime(
      event.startDate.year,
      event.startDate.month,
      event.startDate.day,
    );
    int totalDays;
    String totalDaysText;

    if (event.endDate != null) {
      final endNorm = DateTime(
        event.endDate!.year,
        event.endDate!.month,
        event.endDate!.day,
      );
      totalDays = endNorm.difference(startNorm).inDays + 1;
      if (totalDays < 1) totalDays = 1;
      totalDaysText = '$totalDays ngày';
    } else {
      final now = DateTime.now();
      final currentNorm = DateTime(now.year, now.month, now.day);
      totalDays = currentNorm.difference(startNorm).inDays + 1;
      if (totalDays < 1) totalDays = 1;
      totalDaysText = '$totalDays ngày';
    }

    // Countdown calculation
    String countdownText;
    if (event.endDate != null) {
      final now = DateTime.now();
      final todayNormalized = DateTime(now.year, now.month, now.day);
      final endNormalized = DateTime(
        event.endDate!.year,
        event.endDate!.month,
        event.endDate!.day,
      );
      final diffDays = endNormalized.difference(todayNormalized).inDays;

      if (diffDays > 0) {
        countdownText = 'Còn $diffDays ngày';
      } else if (diffDays == 0) {
        countdownText = 'Hôm nay là ngày cuối của sự kiện';
      } else {
        countdownText = 'Đã kết thúc ${diffDays.abs()} ngày trước';
      }
    } else {
      countdownText = 'Không xác định ngày kết thúc';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Event Header Card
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
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 28)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(event.name, style: AppTextStyles.titleLarge),
                          const SizedBox(height: 2),
                          Text(
                            categoryLabel,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isOngoing
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : AppColors.textHint.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isOngoing ? 'Đang diễn ra' : 'Đã kết thúc',
                        style: TextStyle(
                          color: isOngoing
                              ? AppColors.primary
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24, color: AppColors.divider),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Khoảng thời gian',
                          style: AppTextStyles.bodyMedium,
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => _showEditDatesDialog(context, ref),
                          child: const Icon(
                            Icons.edit,
                            color: AppColors.primary,
                            size: 16,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      event.endDate != null
                          ? '${dateFormat.format(event.startDate)} - ${dateFormat.format(event.endDate!)}'
                          : 'Từ ${dateFormat.format(event.startDate)}',
                      style: AppTextStyles.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Tổng ngày', style: AppTextStyles.bodyMedium),
                    Text(totalDaysText, style: AppTextStyles.titleMedium),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Thời hạn', style: AppTextStyles.bodyMedium),
                    Text(
                      countdownText,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Loại ngân sách',
                      style: AppTextStyles.bodyMedium,
                    ),
                    Text(
                      event.isFixedBudget ? 'Cố định' : 'Linh hoạt',
                      style: AppTextStyles.titleMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Total Expense Metric Card
          totalExpenseAsync.when(
            data: (totalSpent) {
              final remaining = event.totalBudget - totalSpent;

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Tổng chi tiêu chung',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white24,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Chi tiêu chung',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${currencyFormat.format(totalSpent)} đ',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (event.isFixedBudget) ...[
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: event.totalBudget > 0
                              ? (totalSpent / event.totalBudget).clamp(0.0, 1.0)
                              : 0,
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Ngân sách tổng',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  GestureDetector(
                                    onTap: () =>
                                        _showEditBudgetDialog(context, ref),
                                    child: const Icon(
                                      Icons.edit,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${currencyFormat.format(event.totalBudget)} đ',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text(
                                'Còn lại',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '${currencyFormat.format(remaining)} đ',
                                style: TextStyle(
                                  color: remaining < 0
                                      ? const Color(0xFFFF8A80)
                                      : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),

          // Participants Card or Single Member Tracking Card
          participantsAsync.when(
            data: (participants) {
              if (participants.length <= 1) {
                // Single member event view
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Theo dõi sự kiện',
                        style: AppTextStyles.titleMedium,
                      ),
                      const Divider(height: 16, color: AppColors.divider),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Trạng thái',
                            style: AppTextStyles.bodyMedium,
                          ),
                          Text(
                            countdownText,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      if (participants.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Thành viên',
                              style: AppTextStyles.bodyMedium,
                            ),
                            Row(
                              children: [
                                Text(
                                  participants.first.emojiAvatar,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  (participants.first.name ==
                                              'Người tạo sự kiện' ||
                                          participants.first.name.isEmpty)
                                      ? 'Bạn Tuyền'
                                      : participants.first.name,
                                  style: AppTextStyles.titleMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              }

              // Multi member participants card
              return Container(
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
                        const Text(
                          'Thành viên tham gia',
                          style: AppTextStyles.titleMedium,
                        ),
                        Row(
                          children: [
                            if (isOngoing)
                              IconButton(
                                icon: const Icon(
                                  Icons.person_add_alt_1,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                onPressed: () =>
                                    _showAddParticipantDialog(context, ref),
                                tooltip: 'Thêm thành viên',
                              ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${participants.length} người',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 20, color: AppColors.divider),
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: participants.length,
                      separatorBuilder: (_, _) =>
                          const Divider(height: 12, color: AppColors.divider),
                      itemBuilder: (context, index) {
                        final p = participants[index];
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Text(
                                  p.emojiAvatar,
                                  style: const TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 10),
                                Text(p.name, style: AppTextStyles.bodyLarge),
                              ],
                            ),
                            if (event.isFixedBudget && p.personalBudget > 0)
                              Text(
                                'Chỉ tiêu: ${currencyFormat.format(p.personalBudget)} đ',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 24),

          // Action Buttons: End Event & Exit Event
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.exit_to_app, size: 18),
                  label: const Text('Thoát sự kiện'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.divider),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isOngoing
                      ? () => _confirmEndEvent(context, ref)
                      : null,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(isOngoing ? 'Kết thúc sự kiện' : 'Đã kết thúc'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFC8F8A),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.textHint,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _confirmEndEvent(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận kết thúc sự kiện'),
        content: Text(
          'Bạn có chắc muốn kết thúc sự kiện "${event.name}"? Sau khi kết thúc, không thể tạo hoặc chỉnh sửa thêm dữ liệu thuộc sự kiện này.',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final repo = ref.read(eventRepositoryProvider);
              await repo.endEvent(event.id);
              ref.invalidate(allEventsProvider);
              ref.invalidate(eventDetailProvider(event.id));

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Sự kiện "${event.name}" đã kết thúc.'),
                  ),
                );
              }
            },
            child: const Text(
              'Kết thúc',
              style: TextStyle(
                color: Color(0xFFFC8F8A),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
