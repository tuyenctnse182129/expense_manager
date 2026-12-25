import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:expense_manager/core/utils/book_utils.dart';
import 'package:expense_manager/data/repositories/book_repository.dart';
import 'package:expense_manager/features/book/domain/models/book.dart';
import 'package:expense_manager/features/book/presentation/controllers/book_controller.dart';
import 'package:expense_manager/features/book/presentation/pages/add_edit_book_page.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

class BookDetailPage extends ConsumerWidget {
  final int bookId;

  const BookDetailPage({super.key, required this.bookId});

  Future<void> _handleStatusChange(
    BuildContext context,
    WidgetRef ref,
    Book book,
    String targetStatus,
  ) async {
    if (book.status == targetStatus) return;

    bool needsConfirmation = false;
    String warningMessage = '';

    if (book.status == 'reading' &&
        targetStatus == 'to_read' &&
        book.startDate != null) {
      needsConfirmation = true;
      warningMessage =
          'Chuyển trạng thái về "Nên đọc" sẽ giữ lại thông tin ngày bắt đầu hiện tại (${DateFormat('dd/MM/yyyy').format(book.startDate!)}). Bạn có muốn tiếp tục?';
    } else if (book.status == 'completed' &&
        targetStatus != 'completed' &&
        book.endDate != null) {
      needsConfirmation = true;
      warningMessage = 'Chuyển từ "Đã đọc" sang trạng thái khác sẽ giữ nguyên ngày bắt đầu và kết thúc đã ghi nhận. Bạn có muốn tiếp tục?';
    }

    if (needsConfirmation) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Xác nhận đổi trạng thái'),
          content: Text(warningMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: BookColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Đồng ý'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    final repo = ref.read(bookRepositoryProvider);
    await repo.updateBookStatus(book.id, targetStatus);
    refreshAllBookProviders(ref);

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã chuyển trạng thái sách thành công!'),
          backgroundColor: BookColors.primary,
        ),
      );
    }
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

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Đã xóa sách khỏi tủ sách')),
                );
                Navigator.pop(context); // Return to book list
              }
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookAsync = ref.watch(bookDetailProvider(bookId));
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Scaffold(
      backgroundColor: BookColors.background,
      appBar: AppBar(
        title: const Text('Chi tiết sách'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          bookAsync.when(
            data: (book) {
              if (book == null) return const SizedBox.shrink();
              return Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: BookColors.primary,
                    ),
                    tooltip: 'Chỉnh sửa',
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddEditBookPage(book: book),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    tooltip: 'Xóa sách',
                    onPressed: () => _confirmDeleteBook(context, ref, book),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: bookAsync.when(
        data: (book) {
          if (book == null) {
            return const Center(
              child: Text('Không tìm thấy thông tin cuốn sách.'),
            );
          }

          final country = book.country;
          final readingDays = BookUtils.calculateReadingDays(
            startDate: book.startDate,
            endDate: book.endDate,
            status: book.status,
          );

          String statusText;
          Color statusColor;
          Color statusBgColor;

          switch (book.status) {
            case 'reading':
              statusText = 'Đang đọc';
              statusColor = BookColors.badgeReadingText;
              statusBgColor = BookColors.badgeReading;
              break;
            case 'completed':
              statusText = 'Đã đọc';
              statusColor = BookColors.badgeCompletedText;
              statusBgColor = BookColors.badgeCompleted;
              break;
            case 'to_read':
            default:
              statusText = 'Nên đọc';
              statusColor = BookColors.badgeToReadText;
              statusBgColor = BookColors.badgeToRead;
              break;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Header with Cover Image & Title
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Cover Image
                    Center(
                      child: Container(
                        width: 120,
                        height: 170,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child:
                              book.coverImagePath != null &&
                                  book.coverImagePath!.isNotEmpty &&
                                  File(book.coverImagePath!).existsSync()
                              ? Image.file(
                                  File(book.coverImagePath!),
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: BookColors.primaryLight.withValues(
                                    alpha: 0.2,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.menu_book,
                                        size: 48,
                                        color: BookColors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Title
                    Text(
                      book.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF222222),
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Authors
                    Text(
                      book.authorsText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Status Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick Status Transition Actions
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatusActionButton(
                      context: context,
                      ref: ref,
                      book: book,
                      targetStatus: 'to_read',
                      label: 'Nên đọc',
                      icon: Icons.bookmark_outline,
                      color: BookColors.badgeToReadText,
                    ),
                    _buildStatusActionButton(
                      context: context,
                      ref: ref,
                      book: book,
                      targetStatus: 'reading',
                      label: 'Đang đọc',
                      icon: Icons.menu_book,
                      color: BookColors.badgeReadingText,
                    ),
                    _buildStatusActionButton(
                      context: context,
                      ref: ref,
                      book: book,
                      targetStatus: 'completed',
                      label: 'Đã đọc',
                      icon: Icons.check_circle_outline,
                      color: BookColors.badgeCompletedText,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Detail Properties
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Thông tin chi tiết',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF333333),
                      ),
                    ),
                    const Divider(height: 20),

                    _buildInfoRow(
                      'Thể loại',
                      book.genres.isNotEmpty ? book.genresText : 'Chưa nhập',
                      Icons.category_outlined,
                    ),
                    _buildInfoRow(
                      'Dạng sách',
                      book.bookType?.name ?? 'Chưa nhập',
                      Icons.book_outlined,
                    ),
                    _buildInfoRow(
                      'Bộ sách',
                      book.series?.name ?? 'Không thuộc bộ nào',
                      Icons.library_books_outlined,
                    ),
                    _buildInfoRow(
                      'Hình thức đọc',
                      book.readingFormat?.name ?? 'Chưa nhập',
                      Icons.chrome_reader_mode_outlined,
                    ),
                    _buildInfoRow(
                      'Nguồn đọc',
                      book.source?.name ?? 'Chưa nhập',
                      Icons.storefront_outlined,
                    ),
                    _buildInfoRow(
                      'Quốc gia',
                      country != null
                          ? '${country.flag} ${country.name}'
                          : 'Chưa chọn',
                      Icons.public_outlined,
                    ),
                    _buildInfoRow(
                      'Số trang',
                      book.pageCount != null && book.pageCount! > 0
                          ? '${book.pageCount} trang'
                          : 'Chưa nhập',
                      Icons.find_in_page_outlined,
                    ),
                    _buildInfoRow(
                      'Ngày bắt đầu',
                      book.startDate != null
                          ? dateFormat.format(book.startDate!)
                          : 'Chưa có dữ liệu',
                      Icons.calendar_today_outlined,
                    ),
                    _buildInfoRow(
                      'Ngày kết thúc',
                      book.endDate != null
                          ? dateFormat.format(book.endDate!)
                          : 'Chưa có dữ liệu',
                      Icons.event_available_outlined,
                    ),
                    _buildInfoRow(
                      'Số ngày đọc',
                      BookUtils.formatReadingDays(readingDays),
                      Icons.timer_outlined,
                      isHighlight: readingDays != null,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: BookColors.primary),
        ),
        error: (err, _) => Center(child: Text('Lỗi tải thông tin sách: $err')),
      ),
    );
  }

  Widget _buildStatusActionButton({
    required BuildContext context,
    required WidgetRef ref,
    required Book book,
    required String targetStatus,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = book.status == targetStatus;

    return InkWell(
      onTap: () => _handleStatusChange(context, ref, book, targetStatus),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value,
    IconData icon, {
    bool isHighlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: BookColors.primary),
          const SizedBox(width: 10),
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                color: isHighlight
                    ? BookColors.primaryDark
                    : const Color(0xFF222222),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
