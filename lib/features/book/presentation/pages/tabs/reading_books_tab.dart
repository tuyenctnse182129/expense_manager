import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:expense_manager/data/repositories/book_repository.dart';
import 'package:expense_manager/features/book/domain/models/book.dart';
import 'package:expense_manager/features/book/presentation/controllers/book_controller.dart';
import 'package:expense_manager/features/book/presentation/pages/add_edit_book_page.dart';
import 'package:expense_manager/features/book/presentation/pages/book_detail_page.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';
import 'package:expense_manager/features/book/presentation/widgets/book_item_card.dart';
import 'package:expense_manager/features/book/presentation/widgets/book_search_filter_bar.dart';

class ReadingBooksTab extends ConsumerWidget {
  const ReadingBooksTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksAsync = ref.watch(readingBooksProvider);

    return Column(
      children: [
        const BookSearchFilterBar(),
        Expanded(
          child: booksAsync.when(
            data: (books) {
              if (books.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.menu_book_outlined,
                        size: 70,
                        color: BookColors.primary.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Chưa có cuốn sách nào đang đọc',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Nhấn "Thêm sách" bên dưới để bắt đầu tủ sách nhé! 📖✨',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(readingBooksProvider);
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: books.length,
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return Dismissible(
                      key: ValueKey('book_${book.id}'),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.only(right: 20),
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          color: Colors.red.shade400,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: const [
                            Icon(
                              Icons.delete_outline,
                              color: Colors.white,
                              size: 24,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Xóa',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Xác nhận xóa sách'),
                            content: Text(
                              'Bạn có chắc muốn xóa cuốn sách "${book.title}" khỏi tủ sách?',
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
                                child: const Text('Xóa'),
                              ),
                            ],
                          ),
                        );
                      },
                      onDismissed: (_) async {
                        final repo = ref.read(bookRepositoryProvider);
                        await repo.deleteBook(book.id);
                        refreshAllBookProviders(ref);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Đã xóa cuốn sách "${book.title}"'),
                            ),
                          );
                        }
                      },
                      child: BookItemCard(
                        book: book,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookDetailPage(bookId: book.id),
                            ),
                          );
                        },
                        onLongPress: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AddEditBookPage(book: book),
                            ),
                          );
                        },
                        onChangeStatus: (newStatus) async {
                          final repo = ref.read(bookRepositoryProvider);
                          await repo.updateBookStatus(book.id, newStatus);
                          refreshAllBookProviders(ref);
                        },
                        onDelete: () => _confirmDeleteBook(context, ref, book),
                      ),
                    );
                  },
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: BookColors.primary),
            ),
            error: (err, _) => Center(child: Text('Lỗi tải danh sách: $err')),
          ),
        ),
      ],
    );
  }

  void _confirmDeleteBook(BuildContext context, WidgetRef ref, Book book) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa sách'),
        content: Text(
          'Bạn có chắc muốn xóa cuốn sách "${book.title}" khỏi tủ sách?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final repo = ref.read(bookRepositoryProvider);
              await repo.deleteBook(book.id);
              refreshAllBookProviders(ref);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }
}
