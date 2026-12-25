import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/body_measurement_repository.dart';
import '../../domain/measurement_period.dart';
import '../widgets/measurement_chart.dart';
import '../widgets/measurement_history.dart';

const _purple = Color(0xFF8C63DA);
String _date(Object? epoch) => epoch == null
    ? 'Chưa đo'
    : DateFormat('dd/MM/yyyy HH:mm')
          .format(DateTime.fromMillisecondsSinceEpoch((epoch as num).toInt()));
String _value(Object? value, int precision) => value == null
    ? 'Chưa có dữ liệu'
    : (value as num).toDouble().toStringAsFixed(precision);

class BodyMeasurementPage extends ConsumerStatefulWidget {
  const BodyMeasurementPage({super.key});
  @override
  ConsumerState<BodyMeasurementPage> createState() =>
      _BodyMeasurementPageState();
}

class _BodyMeasurementPageState extends ConsumerState<BodyMeasurementPage> {
  final search = TextEditingController();
  String? group;
  bool hidden = false;
  String sort = 'name';
  int revision = 0;
  void reload() => setState(() => revision++);
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bodyMeasurementRepositoryProvider);
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: search,
              onChanged: (_) => reload(),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Tìm chỉ số',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          SizedBox(
            height: 50,
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: repo.groups(includeHidden: true),
              builder: (context, s) => ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: group == null,
                    onSelected: (_) => setState(() => group = null),
                  ),
                  for (final g in s.data ?? [])
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        label: Text('${g['icon']} ${g['name']}'),
                        selected: group == g['id'],
                        onSelected: (_) => setState(() => group = g['id']),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              const SizedBox(width: 12),
              FilterChip(
                label: const Text('Hiện chỉ số đã ẩn'),
                selected: hidden,
                onSelected: (v) => setState(() => hidden = v),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: sort,
                items: const [
                  DropdownMenuItem(value: 'name', child: Text('Theo tên')),
                  DropdownMenuItem(value: 'updated', child: Text('Mới đo')),
                ],
                onChanged: (v) => setState(() => sort = v ?? 'name'),
              ),
              const SizedBox(width: 12),
            ],
          ),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              key: ValueKey(revision),
              future: repo.metrics(
                query: search.text,
                groupId: group,
                includeHidden: hidden,
                sort: sort,
              ),
              builder: (context, s) {
                if (!s.hasData)
                  return Center(
                    child: s.hasError
                        ? Text('Không tải được số đo: ${s.error}')
                        : const CircularProgressIndicator(),
                  );
                final rows = s.data!;
                if (rows.isEmpty)
                  return const Center(child: Text('Không có chỉ số phù hợp.'));
                return ListView.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final m = rows[i];
                    final precision = (m['precision'] as int?) ?? 1;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (i == 0 || rows[i - 1]['group_id'] != m['group_id'])
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                            child: Text(
                              '${m['group_icon'] ?? ''} ${m['group_name'] ?? 'Khác'}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ListTile(
                          leading: Text(
                            '${m['icon']}',
                            style: const TextStyle(fontSize: 28),
                          ),
                          title: Text(
                            '${m['name']}${m['is_active'] == 0 ? ' · Đã ẩn' : ''}',
                          ),
                          subtitle: Text(
                            '${m['group_name'] ?? 'Chưa phân nhóm'} · ${_date(m['latest_at'])}',
                          ),
                          trailing: Text(
                            m['latest_value'] == null
                                ? '—'
                                : '${_value(m['latest_value'], precision)} ${m['latest_unit'] ?? m['unit']}',
                            style: const TextStyle(
                              color: _purple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MetricDetailPage(
                                  metricId: m['id'] as String,
                                ),
                              ),
                            );
                            reload();
                          },
                          onLongPress: () async {
                            await repo.setActive(
                              'body_metrics',
                              m['id'] as String,
                              m['is_active'] == 0,
                            );
                            reload();
                          },
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const QuickMeasurementPage()),
          );
          reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Ghi nhận nhanh'),
      ),
    );
  }
}

class QuickMeasurementPage extends ConsumerStatefulWidget {
  const QuickMeasurementPage({super.key});
  @override
  ConsumerState<QuickMeasurementPage> createState() =>
      _QuickMeasurementPageState();
}

class _QuickMeasurementPageState extends ConsumerState<QuickMeasurementPage> {
  final selected = <String>{};
  final values = <String, TextEditingController>{};
  final note = TextEditingController();
  DateTime measured = DateTime.now();
  bool saving = false;
  String? preset;
  @override
  void dispose() {
    for (final c in values.values) c.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: measured,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(measured),
    );
    if (t == null) return;
    setState(
      () => measured = DateTime(d.year, d.month, d.day, t.hour, t.minute),
    );
  }

  Future<void> save() async {
    if (saving) return;
    final parsed = <String, double?>{};
    for (final id in selected) {
      final raw = values[id]?.text.trim() ?? '';
      if (raw.isEmpty) continue;
      final n = double.tryParse(raw.replaceAll(',', '.'));
      if (n == null || !n.isFinite || n <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Chỉ nhập số dương hợp lệ.')),
        );
        return;
      }
      parsed[id] = n;
    }
    if (parsed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nhập ít nhất một giá trị.')),
      );
      return;
    }
    setState(() => saving = true);
    try {
      await ref
          .read(bodyMeasurementRepositoryProvider)
          .saveSession(measuredAt: measured, note: note.text, values: parsed);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Lưu thất bại: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bodyMeasurementRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Ghi nhận nhanh')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: repo.metrics(),
        builder: (context, s) {
          if (!s.hasData)
            return Center(
              child: s.hasError
                  ? Text('${s.error}')
                  : const CircularProgressIndicator(),
            );
          final metrics = s.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FutureBuilder<List<Map<String, dynamic>>>(
                future: repo.presets(),
                builder: (context, p) => DropdownButtonFormField<String>(
                  initialValue: preset,
                  decoration: const InputDecoration(labelText: 'Preset'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Tự chọn')),
                    for (final x in p.data ?? [])
                      DropdownMenuItem(
                        value: x['id'] as String,
                        child: Text('${x['icon']} ${x['name']}'),
                      ),
                  ],
                  onChanged: (id) async {
                    if (id == null) return;
                    final ids = id.isEmpty
                        ? <String>[]
                        : await repo.presetMetricIds(id);
                    if (mounted)
                      setState(() {
                        preset = id;
                        selected
                          ..clear()
                          ..addAll(ids);
                        for (final metricId in ids) {
                          values.putIfAbsent(
                            metricId,
                            () => TextEditingController(),
                          );
                        }
                      });
                  },
                ),
              ),
              ListTile(
                title: const Text('Ngày và giờ đo'),
                subtitle: Text(_date(measured.millisecondsSinceEpoch)),
                trailing: const Icon(Icons.calendar_today),
                onTap: pickDate,
              ),
              TextField(
                controller: note,
                decoration: const InputDecoration(labelText: 'Ghi chú'),
              ),
              const SizedBox(height: 12),
              const Text('Chọn chỉ số và nhập giá trị cần lưu'),
              for (final m in metrics)
                Card(
                  child: Column(
                    children: [
                      CheckboxListTile(
                        value: selected.contains(m['id']),
                        title: Text('${m['icon']} ${m['name']}'),
                        subtitle: Text('${m['unit']}'),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            selected.add(m['id'] as String);
                            values.putIfAbsent(
                              m['id'] as String,
                              () => TextEditingController(),
                            );
                          } else {
                            selected.remove(m['id']);
                          }
                        }),
                      ),
                      if (selected.contains(m['id']))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: TextField(
                            controller: values[m['id']],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Giá trị (${m['unit']})',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: saving ? null : save,
                child: Text(saving ? 'Đang lưu...' : 'Lưu phiên đo'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class MetricDetailPage extends ConsumerStatefulWidget {
  const MetricDetailPage({super.key, required this.metricId});
  final String metricId;
  @override
  ConsumerState<MetricDetailPage> createState() => _MetricDetailPageState();
}

class _MetricDetailPageState extends ConsumerState<MetricDetailPage> {
  int revision = 0;
  MeasurementPeriod period = MeasurementPeriod.all;
  String? selectedId;
  void reload() => setState(() => revision++);
  Future<void> _showGuide(
    BuildContext context,
    BodyMeasurementRepository repo,
    Map<String, dynamic> metric,
    Map<String, dynamic> guide,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _GuideDialog(metric: metric, guide: guide, repo: repo),
    );
    if (mounted) reload();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bodyMeasurementRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết chỉ số')),
      body: FutureBuilder<Map<String, dynamic>?>(
        key: ValueKey(revision),
        future: repo.metric(widget.metricId),
        builder: (context, m) {
          if (!m.hasData)
            return Center(
              child: m.hasError
                  ? Text('${m.error}')
                  : const CircularProgressIndicator(),
            );
          final metric = m.data!;
          return FutureBuilder<List<Map<String, dynamic>>>(
            future: repo.history(widget.metricId),
            builder: (context, s) {
              if (!s.hasData)
                return Center(
                  child: s.hasError
                      ? Text('${s.error}')
                      : const CircularProgressIndicator(),
                );
              final history = s.data!
                  .where(
                    (row) => period.containsEpoch(
                      row['measured_at'] as int,
                      DateTime.now(),
                    ),
                  )
                  .toList();
              final precision = (metric['precision'] as int?) ?? 1;
              final latest = history.firstOrNull,
                  previous = history.length > 1 ? history[1] : null;
              final delta = latest != null && previous != null
                  ? (latest['value'] as num).toDouble() -
                        (previous['value'] as num).toDouble()
                  : null;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        Text(
                          '${metric['icon']}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          '${metric['name']}',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFFC8F8A),
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Mới nhất: ${latest == null ? 'Chưa có dữ liệu' : '${_value(latest['value'], precision)} ${latest['display_unit']} · ${_date(latest['measured_at'])}'}',
                  ),
                  Text(
                    'Trước đó: ${previous == null ? 'Chưa có dữ liệu' : '${_value(previous['value'], precision)} ${previous['display_unit']}'}',
                  ),
                  Text(
                    'Thay đổi: ${delta == null ? '—' : '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(precision)} ${metric['unit']}'}',
                  ),
                  const SizedBox(height: 12),
                  FutureBuilder<Map<String, dynamic>?>(
                    future: repo.guide(widget.metricId),
                    builder: (context, guideSnapshot) => Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: () async {
                              await _editValue(context, repo, metric, null);
                              reload();
                            },
                            icon: const Icon(Icons.add),
                            label: const Text('Thêm lần đo'),
                          ),
                        ),
                        if (guideSnapshot.data != null) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFFFC8F8A),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                              ),
                              onPressed: () => _showGuide(
                                context,
                                repo,
                                metric,
                                guideSnapshot.data!,
                              ),
                              child: const Text(
                                'Hướng dẫn',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Biểu đồ',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: _purple),
                  ),
                  MeasurementChart(
                    points: history.reversed.toList(),
                    precision: precision,
                    selectedId: selectedId,
                    onSelected: (id) => setState(() => selectedId = id),
                  ),
                  MeasurementHistory(
                    rows: history,
                    limit: 4,
                    title: 'Lịch sử đo',
                    selectedId: selectedId,
                    trailing: PopupMenuButton<MeasurementPeriod>(
                      tooltip: 'Lọc lịch sử',
                      initialValue: period,
                      onSelected: (value) => setState(() {
                        period = value;
                        selectedId = null;
                      }),
                      itemBuilder: (_) => [
                        for (final value in MeasurementPeriod.values)
                          PopupMenuItem(value: value, child: Text(value.label)),
                      ],
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(period.label),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                    itemBuilder: (context, row) => ListTile(
                      title: Text(
                        '${_value(row['value'], precision)} ${row['display_unit']}',
                      ),
                      subtitle: Text(
                        '${_date(row['measured_at'])}${(row['session_note'] as String?)?.isNotEmpty == true ? ' · ${row['session_note']}' : ''}',
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'edit') {
                            await _editValue(context, repo, metric, row);
                          } else {
                            final yes = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: const Text('Xóa lần đo?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: const Text('Hủy'),
                                  ),
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: const Text('Xóa'),
                                  ),
                                ],
                              ),
                            );
                            if (yes == true)
                              await repo.deleteValue(row['id'] as String);
                          }
                          reload();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Sửa')),
                          PopupMenuItem(value: 'delete', child: Text('Xóa')),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _editValue(
  BuildContext context,
  BodyMeasurementRepository repo,
  Map<String, dynamic> metric,
  Map<String, dynamic>? old,
) async {
  final value = TextEditingController(text: old?['value']?.toString());
  final note = TextEditingController(text: old?['session_note'] as String?);
  var date = old == null
      ? DateTime.now()
      : DateTime.fromMillisecondsSinceEpoch(old['measured_at'] as int);
  var busy = false;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => AlertDialog(
        title: Text(old == null ? 'Thêm lần đo' : 'Sửa lần đo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Giá trị (${metric['unit']})',
              ),
            ),
            ListTile(
              title: const Text('Đơn vị'),
              trailing: Text('${metric['unit']}'),
            ),
            ListTile(
              title: Text(_date(date.millisecondsSinceEpoch)),
              trailing: const Icon(Icons.calendar_today),
              onTap: () async {
                final d = await showDatePicker(
                  context: ctx,
                  initialDate: date,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2100),
                );
                if (d == null || !ctx.mounted) return;
                final t = await showTimePicker(
                  context: ctx,
                  initialTime: TimeOfDay.fromDateTime(date),
                );
                if (t != null)
                  update(
                    () => date = DateTime(
                      d.year,
                      d.month,
                      d.day,
                      t.hour,
                      t.minute,
                    ),
                  );
              },
            ),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final n = double.tryParse(
                      value.text.trim().replaceAll(',', '.'),
                    );
                    if (n == null || !n.isFinite || n <= 0) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        const SnackBar(
                          content: Text('Giá trị phải là số dương hợp lệ'),
                        ),
                      );
                      return;
                    }
                    update(() => busy = true);
                    try {
                      if (old == null) {
                        await repo.saveSession(
                          measuredAt: date,
                          note: note.text,
                          values: {metric['id'] as String: n},
                        );
                      } else {
                        await repo.updateValue(
                          valueId: old['id'] as String,
                          value: n,
                          measuredAt: date,
                          note: note.text,
                        );
                      }
                      if (ctx.mounted) Navigator.pop(ctx);
                    } catch (e) {
                      if (ctx.mounted)
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text('$e')));
                    } finally {
                      if (ctx.mounted) update(() => busy = false);
                    }
                  },
            child: const Text('Lưu'),
          ),
        ],
      ),
    ),
  );
  value.dispose();
  note.dispose();
}

class _GuideDialog extends StatefulWidget {
  const _GuideDialog({
    required this.metric,
    required this.guide,
    required this.repo,
  });
  final Map<String, dynamic> metric;
  final Map<String, dynamic> guide;
  final BodyMeasurementRepository repo;

  @override
  State<_GuideDialog> createState() => _GuideDialogState();
}

class _GuideDialogState extends State<_GuideDialog> {
  late final TextEditingController steps;
  late final TextEditingController tips;
  final ScrollController scroll = ScrollController();
  bool editing = false;
  bool saving = false;
  late String displayedSteps;
  late String displayedTips;

  @override
  void initState() {
    super.initState();
    displayedSteps = widget.guide['steps'] as String? ?? '';
    displayedTips = widget.guide['tips'] as String? ?? '';
    steps = TextEditingController(text: displayedSteps);
    tips = TextEditingController(text: displayedTips);
  }

  @override
  void dispose() {
    steps.dispose();
    tips.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.repo.updateGuideText(
        metricId: widget.metric['id'] as String,
        steps: steps.text,
        tips: tips.text,
      );
      if (mounted)
        setState(() {
          displayedSteps = steps.text;
          displayedTips = tips.text;
          editing = false;
        });
      if (scroll.hasClients) scroll.jumpTo(0);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không lưu được hướng dẫn: $e')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Row(
      children: [
        Text(
          '${widget.metric['icon']}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${widget.metric['name']}',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (!editing)
          IconButton(
            tooltip: 'Chỉnh sửa hướng dẫn',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => setState(() => editing = true),
          ),
      ],
    ),
    content: SizedBox(
      width: 420,
      child: SingleChildScrollView(
        controller: scroll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: editing
              ? [
                  TextField(
                    controller: steps,
                    maxLines: 5,
                    minLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Cách đo',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: tips,
                    maxLines: 5,
                    minLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Lưu ý',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ]
              : [
                  Text(
                    'Cách đo',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: _purple),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayedSteps.isEmpty
                        ? 'Chưa có nội dung'
                        : displayedSteps,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Lưu ý',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: _purple),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    displayedTips.isEmpty ? 'Chưa có nội dung' : displayedTips,
                  ),
                  for (final entry in const [
                    ('content', 'Mô tả'),
                    ('tools', 'Dụng cụ'),
                    ('posture', 'Tư thế'),
                    ('placement', 'Vị trí'),
                  ])
                    if ((widget.guide[entry.$1] as String?)?.isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text('${entry.$2}: ${widget.guide[entry.$1]}'),
                      ),
                  _GuideImage(guide: widget.guide, repo: widget.repo),
                ],
        ),
      ),
    ),
    actions: editing
        ? [
            TextButton(
              onPressed: saving
                  ? null
                  : () => setState(() {
                      steps.text = displayedSteps;
                      tips.text = displayedTips;
                      editing = false;
                    }),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Đang lưu...' : 'Lưu'),
            ),
          ]
        : [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Đóng'),
            ),
          ],
  );
}

class _GuideImage extends StatelessWidget {
  const _GuideImage({required this.guide, required this.repo});
  final Map<String, dynamic> guide;
  final BodyMeasurementRepository repo;
  @override
  Widget build(BuildContext context) {
    if (guide['image_source'] == 'url')
      return Image.network(
        guide['image_url'] as String? ?? '',
        height: 160,
        errorBuilder: (_, __, ___) =>
            const Text('Không tải được ảnh hướng dẫn'),
      );
    if (guide['image_source'] == 'local')
      return FutureBuilder<File?>(
        future: repo.guideImage(guide['image_path'] as String?),
        builder: (context, s) => s.data == null
            ? const Text('Ảnh hướng dẫn không còn trên thiết bị')
            : Image.file(
                s.data!,
                height: 160,
                errorBuilder: (_, __, ___) =>
                    const Text('Ảnh hướng dẫn bị lỗi'),
              ),
      );
    return const SizedBox.shrink();
  }
}
