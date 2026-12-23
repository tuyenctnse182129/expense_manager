import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/measurement_analytics_repository.dart';
import 'body_measurement_page.dart';

const _purple = Color(0xFF8C63DA), _pink = Color(0xFFFC8F8A);
String _when(Object? epoch) => epoch == null
    ? 'Chưa đo'
    : DateFormat('dd/MM/yyyy HH:mm')
          .format(DateTime.fromMillisecondsSinceEpoch((epoch as num).toInt()));
String _number(Object? n, int precision) =>
    n == null ? '—' : (n as num).toDouble().toStringAsFixed(precision);

class MeasurementAnalyticsPage extends ConsumerStatefulWidget {
  const MeasurementAnalyticsPage({super.key});
  @override
  ConsumerState<MeasurementAnalyticsPage> createState() =>
      _MeasurementAnalyticsPageState();
}

class _MeasurementAnalyticsPageState
    extends ConsumerState<MeasurementAnalyticsPage> {
  int revision = 0;
  void reload() => setState(() => revision++);
  @override
  Widget build(BuildContext context) {
    final repo = ref.read(measurementAnalyticsRepositoryProvider);
    return RefreshIndicator(
      onRefresh: () async => reload(),
      child: FutureBuilder<Map<String, dynamic>>(
        key: ValueKey(revision),
        future: repo.overview(),
        builder: (context, s) {
          if (!s.hasData)
            return ListView(
              children: [
                SizedBox(
                  height: 300,
                  child: Center(
                    child: s.hasError
                        ? Text('Không tải được thống kê: ${s.error}')
                        : const CircularProgressIndicator(),
                  ),
                ),
              ],
            );
          final data = s.data!,
              latest = (data['latest'] as List<Map<String, dynamic>>);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Tổng quan số đo',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _summary('Phiên đo', '${data['sessions']}', Icons.event_note),
                  _summary(
                    'Đang theo dõi',
                    '${data['metrics']}',
                    Icons.straighten,
                  ),
                  _summary(
                    'Đo gần nhất',
                    _when(data['latest_at']),
                    Icons.schedule,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (latest.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Chưa có dữ liệu đo. Hãy ghi nhận ở tab Số đo để xem thống kê.',
                    ),
                  ),
                ),
              if (latest.isNotEmpty) ...[
                Text(
                  'Giá trị mới nhất',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final m in latest)
                  ListTile(
                    leading: Text(
                      '${m['icon']}',
                      style: const TextStyle(fontSize: 24),
                    ),
                    title: Text('${m['name']}'),
                    subtitle: Text(_when(m['latest_at'])),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${_number(m['latest_value'], m['precision'] as int? ?? 1)} ${m['latest_unit']}',
                          style: const TextStyle(
                            color: _purple,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (m['previous_value'] != null)
                          Text(
                            '${((m['latest_value'] as num) - (m['previous_value'] as num)) >= 0 ? '+' : ''}${_number((m['latest_value'] as num) - (m['previous_value'] as num), m['precision'] as int? ?? 1)}',
                            style: const TextStyle(color: _pink),
                          ),
                      ],
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MetricAnalyticsPage(metric: m),
                        ),
                      );
                      reload();
                    },
                  ),
              ],
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MeasurementComparisonPage(),
                    ),
                  );
                  reload();
                },
                icon: const Icon(Icons.compare_arrows),
                label: const Text('So sánh số đo'),
              ),
              const SizedBox(height: 20),
              Text(
                'Thống kê từng chỉ số',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: repo.trackedMetrics(),
                builder: (context, ms) => Column(
                  children: [
                    for (final m in ms.data ?? [])
                      ListTile(
                        leading: Text('${m['icon']}'),
                        title: Text('${m['name']}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => MetricAnalyticsPage(metric: m),
                            ),
                          );
                          reload();
                        },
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

  Widget _summary(String label, String value, IconData icon) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _purple),
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    ),
  );
}

class MetricAnalyticsPage extends ConsumerStatefulWidget {
  const MetricAnalyticsPage({super.key, required this.metric});
  final Map<String, dynamic> metric;
  @override
  ConsumerState<MetricAnalyticsPage> createState() =>
      _MetricAnalyticsPageState();
}

class _MetricAnalyticsPageState extends ConsumerState<MetricAnalyticsPage> {
  String period = 'all';
  MeasurementRange range = MeasurementRange(null, null);
  int revision = 0;
  int? selected;
  late Future<Map<String, dynamic>> _statsFuture;
  @override
  void initState() {
    super.initState();
    _statsFuture = ref
        .read(measurementAnalyticsRepositoryProvider)
        .metricStats(widget.metric['id'] as String, range);
  }

  void _refreshStats() {
    _statsFuture = ref
        .read(measurementAnalyticsRepositoryProvider)
        .metricStats(widget.metric['id'] as String, range);
    revision++;
  }

  void _setPeriod(String value) {
    final now = DateTime.now();
    DateTime? start;
    switch (value) {
      case '7d':
        start = now.subtract(const Duration(days: 7));
      case '30d':
        start = now.subtract(const Duration(days: 30));
      case '3m':
        start = DateTime(now.year, now.month - 3, now.day);
      case '6m':
        start = DateTime(now.year, now.month - 6, now.day);
      case '1y':
        start = DateTime(now.year - 1, now.month, now.day);
      default:
        start = null;
    }
    setState(() {
      period = value;
      range = MeasurementRange(start, null);
      selected = null;
      _refreshStats();
    });
  }

  Future<void> _custom() async {
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (dates == null || !mounted) return;
    if (dates.start.isAfter(dates.end)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ngày bắt đầu phải trước ngày kết thúc')),
      );
      return;
    }
    setState(() {
      period = 'custom';
      range = MeasurementRange(
        dates.start,
        DateTime(
          dates.end.year,
          dates.end.month,
          dates.end.day,
          23,
          59,
          59,
          999,
        ),
      );
      selected = null;
      _refreshStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final metric = widget.metric, precision = metric['precision'] as int? ?? 1;
    return Scaffold(
      appBar: AppBar(title: Text('${metric['icon']} ${metric['name']}')),
      body: FutureBuilder<Map<String, dynamic>>(
        key: ValueKey(revision),
        future: _statsFuture,
        builder: (context, s) {
          if (!s.hasData)
            return Center(
              child: s.hasError
                  ? Text('Không tải được thống kê: ${s.error}')
                  : const CircularProgressIndicator(),
            );
          final stats = s.data!,
              points = (stats['points'] as List<Map<String, dynamic>>);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final entry in const [
                    ('7d', '7 ngày'),
                    ('30d', '30 ngày'),
                    ('3m', '3 tháng'),
                    ('6m', '6 tháng'),
                    ('1y', '1 năm'),
                    ('all', 'Toàn bộ'),
                  ])
                    ChoiceChip(
                      label: Text(entry.$2),
                      selected: period == entry.$1,
                      onSelected: (_) => _setPeriod(entry.$1),
                    ),
                  ActionChip(
                    label: Text(
                      period == 'custom'
                          ? '${_when(range.start?.millisecondsSinceEpoch)} – ${_when(range.end?.millisecondsSinceEpoch)}'
                          : 'Tùy chỉnh',
                    ),
                    onPressed: _custom,
                  ),
                ],
              ),
              if (points.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Chưa có lần đo trong khoảng thời gian này.'),
                  ),
                ),
              if (points.isNotEmpty) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _stat(
                      'Mới nhất',
                      stats['latest']['value'],
                      precision,
                      metric['unit'],
                    ),
                    _stat(
                      'Lần trước',
                      stats['previous']?['value'],
                      precision,
                      metric['unit'],
                    ),
                    _stat(
                      'Thay đổi',
                      stats['previous'] == null
                          ? null
                          : (stats['latest']['value'] as num) -
                                (stats['previous']['value'] as num),
                      precision,
                      metric['unit'],
                    ),
                    _stat('Nhỏ nhất', stats['min'], precision, metric['unit']),
                    _stat('Lớn nhất', stats['max'], precision, metric['unit']),
                    _stat(
                      'Trung bình',
                      stats['average'],
                      precision,
                      metric['unit'],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Xu hướng theo thời gian · ${metric['unit']}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                SizedBox(
                  height: 220,
                  child: LayoutBuilder(
                    builder: (context, b) => GestureDetector(
                      onTapDown: (details) {
                        if (points.isEmpty) return;
                        final width = b.maxWidth - 48;
                        final min = (points.first['measured_at'] as int)
                                .toDouble(),
                            max = (points.last['measured_at'] as int)
                                .toDouble();
                        final t =
                            min +
                            (details.localPosition.dx - 32).clamp(0, width) /
                                width *
                                (max - min);
                        var index = 0, best = double.infinity;
                        for (var i = 0; i < points.length; i++) {
                          final distance =
                              ((points[i]['measured_at'] as int) - t).abs();
                          if (distance < best) {
                            best = distance;
                            index = i;
                          }
                        }
                        setState(() => selected = index);
                      },
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _TimeLinePainter(points, selected),
                      ),
                    ),
                  ),
                ),
                if (selected != null && selected! < points.length)
                  Card(
                    child: ListTile(
                      title: Text(
                        '${_number(points[selected!]['value'], precision)} ${points[selected!]['unit']}',
                      ),
                      subtitle: Text(_when(points[selected!]['measured_at'])),
                    ),
                  ),
                const SizedBox(height: 12),
                Text('Lịch sử', style: Theme.of(context).textTheme.titleMedium),
                for (final p in points.reversed)
                  ListTile(
                    title: Text(
                      '${_number(p['value'], precision)} ${p['unit']}',
                    ),
                    subtitle: Text(
                      '${_when(p['measured_at'])}${(p['note'] as String?)?.isNotEmpty == true ? ' · ${p['note']}' : ''}',
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MetricDetailPage(
                            metricId: metric['id'] as String,
                          ),
                        ),
                      );
                      if (mounted) setState(_refreshStats);
                    },
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _stat(String label, Object? value, int precision, Object? unit) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label),
              Text(
                value == null ? '—' : '${_number(value, precision)} $unit',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _purple,
                ),
              ),
            ],
          ),
        ),
      );
}

class _TimeLinePainter extends CustomPainter {
  _TimeLinePainter(this.points, this.selected);
  final List<Map<String, dynamic>> points;
  final int? selected;
  @override
  void paint(Canvas canvas, Size size) {
    final axis = Paint()
      ..color = const Color(0x668C63DA)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(32, size.height - 24),
      Offset(size.width - 16, size.height - 24),
      axis,
    );
    if (points.isEmpty) return;
    final times = points
            .map((p) => (p['measured_at'] as num).toDouble())
            .toList(),
        values = points.map((p) => (p['value'] as num).toDouble()).toList();
    final minT = times.first,
        maxT = times.last,
        minV = values.reduce((a, b) => a < b ? a : b),
        maxV = values.reduce((a, b) => a > b ? a : b);
    void label(String text, Offset offset) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(color: Color(0xFF77717F), fontSize: 10),
        ),
        textDirection: ui.TextDirection.ltr,
      )..layout();
      painter.paint(canvas, offset);
    }

    label(
      DateFormat('dd/MM/yy')
          .format(DateTime.fromMillisecondsSinceEpoch(minT.toInt())),
      Offset(32, size.height - 18),
    );
    if (maxT != minT)
      label(
        DateFormat('dd/MM/yy')
            .format(DateTime.fromMillisecondsSinceEpoch(maxT.toInt())),
        Offset(size.width - 68, size.height - 18),
      );
    label(maxV.toStringAsFixed(1), const Offset(0, 4));
    label(minV.toStringAsFixed(1), Offset(0, size.height - 42));
    Offset point(int i) => Offset(
      32 +
          (maxT == minT ? .5 : (times[i] - minT) / (maxT - minT)) *
              (size.width - 48),
      12 +
          (maxV == minV ? .5 : 1 - (values[i] - minV) / (maxV - minV)) *
              (size.height - 48),
    );
    final line = Paint()
      ..color = _purple
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final xy = point(i);
      if (i == 0)
        path.moveTo(xy.dx, xy.dy);
      else
        path.lineTo(xy.dx, xy.dy);
    }
    canvas.drawPath(path, line);
    for (var i = 0; i < points.length; i++)
      canvas.drawCircle(
        point(i),
        selected == i ? 6 : 4,
        Paint()..color = selected == i ? _pink : _purple,
      );
  }

  @override
  bool shouldRepaint(covariant _TimeLinePainter old) =>
      old.points != points || old.selected != selected;
}

class MeasurementComparisonPage extends ConsumerStatefulWidget {
  const MeasurementComparisonPage({super.key});
  @override
  ConsumerState<MeasurementComparisonPage> createState() =>
      _MeasurementComparisonPageState();
}

class _MeasurementComparisonPageState
    extends ConsumerState<MeasurementComparisonPage> {
  String mode = 'session';
  String? first, second;
  DateTime? firstTime, secondTime;
  DateTimeRange? firstRange, secondRange;
  final selected = <String>{};
  int revision = 0;
  Future<List<Map<String, dynamic>>> _results(
    MeasurementAnalyticsRepository repo,
  ) async {
    if (selected.isEmpty) return [];
    final ids = selected.toList();
    if (mode == 'session' && first != null && second != null)
      return repo.compareSessions(first!, second!, ids);
    if (mode == 'time' && firstTime != null && secondTime != null)
      return repo.compareTimes(firstTime!, secondTime!, ids);
    if (mode == 'range' && firstRange != null && secondRange != null) {
      MeasurementRange convert(DateTimeRange r) => MeasurementRange(
        r.start,
        DateTime(r.end.year, r.end.month, r.end.day, 23, 59, 59, 999),
      );
      return repo.compareRanges(
        convert(firstRange!),
        convert(secondRange!),
        ids,
      );
    }
    return [];
  }

  Future<void> _pickTime(bool isFirst) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isFirst
          ? firstTime ?? DateTime.now()
          : secondTime ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 23, minute: 59),
    );
    if (t != null)
      setState(() {
        if (isFirst)
          firstTime = DateTime(d.year, d.month, d.day, t.hour, t.minute);
        else
          secondTime = DateTime(d.year, d.month, d.day, t.hour, t.minute);
        revision++;
      });
  }

  Future<void> _pickRange(bool isFirst) async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (r != null && mounted)
      setState(() {
        if (isFirst)
          firstRange = r;
        else
          secondRange = r;
        revision++;
      });
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(measurementAnalyticsRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('So sánh số đo')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.trackedMetrics(),
        builder: (context, m) {
          if (!m.hasData)
            return Center(
              child: m.hasError
                  ? Text('${m.error}')
                  : const CircularProgressIndicator(),
            );
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                initialValue: mode,
                decoration: const InputDecoration(labelText: 'Cách so sánh'),
                items: const [
                  DropdownMenuItem(
                    value: 'session',
                    child: Text('Hai phiên đo'),
                  ),
                  DropdownMenuItem(
                    value: 'time',
                    child: Text('Hai mốc thời gian'),
                  ),
                  DropdownMenuItem(
                    value: 'range',
                    child: Text('Hai khoảng thời gian'),
                  ),
                ],
                onChanged: (v) => setState(() {
                  mode = v ?? 'session';
                  revision++;
                }),
              ),
              if (mode == 'session')
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: repo.sessions(),
                  builder: (context, s) => Column(
                    children: [
                      for (final isFirst in [true, false])
                        DropdownButtonFormField<String>(
                          initialValue: isFirst ? first : second,
                          decoration: InputDecoration(
                            labelText: isFirst
                                ? 'Phiên thứ nhất'
                                : 'Phiên thứ hai',
                          ),
                          items: [
                            for (final row in s.data ?? [])
                              DropdownMenuItem(
                                value: row['id'] as String,
                                child: Text(_when(row['measured_at'])),
                              ),
                          ],
                          onChanged: (v) => setState(() {
                            if (isFirst)
                              first = v;
                            else
                              second = v;
                            revision++;
                          }),
                        ),
                    ],
                  ),
                ),
              if (mode == 'time')
                for (final isFirst in [true, false])
                  ListTile(
                    title: Text(isFirst ? 'Mốc thứ nhất' : 'Mốc thứ hai'),
                    subtitle: Text(
                      _when(
                        (isFirst ? firstTime : secondTime)
                            ?.millisecondsSinceEpoch,
                      ),
                    ),
                    onTap: () => _pickTime(isFirst),
                  ),
              if (mode == 'range')
                for (final isFirst in [true, false])
                  ListTile(
                    title: Text(isFirst ? 'Khoảng thứ nhất' : 'Khoảng thứ hai'),
                    subtitle: Text(
                      (isFirst ? firstRange : secondRange) == null
                          ? 'Chưa chọn'
                          : '${DateFormat('dd/MM/yyyy').format((isFirst ? firstRange : secondRange)!.start)} – ${DateFormat('dd/MM/yyyy').format((isFirst ? firstRange : secondRange)!.end)}',
                    ),
                    onTap: () => _pickRange(isFirst),
                  ),
              const SizedBox(height: 12),
              Text(
                'Chỉ số cần so sánh',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final metric in m.data!)
                CheckboxListTile(
                  value: selected.contains(metric['id']),
                  title: Text(
                    '${metric['icon']} ${metric['name']} · ${metric['unit']}',
                  ),
                  onChanged: (v) => setState(() {
                    if (v == true)
                      selected.add(metric['id'] as String);
                    else
                      selected.remove(metric['id']);
                    revision++;
                  }),
                ),
              FutureBuilder<List<Map<String, dynamic>>>(
                key: ValueKey(revision),
                future: _results(repo),
                builder: (context, s) {
                  if (!s.hasData)
                    return const Center(child: CircularProgressIndicator());
                  if (s.data!.isEmpty)
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Chọn hai mốc và chỉ số có dữ liệu ở cả hai bên.',
                      ),
                    );
                  return Column(
                    children: [
                      if (mode == 'range')
                        const Text(
                          'Giá trị ở mỗi khoảng là trung bình các lần đo thực tế.',
                        ),
                      for (final row in s.data!)
                        Card(
                          child: ListTile(
                            title: Text('${row['icon']} ${row['name']}'),
                            subtitle: Text(
                              '${_when(row['first_at'])}: ${_number(row['first_value'], 1)} ${row['measured_unit'] ?? row['unit']}\n${_when(row['second_at'])}: ${_number(row['second_value'], 1)} ${row['measured_unit'] ?? row['unit']}',
                            ),
                            trailing: Text(
                              '${(row['difference'] as num) >= 0 ? '+' : ''}${_number(row['difference'], 1)}',
                              style: const TextStyle(
                                color: _purple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
