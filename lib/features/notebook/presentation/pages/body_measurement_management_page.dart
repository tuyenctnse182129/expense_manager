import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/body_measurement_repository.dart';

class BodyMeasurementManagementPage extends ConsumerStatefulWidget {
  const BodyMeasurementManagementPage({super.key});
  @override
  ConsumerState<BodyMeasurementManagementPage> createState() =>
      _BodyMeasurementManagementPageState();
}

class _BodyMeasurementManagementPageState
    extends ConsumerState<BodyMeasurementManagementPage> {
  int revision = 0;
  String? groupId, subgroupId;
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void reload() => setState(() => revision++);
  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bodyMeasurementRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý số đo')),
      body: FutureBuilder<List<List<Map<String, dynamic>>>>(
        key: ValueKey(revision),
        future: Future.wait([
          repo.groups(includeHidden: true),
          repo.subgroups(),
          repo.metrics(includeHidden: true),
          repo.presets(includeHidden: true),
        ]),
        builder: (context, s) {
          if (!s.hasData)
            return Center(
              child: s.hasError
                  ? Text('${s.error}')
                  : const CircularProgressIndicator(),
            );
          final groups = s.data![0],
              subgroups = s.data![1],
              metrics = s.data![2],
              presets = s.data![3];
          bool matches(Map<String, dynamic> row) => '${row['name']}'
              .toLowerCase()
              .contains(search.text.trim().toLowerCase());
          return ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Tìm nhóm, chỉ số hoặc preset',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              if (groupId != null)
                ListTile(
                  leading: const Icon(Icons.arrow_back),
                  title: Text(
                    '${groups.where((g) => g['id'] == groupId).firstOrNull?['name'] ?? ''}${subgroupId == null ? '' : ' › ${subgroups.where((g) => g['id'] == subgroupId).firstOrNull?['name'] ?? ''}'}',
                  ),
                  onTap: () => setState(() {
                    if (subgroupId != null) {
                      subgroupId = null;
                    } else {
                      groupId = null;
                    }
                  }),
                ),
              if (groupId == null)
                _header('Nhóm chỉ số', () => _editGroup(repo)),
              for (final g
                  in groupId == null
                      ? groups.where(matches)
                      : <Map<String, dynamic>>[])
                ListTile(
                  leading: Text('${g['icon']}'),
                  title: Text(
                    '${g['name']}${g['is_active'] == 0 ? ' · Đã ẩn' : ''}',
                  ),
                  subtitle: Text('${g['description'] ?? ''}'),
                  onTap: () => setState(() {
                    groupId = g['id'] as String;
                    subgroupId = null;
                  }),
                  trailing: _actions(
                    delete: true,
                    onEdit: () => _editGroup(repo, g),
                    onToggle: () => _delete(repo, 'body_metric_groups', g),
                  ),
                ),
              if (groupId == 'body-clothes' && subgroupId == null)
                _header('Nhóm con', () => _editSubgroup(repo)),
              for (final g
                  in groupId == 'body-clothes' && subgroupId == null
                      ? subgroups.where(matches)
                      : <Map<String, dynamic>>[])
                ListTile(
                  leading: Text('${g['icon']}'),
                  title: Text('${g['name']}'),
                  onTap: () => setState(() => subgroupId = g['id'] as String),
                  trailing: _actions(
                    delete: true,
                    onEdit: () => _editSubgroup(repo, g),
                    onToggle: () => _delete(repo, 'body_metric_subgroups', g),
                  ),
                ),
              if (groupId != null &&
                  (groupId != 'body-clothes' || subgroupId != null))
                _header('Chỉ số', () => _editMetric(repo, groups)),
              for (final m
                  in groupId != null &&
                          (groupId != 'body-clothes' || subgroupId != null)
                      ? metrics.where(
                          (m) =>
                              m['group_id'] == groupId &&
                              (groupId != 'body-clothes' ||
                                  m['subgroup_id'] == subgroupId) &&
                              matches(m),
                        )
                      : <Map<String, dynamic>>[])
                ListTile(
                  leading: Text('${m['icon']}'),
                  title: Text(
                    '${m['name']}${m['is_active'] == 0 ? ' · Đã ẩn' : ''}',
                  ),
                  subtitle: Text('${m['group_name'] ?? ''} · ${m['unit']}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Hướng dẫn đo',
                        onPressed: () => _editGuide(repo, m),
                        icon: const Icon(Icons.menu_book_outlined),
                      ),
                      _actions(
                        delete: true,
                        onEdit: () => _editMetric(repo, groups, m),
                        onToggle: () => _delete(repo, 'body_metrics', m),
                      ),
                    ],
                  ),
                ),
              if (groupId == null)
                _header('Preset', () => _editPreset(repo, metrics)),
              for (final p
                  in groupId == null
                      ? presets.where(matches)
                      : <Map<String, dynamic>>[])
                ListTile(
                  leading: Text('${p['icon']}'),
                  title: Text(
                    '${p['name']}${p['is_active'] == 0 ? ' · Đã ẩn' : ''}',
                  ),
                  trailing: _actions(
                    onEdit: () => _editPreset(repo, metrics, p),
                    onToggle: () => _toggle(repo, 'measurement_presets', p),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(String title, VoidCallback add) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        IconButton(onPressed: add, icon: const Icon(Icons.add_circle_outline)),
      ],
    ),
  );
  Widget _actions({
    bool delete = false,
    required VoidCallback onEdit,
    required VoidCallback onToggle,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
      IconButton(
        onPressed: onToggle,
        icon: Icon(
          delete ? Icons.delete_outline : Icons.visibility_off_outlined,
        ),
      ),
    ],
  );
  Future<void> _delete(
    BodyMeasurementRepository repo,
    String table,
    Map<String, dynamic> row,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa danh mục?'),
        content: Text(
          'Xóa vĩnh viễn ${row['name']} và toàn bộ dữ liệu đo liên quan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await repo.deleteCatalogItem(table, row['id'] as String);
    reload();
  }

  Future<void> _editSubgroup(
    BodyMeasurementRepository repo, [
    Map<String, dynamic>? old,
  ]) async {
    final name = TextEditingController(text: old?['name'] as String?);
    final icon = TextEditingController(text: old?['icon'] as String? ?? '👕');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(old == null ? 'Thêm nhóm con' : 'Sửa nhóm con'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Tên nhóm con'),
            ),
            TextField(
              controller: icon,
              decoration: const InputDecoration(labelText: 'Emoji'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await repo.saveSubgroup(
                  id: old?['id'] as String?,
                  name: name.text,
                  icon: icon.text,
                  sortOrder: old?['sort_order'] as int? ?? 0,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                reload();
              } catch (e) {
                if (ctx.mounted)
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    name.dispose();
    icon.dispose();
  }

  Future<void> _toggle(
    BodyMeasurementRepository repo,
    String table,
    Map<String, dynamic> row,
  ) async {
    await repo.setActive(table, row['id'] as String, row['is_active'] == 0);
    reload();
  }

  Future<void> _editGroup(
    BodyMeasurementRepository repo, [
    Map<String, dynamic>? old,
  ]) async {
    final name = TextEditingController(text: old?['name'] as String?),
        icon = TextEditingController(text: old?['icon'] as String? ?? '📏'),
        description = TextEditingController(
          text: old?['description'] as String?,
        ),
        order = TextEditingController(text: '${old?['sort_order'] ?? 0}');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(old == null ? 'Thêm nhóm' : 'Sửa nhóm'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Tên nhóm'),
              ),
              TextField(
                controller: icon,
                decoration: const InputDecoration(labelText: 'Emoji'),
              ),
              TextField(
                controller: description,
                decoration: const InputDecoration(labelText: 'Mô tả'),
              ),
              TextField(
                controller: order,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Thứ tự'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await repo.saveGroup(
                  id: old?['id'] as String?,
                  name: name.text,
                  icon: icon.text,
                  description: description.text,
                  sortOrder: int.tryParse(order.text) ?? 0,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                reload();
              } catch (e) {
                if (ctx.mounted)
                  ScaffoldMessenger.of(ctx)
                      .showSnackBar(SnackBar(content: Text('$e')));
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    name.dispose();
    icon.dispose();
    description.dispose();
    order.dispose();
  }

  Future<void> _editMetric(
    BodyMeasurementRepository repo,
    List<Map<String, dynamic>> groups, [
    Map<String, dynamic>? old,
  ]) async {
    if (groups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tạo nhóm trước khi thêm chỉ số')),
      );
      return;
    }
    final name = TextEditingController(text: old?['name'] as String?),
        icon = TextEditingController(text: old?['icon'] as String? ?? '📏'),
        description = TextEditingController(
          text: old?['description'] as String?,
        ),
        unit = TextEditingController(text: old?['unit'] as String? ?? 'cm'),
        order = TextEditingController(text: '${old?['sort_order'] ?? 0}');
    String group =
        old?['group_id'] as String? ?? groupId ?? groups.first['id'] as String;
    String? sub = old?['subgroup_id'] as String? ?? subgroupId;
    final subgroups = await repo.subgroups(groupId: 'body-clothes');
    int precision = old?['precision'] as int? ?? 1;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text(old == null ? 'Thêm chỉ số' : 'Sửa chỉ số'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Tên chỉ số'),
                ),
                TextField(
                  controller: icon,
                  decoration: const InputDecoration(labelText: 'Emoji'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: group,
                  decoration: const InputDecoration(labelText: 'Nhóm'),
                  items: [
                    for (final g in groups)
                      DropdownMenuItem(
                        value: g['id'] as String,
                        child: Text('${g['icon']} ${g['name']}'),
                      ),
                  ],
                  onChanged: (v) => refresh(() {
                    group = v ?? group;
                    sub = group == 'body-clothes'
                        ? (subgroups.isEmpty
                              ? null
                              : subgroups.first['id'] as String)
                        : null;
                  }),
                ),
                if (group == 'body-clothes')
                  DropdownButtonFormField<String>(
                    initialValue:
                        sub ??
                        (subgroups.isEmpty
                            ? null
                            : subgroups.first['id'] as String),
                    decoration: const InputDecoration(labelText: 'Nhóm con'),
                    items: [
                      for (final g in subgroups)
                        DropdownMenuItem(
                          value: g['id'] as String,
                          child: Text('${g['icon']} ${g['name']}'),
                        ),
                    ],
                    onChanged: (v) => refresh(() => sub = v),
                  ),
                TextField(
                  controller: description,
                  decoration: const InputDecoration(labelText: 'Mô tả'),
                ),
                TextField(
                  controller: unit,
                  decoration: const InputDecoration(labelText: 'Đơn vị'),
                ),
                DropdownButtonFormField<int>(
                  initialValue: precision,
                  decoration: const InputDecoration(
                    labelText: 'Số chữ số thập phân',
                  ),
                  items: [
                    for (var n = 0; n <= 6; n++)
                      DropdownMenuItem(value: n, child: Text('$n')),
                  ],
                  onChanged: (v) => refresh(() => precision = v ?? 1),
                ),
                TextField(
                  controller: order,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Thứ tự'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await repo.saveMetric(
                    id: old?['id'] as String?,
                    groupId: group,
                    subgroupId: group == 'body-clothes'
                        ? (sub ??
                              (subgroups.isEmpty
                                  ? null
                                  : subgroups.first['id'] as String))
                        : null,
                    name: name.text,
                    icon: icon.text,
                    unit: unit.text,
                    description: description.text,
                    precision: precision,
                    sortOrder: int.tryParse(order.text) ?? 0,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  reload();
                } catch (e) {
                  if (ctx.mounted)
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    for (final c in [name, icon, description, unit, order]) c.dispose();
  }

  Future<void> _editPreset(
    BodyMeasurementRepository repo,
    List<Map<String, dynamic>> metrics, [
    Map<String, dynamic>? old,
  ]) async {
    final name = TextEditingController(text: old?['name'] as String?),
        icon = TextEditingController(text: old?['icon'] as String? ?? '📏'),
        order = TextEditingController(text: '${old?['sort_order'] ?? 0}');
    final chosen = old == null
        ? <String>[]
        : await repo.presetMetricIds(old['id'] as String);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text(old == null ? 'Thêm preset' : 'Sửa preset'),
          content: SizedBox(
            width: 400,
            height: 450,
            child: Column(
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Tên preset'),
                ),
                TextField(
                  controller: icon,
                  decoration: const InputDecoration(labelText: 'Emoji'),
                ),
                TextField(
                  controller: order,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Thứ tự'),
                ),
                const Text('Chọn chỉ số. Dùng mũi tên để sắp xếp.'),
                Expanded(
                  child: ListView(
                    children: [
                      for (final m in metrics)
                        CheckboxListTile(
                          value: chosen.contains(m['id']),
                          title: Text('${m['icon']} ${m['name']}'),
                          secondary: chosen.contains(m['id'])
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    InkWell(
                                      onTap: () {
                                        final i = chosen.indexOf(
                                          m['id'] as String,
                                        );
                                        if (i > 0)
                                          refresh(() {
                                            chosen.removeAt(i);
                                            chosen.insert(
                                              i - 1,
                                              m['id'] as String,
                                            );
                                          });
                                      },
                                      child: const Icon(
                                        Icons.arrow_upward,
                                        size: 18,
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () {
                                        final i = chosen.indexOf(
                                          m['id'] as String,
                                        );
                                        if (i < chosen.length - 1)
                                          refresh(() {
                                            chosen.removeAt(i);
                                            chosen.insert(
                                              i + 1,
                                              m['id'] as String,
                                            );
                                          });
                                      },
                                      child: const Icon(
                                        Icons.arrow_downward,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                )
                              : null,
                          onChanged: (v) => refresh(() {
                            if (v == true)
                              chosen.add(m['id'] as String);
                            else
                              chosen.remove(m['id']);
                          }),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  await repo.savePreset(
                    id: old?['id'] as String?,
                    name: name.text,
                    icon: icon.text,
                    metricIds: chosen,
                    sortOrder: int.tryParse(order.text) ?? 0,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  reload();
                } catch (e) {
                  if (ctx.mounted)
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    icon.dispose();
    order.dispose();
  }

  Future<void> _editGuide(
    BodyMeasurementRepository repo,
    Map<String, dynamic> metric,
  ) async {
    final old = await repo.guide(metric['id'] as String);
    if (!mounted) return;
    final fields = {
      for (final key in [
        'title',
        'content',
        'tools',
        'posture',
        'placement',
        'steps',
        'tips',
        'image_url',
      ])
        key: TextEditingController(text: old?[key] as String?),
    };
    String? source = old?['image_source'] as String?,
        path = old?['image_path'] as String?;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => AlertDialog(
          title: Text('Hướng dẫn: ${metric['name']}'),
          content: SizedBox(
            width: 420,
            height: 540,
            child: ListView(
              children: [
                for (final entry in fields.entries)
                  TextField(
                    controller: entry.value,
                    maxLines: entry.key == 'steps' ? 3 : 1,
                    decoration: InputDecoration(
                      labelText: {
                        'title': 'Tiêu đề',
                        'content': 'Mô tả',
                        'tools': 'Dụng cụ',
                        'posture': 'Tư thế',
                        'placement': 'Vị trí thước',
                        'steps': 'Các bước',
                        'tips': 'Lưu ý',
                        'image_url': 'URL ảnh',
                      }[entry.key],
                    ),
                  ),
                TextButton.icon(
                  onPressed: () async {
                    try {
                      final local = await repo.pickGuideImage();
                      if (local != null)
                        refresh(() {
                          path = local;
                          source = 'local';
                          fields['image_url']!.clear();
                        });
                    } catch (e) {
                      if (ctx.mounted)
                        ScaffoldMessenger.of(ctx)
                            .showSnackBar(SnackBar(content: Text('$e')));
                    }
                  },
                  icon: const Icon(Icons.image_outlined),
                  label: Text(
                    path == null ? 'Chọn ảnh local' : 'Đã chọn ảnh local',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final url = fields['image_url']!.text.trim();
                  if (url.isNotEmpty) {
                    final uri = Uri.tryParse(url);
                    if (uri == null ||
                        !{'http', 'https'}.contains(uri.scheme) ||
                        !uri.hasAuthority)
                      throw FormatException('URL ảnh không hợp lệ');
                    source = 'url';
                  }
                  await repo.saveGuide(
                    metricId: metric['id'] as String,
                    title: fields['title']!.text,
                    content: fields['content']!.text,
                    tools: fields['tools']!.text,
                    posture: fields['posture']!.text,
                    placement: fields['placement']!.text,
                    steps: fields['steps']!.text,
                    tips: fields['tips']!.text,
                    imageSource: source,
                    imagePath: path,
                    imageUrl: url.isEmpty ? null : url,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  reload();
                } catch (e) {
                  if (ctx.mounted)
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    for (final c in fields.values) c.dispose();
  }
}
