import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:package_info_plus/package_info_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/backup_service.dart';
import '../../../../core/utils/full_backup_service.dart';
import '../../../../core/utils/json_full_backup_service.dart';
import '../../../../core/database/app_database.dart';
import '../../../budget/presentation/pages/create_budget_cycle_page.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../event/presentation/controllers/event_controller.dart';
import '../../../event/presentation/pages/event_list_page.dart';
import '../../../book/presentation/pages/book_mini_app_page.dart';
import '../../../book/presentation/controllers/book_controller.dart';
import '../../../notebook/presentation/pages/notebook_mini_app_page.dart';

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
                    Icons.menu_book_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Sổ tay', style: AppTextStyles.bodyLarge),
                  subtitle: const Text(
                    'Công thức và số đo cá nhân',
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
                    Icons.upload_file,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Xuất dữ liệu (Backup)',
                    style: AppTextStyles.bodyLarge,
                  ),
                  onTap: () async {
                    try {
                      final db = ref.read(databaseProvider);
                      final bytes = Uint8List.fromList(
                        utf8.encode(await JsonFullBackupService(db).create()),
                      );

                      final timestamp = DateFormat('yyyyMMdd_HHmmss')
                          .format(DateTime.now());
                      final fileName = 'momoji_backup_$timestamp.json';

                      final resultPath = await FilePicker.platform.saveFile(
                        dialogTitle: 'Chọn vị trí lưu file backup',
                        fileName: fileName,
                        bytes: bytes,
                      );

                      if (resultPath == null) {
                        return;
                      }

                      final file = File(resultPath);
                      if (!await file.exists() || (await file.length()) == 0) {
                        await file.writeAsBytes(bytes);
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Đã xuất file backup thành công tại: $resultPath',
                            ),
                            backgroundColor: AppColors.positive,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Xuất dữ liệu thất bại: $e'),
                            backgroundColor: AppColors.negative,
                          ),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(Icons.download, color: AppColors.primary),
                  title: const Text(
                    'Nạp dữ liệu (Restore)',
                    style: AppTextStyles.bodyLarge,
                  ),
                  onTap: () async {
                    try {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['json', 'momoji'],
                        withData: true,
                      );

                      if (result == null || result.files.isEmpty) {
                        return;
                      }

                      final pickedFile = result.files.first;
                      final Uint8List? backupBytes =
                          pickedFile.bytes ??
                          (pickedFile.path == null
                              ? null
                              : await File(pickedFile.path!).readAsBytes());
                      if (backupBytes == null || backupBytes.isEmpty) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'File được chọn rỗng hoặc không đọc được.',
                              ),
                              backgroundColor: AppColors.negative,
                            ),
                          );
                        }
                        return;
                      }

                      final db = ref.read(databaseProvider);
                      final isJson =
                          pickedFile.extension?.toLowerCase() == 'json';
                      final jsonText = isJson ? utf8.decode(backupBytes) : '';
                      final decodedJson = isJson ? jsonDecode(jsonText) : null;
                      final isFullJson =
                          decodedJson is Map &&
                          decodedJson['format'] == 'momoji-full-json';
                      final isLegacy = isJson && !isFullJson;
                      final isValid = isFullJson
                          ? await JsonFullBackupService(db)
                                .inspect(jsonText)
                                .then((_) => true)
                          : isLegacy
                          ? BackupService(db).validateJsonBackup(jsonText)
                          : await FullBackupService(db)
                                .inspect(backupBytes)
                                .then((_) => true);

                      if (!isValid) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'File dữ liệu không hợp lệ hoặc không phải định dạng backup.',
                              ),
                              backgroundColor: AppColors.negative,
                            ),
                          );
                        }
                        return;
                      }

                      if (!context.mounted) return;
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Xác nhận khôi phục dữ liệu'),
                          content: Text(
                            isLegacy
                                ? 'Backup JSON cũ không chứa dữ liệu Sổ tay. Dữ liệu Momoji, Sự kiện và Sách sẽ được thay thế; Sổ tay hiện tại được giữ nguyên. Tiếp tục?'
                                : 'Dữ liệu Momoji, Sự kiện, Sách và Sổ tay hiện tại sẽ được thay thế. Tiếp tục?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Hủy'),
                            ),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Nạp dữ liệu'),
                            ),
                          ],
                        ),
                      );

                      if (confirmed != true) return;

                      final success = isFullJson
                          ? await JsonFullBackupService(db)
                                .restore(jsonText)
                                .then((_) => true)
                          : isLegacy
                          ? await BackupService(db).restoreFromJson(jsonText)
                          : await FullBackupService(db)
                                .restore(backupBytes)
                                .then((_) => true);

                      if (success) {
                        ref.invalidate(activeBudgetCycleProvider);
                        ref.invalidate(allBudgetCyclesProvider);
                        ref.invalidate(allEventsProvider);
                        ref.invalidate(eventDetailProvider);
                        ref.invalidate(eventExpensesProvider);
                        ref.invalidate(readingBooksProvider);
                        ref.invalidate(toReadBooksProvider);
                        ref.invalidate(completedBooksProvider);
                      }

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success ? 'Nạp dữ liệu thành công!' : 'Nạp dữ liệu thất bại. Dữ liệu hiện tại được giữ nguyên.',
                            ),
                            backgroundColor: success
                                ? AppColors.positive
                                : AppColors.negative,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Lỗi khi nạp dữ liệu: $e'),
                            backgroundColor: AppColors.negative,
                          ),
                        );
                      }
                    }
                  },
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.currency_exchange,
                    color: AppColors.primary,
                  ),
                  title: const Text(
                    'Đơn vị tiền tệ',
                    style: AppTextStyles.bodyLarge,
                  ),
                  trailing: const Text(
                    'VND (đ)',
                    style: AppTextStyles.bodyMedium,
                  ),
                  onTap: () {},
                ),
                const Divider(height: 1, color: AppColors.divider),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever,
                    color: AppColors.negative,
                  ),
                  title: const Text(
                    'Xóa toàn bộ dữ liệu',
                    style: TextStyle(color: AppColors.negative, fontSize: 16),
                  ),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Xóa toàn bộ dữ liệu?'),
                        content: const Text(
                          'Hành động này sẽ xóa vĩnh viễn tất cả chu kỳ ngân sách, chi tiêu và lịch sử. Không thể hoàn tác.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Hủy'),
                          ),
                          TextButton(
                            onPressed: () async {
                              final repo = ref.read(budgetRepositoryProvider);
                              await repo.deleteAllData();
                              ref.invalidate(activeBudgetCycleProvider);
                              ref.invalidate(allBudgetCyclesProvider);
                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Đã xóa toàn bộ dữ liệu thành công.',
                                    ),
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
                  },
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
            content: SizedBox(
              width: double.maxFinite,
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
                        title: Text(
                          '${dateFormat.format(cycle.startDate)} - ${dateFormat.format(cycle.endDate)}',
                          style: AppTextStyles.titleMedium,
                        ),
                        subtitle: Text(
                          'Trạng thái: ${cycle.status == 'active' ? 'Đang hoạt động' : 'Đã kết thúc'}',
                          style: AppTextStyles.bodyMedium,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected)
                              const Icon(
                                Icons.check_circle,
                                color: AppColors.primary,
                              ),
                            IconButton(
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
