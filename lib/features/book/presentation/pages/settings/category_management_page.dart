import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:expense_manager/data/repositories/book_repository.dart';
import 'package:expense_manager/features/book/domain/models/book_category_item.dart';
import 'package:expense_manager/features/book/presentation/controllers/book_controller.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

class CategoryManagementPage extends ConsumerWidget {
  final String categoryType;
  final String categoryTitle;

  const CategoryManagementPage({
    super.key,
    required this.categoryType,
    required this.categoryTitle,
  });

  Future<void> _showAddCategoryDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Thêm $categoryTitle mới'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Nhập tên $categoryTitle',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: BookColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      final repo = ref.read(bookRepositoryProvider);
      if (categoryType == 'genres') {
        await repo.addCustomGenre(name);
      } else if (categoryType == 'book_types') {
        await repo.addCustomBookType(name);
      } else if (categoryType == 'reading_formats') {
        await repo.addCustomReadingFormat(name);
      } else if (categoryType == 'book_sources') {
        await repo.addCustomBookSource(name);
      }
      refreshAllBookProviders(ref);
    }
  }

  Future<void> _showRenameDialog(
    BuildContext context,
    WidgetRef ref,
    BookCategoryItem item,
  ) async {
    final controller = TextEditingController(text: item.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Đổi tên $categoryTitle'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: BookColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty && newName != item.name) {
      final repo = ref.read(bookRepositoryProvider);
      await repo.renameCategory(categoryType, item.id, newName);
      refreshAllBookProviders(ref);
    }
  }

  Future<void> _toggleHideCategory(
    BuildContext context,
    WidgetRef ref,
    BookCategoryItem item,
  ) async {
    final repo = ref.read(bookRepositoryProvider);
    await repo.toggleCategoryHidden(categoryType, item.id, !item.isHidden);
    refreshAllBookProviders(ref);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !item.isHidden
                ? 'Đã ẩn "${item.name}". Sách cũ vẫn giữ nguyên thông tin này.'
                : 'Đã hiện "${item.name}".',
          ),
        ),
      );
    }
  }

  Future<void> _handleDeleteCategory(
    BuildContext context,
    WidgetRef ref,
    BookCategoryItem item,
    int usageCount,
  ) async {
    if (item.isDefault) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Không thể xóa'),
          content: Text(
            '"${item.name}" là danh mục mặc định của ứng dụng nên không thể xóa vĩnh viễn. Bạn có thể chọn Ẩn để không hiển thị trong danh sách lựa chọn mới.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _toggleHideCategory(context, ref, item);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BookColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ẩn danh mục'),
            ),
          ],
        ),
      );
      return;
    }

    if (usageCount > 0) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Không thể xóa'),
          content: Text(
            '"${item.name}" đang được $usageCount cuốn sách trong tủ sách sử dụng. Để bảo vệ dữ liệu sách cũ không bị mất, bạn hãy chọn Ẩn danh mục này thay vì Xóa.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _toggleHideCategory(context, ref, item);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BookColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ẩn danh mục'),
            ),
          ],
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa vĩnh viễn'),
        content: Text(
          'Bạn có chắc muốn xóa vĩnh viễn danh mục tùy chỉnh "${item.name}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa vĩnh viễn'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(bookRepositoryProvider);
      await repo.deleteCustomCategory(categoryType, item.id);
      refreshAllBookProviders(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã xóa vĩnh viễn "${item.name}"')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(
      categoryManagementListProvider(categoryType),
    );

    return Scaffold(
      backgroundColor: BookColors.background,
      appBar: AppBar(
        title: Text('Quản lý $categoryTitle'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: BookColors.primary),
            tooltip: 'Thêm mới',
            onPressed: () => _showAddCategoryDialog(context, ref),
          ),
        ],
      ),
      body: categoriesAsync.when(
        data: (categories) {
          if (categories.isEmpty) {
            return const Center(child: Text('Chưa có danh mục nào'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final meta = categories[index];
              final item = meta['item'] as BookCategoryItem;
              final usageCount = meta['usageCount'] as int;

              return Container(
                decoration: BoxDecoration(
                  color: item.isHidden ? Colors.grey.shade100 : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ListTile(
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: item.isHidden
                                ? Colors.grey.shade600
                                : const Color(0xFF222222),
                            decoration: item.isHidden
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                        ),
                      ),
                      if (item.isDefault)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Mặc định',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ),
                      if (item.isHidden)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Đã ẩn',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                    ],
                  ),
                  subtitle: Text(
                    'Đang dùng: $usageCount cuốn sách',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          item.isHidden
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: item.isHidden
                              ? Colors.grey
                              : BookColors.primary,
                          size: 20,
                        ),
                        tooltip: item.isHidden ? 'Hiện' : 'Ẩn',
                        onPressed: () =>
                            _toggleHideCategory(context, ref, item),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: 20,
                          color: Colors.grey,
                        ),
                        tooltip: 'Đổi tên',
                        onPressed: () => _showRenameDialog(context, ref, item),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          size: 20,
                          color: (item.isDefault || usageCount > 0)
                              ? Colors.grey.shade400
                              : Colors.red,
                        ),
                        tooltip: 'Xóa',
                        onPressed: () => _handleDeleteCategory(
                          context,
                          ref,
                          item,
                          usageCount,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: BookColors.primary),
        ),
        error: (err, _) => Center(child: Text('Lỗi tải danh mục: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddCategoryDialog(context, ref),
        backgroundColor: BookColors.accent,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
