import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:expense_manager/features/book/presentation/controllers/book_controller.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

const List<Color> _chartColors = [
  Color(0xFF8C63DA), // Primary Purple
  Color(0xFFFC8F8A), // Accent Pink/Coral
  Color(0xFF42A5F5), // Blue
  Color(0xFF26A69A), // Teal
  Color(0xFFFFB74D), // Orange
  Color(0xFFAB47BC), // Deep Purple
  Color(0xFF66BB6A), // Light Green
  Color(0xFFEC407A), // Pink
  Color(0xFF78909C), // Blue Grey
];

class BookChartsTab extends ConsumerStatefulWidget {
  const BookChartsTab({super.key});

  @override
  ConsumerState<BookChartsTab> createState() => _BookChartsTabState();
}

class _BookChartsTabState extends ConsumerState<BookChartsTab> {
  int _classificationSubIndex =
      0; // 0: Genre, 1: Type, 2: Format, 3: Country, 4: Source

  Future<void> _selectCustomDateRange(BuildContext context) async {
    final currentRange = ref.read(chartCustomDateRangeProvider);
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange:
          currentRange ??
          DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 30)),
            end: DateTime.now(),
          ),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: BookColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      ref.read(chartCustomDateRangeProvider.notifier).state = picked;
      ref.read(chartTimeFilterTypeProvider.notifier).state = 'custom';
    }
  }

  @override
  Widget build(BuildContext context) {
    final filterType = ref.watch(chartTimeFilterTypeProvider);
    final customRange = ref.watch(chartCustomDateRangeProvider);
    final statsAsync = ref.watch(bookChartFullStatsProvider);

    final dateFormat = DateFormat('dd/MM/yyyy');

    return statsAsync.when(
      data: (stats) {
        final totalBooks = stats['totalBooks'] as int? ?? 0;
        final toReadCount = stats['toReadCount'] as int? ?? 0;
        final readingCount = stats['readingCount'] as int? ?? 0;
        final completedCount = stats['completedCount'] as int? ?? 0;
        final totalPagesRead = stats['totalPagesRead'] as int? ?? 0;

        final genreCounts = (stats['genreCounts'] as Map<String, int>?) ?? {};
        final typeCounts = (stats['typeCounts'] as Map<String, int>?) ?? {};
        final formatCounts = (stats['formatCounts'] as Map<String, int>?) ?? {};
        final countryCounts =
            (stats['countryCounts'] as Map<String, int>?) ?? {};
        final sourceCounts = (stats['sourceCounts'] as Map<String, int>?) ?? {};
        final completedByMonth =
            (stats['completedByMonth'] as Map<String, int>?) ?? {};

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(bookChartFullStatsProvider);
          },
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Time Filter Segmented Bar
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildTimeFilterChip('all', 'Tất cả thời gian'),
                    const SizedBox(width: 8),
                    _buildTimeFilterChip('this_year', 'Năm nay'),
                    const SizedBox(width: 8),
                    _buildTimeFilterChip('last_year', 'Năm trước'),
                    const SizedBox(width: 8),
                    ActionChip(
                      label: Text(
                        filterType == 'custom' && customRange != null
                            ? '${dateFormat.format(customRange.start)} - ${dateFormat.format(customRange.end)}'
                            : 'Tùy chọn',
                        style: TextStyle(
                          fontSize: 12,
                          color: filterType == 'custom'
                              ? Colors.white
                              : Colors.black87,
                          fontWeight: filterType == 'custom'
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      backgroundColor: filterType == 'custom'
                          ? BookColors.primary
                          : Colors.white,
                      onPressed: () => _selectCustomDateRange(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Summary Header Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [BookColors.primary, BookColors.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: BookColors.primary.withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.auto_stories,
                      size: 40,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tủ sách cá nhân',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$totalBooks cuốn sách',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Overview Stat Cards Grid
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      title: 'Đang đọc',
                      value: '$readingCount',
                      icon: Icons.menu_book,
                      color: BookColors.badgeReadingText,
                      bgColor: BookColors.badgeReading,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      title: 'Nên đọc',
                      value: '$toReadCount',
                      icon: Icons.bookmark_outline,
                      color: BookColors.badgeToReadText,
                      bgColor: BookColors.badgeToRead,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildStatCard(
                      title: 'Đã đọc',
                      value: '$completedCount',
                      icon: Icons.check_circle_outline,
                      color: BookColors.badgeCompletedText,
                      bgColor: BookColors.badgeCompleted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.find_in_page_outlined,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$totalPagesRead trang',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade800,
                          ),
                        ),
                        const Text(
                          'Tổng số trang của sách đã đọc',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              if (totalBooks == 0)
                _buildEmptyState('Chưa có cuốn sách nào trong tủ sách')
              else ...[
                // 1. Status Distribution Donut Chart
                _buildCardWrapper(
                  title: 'Phân bố trạng thái',
                  icon: Icons.donut_large_outlined,
                  child: _StatusDonutChart(
                    toRead: toReadCount,
                    reading: readingCount,
                    completed: completedCount,
                    total: totalBooks,
                  ),
                ),
                const SizedBox(height: 20),

                // 2. Classification Stats
                _buildCardWrapper(
                  title: 'Thống kê phân loại',
                  icon: Icons.bar_chart_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildSubTabChip(0, 'Thể loại'),
                            const SizedBox(width: 6),
                            _buildSubTabChip(1, 'Dạng sách'),
                            const SizedBox(width: 6),
                            _buildSubTabChip(2, 'Hình thức'),
                            const SizedBox(width: 6),
                            _buildSubTabChip(3, 'Quốc gia'),
                            const SizedBox(width: 6),
                            _buildSubTabChip(4, 'Nguồn đọc'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildClassificationBreakdown(
                        _classificationSubIndex == 0
                            ? genreCounts
                            : _classificationSubIndex == 1
                            ? typeCounts
                            : _classificationSubIndex == 2
                            ? formatCounts
                            : _classificationSubIndex == 3
                            ? countryCounts
                            : sourceCounts,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 3. Completed Books over Time Bar Chart
                _buildCardWrapper(
                  title: 'Sách hoàn thành theo thời gian',
                  icon: Icons.timeline,
                  child: _MonthlyCompletedChart(data: completedByMonth),
                ),
                const SizedBox(height: 20),
              ],
            ],
          ),
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: BookColors.primary),
      ),
      error: (err, _) => Center(child: Text('Lỗi tải thống kê: $err')),
    );
  }

  Widget _buildTimeFilterChip(String type, String label) {
    final currentType = ref.watch(chartTimeFilterTypeProvider);
    final isSelected = currentType == type;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: BookColors.primary,
      labelStyle: TextStyle(
        fontSize: 12,
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: Colors.white,
      onSelected: (val) {
        if (val) {
          ref.read(chartTimeFilterTypeProvider.notifier).state = type;
        }
      },
    );
  }

  Widget _buildSubTabChip(int index, String label) {
    final isSelected = _classificationSubIndex == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: BookColors.primaryLight.withValues(alpha: 0.3),
      labelStyle: TextStyle(
        fontSize: 11,
        color: isSelected ? BookColors.primaryDark : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (val) {
        if (val) {
          setState(() {
            _classificationSubIndex = index;
          });
        }
      },
    );
  }

  Widget _buildCardWrapper({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: BookColors.primary, size: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF222222),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildClassificationBreakdown(Map<String, int> counts) {
    if (counts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'Chưa có dữ liệu cho tiêu chí này',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ),
      );
    }

    final sortedEntries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final maxVal = sortedEntries.first.value;

    return Column(
      children: sortedEntries.map((e) {
        final ratio = maxVal > 0 ? e.value / maxVal : 0.0;
        final colorIndex =
            (_chartColors.length + e.key.hashCode) % _chartColors.length;
        final barColor = _chartColors[colorIndex];

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      e.key,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${e.value} cuốn',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: barColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 8,
                  backgroundColor: barColor.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(barColor),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required Color bgColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              color: color.withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(30),
      alignment: Alignment.center,
      child: Column(
        children: [
          Icon(
            Icons.pie_chart_outline,
            size: 60,
            color: BookColors.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _StatusDonutChart extends StatelessWidget {
  final int toRead;
  final int reading;
  final int completed;
  final int total;

  const _StatusDonutChart({
    required this.toRead,
    required this.reading,
    required this.completed,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    if (total == 0) {
      return const Center(child: Text('Chưa có dữ liệu'));
    }

    final toReadRatio = toRead / total;
    final readingRatio = reading / total;
    final completedRatio = completed / total;

    return Row(
      children: [
        SizedBox(
          width: 110,
          height: 110,
          child: CustomPaint(
            painter: _DonutPainter(
              toReadRatio: toReadRatio,
              readingRatio: readingRatio,
              completedRatio: completedRatio,
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLegendItem(
                'Đang đọc',
                reading,
                readingRatio,
                BookColors.badgeReadingText,
              ),
              const SizedBox(height: 8),
              _buildLegendItem(
                'Nên đọc',
                toRead,
                toReadRatio,
                BookColors.badgeToReadText,
              ),
              const SizedBox(height: 8),
              _buildLegendItem(
                'Đã đọc',
                completed,
                completedRatio,
                BookColors.badgeCompletedText,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, int count, double ratio, Color color) {
    final pct = (ratio * 100).toStringAsFixed(1);

    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: Color(0xFF333333)),
          ),
        ),
        Text(
          '$count ($pct%)',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double toReadRatio;
  final double readingRatio;
  final double completedRatio;

  _DonutPainter({
    required this.toReadRatio,
    required this.readingRatio,
    required this.completedRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 8;
    const strokeWidth = 16.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double startAngle = -pi / 2;

    // Draw Reading Arc
    if (readingRatio > 0) {
      paint.color = BookColors.badgeReadingText;
      final sweep = 2 * pi * readingRatio;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }

    // Draw ToRead Arc
    if (toReadRatio > 0) {
      paint.color = BookColors.badgeToReadText;
      final sweep = 2 * pi * toReadRatio;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
      startAngle += sweep;
    }

    // Draw Completed Arc
    if (completedRatio > 0) {
      paint.color = BookColors.badgeCompletedText;
      final sweep = 2 * pi * completedRatio;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) => true;
}

class _MonthlyCompletedChart extends StatelessWidget {
  final Map<String, int> data;

  const _MonthlyCompletedChart({required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Chưa có dữ liệu sách hoàn thành trong khoảng thời gian này',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
        ),
      );
    }

    final sortedEntries = data.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final maxVal = sortedEntries
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b);

    return Container(
      height: 150,
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: sortedEntries.map((e) {
          final ratio = maxVal > 0 ? e.value / maxVal : 0.0;

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                '${e.value}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: BookColors.primaryDark,
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: 24,
                height: max(12.0, 90.0 * ratio),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [BookColors.primary, BookColors.accent],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                e.key,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
