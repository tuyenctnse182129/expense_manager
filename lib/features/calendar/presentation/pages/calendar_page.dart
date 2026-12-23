import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../budget/presentation/pages/daily_detail_page.dart';
import '../../../../data/repositories/budget_repository.dart';
import '../../../budget/presentation/pages/select_days_adjustment_page.dart';

enum CalendarMode { remaining, spent, budget }

class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarMode _currentMode = CalendarMode.remaining;
  bool _showAllAdjustedDays = false;

  @override
  Widget build(BuildContext context) {
    final activeCycleAsync = ref.watch(currentOrSelectedBudgetCycleProvider);
    final currencyFormat = NumberFormat('#,###', 'vi_VN');

    return Scaffold(
      appBar: AppBar(title: const Text('Lịch giao dịch')),
      body: activeCycleAsync.when(
        data: (cycle) {
          final dailyBudgetsAsync = cycle != null
              ? ref.watch(dailyBudgetsProvider(cycle.id))
              : const AsyncValue.data(<DailyBudget>[]);
          final walletBalanceAsync = cycle != null
              ? ref.watch(walletBalanceProvider(cycle.id))
              : const AsyncValue.data(0);

          return dailyBudgetsAsync.when(
            data: (days) {
              final dailyMap = {
                for (var d in days)
                  DateTime(d.date.year, d.date.month, d.date.day): d,
              };

              return SingleChildScrollView(
                child: Column(
                  children: [
                    // Mode Switcher Tabs: Còn lại, Đã tiêu, Ngân sách
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildModeTab(
                                'Còn lại',
                                CalendarMode.remaining,
                              ),
                            ),
                            Expanded(
                              child: _buildModeTab(
                                'Đã tiêu',
                                CalendarMode.spent,
                              ),
                            ),
                            Expanded(
                              child: _buildModeTab(
                                'Ngân sách',
                                CalendarMode.budget,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Calendar Card
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TableCalendar(
                        firstDay: DateTime.utc(2020, 1, 1),
                        lastDay: DateTime.utc(2030, 12, 31),
                        focusedDay: _focusedDay,
                        selectedDayPredicate: (day) =>
                            isSameDay(_selectedDay, day),
                        onDaySelected: (selectedDay, focusedDay) {
                          setState(() {
                            _selectedDay = selectedDay;
                            _focusedDay = focusedDay;
                            _showAllAdjustedDays = false;
                          });

                          if (cycle != null) {
                            final normalized = DateTime(
                              selectedDay.year,
                              selectedDay.month,
                              selectedDay.day,
                            );
                            final daily = dailyMap[normalized];
                            if (daily != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => DailyDetailPage(
                                    dailyBudget: daily,
                                    cycleId: cycle.id,
                                  ),
                                ),
                              );
                            }
                          }
                        },
                        onPageChanged: (focusedDay) {
                          setState(() {
                            _focusedDay = focusedDay;
                            _showAllAdjustedDays = false;
                          });
                        },
                        calendarStyle: const CalendarStyle(
                          outsideDaysVisible: true,
                          todayDecoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          selectedDecoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        headerStyle: const HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                        ),
                        calendarBuilders: CalendarBuilders(
                          defaultBuilder: (context, day, focusedDay) {
                            return _buildDayCell(
                              day,
                              cycle,
                              dailyMap,
                              currencyFormat,
                            );
                          },
                          todayBuilder: (context, day, focusedDay) {
                            return _buildDayCell(
                              day,
                              cycle,
                              dailyMap,
                              currencyFormat,
                              isToday: true,
                            );
                          },
                          selectedBuilder: (context, day, focusedDay) {
                            return _buildDayCell(
                              day,
                              cycle,
                              dailyMap,
                              currencyFormat,
                              isSelected: true,
                            );
                          },
                        ),
                      ),
                    ),
                    // Ngân sách điều chỉnh Card under Calendar
                    if (cycle != null)
                      walletBalanceAsync.when(
                        data: (walletBalance) {
                          final adjustedDays = days
                              .where((d) => d.adjustment != 0)
                              .toList();
                          if (walletBalance == 0 && adjustedDays.isEmpty) {
                            return const SizedBox.shrink();
                          }

                          // Sort newest to oldest based on updatedAt or date
                          adjustedDays.sort((a, b) {
                            final comp = b.updatedAt.compareTo(a.updatedAt);
                            if (comp != 0) return comp;
                            return b.date.compareTo(a.date);
                          });

                          final displayAdjustedDays = _showAllAdjustedDays
                              ? adjustedDays
                              : adjustedDays.take(3).toList();

                          final walletColor = walletBalance > 0
                              ? AppColors.positive
                              : (walletBalance < 0
                                    ? AppColors.negative
                                    : AppColors.textSecondary);
                          final walletText =
                              '${walletBalance >= 0 ? '+' : ''}${currencyFormat.format(walletBalance)} đ';

                          return Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Ngân sách điều chỉnh',
                                          style: AppTextStyles.titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          walletText,
                                          style: TextStyle(
                                            color: walletColor,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (walletBalance != 0)
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  SelectDaysAdjustmentPage(
                                                    cycleId: cycle.id,
                                                    difference: walletBalance,
                                                    fromDate: DateTime.now(),
                                                  ),
                                            ),
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          elevation: 0,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: const Text('Phân bổ'),
                                      ),
                                  ],
                                ),
                                if (adjustedDays.isNotEmpty) ...[
                                  const Divider(
                                    height: 20,
                                    color: AppColors.divider,
                                  ),
                                  ListView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: displayAdjustedDays.length,
                                    itemBuilder: (context, index) {
                                      final d = displayAdjustedDays[index];
                                      final adjColor = d.adjustment > 0
                                          ? AppColors.positive
                                          : (d.adjustment < 0
                                                ? AppColors.negative
                                                : AppColors.textSecondary);
                                      final adjText =
                                          '${d.adjustment >= 0 ? '+' : ''}${currencyFormat.format(d.adjustment)} đ';

                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4.0,
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Ngày ${DateFormat('dd/MM/yyyy').format(d.date)}',
                                              style: AppTextStyles.bodyMedium,
                                            ),
                                            Text(
                                              adjText,
                                              style: TextStyle(
                                                color: adjColor,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  if (adjustedDays.length > 3) ...[
                                    const SizedBox(height: 8),
                                    Center(
                                      child: TextButton(
                                        onPressed: () {
                                          setState(() {
                                            _showAllAdjustedDays =
                                                !_showAllAdjustedDays;
                                          });
                                        },
                                        child: Text(
                                          _showAllAdjustedDays
                                              ? 'Thu gọn'
                                              : 'Xem thêm (${adjustedDays.length - 3} ngày khác)',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ],
                            ),
                          );
                        },
                        loading: () => const SizedBox.shrink(),
                        error: (_, _) => const SizedBox.shrink(),
                      ),
                  ],
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
            error: (err, _) => Center(child: Text('Lỗi: $err')),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(child: Text('Lỗi: $err')),
      ),
    );
  }

  Widget _buildModeTab(String label, CalendarMode mode) {
    final isSelected = _currentMode == mode;
    return GestureDetector(
      onTap: () => setState(() {
        _currentMode = mode;
        _showAllAdjustedDays = false;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _buildDayCell(
    DateTime day,
    BudgetCycle? cycle,
    Map<DateTime, DailyBudget> dailyMap,
    NumberFormat currencyFormat, {
    bool isToday = false,
    bool isSelected = false,
  }) {
    final normalized = DateTime(day.year, day.month, day.day);
    final isWithinCycle =
        cycle != null &&
        !normalized.isBefore(
          DateTime(
            cycle.startDate.year,
            cycle.startDate.month,
            cycle.startDate.day,
          ),
        ) &&
        !normalized.isAfter(
          DateTime(cycle.endDate.year, cycle.endDate.month, cycle.endDate.day),
        );

    final daily = dailyMap[normalized];

    String amountStr = '';
    Color indicatorColor = Colors.transparent;

    if (isWithinCycle && daily != null) {
      int value = 0;
      switch (_currentMode) {
        case CalendarMode.remaining:
          value = daily.plannedBudget - daily.actualSpent;
          break;
        case CalendarMode.spent:
          value = daily.actualSpent;
          break;
        case CalendarMode.budget:
          value = daily.plannedBudget;
          break;
      }
      amountStr = value >= 1000000
          ? '${(value / 1000000).toStringAsFixed(1)}tr'
          : '${(value ~/ 1000)}k';

      if (daily.isClosed) {
        indicatorColor = AppColors.primary;
      } else if (daily.actualSpent > daily.plannedBudget) {
        indicatorColor = AppColors.negative;
      } else {
        indicatorColor = AppColors.positive;
      }
    }

    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.2)
            : (isToday
                  ? AppColors.primaryLight.withValues(alpha: 0.1)
                  : Colors.transparent),
        borderRadius: BorderRadius.circular(8),
        border: isToday
            ? Border.all(color: AppColors.primary, width: 1.5)
            : null,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isWithinCycle
                  ? AppColors.textPrimary
                  : AppColors.textHint.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 2),
          if (isWithinCycle && daily != null) ...[
            Text(
              amountStr,
              style: TextStyle(
                fontSize: 9,
                color: _currentMode == CalendarMode.spent
                    ? AppColors.negative
                    : AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
