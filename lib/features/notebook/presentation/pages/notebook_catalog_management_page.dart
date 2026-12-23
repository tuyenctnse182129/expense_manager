import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/notebook_repository.dart';

class NotebookCatalogManagementPage extends ConsumerStatefulWidget {
  const NotebookCatalogManagementPage({super.key, this.table, this.query = ''});
  final String? table;
  final String query;
  @override
  ConsumerState<NotebookCatalogManagementPage> createState() => _State();
}

class _State extends ConsumerState<NotebookCatalogManagementPage> {
  int refresh = 0;
  final _path = <(String, String)>[];
  static const purple = Color(0xFF8C63DA);
  String _displayName(String table, int level, Object? value) {
    final name = '$value';
    if (table != 'ingredient_categories' || level != 1 || name.isEmpty) {
      return name;
    }
    final lower = name.toLowerCase();
    return '${lower[0].toUpperCase()}${lower.substring(1)}';
  }

  bool _retired(String table, Map<String, dynamic> row) {
    if (row['is_active'] != 0 || row['created_at'] != row['updated_at']) {
      return false;
    }
    final id = '${row['id']}';
    if (table == 'recipe_categories') {
      return id.startsWith('cat-') ||
          {'meal', 'cake', 'drink', 'dessert'}.contains(id) ||
          ['meal-', 'cake-', 'drink-', 'dessert-'].any(id.startsWith);
    }
    if (table == 'ingredient_categories') {
      return id.startsWith('legacy-ingredient-') ||
          id.startsWith('legacy-group-') ||
          id == 'legacy-ungrouped';
    }
    return false;
  }

  Future<bool> _hasMatchingChild(
    String table,
    String parentId,
    int level,
    String query,
  ) async {
    final repo = ref.read(notebookRepositoryProvider);
    final childTable = table == 'measurement_unit_groups'
        ? 'measurement_units'
        : table;
    final children = switch (childTable) {
      'ingredient_categories' => await repo.ingredientCategories(
        parentId,
        includeArchived: true,
      ),
      'recipe_categories' => await repo.categories(
        parentId: parentId,
        includeArchived: true,
      ),
      _ => (await repo.listActive(
        'measurement_units',
        includeArchived: true,
      )).where((row) => row['category'] == parentId).toList(),
    };
    for (final child in children) {
      if (_retired(childTable, child)) continue;
      if ('${child['name']}'.toLowerCase().contains(query)) return true;
      if (childTable == 'ingredient_categories' &&
          level < 2 &&
          await _hasMatchingChild(
            childTable,
            child['id'] as String,
            level + 1,
            query,
          ))
        return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => widget.table != null
      ? Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_path.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.arrow_back),
                title: Text(_path.last.$2),
                onTap: () => setState(() => _path.removeLast()),
              ),
            _tree(
              widget.table == 'measurement_unit_groups' && _path.isNotEmpty
                  ? 'measurement_units'
                  : widget.table!,
              _path.isEmpty ? null : _path.last.$1,
              _path.length + 1,
            ),
          ],
        )
      : DefaultTabController(
          length: 3,
          child: Column(
            children: [
              const TabBar(
                tabs: [
                  Tab(text: 'Nhóm nguyên liệu'),
                  Tab(text: 'Nhóm món ăn'),
                  Tab(text: 'Đơn vị đo'),
                ],
                isScrollable: true,
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _tree('ingredient_categories', null, 1),
                    _tree('recipe_categories', null, 1),
                    _tree('measurement_unit_groups', null, 1),
                  ],
                ),
              ),
            ],
          ),
        );

  Widget _tree(String table, String? parentId, int level) {
    final repo = ref.read(notebookRepositoryProvider);
    final Future<List<Map<String, dynamic>>> future = switch (table) {
      'ingredient_categories' => repo.ingredientCategories(
        parentId,
        includeArchived: true,
      ),
      'recipe_categories' => repo.categories(
        parentId: parentId,
        includeArchived: true,
      ),
      'measurement_unit_groups' => repo.listActive(
        'measurement_unit_groups',
        includeArchived: true,
      ),
      _ =>
        repo
            .listActive('measurement_units', includeArchived: true)
            .then(
              (rows) =>
                  rows.where((row) => row['category'] == parentId).toList(),
            ),
    };
    final visibleFuture = future.then((rows) async {
      final query = widget.query.toLowerCase();
      if (parentId != null || query.isEmpty) return rows;
      final visible = <Map<String, dynamic>>[];
      for (final row in rows) {
        if (_retired(table, row)) continue;
        if ('${row['name']}'.toLowerCase().contains(query) ||
            await _hasMatchingChild(table, row['id'] as String, level, query)) {
          visible.add(row);
        }
      }
      return visible;
    });
    return FutureBuilder<List<Map<String, dynamic>>>(
      key: ValueKey('$refresh:$table:$parentId'),
      future: visibleFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Không tải được danh mục: ${snapshot.error}'),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snapshot.data!
            .where((row) => !_retired(table, row))
            .toList();
        return ListView(
          shrinkWrap: parentId != null || widget.table != null,
          physics: parentId == null && widget.table == null
              ? null
              : const NeverScrollableScrollPhysics(),
          children: [
            for (final row in rows) _row(table, row, level),
            if (!(table == 'recipe_categories' && level > 2))
              ListTile(
                leading: const Icon(Icons.add_circle_outline, color: purple),
                title: Text(
                  rows.isEmpty ? 'Chưa có danh mục · Thêm mới' : 'Thêm mới',
                ),
                onTap: () => _edit(table, null, parentId, level),
              ),
          ],
        );
      },
    );
  }

  Widget _row(String table, Map<String, dynamic> row, int level) {
    final id = row['id'] as String;
    final hasChildren =
        (table == 'ingredient_categories' && level < 3) ||
        (table == 'recipe_categories' && level < 3) ||
        table == 'measurement_unit_groups';
    final actions = <Widget>[
      if (row['is_active'] == 0)
        IconButton(
          icon: const Icon(Icons.restore),
          tooltip: 'Khôi phục',
          onPressed: () async {
            await ref
                .read(notebookRepositoryProvider)
                .archive(table, id, archived: false);
            if (mounted) setState(() => refresh++);
          },
        ),
      IconButton(
        icon: const Icon(Icons.edit_outlined),
        tooltip: 'Sửa',
        onPressed: () => _edit(
          table,
          row,
          (table == 'measurement_units' ? row['category'] : row['parent_id'])
              as String?,
          level,
        ),
      ),
      IconButton(
        icon: const Icon(Icons.delete_outline),
        tooltip: 'Xóa',
        onPressed: () => _remove(table, row),
      ),
    ];
    if (!hasChildren) {
      return ListTile(
        contentPadding: EdgeInsets.only(left: 16.0 + (level - 1) * 14),
        leading: Text('${row['icon'] ?? '•'}'),
        title: Text(
          '${_displayName(table, level, row['name'])}${row['is_active'] == 0 ? ' · Đã ẩn' : ''}',
        ),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: actions),
      );
    }
    return ListTile(
      leading: Text('${row['icon'] ?? '📁'}'),
      title: Text(
        '${_displayName(table, level, row['name'])}${row['is_active'] == 0 ? ' · Đã ẩn' : ''}',
      ),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: actions),
      onTap: () => setState(
        () => _path.add((id, _displayName(table, level, row['name']))),
      ),
    );
  }

  Future<void> _edit(
    String table,
    Map<String, dynamic>? row,
    String? parentId,
    int level,
  ) async {
    final name = TextEditingController(text: row?['name'] as String?);
    final icon = TextEditingController(text: row?['icon'] as String? ?? '📁');
    final order = TextEditingController(text: '${row?['sort_order'] ?? 0}');
    final abbreviation = TextEditingController(
      text: row?['abbreviation'] as String?,
    );
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(row == null ? 'Thêm danh mục' : 'Sửa danh mục'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Tên'),
              ),
              if (table == 'ingredient_categories' && level < 3 ||
                  table == 'recipe_categories')
                TextField(
                  controller: icon,
                  decoration: const InputDecoration(labelText: 'Icon'),
                ),
              if (table == 'measurement_units')
                TextField(
                  controller: abbreviation,
                  decoration: const InputDecoration(labelText: 'Ký hiệu'),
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
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    try {
      if (result == true && name.text.trim().isNotEmpty) {
        final repo = ref.read(notebookRepositoryProvider);
        final id =
            row?['id'] as String? ??
            'custom-${DateTime.now().microsecondsSinceEpoch}';
        final sort = int.tryParse(order.text) ?? 0;
        if (table == 'ingredient_categories') {
          await repo.saveIngredientCategory(
            id: id,
            name: name.text.trim(),
            icon: icon.text.trim(),
            parentId: parentId,
            sortOrder: sort,
          );
        } else if (table == 'measurement_unit_groups') {
          await repo.saveUnitGroup(id, name.text.trim(), sort);
        } else {
          await repo.saveNamed(
            table: table,
            id: id,
            name: name.text.trim(),
            icon: icon.text.trim(),
            parentId: parentId,
            abbreviation: abbreviation.text.trim().isEmpty
                ? null
                : abbreviation.text.trim(),
            category: table == 'measurement_units' ? parentId : null,
            sortOrder: sort,
          );
        }
        if (mounted) setState(() => refresh++);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      name.dispose();
      icon.dispose();
      order.dispose();
      abbreviation.dispose();
    }
  }

  Future<void> _remove(String table, Map<String, dynamic> row) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa danh mục?'),
        content: Text(
          'Xóa ${row['name']}? Danh mục đang được sử dụng sẽ chỉ được ẩn.',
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
    try {
      final repo = ref.read(notebookRepositoryProvider);
      try {
        await repo.deleteNamed(table, row['id'] as String);
      } catch (_) {
        await repo.archive(table, row['id'] as String);
      }
      if (mounted) setState(() => refresh++);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }
}
