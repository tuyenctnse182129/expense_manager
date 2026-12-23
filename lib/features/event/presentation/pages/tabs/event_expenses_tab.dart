import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../core/utils/event_category.dart';
import '../../../../../data/repositories/event_repository.dart';
import '../../controllers/event_controller.dart';
import '../../../domain/models/event.dart';
import '../../../domain/models/event_expense.dart';
import '../add_edit_event_expense_page.dart';

class EventExpensesTab extends ConsumerWidget {
  final Event event;

  const EventExpensesTab({super.key, required this.event});

  void _showExpenseDetailModal(
    BuildContext context,
    WidgetRef ref,
    EventExpense expense,
  ) {
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    final customCats =
        ref
            .read(
              customCategoriesProvider(
                EventCategoryFamilyKey(
                  eventId: event.id,
                  dm1Key: event.categoryKey,
                ),
              ),
            )
            .valueOrNull ??
        [];
    final dm2Cat = EventCategory.getDm2Category(
      event.categoryKey,
      expense.categoryKey,
      customCategories: customCats,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final contribsAsync = ref.watch(
            expenseContributionsProvider(expense.id),
          );
          final participantsAsync = ref.watch(
            eventParticipantsProvider(event.id),
          );

          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              dm2Cat.emoji,
                              style: const TextStyle(fontSize: 22),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                expense.title,
                                style: AppTextStyles.titleLarge,
                              ),
                              Text(
                                '${dm2Cat.label} • ${dateFormat.format(expense.date)}',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Divider(height: 24, color: AppColors.divider),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tổng số tiền chi tiêu:',
                        style: AppTextStyles.bodyLarge,
                      ),
                      Text(
                        '${currencyFormat.format(expense.amount)} đ',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Loại chi tiêu:',
                        style: AppTextStyles.bodyMedium,
                      ),
                      _buildTypeTag(expense),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (expense.isPersonal) ...[
                    participantsAsync.when(
                      data: (participants) {
                        if (participants.isEmpty)
                          return const SizedBox.shrink();
                        final owner = participants.firstWhere(
                          (p) => p.id == expense.ownerParticipantId,
                          orElse: () => participants.first,
                        );
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.person,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Người chi trả: ${owner.name}',
                                style: AppTextStyles.titleMedium,
                              ),
                            ],
                          ),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ] else ...[
                    const Text(
                      'Danh sách đóng góp thành viên:',
                      style: AppTextStyles.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    contribsAsync.when(
                      data: (contribs) {
                        if (contribs.isEmpty) {
                          return const Text('Chưa có thông tin đóng góp.');
                        }
                        return participantsAsync.when(
                          data: (participants) {
                            final pMap = {for (var p in participants) p.id: p};

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: contribs.length,
                              separatorBuilder: (_, _) => const Divider(
                                height: 12,
                                color: AppColors.divider,
                              ),
                              itemBuilder: (context, index) {
                                final c = contribs[index];
                                final pName =
                                    pMap[c.participantId]?.name ?? 'Thành viên';

                                Color statusColor = AppColors.positive;
                                String statusText = 'Thanh toán đủ';
                                if (c.status == 'partial') {
                                  statusColor = Colors.orange;
                                  statusText = 'Thanh toán 1 phần';
                                } else if (c.status == 'over') {
                                  statusColor = Colors.purple;
                                  statusText = 'Thanh toán dư';
                                }

                                return Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pName,
                                          style: AppTextStyles.titleMedium
                                              .copyWith(fontSize: 14),
                                        ),
                                        Container(
                                          margin: const EdgeInsets.only(top: 2),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: statusColor.withValues(
                                              alpha: 0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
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
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          'Đã góp: ${currencyFormat.format(c.paidAmount)} đ',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          'Nghĩa vụ: ${currencyFormat.format(c.costShare)} đ',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, _) => const SizedBox.shrink(),
                        );
                      },
                      loading: () => const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTypeTag(EventExpense expense) {
    String text = 'Chung';
    Color color = AppColors.primary;

    if (expense.isPersonal) {
      text = 'Cá nhân';
      color = Colors.blue;
    } else if (expense.isGroup) {
      text = 'Nhóm riêng';
      color = Colors.orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  void _confirmDeleteExpense(
    BuildContext context,
    WidgetRef ref,
    EventExpense expense,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa khoản chi'),
        content: Text(
          'Bạn có chắc muốn xóa khoản chi "${expense.title}"? Hành động này không thể hoàn tác.',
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
              await repo.deleteExpense(expense.id);
              ref.invalidate(eventExpensesProvider(event.id));
              ref.invalidate(eventTotalExpenseProvider(event.id));
              ref.invalidate(eventParticipantsProvider(event.id));
              ref.invalidate(eventAllContributionsProvider(event.id));

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Đã xóa khoản chi "${expense.title}"'),
                  ),
                );
              }
            },
            child: const Text(
              'Xóa',
              style: TextStyle(color: AppColors.negative),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expensesAsync = ref.watch(eventExpensesProvider(event.id));
    final customCatsAsync = ref.watch(
      customCategoriesProvider(
        EventCategoryFamilyKey(eventId: event.id, dm1Key: event.categoryKey),
      ),
    );
    final customCats = customCatsAsync.valueOrNull ?? [];
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      body: expensesAsync.when(
        data: (expenses) {
          if (expenses.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(32.0),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.receipt_long,
                        size: 64,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Chưa có khoản chi tiêu nào',
                      style: AppTextStyles.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Bấm "Thêm chi tiêu" để ghi nhận các khoản chi chung, cá nhân hoặc nhóm trong sự kiện "${event.name}".',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: expenses.length,
            itemBuilder: (context, index) {
              final exp = expenses[index];
              final dm2Cat = EventCategory.getDm2Category(
                event.categoryKey,
                exp.categoryKey,
                customCategories: customCats,
              );

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: 0,
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: InkWell(
                  onTap: () => _showExpenseDetailModal(context, ref, exp),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            dm2Cat.emoji,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                exp.title,
                                style: AppTextStyles.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${dm2Cat.label} • ${dateFormat.format(exp.date)}',
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '- ${currencyFormat.format(exp.amount)} đ',
                              style: const TextStyle(
                                color: AppColors.negative,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 4),
                            _buildTypeTag(exp),
                          ],
                        ),
                        if (!event.isEnded) ...[
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                            onSelected: (val) {
                              if (val == 'edit') {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        AddEditEventExpensePage(
                                          event: event,
                                          expense: exp,
                                        ),
                                  ),
                                );
                              } else if (val == 'delete') {
                                _confirmDeleteExpense(context, ref, exp);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Row(
                                  children: [
                                    Icon(Icons.edit, size: 18),
                                    SizedBox(width: 8),
                                    Text('Sửa'),
                                  ],
                                ),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete,
                                      size: 18,
                                      color: AppColors.negative,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Xóa',
                                      style: TextStyle(
                                        color: AppColors.negative,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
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
      floatingActionButton: event.isEnded
          ? null
          : FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddEditEventExpensePage(event: event),
                  ),
                );
              },
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Thêm chi tiêu'),
            ),
    );
  }
}
