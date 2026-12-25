import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/measurement_analytics_repository.dart';
import '../../domain/measurement_period.dart';
import 'body_measurement_page.dart';
import '../widgets/measurement_chart.dart';
import '../widgets/measurement_history.dart';

const _purple = Color(0xFF8C63DA), _pink = Color(0xFFFC8F8A);
String _when(Object? epoch) => epoch == null
    ? 'Chưa đo'
    : DateFormat('dd/MM/yyyy HH:mm')
          .format(DateTime.fromMillisecondsSinceEpoch((epoch as num).toInt()));
String _number(Object? n, int precision) =>
    n == null ? '—' : (n as num).toDouble().toStringAsFixed(precision);
String _day(Object? epoch) => epoch == null
    ? 'Chưa đo'
    : DateFormat('dd/MM/yyyy')
          .format(DateTime.fromMillisecondsSinceEpoch((epoch as num).toInt()));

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
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: _purple),
              ),
              Row(
                children: [
                  Expanded(
                    child: _summary(
                      'Phiên đo',
                      '${data['sessions']}',
                      Icons.event_note,
                    ),
                  ),
                  Expanded(
                    child: _summary(
                      'Đang theo dõi',
                      '${data['metrics']}',
                      Icons.straighten,
                    ),
                  ),
                  Expanded(
                    child: _summary(
                      'Đo gần nhất',
                      _day(data['latest_at']),
                      Icons.schedule,
                    ),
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
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: _purple),
                ),
                for (final m in latest)
                  ListTile(
                    leading: Text(
                      '${m['icon']}',
                      style: const TextStyle(fontSize: 24),
                    ),
                    title: Text('${m['name']}'),
                    subtitle: Text(
                      '${m['group_name'] ?? ''}${m['subgroup_name'] == null ? '' : ' › ${m['subgroup_name']}'} · ${_when(m['latest_at'])}',
                    ),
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
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: _purple),
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: repo.trackedMetrics(),
                builder: (context, ms) => _metricTree(ms.data ?? []),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summary(String label, String value, IconData icon) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _purple, size: 15),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _metricTree(List<Map<String, dynamic>> metrics) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final metric in metrics) {
      groups.putIfAbsent(metric['group_id'] as String, () => []).add(metric);
    }
    return Column(
      children: [
        for (final rows in groups.values)
          ListTile(
            title: Text(
              '${rows.first['group_icon']} ${rows.first['group_name']}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showGroup(rows),
          ),
      ],
    );
  }

  Future<void> _showGroup(List<Map<String, dynamic>> rows) async {
    String? subgroup;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, update) {
          final subgroupRows = subgroup == null
              ? rows
              : rows.where((m) => m['subgroup_id'] == subgroup).toList();
          final subgroups = <String, Map<String, dynamic>>{};
          for (final m in rows) {
            final id = m['subgroup_id'] as String?;
            if (id != null) subgroups.putIfAbsent(id, () => m);
          }
          return AlertDialog(
            title: Row(
              children: [
                if (subgroup != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: 'Quay lại',
                    onPressed: () => update(() => subgroup = null),
                  ),
                Expanded(
                  child: Text(
                    subgroup == null
                        ? '${rows.first['group_name']}'
                        : '${subgroupRows.first['subgroup_name']}',
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(dialogContext),
                ),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: ListView(
                shrinkWrap: true,
                children: [
                  if (subgroup == null) ...[
                    for (final m in rows.where((m) => m['subgroup_id'] == null))
                      ListTile(
                        leading: Text('${m['icon']}'),
                        title: Text('${m['name']}'),
                        onTap: () => _openMetric(dialogContext, m),
                      ),
                    for (final entry in subgroups.entries)
                      ListTile(
                        leading: Text('${entry.value['subgroup_icon']}'),
                        title: Text('${entry.value['subgroup_name']}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => update(() => subgroup = entry.key),
                      ),
                  ] else
                    for (final m in subgroupRows)
                      ListTile(
                        leading: Text('${m['icon']}'),
                        title: Text('${m['name']}'),
                        onTap: () => _openMetric(dialogContext, m),
                      ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openMetric(
    BuildContext dialogContext,
    Map<String, dynamic> metric,
  ) async {
    Navigator.pop(dialogContext);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MetricAnalyticsPage(metric: metric)),
    );
    if (mounted) reload();
  }
}

class MetricAnalyticsPage extends ConsumerStatefulWidget {
  const MetricAnalyticsPage({super.key, required this.metric});
  final Map<String, dynamic> metric;
  @override
  ConsumerState<MetricAnalyticsPage> createState() =>
      _MetricAnalyticsPageState();
}

class _MetricAnalyticsPageState extends ConsumerState<MetricAnalyticsPage> {
  MeasurementPeriod period = MeasurementPeriod.all;
  MeasurementRange range = MeasurementRange(null, null);
  int revision = 0;
  String? selectedId;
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

  void _setPeriod(MeasurementPeriod value) {
    final bounds = value.bounds(DateTime.now());
    setState(() {
      period = value;
      range = MeasurementRange(
        bounds.start,
        bounds.endExclusive,
        endExclusive: true,
      );
      selectedId = null;
      _refreshStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final metric = widget.metric, precision = metric['precision'] as int? ?? 1;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${metric['icon']} ${metric['group_name'] ?? ''}${metric['subgroup_name'] == null ? '' : ' › ${metric['subgroup_name']}'} › ${metric['name']}',
        ),
      ),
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
              if (points.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Chưa có lần đo trong khoảng thời gian này.'),
                  ),
                ),
              if (points.isNotEmpty) ...[
                Row(
                  children: [
                    Expanded(
                      child: _stat(
                        'Mới nhất',
                        stats['latest']['value'],
                        precision,
                        metric['unit'],
                      ),
                    ),
                    Expanded(
                      child: _stat(
                        'Lần trước',
                        stats['previous']?['value'],
                        precision,
                        metric['unit'],
                      ),
                    ),
                    Expanded(
                      child: _stat(
                        'Thay đổi',
                        stats['previous'] == null
                            ? null
                            : (stats['latest']['value'] as num) -
                                  (stats['previous']['value'] as num),
                        precision,
                        metric['unit'],
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: _stat(
                        'Nhỏ nhất',
                        stats['min'],
                        precision,
                        metric['unit'],
                      ),
                    ),
                    Expanded(
                      child: _stat(
                        'Lớn nhất',
                        stats['max'],
                        precision,
                        metric['unit'],
                      ),
                    ),
                    Expanded(
                      child: _stat(
                        'Trung bình',
                        stats['average'],
                        precision,
                        metric['unit'],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  'Xu hướng theo thời gian · ${metric['unit']}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: _purple),
                ),
                MeasurementChart(
                  points: points,
                  precision: precision,
                  selectedId: selectedId,
                  height: 220,
                  onSelected: (id) => setState(() => selectedId = id),
                ),
                const SizedBox(height: 12),
              ],
              MeasurementHistory(
                rows: points.reversed.toList(),
                limit: 3,
                title: 'Lịch sử',
                selectedId: selectedId,
                trailing: PopupMenuButton<MeasurementPeriod>(
                  tooltip: 'Lọc theo',
                  initialValue: period,
                  onSelected: _setPeriod,
                  itemBuilder: (_) => [
                    for (final value in MeasurementPeriod.values)
                      PopupMenuItem(value: value, child: Text(value.label)),
                  ],
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: _purple),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.filter_alt_outlined, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Lọc theo: ${period.label}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                itemBuilder: (context, p) => ListTile(
                  title: Text('${_number(p['value'], precision)} ${p['unit']}'),
                  subtitle: Text(
                    '${_when(p['measured_at'])}${(p['note'] as String?)?.isNotEmpty == true ? ' · ${p['note']}' : ''}',
                  ),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            MetricDetailPage(metricId: metric['id'] as String),
                      ),
                    );
                    if (mounted) setState(_refreshStats);
                  },
                ),
              ),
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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  value == null ? '—' : '${_number(value, precision)} $unit',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _purple,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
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
                    '${metric['icon']} ${metric['group_name'] ?? ''}${metric['subgroup_name'] == null ? '' : ' › ${metric['subgroup_name']}'} › ${metric['name']} · ${metric['unit']}',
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
