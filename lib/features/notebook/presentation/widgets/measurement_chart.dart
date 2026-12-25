import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A measurement keeps its database id through painting and hit testing.
class MeasurementChart extends StatelessWidget {
  const MeasurementChart({
    super.key,
    required this.points,
    required this.precision,
    this.selectedId,
    this.onSelected,
    this.height = 180,
  });

  final List<Map<String, dynamic>> points; // oldest first
  final int precision;
  final String? selectedId;
  final ValueChanged<String>? onSelected;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final firstX = _firstPointX(points, precision);
        final dense =
            points.length > math.max(1, (width - firstX - _right) / 12);
        final chartHeight = height - (dense && onSelected != null ? 30 : 0);
        final selectedIndex = points.indexWhere((p) => p['id'] == selectedId);
        final activeIndex = selectedIndex < 0
            ? points.length - 1
            : selectedIndex;

        void select(Offset offset) {
          if (onSelected == null || points.isEmpty) return;
          final positions = _positions(
            points,
            precision,
            Size(width, chartHeight),
          );
          var closest = 0;
          var distance = double.infinity;
          for (var i = 0; i < positions.length; i++) {
            final next = (positions[i] - offset).distanceSquared;
            if (next < distance) {
              distance = next;
              closest = i;
            }
          }
          if (distance <= 24 * 24 || dense) {
            onSelected!(points[closest]['id'] as String);
          }
        }

        return Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (event) => select(event.localPosition),
              onHorizontalDragUpdate: (event) => select(event.localPosition),
              child: CustomPaint(
                size: Size(width, chartHeight),
                painter: _ChartPainter(points, precision, selectedId),
              ),
            ),
            if (dense && onSelected != null && points.isNotEmpty)
              SizedBox(
                height: 30,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Lần đo trước',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36),
                      onPressed: activeIndex > 0
                          ? () => onSelected!(
                              points[activeIndex - 1]['id'] as String,
                            )
                          : null,
                      icon: const Icon(Icons.chevron_left, size: 20),
                    ),
                    Text(
                      '${activeIndex + 1}/${points.length} · '
                      '${(points[activeIndex]['value'] as num).toStringAsFixed(precision)}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    IconButton(
                      tooltip: 'Lần đo sau',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36),
                      onPressed: activeIndex < points.length - 1
                          ? () => onSelected!(
                              points[activeIndex + 1]['id'] as String,
                            )
                          : null,
                      icon: const Icon(Icons.chevron_right, size: 20),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

const _right = 18.0, _top = 48.0, _bottom = 42.0;
double _axisXFor(List<Map<String, dynamic>> points, int precision) {
  if (points.isEmpty) return 16;
  final values = points.map((p) => (p['value'] as num).toDouble());
  final min = values.reduce(math.min);
  final max = values.reduce(math.max);
  final labelWidth = math.max(
    _labelWidth(min.toStringAsFixed(precision)),
    _labelWidth(max.toStringAsFixed(precision)),
  );
  return math.max(16, labelWidth / 2 + 2);
}

double _labelWidth(String value) {
  final painter = TextPainter(
    text: TextSpan(
      text: value,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
    ),
    textDirection: ui.TextDirection.ltr,
    textWidthBasis: TextWidthBasis.longestLine,
    maxLines: 1,
  )..layout(maxWidth: 1000);
  return painter.width;
}

double _firstPointX(List<Map<String, dynamic>> points, int precision) {
  final axisX = _axisXFor(points, precision);
  if (points.isEmpty) return axisX + 16;
  final min = points
      .map((p) => (p['value'] as num).toDouble())
      .reduce(math.min);
  final date = DateFormat('dd/MM').format(
    DateTime.fromMillisecondsSinceEpoch(points.first['measured_at'] as int),
  );
  return math.max(
    axisX + 16,
    axisX +
        _labelWidth(min.toStringAsFixed(precision)) / 2 +
        6 +
        _labelWidth(date) / 2,
  );
}

List<Offset> _positions(
  List<Map<String, dynamic>> points,
  int precision,
  Size size,
) {
  if (points.isEmpty) return [];
  final firstX = _firstPointX(points, precision);
  final values = points.map((p) => (p['value'] as num).toDouble()).toList();
  final min = values.reduce(math.min), max = values.reduce(math.max);
  final width = math.max(0.0, size.width - firstX - _right);
  final height = math.max(1.0, size.height - _top - _bottom);
  return [
    for (var i = 0; i < points.length; i++)
      Offset(
        firstX + (points.length == 1 ? 0 : i * width / (points.length - 1)),
        _top + (max == min ? .5 : 1 - (values[i] - min) / (max - min)) * height,
      ),
  ];
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.points, this.precision, this.selectedId);
  final List<Map<String, dynamic>> points;
  final int precision;
  final String? selectedId;

  @override
  void paint(Canvas canvas, Size size) {
    final axisX = _axisXFor(points, precision);
    final axis = Paint()
      ..color = const Color(0x558C63DA)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(axisX, size.height - _bottom),
      Offset(size.width - _right, size.height - _bottom),
      axis,
    );
    final bottom = size.height - _bottom;
    final range = Paint()
      ..color = const Color(0xFF8C63DA)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(axisX, _top), Offset(axisX, bottom), range);
    if (points.isEmpty) return;
    final positions = _positions(points, precision, size);
    final values = points.map((p) => (p['value'] as num).toDouble()).toList();
    final min = values.reduce(math.min), max = values.reduce(math.max);
    _label(
      canvas,
      max.toStringAsFixed(precision),
      Offset(axisX, 16),
      _labelWidth(max.toStringAsFixed(precision)),
      size.width,
    );
    _label(
      canvas,
      min.toStringAsFixed(precision),
      Offset(axisX, bottom + 20),
      _labelWidth(min.toStringAsFixed(precision)),
      size.width,
    );

    final path = Path()..moveTo(positions.first.dx, positions.first.dy);
    for (final p in positions.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF8C63DA)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    final firstX = _firstPointX(points, precision);
    final step = points.length == 1
        ? math.max(1.0, size.width - firstX - _right)
        : math.max(1.0, (size.width - firstX - _right) / (points.length - 1));
    final valueStride = math.max(1, (58 / step).ceil());
    final firstDate = DateFormat('dd/MM').format(
      DateTime.fromMillisecondsSinceEpoch(points.first['measured_at'] as int),
    );
    final dateStride = math.max(
      1,
      ((_labelWidth(firstDate) + 6) / step).ceil(),
    );
    final selectedIndex = points.indexWhere((p) => p['id'] == selectedId);
    for (var i = 0; i < points.length; i++) {
      final p = positions[i], selected = i == selectedIndex;
      canvas.drawCircle(
        p,
        selected
            ? 5
            : step < 5
            ? 1.5
            : step < 10
            ? 2.5
            : 4,
        Paint()
          ..color = selected
              ? const Color(0xFFFC8F8A)
              : const Color(0xFF8C63DA),
      );
      if (i % valueStride == 0 &&
          !selected &&
          (selectedIndex < 0 ||
              (p.dx - positions[selectedIndex].dx).abs() >= 58)) {
        _label(
          canvas,
          values[i].toStringAsFixed(precision),
          Offset(
            p.dx,
            p.dx < 78 && p.dy < _top + 10 ? p.dy + 8 : math.max(25, p.dy - 24),
          ),
          58,
          size.width,
        );
      }
      if (i % dateStride == 0) {
        final date = DateFormat('dd/MM').format(
          DateTime.fromMillisecondsSinceEpoch(points[i]['measured_at'] as int),
        );
        _label(
          canvas,
          date,
          Offset(p.dx, bottom + 20),
          _labelWidth(date),
          size.width,
          color: const Color(0xFF77717F),
        );
      }
    }
    if (selectedIndex >= 0) {
      final p = positions[selectedIndex];
      _label(
        canvas,
        values[selectedIndex].toStringAsFixed(precision),
        Offset(
          p.dx,
          p.dx < 78 && p.dy < _top + 10 ? p.dy + 8 : math.max(25, p.dy - 24),
        ),
        58,
        size.width,
        color: const Color(0xFFFC8F8A),
      );
    }
  }

  void _label(
    Canvas canvas,
    String value,
    Offset center,
    double maxWidth,
    double width, {
    Color color = const Color(0xFF5D397E),
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    painter.paint(
      canvas,
      Offset(
        (center.dx - painter.width / 2).clamp(0, width - painter.width),
        center.dy,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) =>
      old.points != points ||
      old.selectedId != selectedId ||
      old.precision != precision;
}
