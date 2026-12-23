import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/event_category.dart';
import '../../../../data/repositories/event_repository.dart';
import '../controllers/event_controller.dart';
import '../../domain/models/event.dart';
import 'create_event_page.dart';
import 'event_mini_app_page.dart';

class EventListPage extends ConsumerWidget {
  const EventListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(allEventsProvider);
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Sự kiện')),
      body: eventsAsync.when(
        data: (events) {
          if (events.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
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
                        Icons.event_note_outlined,
                        size: 64,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Chưa có sự kiện nào',
                      style: AppTextStyles.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tạo sự kiện để theo dõi chi tiêu, danh sách cần làm và báo cáo riêng biệt cho chuyến đi, tiệc sinh nhật, lễ hội...',
                      style: AppTextStyles.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CreateEventPage(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Tạo sự kiện ngay'),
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
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              final emoji = EventCategory.getEmoji(event.categoryKey);
              final categoryLabel = EventCategory.getLabel(event.categoryKey);
              final categoryColor = EventCategory.getColor(event.categoryKey);

              final isOngoing = event.status == 'ongoing';

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 0,
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            EventMiniAppPage(eventId: event.id),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: categoryColor.withValues(alpha: 0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    event.name,
                                    style: AppTextStyles.titleMedium.copyWith(
                                      fontSize: 18,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    categoryLabel,
                                    style: AppTextStyles.bodyMedium.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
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
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.negative,
                                size: 20,
                              ),
                              onPressed: () {
                                _confirmDeleteEvent(context, ref, event);
                              },
                            ),
                          ],
                        ),
                        const Divider(height: 20, color: AppColors.divider),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month_outlined,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  event.endDate != null
                                      ? '${dateFormat.format(event.startDate)} - ${dateFormat.format(event.endDate!)}'
                                      : 'Từ ${dateFormat.format(event.startDate)}',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              event.isFixedBudget
                                  ? 'Cố định: ${currencyFormat.format(event.totalBudget)} đ'
                                  : 'Ngân sách linh hoạt',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: event.isFixedBudget
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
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
        error: (err, _) =>
            Center(child: Text('Lỗi tải danh sách sự kiện: $err')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateEventPage()),
          );
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tạo sự kiện'),
      ),
    );
  }

  void _confirmDeleteEvent(BuildContext context, WidgetRef ref, Event event) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa sự kiện'),
        content: Text(
          'Bạn có chắc muốn xóa sự kiện "${event.name}" và toàn bộ dữ liệu thuộc sự kiện này? Hành động này không thể hoàn tác.',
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
              await repo.deleteEvent(event.id);
              ref.invalidate(allEventsProvider);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã xóa sự kiện "${event.name}"')),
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
}
