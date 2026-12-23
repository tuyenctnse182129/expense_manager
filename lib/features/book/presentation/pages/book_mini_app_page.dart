import 'package:flutter/material.dart';

import 'package:expense_manager/features/book/presentation/pages/add_edit_book_page.dart';
import 'package:expense_manager/features/book/presentation/pages/settings/book_settings_page.dart';
import 'package:expense_manager/features/book/presentation/pages/tabs/book_charts_tab.dart';
import 'package:expense_manager/features/book/presentation/pages/tabs/completed_books_tab.dart';
import 'package:expense_manager/features/book/presentation/pages/tabs/reading_books_tab.dart';
import 'package:expense_manager/features/book/presentation/pages/tabs/to_read_books_tab.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

class BookMiniAppPage extends StatefulWidget {
  const BookMiniAppPage({super.key});

  @override
  State<BookMiniAppPage> createState() => _BookMiniAppPageState();
}

class _BookMiniAppPageState extends State<BookMiniAppPage> {
  int _currentIndex = 0;

  final List<Widget> _tabs = const [
    ReadingBooksTab(),
    ToReadBooksTab(),
    CompletedBooksTab(),
    BookChartsTab(),
  ];

  String _getInitialStatusForTab(int tabIndex) {
    switch (tabIndex) {
      case 0:
        return 'reading';
      case 1:
        return 'to_read';
      case 2:
        return 'completed';
      default:
        return 'to_read';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showFab = _currentIndex < 3;

    return Scaffold(
      backgroundColor: BookColors.background,
      appBar: AppBar(
        title: const Text(
          'Sách',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Cài đặt Sách',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookSettingsPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Đóng tủ sách',
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: _tabs[_currentIndex],
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AddEditBookPage(
                      initialStatus: _getInitialStatusForTab(_currentIndex),
                    ),
                  ),
                );
              },
              backgroundColor: BookColors.accent,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text(
                'Thêm sách',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        indicatorColor: BookColors.primaryLight.withValues(alpha: 0.3),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book, color: BookColors.primary),
            label: 'Đang đọc',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark, color: BookColors.primary),
            label: 'Nên đọc',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_circle_outline),
            selectedIcon: Icon(Icons.check_circle, color: BookColors.primary),
            label: 'Đã đọc',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart, color: BookColors.primary),
            label: 'Biểu đồ',
          ),
        ],
      ),
    );
  }
}
