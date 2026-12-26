import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/expense_category.dart';
import '../../../../data/repositories/expense_category_repository.dart';

class ExpenseCategoryManagementPage extends ConsumerWidget {
  const ExpenseCategoryManagementPage({super.key});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    ExpenseCategory? item,
  ) async {
    final name = TextEditingController(text: item?.label ?? '');
    final icon = TextEditingController(text: item?.emoji ?? '');
    try {
      final save = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            item == null ? 'Thêm danh mục chi tiêu' : 'Sửa danh mục chi tiêu',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Tên danh mục'),
              ),
              TextField(
                controller: icon,
                decoration: const InputDecoration(
                  labelText: 'Icon / emoji',
                  hintText: 'Nhập hoặc chọn emoji',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: ['🍽️', '🛒', '🚗', '🏠', '🎁', '💊', '📚', '✨']
                    .map(
                      (e) => ActionChip(
                        label: Text(e),
                        onPressed: () => icon.text = e,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Lưu'),
            ),
          ],
        ),
      );
      if (save != true) return;
      await ref
          .read(expenseCategoryRepositoryProvider)
          .save(key: item?.key, label: name.text, emoji: icon.text);
      ref.invalidate(expenseCategoriesProvider);
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu danh mục: $error')),
        );
    } finally {
      name.dispose();
      icon.dispose();
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    ExpenseCategory item,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa danh mục?'),
        content: Text(
          'Danh mục "${item.label}" đang được sử dụng sẽ được ẩn khỏi lựa chọn mới và giữ trong lịch sử.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final removed = await ref
          .read(expenseCategoryRepositoryProvider)
          .delete(item.key);
      ref.invalidate(expenseCategoriesProvider);
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              removed
                  ? 'Đã xóa danh mục'
                  : 'Đã ẩn danh mục; lịch sử được giữ nguyên',
            ),
          ),
        );
    } catch (error) {
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể xóa danh mục: $error')),
        );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(expenseCategoriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Danh mục chi tiêu')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: categories.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) =>
            Center(child: Text('Không thể tải danh mục: $error')),
        data: (items) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final item = items[index];
            return ListTile(
              leading: ExpenseCategoryAvatar(category: item),
              title: Text(item.label),
              subtitle: item.isActive
                  ? null
                  : const Text('Đã ẩn khỏi lựa chọn mới'),
              trailing: item.isActive
                  ? PopupMenuButton<String>(
                      onSelected: (action) => action == 'edit'
                          ? _edit(context, ref, item)
                          : _delete(context, ref, item),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Sửa')),
                        PopupMenuItem(value: 'delete', child: Text('Xóa')),
                      ],
                    )
                  : IconButton(
                      icon: const Icon(Icons.edit, color: AppColors.primary),
                      onPressed: () => _edit(context, ref, item),
                    ),
            );
          },
        ),
      ),
    );
  }
}
