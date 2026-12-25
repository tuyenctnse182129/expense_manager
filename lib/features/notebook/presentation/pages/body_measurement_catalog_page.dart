import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/body_measurement_repository.dart';
import 'body_measurement_page.dart';

class BodyMeasurementCatalogPage extends ConsumerStatefulWidget {
  const BodyMeasurementCatalogPage({super.key});
  @override
  ConsumerState<BodyMeasurementCatalogPage> createState() =>
      _BodyMeasurementCatalogPageState();
}

class _BodyMeasurementCatalogPageState
    extends ConsumerState<BodyMeasurementCatalogPage> {
  final search = TextEditingController();
  String? groupId, subgroupId;
  bool grid = true;
  int revision = 0;
  void reload() => setState(() => revision++);
  void back() => setState(() {
    if (subgroupId != null) {
      subgroupId = null;
    } else {
      groupId = null;
    }
  });
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(bodyMeasurementRepositoryProvider);
    return Scaffold(
      body: FutureBuilder<List<List<Map<String, dynamic>>>>(
        key: ValueKey(revision),
        future: Future.wait([repo.groups(), repo.subgroups(), repo.metrics()]),
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return Center(
              child: Text('Không tải được số đo: ${snapshot.error}'),
            );
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final groups = snapshot.data![0],
              subgroups = snapshot.data![1],
              metrics = snapshot.data![2];
          final group = groups.where((g) => g['id'] == groupId).firstOrNull;
          final subgroup = subgroups
              .where((g) => g['id'] == subgroupId)
              .firstOrNull;
          final q = search.text.trim().toLowerCase();
          bool match(Map<String, dynamic> row) =>
              '${row['name']}'.toLowerCase().contains(q);
          final visibleGroups = q.isEmpty
              ? groups
              : groups
                    .where(
                      (g) =>
                          match(g) ||
                          metrics.any(
                            (m) =>
                                m['group_id'] == g['id'] &&
                                (match(m) ||
                                    (m['subgroup_name'] ?? '')
                                        .toString()
                                        .toLowerCase()
                                        .contains(q)),
                          ),
                    )
                    .toList();
          final visibleSubgroups = subgroups
              .where(
                (g) =>
                    g['group_id'] == groupId &&
                    (q.isEmpty ||
                        match(g) ||
                        metrics.any(
                          (m) => m['subgroup_id'] == g['id'] && match(m),
                        )),
              )
              .toList();
          final visibleMetrics = metrics
              .where(
                (m) =>
                    m['group_id'] == groupId &&
                    (subgroupId == null || m['subgroup_id'] == subgroupId) &&
                    (q.isEmpty ||
                        match(m) ||
                        (subgroup != null && match(subgroup)) ||
                        (group != null && match(group))),
              )
              .toList();
          final showingGroups = groupId == null;
          final showingSubgroups =
              groupId == 'body-clothes' && subgroupId == null;
          final nodes = showingGroups
              ? visibleGroups
              : showingSubgroups
              ? visibleSubgroups
              : visibleMetrics;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Tìm chỉ số',
                    suffixIcon: IconButton(
                      tooltip: grid ? 'Dạng danh sách' : 'Dạng lưới',
                      onPressed: () => setState(() => grid = !grid),
                      icon: Icon(grid ? Icons.view_list : Icons.grid_view),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              if (!showingGroups)
                ListTile(
                  leading: IconButton(
                    onPressed: back,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  title: Text(
                    '${group?['icon'] ?? ''} ${group?['name'] ?? ''}${subgroup == null ? '' : ' › ${subgroup['name']}'}',
                  ),
                ),
              Expanded(
                child: nodes.isEmpty
                    ? const Center(child: Text('Không có chỉ số phù hợp.'))
                    : showingGroups || showingSubgroups
                    ? grid
                          ? GridView.builder(
                              padding: const EdgeInsets.all(12),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    childAspectRatio: 1.6,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                  ),
                              itemCount: nodes.length,
                              itemBuilder: (context, i) => _node(
                                nodes[i],
                                () => setState(() {
                                  if (showingGroups) {
                                    groupId = nodes[i]['id'] as String;
                                    subgroupId = null;
                                  } else {
                                    subgroupId = nodes[i]['id'] as String;
                                  }
                                }),
                              ),
                            )
                          : ListView.builder(
                              itemCount: nodes.length,
                              itemBuilder: (context, i) => _node(
                                nodes[i],
                                () => setState(() {
                                  if (showingGroups) {
                                    groupId = nodes[i]['id'] as String;
                                    subgroupId = null;
                                  } else {
                                    subgroupId = nodes[i]['id'] as String;
                                  }
                                }),
                              ),
                            )
                    : ListView.builder(
                        itemCount: nodes.length,
                        itemBuilder: (context, i) {
                          final m = nodes[i];
                          return ListTile(
                            leading: Text(
                              '${m['icon']}',
                              style: const TextStyle(fontSize: 28),
                            ),
                            title: Text('${m['name']}'),
                            subtitle: Text(
                              '${m['latest_value'] == null ? 'Chưa đo' : '${m['latest_value']} ${m['latest_unit'] ?? m['unit']}'}',
                            ),
                            trailing: const Icon(Icons.chevron_right),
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
                          );
                        },
                      ),
              ),
            ],
          );
        },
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

  Widget _node(Map<String, dynamic> row, VoidCallback tap) => Card(
    child: InkWell(
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Text('${row['icon']}', style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${row['name']}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}
