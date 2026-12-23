import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../controllers/event_controller.dart';
import 'tabs/event_overview_tab.dart';
import 'tabs/event_todos_tab.dart';
import 'tabs/event_expenses_tab.dart';
import 'tabs/event_reports_tab.dart';

class EventMiniAppPage extends ConsumerStatefulWidget {
  final int eventId;

  const EventMiniAppPage({super.key, required this.eventId});

  @override
  ConsumerState<EventMiniAppPage> createState() => _EventMiniAppPageState();
}

class _EventMiniAppPageState extends ConsumerState<EventMiniAppPage> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final eventAsync = ref.watch(eventDetailProvider(widget.eventId));

    return eventAsync.when(
      data: (event) {
        if (event == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Sự kiện')),
            body: const Center(child: Text('Không tìm thấy dữ liệu sự kiện.')),
          );
        }

        final pages = [
          EventOverviewTab(event: event),
          EventTodosTab(event: event),
          EventExpensesTab(event: event),
          EventReportsTab(event: event),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Text(event.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Thoát khỏi sự kiện',
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ),
          body: pages[_currentIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (index) {
              setState(() {
                _currentIndex = index;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.analytics_outlined),
                selectedIcon: Icon(Icons.analytics),
                label: 'Tổng quan',
              ),
              NavigationDestination(
                icon: Icon(Icons.checklist_outlined),
                selectedIcon: Icon(Icons.checklist),
                label: 'Việc & Sắm',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long),
                label: 'Chi tiêu',
              ),
              NavigationDestination(
                icon: Icon(Icons.pie_chart_outline),
                selectedIcon: Icon(Icons.pie_chart),
                label: 'Báo cáo',
              ),
            ],
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Sự kiện')),
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(title: const Text('Sự kiện')),
        body: Center(child: Text('Lỗi: $err')),
      ),
    );
  }
}
