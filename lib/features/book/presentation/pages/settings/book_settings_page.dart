import 'package:flutter/material.dart';

import 'package:expense_manager/features/book/presentation/pages/settings/category_management_page.dart';

import 'book_lookup_management_page.dart';

import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

class BookSettingsPage extends StatelessWidget {
  const BookSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BookColors.background,
      appBar: AppBar(
        title: const Text('Cài đặt Sách'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.public_outlined,
                    color: BookColors.primary,
                  ),
                  title: const Text('Quản lý quốc gia'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const BookLookupManagementPage(countries: true),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.library_books_outlined,
                    color: BookColors.primary,
                  ),
                  title: const Text('Quản lý bộ sách'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          const BookLookupManagementPage(countries: false),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.style_outlined,
                    color: BookColors.primary,
                  ),
                  title: const Text(
                    'Quản lý Thể loại',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Đổi tên, ẩn hoặc thêm thể loại sách'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CategoryManagementPage(
                          categoryType: 'genres',
                          categoryTitle: 'Thể loại',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.book_outlined,
                    color: BookColors.primary,
                  ),
                  title: const Text(
                    'Quản lý Dạng sách',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Sách chữ, Truyện tranh, Manga, Light novel...',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CategoryManagementPage(
                          categoryType: 'book_types',
                          categoryTitle: 'Dạng sách',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.chrome_reader_mode_outlined,
                    color: BookColors.primary,
                  ),
                  title: const Text(
                    'Quản lý Hình thức đọc',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Sách giấy, eBook, Audiobook, PDF...'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CategoryManagementPage(
                          categoryType: 'reading_formats',
                          categoryTitle: 'Hình thức đọc',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.storefront_outlined,
                    color: BookColors.primary,
                  ),
                  title: const Text(
                    'Quản lý Nguồn đọc',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Mua sách, Mượn bạn bè, Thư viện, Được tặng...',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const CategoryManagementPage(
                          categoryType: 'book_sources',
                          categoryTitle: 'Nguồn đọc',
                        ),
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
