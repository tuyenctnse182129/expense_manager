import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/backup_service.dart';
import '../../../../core/utils/full_backup_service.dart';
import '../../../../core/utils/json_full_backup_service.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../event/presentation/controllers/event_controller.dart';
import '../../../book/presentation/controllers/book_controller.dart';
import '../../../../data/repositories/expense_category_repository.dart';
import 'expense_category_management_page.dart';

class SettingsDataPage extends ConsumerWidget {
  const SettingsDataPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dữ liệu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Danh mục', style: AppTextStyles.titleMedium),
            ),
          ),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            child: ListTile(
              leading: const Icon(
                Icons.category_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Chi tiêu', style: AppTextStyles.bodyLarge),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ExpenseCategoryManagementPage(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Dữ liệu', style: AppTextStyles.titleMedium),
            ),
          ),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              children: [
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
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Xuất dữ liệu (Backup)'),
                        content: const Text(
                          'Tạo file sao lưu dữ liệu hiện tại?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.pop(dialogContext, false),
                            child: const Text('Hủy'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(dialogContext, true),
                            child: const Text('Xuất dữ liệu'),
                          ),
                        ],
                      ),
                    );
                    if (confirmed != true || !context.mounted) return;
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
                        ref.invalidate(expenseCategoriesProvider);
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
                          'Hành động này sẽ xóa vĩnh viễn dữ liệu ngân sách gồm chu kỳ, chi tiêu và lịch sử ngân sách. Dữ liệu Sách và các mini app khác không bị xóa. Không thể hoàn tác.',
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
        ],
      ),
    );
  }
}
