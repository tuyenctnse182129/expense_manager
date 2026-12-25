import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../budget/presentation/pages/create_budget_cycle_page.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../event/presentation/pages/event_list_page.dart';
import '../../../book/presentation/pages/book_mini_app_page.dart';
import '../../../notebook/presentation/pages/notebook_mini_app_page.dart';
import 'settings_data_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.add_circle_outline,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Tạo chu kỳ ngân sách mới',
                    style: AppTextStyles.bodyLarge,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CreateBudgetCyclePage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.history_toggle_off,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Lịch sử ngân sách',
                    style: AppTextStyles.bodyLarge,
                  ),
                  subtitle: const Text(
                    'Xem và chọn chu kỳ ngân sách cũ / hiện tại',
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () {
                    _showBudgetHistoryDialog(context, ref);
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.event_note,
                    color: AppColors.primary,
                  ),
                  title: const Text('Sự kiện', style: AppTextStyles.bodyLarge),
                  subtitle: const Text(
                    'Quản lý danh sách các sự kiện',
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EventListPage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.menu_book,
                    color: AppColors.primary,
                  ),
                  title: const Text('Sách', style: AppTextStyles.bodyLarge),
                  subtitle: const Text(
                    'Quản lý tủ sách cá nhân',
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const BookMiniAppPage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.book_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Sổ tay', style: AppTextStyles.bodyLarge),
                  subtitle: const Text(
                    'Công thức món ăn và số đo cá nhân',
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotebookMiniAppPage(),
                    ),
                  ),
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.storage_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Dữ liệu', style: AppTextStyles.bodyLarge),
                  subtitle: const Text(
                    'Sao lưu, khôi phục và xóa dữ liệu',
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsDataPage()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              children: [
                FutureBuilder<PackageInfo>(
                  future: PackageInfo.fromPlatform(),
                  builder: (context, snapshot) {
                    final version = snapshot.hasData
                        ? snapshot.data!.version
                        : '1.1.0';
                    return ListTile(
                      leading: const Icon(
                        Icons.info_outline,
                        color: AppColors.primary,
                      ),
                      title: const Text(
                        'Phiên bản ứng dụng',
                        style: AppTextStyles.bodyLarge,
                      ),
                      trailing: Text(version, style: AppTextStyles.bodyMedium),
                      onTap: () {},
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCycle(
    BuildContext context,
    WidgetRef ref,
    BudgetCycle cycle,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final dateRangeText =
        '${dateFormat.format(cycle.startDate)} - ${dateFormat.format(cycle.endDate)}';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Bạn có chắc muốn xóa chu kỳ ngân sách này?',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Khoảng thời gian: $dateRangeText',
              style: AppTextStyles.titleMedium,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(budgetCycleNotifierProvider.notifier)
                  .deleteBudgetCycle(cycle.id);

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Đã xóa chu kỳ $dateRangeText')),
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

  void _showBudgetHistoryDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final cyclesAsync = ref.watch(allBudgetCyclesProvider);
          final selectedId = ref.watch(selectedBudgetCycleIdProvider);
          final dateFormat = DateFormat('dd/MM/yyyy');

          return AlertDialog(
            title: const Text(
              'Lịch sử ngân sách',
              style: AppTextStyles.titleLarge,
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 24,
            ),
            content: SizedBox(
              width: 520,
              child: cyclesAsync.when(
                data: (cycles) {
                  if (cycles.isEmpty) {
                    return const Text(
                      'Chưa có chu kỳ ngân sách nào.',
                      style: AppTextStyles.bodyMedium,
                    );
                  }
                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: cycles.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final cycle = cycles[index];
                      final isSelected =
                          selectedId == cycle.id ||
                          (selectedId == null && cycle.status == 'active');
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Row(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  dateFormat.format(cycle.startDate),
                                  style: AppTextStyles.titleMedium,
                                ),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4),
                              child: Text('–'),
                            ),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  dateFormat.format(cycle.endDate),
                                  style: AppTextStyles.titleMedium,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '💫 ${cycle.status == 'active' ? 'Đang hoạt động' : 'Đã kết thúc'}',
                          style: AppTextStyles.bodyMedium,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected)
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                                size: 20,
                              ),
                            IconButton(
                              padding: const EdgeInsets.only(left: 8),
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.negative,
                                size: 20,
                              ),
                              onPressed: () {
                                _confirmDeleteCycle(context, ref, cycle);
                              },
                            ),
                          ],
                        ),
                        onTap: () {
                          ref
                                  .read(selectedBudgetCycleIdProvider.notifier)
                                  .state =
                              cycle.id;
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Đã chuyển sang chu kỳ ${dateFormat.format(cycle.startDate)} - ${dateFormat.format(cycle.endDate)}',
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (_, _) => const Text('Lỗi tải lịch sử ngân sách'),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  ref.read(selectedBudgetCycleIdProvider.notifier).state = null;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Đã chuyển về chu kỳ hiện tại đang hoạt động',
                      ),
                    ),
                  );
                },
                child: const Text('Về chu kỳ hiện tại'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Đóng'),
              ),
            ],
          );
        },
      ),
    );
  }
}
