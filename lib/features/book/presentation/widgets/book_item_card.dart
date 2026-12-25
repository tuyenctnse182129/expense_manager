import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:expense_manager/core/utils/book_utils.dart';
import 'package:expense_manager/features/book/domain/models/book.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

class BookItemCard extends StatelessWidget {
  final Book book;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Function(String newStatus)? onChangeStatus;
  final VoidCallback? onDelete;

  const BookItemCard({
    super.key,
    required this.book,
    this.onTap,
    this.onLongPress,
    this.onChangeStatus,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final country = book.country;
    final readingDays = BookUtils.calculateReadingDays(
      startDate: book.startDate,
      endDate: book.endDate,
      status: book.status,
    );

    Color statusColor;
    Color statusBgColor;
    String statusLabel;

    switch (book.status) {
      case 'reading':
        statusColor = BookColors.badgeReadingText;
        statusBgColor = BookColors.badgeReading;
        statusLabel = 'Đang đọc';
        break;
      case 'completed':
        statusColor = BookColors.badgeCompletedText;
        statusBgColor = BookColors.badgeCompleted;
        statusLabel = 'Đã đọc';
        break;
      case 'to_read':
      default:
        statusColor = BookColors.badgeToReadText;
        statusBgColor = BookColors.badgeToRead;
        statusLabel = 'Nên đọc';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: BookColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cover Image
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    width: 70,
                    height: 100,
                    color: BookColors.primaryLight.withValues(alpha: 0.2),
                    child: _buildCoverImage(),
                  ),
                ),
                const SizedBox(width: 12),

                // Book Information
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              book.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2C2C2C),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.authorsText,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (country != null)
                            _buildSmallTag(
                              '${country.flag} ${country.name}',
                              Colors.purple.shade50,
                              BookColors.primary,
                            ),
                          if (book.bookType != null)
                            _buildSmallTag(
                              book.bookType!.name,
                              Colors.blue.shade50,
                              Colors.blue.shade700,
                            ),
                          if (book.series != null)
                            _buildSmallTag(
                              book.series!.name,
                              Colors.indigo.shade50,
                              Colors.indigo.shade700,
                            ),
                          if (book.readingFormat != null)
                            _buildSmallTag(
                              book.readingFormat!.name,
                              Colors.orange.shade50,
                              Colors.orange.shade800,
                            ),
                          if (book.source != null)
                            _buildSmallTag(
                              book.source!.name,
                              Colors.teal.shade50,
                              Colors.teal.shade800,
                            ),
                        ],
                      ),
                      if (book.genres.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Thể loại: ${book.genresText}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (book.startDate != null || book.endDate != null)
                            Text(
                              _buildDateSubtitle(dateFormat),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          if (readingDays != null &&
                              book.status != 'to_read') ...[
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: BookColors.primaryLight.withValues(
                                  alpha: 0.2,
                                ),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '📖 ${BookUtils.formatReadingDays(readingDays)}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: BookColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Quick Action Checkbox / Menu
                Column(
                  children: [
                    if (book.status == 'to_read')
                      IconButton(
                        icon: const Icon(
                          Icons.radio_button_unchecked,
                          color: BookColors.primary,
                        ),
                        tooltip: 'Chuyển sang Đang đọc',
                        onPressed: () => onChangeStatus?.call('reading'),
                      )
                    else if (book.status == 'reading')
                      IconButton(
                        icon: const Icon(
                          Icons.check_circle_outline,
                          color: Colors.green,
                        ),
                        tooltip: 'Chuyển sang Đã đọc',
                        onPressed: () => onChangeStatus?.call('completed'),
                      ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        size: 20,
                        color: Colors.grey,
                      ),
                      onSelected: (value) {
                        if (value == 'delete') {
                          onDelete?.call();
                        } else if (onChangeStatus != null) {
                          onChangeStatus!(value);
                        }
                      },
                      itemBuilder: (context) => [
                        if (book.status != 'reading')
                          const PopupMenuItem(
                            value: 'reading',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.menu_book,
                                  size: 18,
                                  color: BookColors.primary,
                                ),
                                SizedBox(width: 8),
                                Text('Chuyển sang Đang đọc'),
                              ],
                            ),
                          ),
                        if (book.status != 'completed')
                          const PopupMenuItem(
                            value: 'completed',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 18,
                                  color: Colors.green,
                                ),
                                SizedBox(width: 8),
                                Text('Chuyển sang Đã đọc'),
                              ],
                            ),
                          ),
                        if (book.status != 'to_read')
                          const PopupMenuItem(
                            value: 'to_read',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.bookmark_outline,
                                  size: 18,
                                  color: Colors.orange,
                                ),
                                SizedBox(width: 8),
                                Text('Chuyển sang Nên đọc'),
                              ],
                            ),
                          ),
                        const PopupMenuDivider(),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline,
                                size: 18,
                                color: Colors.red,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Xóa sách',
                                style: TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCoverImage() {
    if (book.coverImagePath != null && book.coverImagePath!.isNotEmpty) {
      final file = File(book.coverImagePath!);
      if (file.existsSync()) {
        return Image.file(
          file,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildDefaultCoverPlaceholder(),
        );
      }
    }
    return _buildDefaultCoverPlaceholder();
  }

  Widget _buildDefaultCoverPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.menu_book, color: BookColors.primary, size: 30),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            book.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: BookColors.primaryDark,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildSmallTag(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  String _buildDateSubtitle(DateFormat dateFormat) {
    if (book.status == 'reading' && book.startDate != null) {
      return 'Đọc từ: ${dateFormat.format(book.startDate!)}';
    } else if (book.status == 'completed' && book.endDate != null) {
      return 'Hoàn thành: ${dateFormat.format(book.endDate!)}';
    } else if (book.startDate != null) {
      return 'Bắt đầu: ${dateFormat.format(book.startDate!)}';
    }
    return '';
  }
}
