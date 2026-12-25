import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/database/app_database.dart';
import '../../../../data/repositories/notebook_repository.dart';
import '../../../../data/repositories/recipe_media_repository.dart';
import '../widgets/recipe_media_gallery.dart';
import 'body_measurement_catalog_page.dart';
import 'body_measurement_management_page.dart';
import 'measurement_analytics_page.dart';
import 'notebook_storage_page.dart';
import 'notebook_catalog_management_page.dart';
import '../../domain/recipe_calculations.dart';

const _purple = Color(0xFF8C63DA);
const _pink = Color(0xFFFC8F8A);

String _amount(num value) {
  final text = value.toString();
  return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
}

String _displayDm1(String value) {
  if (value.isEmpty) return value;
  final lower = value.toLowerCase();
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

String _timeTypeLabel(Object? value) => switch (value) {
  'work' => 'Thao tác',
  'wait' => 'Chờ',
  'cook' => 'Nấu',
  'chill' => 'Làm lạnh',
  _ => 'Khác',
};

String _timeUnitLabel(Object? value) => switch (value) {
  'hour' => 'giờ',
  'second' => 'giây',
  _ => 'phút',
};

class NotebookMiniAppPage extends StatefulWidget {
  const NotebookMiniAppPage({super.key});
  @override
  State<NotebookMiniAppPage> createState() => _NotebookMiniAppPageState();
}

class _NotebookMiniAppPageState extends State<NotebookMiniAppPage> {
  int _selected = 0;
  static const _tabs = ['Công thức', 'Số đo', 'Thống kê', 'Quản lý'];
  static const _icons = [
    Icons.restaurant_menu,
    Icons.straighten,
    Icons.insights,
    Icons.tune,
  ];
  @override
  Widget build(BuildContext context) => Theme(
    data: Theme.of(context).copyWith(
      colorScheme: Theme.of(context).colorScheme
          .copyWith(primary: _purple, secondary: _pink),
    ),
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Sổ tay'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: switch (_selected) {
        0 => const RecipeListPage(),
        1 => const BodyMeasurementCatalogPage(),
        2 => const MeasurementAnalyticsPage(),
        3 => const NotebookManagementPage(),
        _ => _Placeholder(title: _tabs[_selected], icon: _icons[_selected]),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selected,
        onDestinationSelected: (i) => setState(() => _selected = i),
        indicatorColor: _purple.withValues(alpha: .16),
        destinations: List.generate(
          4,
          (i) => NavigationDestination(icon: Icon(_icons[i]), label: _tabs[i]),
        ),
      ),
    ),
  );
}

class RecipeListPage extends ConsumerStatefulWidget {
  const RecipeListPage({super.key});
  @override
  ConsumerState<RecipeListPage> createState() => _RecipeListPageState();
}

class _RecipeListPageState extends ConsumerState<RecipeListPage> {
  final _search = TextEditingController();
  String? _parentCategory;
  bool? _favorite;
  bool _grid = true;
  int _refresh = 0;
  Future<List<Map<String, dynamic>>> _load() => ref
      .read(notebookRepositoryProvider)
      .searchRecipes(
        query: _search.text,
        favorite: _favorite,
        parentCategoryId: _parentCategory,
      );
  void _reload() => setState(() => _refresh++);
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Tìm công thức',
              suffixIcon: IconButton(
                onPressed: () => setState(() => _grid = !_grid),
                icon: Icon(_grid ? Icons.view_list : Icons.grid_view),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onChanged: (_) => _reload(),
          ),
        ),
        SizedBox(
          height: 52,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: ref.read(notebookRepositoryProvider).categories(),
            builder: (context, snapshot) => ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: PopupMenuButton<String>(
                    tooltip: 'Nhóm món',
                    onSelected: (id) => setState(() {
                      _parentCategory = id == '__all__' ? null : id;
                      _refresh++;
                    }),
                    itemBuilder: (_) => [
                      const PopupMenuItem<String>(
                        value: '__all__',
                        child: Text('Tất cả'),
                      ),
                      for (final category
                          in snapshot.data ?? <Map<String, dynamic>>[])
                        PopupMenuItem<String>(
                          value: category['id'] as String,
                          child: Text(
                            "${category['icon']} ${category['name']}",
                          ),
                        ),
                    ],
                    child: Chip(
                      backgroundColor: _parentCategory == null
                          ? null
                          : _purple.withValues(alpha: .2),
                      label: Text(
                        _parentCategory == null
                            ? 'Nhóm món: Tất cả'
                            : 'Nhóm món: ${snapshot.data?.where((x) => x['id'] == _parentCategory).firstOrNull?['name'] ?? ''}',
                      ),
                    ),
                  ),
                ),
                FilterChip(
                  label: const Text('Yêu thích'),
                  selected: _favorite == true,
                  selectedColor: _pink.withValues(alpha: .25),
                  onSelected: (value) =>
                      setState(() => _favorite = value ? true : null),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            key: ValueKey(_refresh),
            future: _load(),
            builder: (context, s) {
              if (s.connectionState == ConnectionState.waiting)
                return const Center(child: CircularProgressIndicator());
              if (s.hasError)
                return Center(
                  child: Text('Không tải được công thức: ${s.error}'),
                );
              final rows = s.data ?? [];
              if (rows.isEmpty) return const _Empty();
              return _grid
                  ? GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: .78,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemCount: rows.length,
                      itemBuilder: (context, i) => _recipeCard(rows[i]),
                    )
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, i) => _recipeTile(rows[i]),
                    );
            },
          ),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      backgroundColor: _purple,
      foregroundColor: Colors.white,
      onPressed: () => _edit(),
      icon: const Icon(Icons.add),
      label: const Text('Thêm công thức'),
    ),
  );
  Widget _recipeCard(Map<String, dynamic> r) => Card(
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => _detail(r),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: double.infinity,
                  child: RecipeCoverThumbnail(recipe: r),
                ),
              ),
            ),
            Text(
              '${r['title']}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFC8F8A),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${r['category_icon'] ?? ''} ${r['category_name'] ?? 'Chưa phân loại'}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              'Thời gian ${RecipeCalculations.formatDuration(r['step_duration_seconds'] as int?)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _recipeTile(Map<String, dynamic> r) => ListTile(
    leading: SizedBox(
      width: 56,
      height: 56,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: RecipeCoverThumbnail(recipe: r),
      ),
    ),
    title: Text('${r['title']}'),
    subtitle: Text(
      '${r['category_name'] ?? 'Chưa phân loại'} · ${r['difficulty']} · ${(r['prep_minutes'] ?? 0) + (r['cook_minutes'] ?? 0)} phút',
    ),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if ((r['is_tried'] ?? 0) == 1)
          const Icon(Icons.check_circle, color: Colors.green),
        const SizedBox(width: 8),
        Icon(
          (r['is_favorite'] ?? 0) == 1 ? Icons.favorite : Icons.favorite_border,
          color: _pink,
        ),
      ],
    ),
    onTap: () => _detail(r),
  );
  Future<void> _edit([Map<String, dynamic>? existing]) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RecipeEditorPage(recipe: existing)),
    );
    if (result == true) _reload();
  }

  Future<void> _detail(Map<String, dynamic> r) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => RecipeDetailSheet(
        recipe: r,
        onEdit: () {
          Navigator.pop(ctx);
          _edit(r);
        },
      ),
    );
    _reload();
  }
}

class _CategoryPickerSheet extends StatefulWidget {
  const _CategoryPickerSheet({
    required this.categories,
    required this.repository,
  });
  final List<Map<String, dynamic>> categories;
  final NotebookRepository repository;
  @override
  State<_CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<_CategoryPickerSheet> {
  final _search = TextEditingController();
  String? _parent;
  List<Map<String, dynamic>> _children = [];
  @override
  Widget build(BuildContext context) {
    final roots = widget.categories
        .where(
          (e) => e['name'].toString().toLowerCase().contains(
            _search.text.toLowerCase(),
          ),
        )
        .toList();
    final children = _children
        .where(
          (e) => e['name'].toString().toLowerCase().contains(
            _search.text.toLowerCase(),
          ),
        )
        .toList();
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .75,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Tìm danh mục',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    title: const Text('Tất cả danh mục'),
                    onTap: () => Navigator.pop(context, (null, null)),
                  ),
                  for (final root in roots) ...[
                    ListTile(
                      leading: Text('${root['icon']}'),
                      title: Text('${root['name']}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.filter_alt_outlined),
                        tooltip: 'Chọn danh mục cha',
                        onPressed: () => Navigator.pop(context, (
                          root['id'] as String,
                          null,
                        )),
                      ),
                      onTap: () async {
                        final kids = await widget.repository.categories(
                          parentId: root['id'] as String,
                        );
                        setState(() {
                          _parent = root['id'] as String;
                          _children = kids;
                        });
                      },
                    ),
                    if (_parent == root['id'])
                      for (final child in children)
                        ListTile(
                          contentPadding: const EdgeInsets.only(left: 48),
                          leading: Text('${child['icon']}'),
                          title: Text('${child['name']}'),
                          onTap: () => Navigator.pop(context, (
                            _parent,
                            child['id'] as String,
                          )),
                        ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_outlined, size: 58, color: _purple),
          SizedBox(height: 12),
          Text(
            'Chưa có công thức phù hợp',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
          ),
          Text('Thêm công thức mới hoặc xóa bộ lọc để xem lại.'),
        ],
      ),
    ),
  );
}

class RecipeEditorPage extends ConsumerStatefulWidget {
  const RecipeEditorPage({super.key, this.recipe});
  final Map<String, dynamic>? recipe;
  @override
  ConsumerState<RecipeEditorPage> createState() => _RecipeEditorPageState();
}

class _IngredientDraft {
  _IngredientDraft({
    String name = '',
    String quantity = '',
    String? ingredientId,
    String? unitId,
    String? note,
    this.groupId,
    this.dm1Id,
    this.dm2Id,
    this.dm3Id,
    this.dm1Name,
    this.dm2Name,
    this.dm3Name,
  }) : name = TextEditingController(text: name),
       quantity = TextEditingController(text: quantity),
       note = TextEditingController(text: note);
  final TextEditingController name;
  final TextEditingController quantity;
  final TextEditingController note;
  String? ingredientId;
  String? unitId;
  String? groupId;
  String? dm1Id;
  String? dm2Id;
  String? dm3Id;
  String? dm1Name;
  String? dm2Name;
  String? dm3Name;
}

class _RecipeGroupDraft {
  _RecipeGroupDraft(this.id, String name)
    : name = TextEditingController(text: name);
  final String id;
  final TextEditingController name;
}

class _StepDraft {
  _StepDraft({
    String? id,
    String title = '',
    String instruction = '',
    String? timeType,
    String timeValue = '',
    String? timeUnit,
    String? note,
  }) : id = id ?? 'step-${DateTime.now().microsecondsSinceEpoch}',
       title = TextEditingController(text: title),
       instruction = TextEditingController(text: instruction),
       timeValue = TextEditingController(text: timeValue),
       note = TextEditingController(text: note),
       timeType = timeType,
       timeUnit = timeUnit;
  final String id;
  final TextEditingController title;
  final TextEditingController instruction;
  final TextEditingController timeValue;
  final TextEditingController note;
  String? timeType;
  String? timeUnit;
}

class _RecipeEditorPageState extends ConsumerState<RecipeEditorPage> {
  late final RecipeMediaRepository _mediaRepo;
  final _pendingMedia = <PickedMedia>[];
  late final String _recipeId =
      (widget.recipe?['id'] as String?) ??
      'recipe-${DateTime.now().microsecondsSinceEpoch}';
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(
    text: widget.recipe?['title'] as String?,
  );
  late final _description = TextEditingController(
    text: widget.recipe?['description'] as String?,
  );
  late final _servings = TextEditingController(
    text: widget.recipe?['servings']?.toString() ?? '2',
  );
  late final _source = TextEditingController(
    text: widget.recipe?['source'] as String?,
  );
  final _tags = TextEditingController();
  String? _category;
  String _difficulty = 'medium';
  final _steps = <_StepDraft>[_StepDraft()];
  final _ingredients = <_IngredientDraft>[_IngredientDraft()];
  final _groups = <_RecipeGroupDraft>[];
  bool _loading = false;
  bool _dirty = false;
  bool _busy = false;
  PickedMedia? _coverDraft;
  @override
  void initState() {
    super.initState();
    _mediaRepo = ref.read(recipeMediaRepositoryProvider);
    _category = widget.recipe?['category_id'] as String?;
    _difficulty = (widget.recipe?['difficulty'] as String?) ?? 'medium';
    _groups.add(_RecipeGroupDraft('$_recipeId-group-0', 'Nguyên liệu'));
    _ingredients.first.groupId = _groups.first.id;
    if (widget.recipe != null) _loadExisting();
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    try {
      final d = await ref
          .read(notebookRepositoryProvider)
          .recipeDetail(widget.recipe!['id'] as String);
      if (d == null || !mounted) return;
      _title.text = d['title'] as String? ?? '';
      _description.text = d['description'] as String? ?? '';
      _servings.text =
          d['servings_text']?.toString() ?? d['servings']?.toString() ?? '';
      _source.text = d['source'] as String? ?? '';
      _tags.text = (d['tags'] as List).map((x) => x['name']).join(', ');
      _ingredients
        ..clear()
        ..addAll(
          (d['ingredients'] as List).map(
            (x) => _IngredientDraft(
              name:
                  (x['dm3_name'] ?? x['dm2_name'] ?? x['name']) as String? ??
                  '',
              quantity:
                  x['quantity_text']?.toString() ??
                  x['quantity']?.toString() ??
                  '',
              ingredientId: x['ingredient_id'] as String?,
              unitId: x['unit_id'] as String?,
              note: x['note'] as String?,
              groupId: x['group_id'] as String?,
              dm1Id: x['dm1_id'] as String?,
              dm2Id: x['dm2_id'] as String?,
              dm3Id: x['dm3_id'] as String?,
              dm1Name: x['dm1_name'] as String?,
              dm2Name: x['dm2_name'] as String?,
              dm3Name: x['dm3_name'] as String?,
            ),
          ),
        );
      if (_ingredients.isEmpty) _ingredients.add(_IngredientDraft());
      _groups
        ..forEach((x) => x.name.dispose())
        ..clear()
        ..addAll(
          (d['groups'] as List).map(
            (x) => _RecipeGroupDraft(x['id'] as String, x['name'] as String),
          ),
        );
      if (_groups.isEmpty)
        _groups.add(_RecipeGroupDraft('$_recipeId-group-0', 'Nguyên liệu'));
      for (final ingredient in _ingredients) {
        if (!_groups.any((g) => g.id == ingredient.groupId))
          ingredient.groupId = _groups.first.id;
      }
      _steps
        ..clear()
        ..addAll(
          (d['steps'] as List).map(
            (x) => _StepDraft(
              id: x['id'] as String?,
              title: x['title'] as String? ?? '',
              instruction: x['instruction'] as String? ?? '',
              timeType: x['time_type'] as String?,
              timeValue: x['time_value']?.toString() ?? '',
              timeUnit: x['time_unit'] as String?,
              note: x['note'] as String?,
            ),
          ),
        );
      if (_steps.isEmpty) _steps.add(_StepDraft());
      if (mounted)
        setState(() {
          _category = d['category_id'] as String?;
          _difficulty = d['difficulty'] as String? ?? 'medium';
        });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không tải được công thức: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (!didPop && _dirty) {
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Thoát không lưu?'),
            content: const Text('Các thay đổi chưa lưu sẽ bị mất.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Ở lại'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Thoát'),
              ),
            ],
          ),
        );
        if (leave == true && mounted) {
          _dirty = false;
          Navigator.pop(context);
        }
      }
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.recipe == null ? 'Thêm công thức' : 'Sửa công thức'),
      ),
      body: Form(
        key: _form,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _section('Thông tin chung'),
                  _coverPicker(),
                  TextFormField(
                    controller: _title,
                    onChanged: (_) => _dirty = true,
                    decoration: const InputDecoration(
                      labelText: 'Tên công thức *',
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Nhập tên công thức'
                        : null,
                  ),
                  _searchCategoryPicker(),
                  TextFormField(
                    controller: _description,
                    onChanged: (_) => _dirty = true,
                    decoration: const InputDecoration(labelText: 'Mô tả'),
                    maxLines: 3,
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _servings,
                          onChanged: (_) => _dirty = true,
                          decoration: const InputDecoration(
                            labelText: 'Khẩu phần',
                          ),
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _difficulty,
                          decoration: const InputDecoration(
                            labelText: 'Độ khó',
                          ),
                          items: const [
                            DropdownMenuItem(value: 'easy', child: Text('Dễ')),
                            DropdownMenuItem(
                              value: 'medium',
                              child: Text('Trung bình'),
                            ),
                            DropdownMenuItem(value: 'hard', child: Text('Khó')),
                          ],
                          onChanged: (v) =>
                              setState(() => _difficulty = v ?? 'medium'),
                        ),
                      ),
                    ],
                  ),

                  _section('Nguyên liệu'),
                  for (var i = 0; i < _ingredients.length; i++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ingredients[i].name,
                            onChanged: (_) => _dirty = true,
                            decoration: InputDecoration(
                              labelText: 'Nguyên liệu ${i + 1}',
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Chọn nguyên liệu có sẵn',
                          onPressed: () => _pickIngredient(_ingredients[i]),
                          icon: const Icon(Icons.search, color: _purple),
                        ),
                        IconButton(
                          onPressed: () => setState(
                            () => _ingredients.add(
                              _IngredientDraft(groupId: 'recipe-group'),
                            ),
                          ),
                          icon: const Icon(
                            Icons.add_circle_outline,
                            color: _purple,
                          ),
                        ),
                        if (_ingredients.length > 1)
                          IconButton(
                            tooltip: 'Xóa nguyên liệu',
                            onPressed: () => setState(() {
                              final removed = _ingredients.removeAt(i);
                              removed.name.dispose();
                              removed.quantity.dispose();
                              removed.note.dispose();
                              _dirty = true;
                            }),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                          ),
                        if (i > 0)
                          IconButton(
                            tooltip: 'Lên',
                            onPressed: () => setState(() {
                              final item = _ingredients.removeAt(i);
                              _ingredients.insert(i - 1, item);
                              _dirty = true;
                            }),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                        if (i < _ingredients.length - 1)
                          IconButton(
                            tooltip: 'Xuống',
                            onPressed: () => setState(() {
                              final item = _ingredients.removeAt(i);
                              _ingredients.insert(i + 1, item);
                              _dirty = true;
                            }),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                      ],
                    ),
                    if (_ingredients[i].dm1Name != null)
                      Text(
                        [
                          _displayDm1(_ingredients[i].dm1Name!),
                          _ingredients[i].dm2Name,
                          _ingredients[i].dm3Name,
                        ].whereType<String>().join(' → '),
                      ),
                    TextFormField(
                      controller: _ingredients[i].quantity,
                      decoration: const InputDecoration(labelText: 'Số lượng'),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) return null;
                        final number = double.tryParse(value.trim());
                        return number != null && number.isFinite && number > 0
                            ? null
                            : 'Nhập số thập phân lớn hơn 0';
                      },
                      onChanged: (_) => _dirty = true,
                    ),
                    _unitPicker(_ingredients[i]),
                    TextFormField(
                      controller: _ingredients[i].note,
                      decoration: const InputDecoration(labelText: 'Ghi chú'),
                      onChanged: (_) => _dirty = true,
                    ),
                  ],
                  _section('Công đoạn'),
                  for (var i = 0; i < _steps.length; i++) ...[
                    Text(
                      'Công đoạn ${i + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _purple,
                      ),
                    ),
                    TextFormField(
                      controller: _steps[i].title,
                      decoration: const InputDecoration(
                        labelText: 'Tiêu đề công đoạn',
                      ),
                      onChanged: (_) => _dirty = true,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _steps[i].timeType,
                            decoration: const InputDecoration(
                              labelText: 'Loại thời gian',
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'work',
                                child: Text('Thao tác'),
                              ),
                              DropdownMenuItem(
                                value: 'wait',
                                child: Text('Chờ'),
                              ),
                              DropdownMenuItem(
                                value: 'cook',
                                child: Text('Nấu'),
                              ),
                              DropdownMenuItem(
                                value: 'chill',
                                child: Text('Làm lạnh'),
                              ),
                              DropdownMenuItem(
                                value: 'other',
                                child: Text('Khác'),
                              ),
                            ],
                            onChanged: (v) => setState(() {
                              _steps[i].timeType = v;
                              _dirty = true;
                            }),
                          ),
                        ),
                        Expanded(
                          child: TextFormField(
                            controller: _steps[i].timeValue,
                            decoration: const InputDecoration(
                              labelText: 'Thời lượng (phút)',
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty)
                                return null;
                              final number = double.tryParse(value.trim());
                              if (number == null ||
                                  !number.isFinite ||
                                  number < 0)
                                return 'Thời lượng không hợp lệ';
                              if (_steps[i].timeUnit == null)
                                return 'Chọn đơn vị';
                              return null;
                            },
                            onChanged: (_) => _dirty = true,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        for (final unit in const [
                          ('hour', 'Giờ'),
                          ('minute', 'Phút'),
                          ('second', 'Giây'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(unit.$2),
                              selected: _steps[i].timeUnit == unit.$1,
                              selectedColor: _purple.withValues(alpha: .2),
                              onSelected: (_) => setState(() {
                                _steps[i].timeUnit = unit.$1;
                                _dirty = true;
                              }),
                            ),
                          ),
                      ],
                    ),
                    TextFormField(
                      controller: _steps[i].instruction,
                      decoration: const InputDecoration(
                        labelText: 'Chi tiết công đoạn',
                      ),
                      maxLines: 3,
                    ),
                    /* TextFormField(
                      controller: _steps[i].note,
                      decoration: const InputDecoration(
                        labelText: 'Ghi chú công đoạn',
                      ),
                      onChanged: (_) => _dirty = true,
                    ), */
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (_steps.length > 1)
                          IconButton(
                            tooltip: 'Xóa công đoạn',
                            onPressed: () => setState(() {
                              final removed = _steps.removeAt(i);
                              removed.title.dispose();
                              removed.instruction.dispose();
                              removed.timeValue.dispose();
                              removed.note.dispose();
                              _dirty = true;
                            }),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                          ),
                        if (i > 0)
                          IconButton(
                            tooltip: 'Lên',
                            onPressed: () => setState(() {
                              final item = _steps.removeAt(i);
                              _steps.insert(i - 1, item);
                              _dirty = true;
                            }),
                            icon: const Icon(Icons.arrow_upward),
                          ),
                        if (i < _steps.length - 1)
                          IconButton(
                            tooltip: 'Xuống',
                            onPressed: () => setState(() {
                              final item = _steps.removeAt(i);
                              _steps.insert(i + 1, item);
                              _dirty = true;
                            }),
                            icon: const Icon(Icons.arrow_downward),
                          ),
                      ],
                    ),
                  ],
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _steps.add(_StepDraft());
                      _dirty = true;
                    }),
                    icon: const Icon(Icons.add),
                    label: const Text('Thêm công đoạn'),
                  ),
                  _section('Media'),
                  if (widget.recipe == null)
                    _pendingMediaEditor()
                  else
                    RecipeMediaGallery(recipeId: _recipeId, videoOnly: true),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? _null : _save,
                    child: _busy
                        ? const CircularProgressIndicator()
                        : const Text('Lưu công thức'),
                  ),
                ],
              ),
      ),
    ),
  );
  VoidCallback? get _null => null;
  Widget _pendingMediaEditor() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: () async {
              try {
                final picked = await _mediaRepo.pickLocalVideos();
                if (mounted) setState(() => _pendingMedia.addAll(picked));
              } catch (error) {
                if (mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Không chọn được video: $error')),
                  );
              }
            },
            icon: const Icon(Icons.video_library_outlined),
            label: const Text('Thêm video'),
          ),
          OutlinedButton.icon(
            onPressed: _addPendingUrl,
            icon: const Icon(Icons.link),
            label: const Text('Thêm URL'),
          ),
        ],
      ),
      for (final media in _pendingMedia)
        Card(
          child: ListTile(
            onTap: () async {
              if (media.source == 'local') {
                await showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog(
                    child: SizedBox(
                      width: 360,
                      height: 240,
                      child: RecipeVideoPlayer(
                        media: media,
                        repository: _mediaRepo,
                      ),
                    ),
                  ),
                );
              } else if (media.remoteUrl != null) {
                final uri = Uri.tryParse(media.remoteUrl!);
                if (uri != null)
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            leading: SizedBox(
              width: 56,
              height: 56,
              child: FutureBuilder<Uint8List?>(
                future: _pendingThumbnail(media),
                builder: (context, snapshot) => snapshot.data == null
                    ? Icon(
                        media.mediaType == 'video'
                            ? Icons.play_circle
                            : Icons.link,
                        color: _purple,
                      )
                    : Image.memory(snapshot.data!, fit: BoxFit.cover),
              ),
            ),
            title: Text(media.name),
            subtitle: Text(
              media.source == 'local' ? 'Video local' : 'Liên kết',
            ),
            trailing: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () async {
                setState(() => _pendingMedia.remove(media));
                await _mediaRepo.discardPicked(media.id);
              },
            ),
          ),
        ),
    ],
  );

  Future<Uint8List?> _pendingThumbnail(PickedMedia media) async {
    if (media.mediaType != 'video' || media.source != 'local') return null;
    try {
      final file = await _mediaRepo.localFile(media);
      if (file == null) return null;
      return await FcNativeVideoThumbnail().saveThumbnailToBytes(
        srcFile: file.path,
        width: 160,
        height: 160,
        quality: 70,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _addPendingUrl() async {
    var pendingUrl = '';
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm nguồn URL'),
        content: TextField(
          onChanged: (value) => pendingUrl = value,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'URL http(s)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, pendingUrl.trim()),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
    if (url == null || !mounted) return;
    try {
      final media = await _mediaRepo.addUrl(url: url, mediaType: 'video');
      if (mounted) setState(() => _pendingMedia.add(media));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('URL không hợp lệ: $error')));
    }
  }

  Widget _coverPicker() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: 180,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _removeCover
              ? const ColoredBox(
                  color: Color(0xFFEDE5FA),
                  child: Center(
                    child: Icon(Icons.image_outlined, size: 48, color: _purple),
                  ),
                )
              : _coverDraft == null
              ? widget.recipe == null
                    ? const ColoredBox(
                        color: Color(0xFFEDE5FA),
                        child: Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 48,
                            color: _purple,
                          ),
                        ),
                      )
                    : RecipeCoverThumbnail(recipe: widget.recipe!)
              : FutureBuilder<File?>(
                  future: ref
                      .read(recipeMediaRepositoryProvider)
                      .localFile(_coverDraft!),
                  builder: (context, snapshot) => snapshot.data == null
                      ? const Center(child: CircularProgressIndicator())
                      : Image.file(snapshot.data!, fit: BoxFit.cover),
                ),
        ),
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: _chooseCover,
            icon: const Icon(Icons.crop),
            label: const Text('Chọn và cắt ảnh bìa'),
          ),
          if (_coverDraft != null || widget.recipe?['cover_media_id'] != null)
            TextButton(
              onPressed: () async {
                final previous = _coverDraft;
                if (previous != null)
                  await ref
                      .read(recipeMediaRepositoryProvider)
                      .deleteOrphanMedia(previous.id);
                if (mounted)
                  setState(() {
                    _coverDraft = null;
                    _removeCover = true;
                    _dirty = true;
                  });
              },
              child: const Text('Xóa ảnh bìa'),
            ),
        ],
      ),
    ],
  );

  bool _removeCover = false;
  Future<void> _chooseCover() async {
    final repo = ref.read(recipeMediaRepositoryProvider);
    final picked = await repo.pickLocalImages();
    if (picked.isEmpty || !mounted) return;
    final media = picked.first;
    for (final extra in picked.skip(1)) {
      await repo.discardPicked(extra.id);
    }
    double x = 0, y = 0;
    final file = await repo.localFile(media);
    if (file == null || !mounted) {
      await repo.discardPicked(media.id);
      return;
    }
    final crop = await showDialog<(double, double)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: const Text('Cắt ảnh bìa 4:3'),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: Image.file(
                    file,
                    fit: BoxFit.cover,
                    alignment: Alignment(x, y),
                  ),
                ),
                const Text('Dịch vùng cắt ngang'),
                Slider(
                  value: x,
                  min: -1,
                  max: 1,
                  onChanged: (value) => update(() => x = value),
                ),
                const Text('Dịch vùng cắt dọc'),
                Slider(
                  value: y,
                  min: -1,
                  max: 1,
                  onChanged: (value) => update(() => y = value),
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
              onPressed: () => Navigator.pop(ctx, (x, y)),
              child: const Text('Dùng ảnh'),
            ),
          ],
        ),
      ),
    );
    if (crop == null) {
      await repo.deleteOrphanMedia(media.id);
      return;
    }
    try {
      final result = await repo.cropCover(
        media,
        horizontal: crop.$1,
        vertical: crop.$2,
      );
      final previous = _coverDraft;
      if (previous != null) await repo.discardPicked(previous.id);
      if (mounted)
        setState(() {
          _coverDraft = result;
          _removeCover = false;
          _dirty = true;
        });
    } catch (error) {
      await repo.discardPicked(media.id);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không cắt được ảnh bìa: $error')),
        );
    }
  }

  Widget _section(String s) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 8),
    child: Text(
      s,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 18,
        color: _purple,
      ),
    ),
  );
  // ignore: unused_element
  Widget _categoryPicker() => FutureBuilder<List<Map<String, dynamic>>>(
    future: ref
        .read(notebookRepositoryProvider)
        .listActive('recipe_categories'),
    builder: (context, s) {
      final items = s.data ?? [];
      return DropdownButtonFormField<String>(
        value: _category,
        decoration: const InputDecoration(labelText: 'Danh mục'),
        items: items
            .map(
              (x) => DropdownMenuItem(
                value: x['id'] as String,
                child: Text('${x['icon']} ${x['name']}'),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _category = v),
      );
    },
  );
  Widget _searchCategoryPicker() => FutureBuilder<List<Map<String, dynamic>>>(
    future: ref
        .read(notebookRepositoryProvider)
        .listActive('recipe_categories'),
    builder: (context, snapshot) {
      final rows = snapshot.data ?? const <Map<String, dynamic>>[];
      final item = rows.where((x) => x['id'] == _category).firstOrNull;
      return InputDecorator(
        decoration: const InputDecoration(labelText: 'Danh mục'),
        child: Row(
          children: [
            Expanded(
              child: Text(
                item == null ? 'Chưa chọn' : '${item['icon']} ${item['name']}',
              ),
            ),
            TextButton(
              onPressed: _pickCategoryHierarchical,
              child: const Text('Chọn'),
            ),
            TextButton(onPressed: _createCategory, child: const Text('Thêm')),
          ],
        ),
      );
    },
  );
  Future<void> _pickCategoryHierarchical() async {
    final roots = await ref.read(notebookRepositoryProvider).categories();
    if (!mounted) return;
    final selection = await showModalBottomSheet<(String?, String?)>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _CategoryPickerSheet(
        categories: roots,
        repository: ref.read(notebookRepositoryProvider),
      ),
    );
    if (selection != null)
      setState(() {
        _category = selection.$2 ?? selection.$1;
        _dirty = true;
      });
  }

  // ignore: unused_element
  Future<void> _pickCategory(List<Map<String, dynamic>> rows) async {
    final search = TextEditingController();
    final id = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) {
          final filtered = rows
              .where(
                (x) => '${x['name']}'.toLowerCase().contains(
                  search.text.toLowerCase(),
                ),
              )
              .toList();
          return AlertDialog(
            title: const Text('Chọn danh mục'),
            content: SizedBox(
              width: 400,
              height: 420,
              child: Column(
                children: [
                  TextField(
                    controller: search,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Tìm danh mục',
                    ),
                    onChanged: (_) => refresh(() {}),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        ListTile(
                          title: const Text('Không chọn'),
                          onTap: () => Navigator.pop(ctx, ''),
                        ),
                        for (final x in filtered)
                          ListTile(
                            leading: Text('${x['icon']}'),
                            title: Text('${x['name']}'),
                            subtitle: Text(
                              x['parent_id'] == null
                                  ? 'Danh mục cha'
                                  : 'Danh mục con',
                            ),
                            onTap: () => Navigator.pop(ctx, x['id'] as String),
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
                child: const Text('Đóng'),
              ),
            ],
          );
        },
      ),
    );
    search.dispose();
    if (id != null)
      setState(() {
        _category = id.isEmpty ? null : id;
        _dirty = true;
      });
  }

  Future<void> _createCategory() async {
    final name = TextEditingController();
    final icon = TextEditingController(text: '🍽️');
    final create = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm danh mục'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: icon,
              decoration: const InputDecoration(labelText: 'Emoji'),
            ),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Tên'),
            ),
          ],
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
    if (create == true && name.text.trim().isNotEmpty && mounted) {
      final id = 'category-${DateTime.now().microsecondsSinceEpoch}';
      await ref
          .read(notebookRepositoryProvider)
          .saveNamed(
            table: 'recipe_categories',
            id: id,
            name: name.text.trim(),
            icon: icon.text,
          );
      setState(() {
        _category = id;
        _dirty = true;
      });
    }
    name.dispose();
    icon.dispose();
  }

  Widget _unitPicker(
    _IngredientDraft draft,
  ) => FutureBuilder<List<Map<String, dynamic>>>(
    future: ref.read(notebookRepositoryProvider).unitsForPicker(draft.unitId),
    builder: (context, snapshot) {
      final units = snapshot.data ?? const <Map<String, dynamic>>[];
      final current = units.where((u) => u['id'] == draft.unitId).firstOrNull;
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => _chooseUnit(draft),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '${current?['name'] ?? 'Chọn đơn vị'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Thêm đơn vị',
            onPressed: () => _quickAddUnit(draft),
            icon: const Icon(Icons.add_circle_outline, color: _purple),
          ),
        ],
      );
    },
  );

  Future<void> _chooseUnit(_IngredientDraft draft) async {
    final repo = ref.read(notebookRepositoryProvider);
    final groups = await repo.unitGroups();
    if (!mounted) return;
    String? groupId;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * .65,
            child: Column(
              children: [
                ListTile(
                  leading: groupId == null
                      ? null
                      : const Icon(Icons.arrow_back),
                  title: Text(
                    groupId == null ? 'Chọn nhóm đơn vị' : 'Chọn đơn vị đo',
                  ),
                  onTap: groupId == null
                      ? null
                      : () => update(() => groupId = null),
                ),
                Expanded(
                  child: groupId == null
                      ? ListView(
                          children: [
                            for (final group in groups)
                              ListTile(
                                title: Text('${group['name']}'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => update(
                                  () => groupId = group['id'] as String,
                                ),
                              ),
                          ],
                        )
                      : FutureBuilder<List<Map<String, dynamic>>>(
                          future: repo.unitsForPicker(draft.unitId),
                          builder: (ctx, snapshot) => ListView(
                            children: [
                              for (final unit
                                  in snapshot.data ?? <Map<String, dynamic>>[])
                                if (unit['category'] == groupId &&
                                    unit['is_active'] == 1)
                                  ListTile(
                                    title: Text('${unit['name']}'),
                                    onTap: () => Navigator.pop(
                                      ctx,
                                      unit['id'] as String,
                                    ),
                                  ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        draft.unitId = selected;
        _dirty = true;
      });
    }
  }

  Future<void> _quickAddUnit(_IngredientDraft draft) async {
    final name = TextEditingController();
    final abbreviation = TextEditingController();
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm đơn vị'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Tên đơn vị'),
            ),
            TextField(
              controller: abbreviation,
              decoration: const InputDecoration(labelText: 'Ký hiệu'),
            ),
          ],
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
    if (save == true && name.text.trim().isNotEmpty && mounted) {
      final id = 'unit-${DateTime.now().microsecondsSinceEpoch}';
      await ref
          .read(notebookRepositoryProvider)
          .saveNamed(
            table: 'measurement_units',
            id: id,
            name: name.text.trim(),
            abbreviation: abbreviation.text.trim().isEmpty
                ? name.text.trim()
                : abbreviation.text.trim(),
          );
      setState(() {
        draft.unitId = id;
        _dirty = true;
      });
    }
    name.dispose();
    abbreviation.dispose();
  }

  Future<void> _pickIngredient(_IngredientDraft draft) async {
    final repository = ref.read(notebookRepositoryProvider);
    Future<Map<String, dynamic>?> choose(String title, String? parent) async {
      final rows = await repository.ingredientCategories(parent);
      if (!mounted || rows.isEmpty) return null;
      return showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          title: Text(title),
          children: [
            for (final row in rows)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, row),
                child: Text(
                  "${row['icon']} ${parent == null ? _displayDm1('${row['name']}') : row['name']}",
                ),
              ),
          ],
        ),
      );
    }

    final dm1 = await choose('1. Nhóm nguyên liệu', null);
    if (dm1 == null) return;
    final dm2 = await choose('2. Nguyên liệu', dm1['id'] as String);
    if (dm2 == null) return;
    final parts = await repository.ingredientCategories(dm2['id'] as String);
    final dm3 = parts.isEmpty
        ? null
        : await choose('3. Phần nguyên liệu', dm2['id'] as String);
    if (parts.isNotEmpty && dm3 == null) return;
    if (!mounted) return;
    setState(() {
      draft.dm1Id = dm1['id'] as String;
      draft.dm2Id = dm2['id'] as String;
      draft.dm3Id = dm3?['id'] as String?;
      draft.dm1Name = dm1['name'] as String;
      draft.dm2Name = dm2['name'] as String;
      draft.dm3Name = dm3?['name'] as String?;
      draft.ingredientId = null;
      draft.name.text = dm3?['name'] as String? ?? dm2['name'] as String;
      _dirty = true;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final id = _recipeId;
      final groups = [
        {'id': '$id-group-0', 'name': 'Nguyên liệu'},
      ];
      groups
        ..clear()
        ..addAll(_groups.map((g) => {'id': g.id, 'name': g.name.text.trim()}));
      final ingredients = _ingredients
          .where((c) => c.name.text.trim().isNotEmpty)
          .map(
            (c) => {
              'id': '$id-ing-${_ingredients.indexOf(c)}',
              'group_id': _groups.any((g) => g.id == c.groupId)
                  ? c.groupId
                  : _groups.first.id,
              'ingredient_id': c.ingredientId,
              'dm1_id': c.dm1Id,
              'dm2_id': c.dm2Id,
              'dm3_id': c.dm3Id,
              'name': c.name.text.trim(),
              'quantity': double.tryParse(c.quantity.text.trim()),
              'quantity_text':
                  double.tryParse(c.quantity.text.trim()) == null &&
                      c.quantity.text.trim().isNotEmpty
                  ? c.quantity.text.trim()
                  : null,
              'unit_id': c.unitId,
              'note': c.note.text.trim(),
            },
          )
          .toList();
      final steps = _steps
          .where((c) => c.instruction.text.trim().isNotEmpty)
          .map(
            (c) => {
              'id': c.id,
              'title': c.title.text.trim(),
              'instruction': c.instruction.text.trim(),
              'time_type': c.timeType,
              'time_value': double.tryParse(c.timeValue.text),
              'time_unit': c.timeUnit,
              'note': c.note.text.trim(),
            },
          )
          .toList();
      final existing = widget.recipe == null
          ? null
          : await ref.read(notebookRepositoryProvider).recipeDetail(_recipeId);
      final tagIds = (existing?['tags'] as List? ?? [])
          .map((tag) => tag['id'] as String)
          .toList();
      final servings = double.tryParse(_servings.text);
      await ref.read(databaseProvider).transaction(() async {
        await ref
            .read(notebookRepositoryProvider)
            .saveRecipe(
              {
                'id': id,
                'title': _title.text.trim(),
                'category_id': _category,
                'description': _description.text.trim(),
                'servings': servings,
                'servings_text': _servings.text,
                'difficulty': _difficulty,
                'source': _source.text.trim(),
              },
              groups,
              ingredients,
              steps,
              tagIds,
            );
        final mediaRepo = ref.read(recipeMediaRepositoryProvider);
        final oldCover = widget.recipe?['cover_media_id'] as String?;
        if (_coverDraft != null) {
          await mediaRepo.attachToRecipe(id, _coverDraft!.id, cover: true);
          if (oldCover != null && oldCover != _coverDraft!.id) {
            await mediaRepo.removeFromRecipe(id, oldCover);
          }
          _coverDraft = null;
        } else if (_removeCover && oldCover != null) {
          await mediaRepo.removeFromRecipe(id, oldCover);
        }
        for (final media in _pendingMedia) {
          await mediaRepo.attachToRecipe(id, media.id);
        }
      });
      _pendingMedia.clear();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lưu thất bại. Dữ liệu đã nhập được giữ lại. $e'),
          ),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    if (_coverDraft != null)
      unawaited(_mediaRepo.discardPicked(_coverDraft!.id));
    for (final media in _pendingMedia) {
      unawaited(_mediaRepo.discardPicked(media.id));
    }
    _title.dispose();
    _description.dispose();
    _servings.dispose();
    _source.dispose();
    _tags.dispose();
    for (final group in _groups) {
      group.name.dispose();
    }
    for (final x in _ingredients) {
      x.name.dispose();
      x.quantity.dispose();
      x.note.dispose();
    }
    for (final x in _steps) {
      x.title.dispose();
      x.instruction.dispose();
      x.timeValue.dispose();
      x.note.dispose();
    }
    super.dispose();
  }
}

class RecipeDetailSheet extends ConsumerWidget {
  const RecipeDetailSheet({
    super.key,
    required this.recipe,
    required this.onEdit,
  });
  final Map<String, dynamic> recipe;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context, WidgetRef ref) => SafeArea(
    child: FutureBuilder<Map<String, dynamic>?>(
      future: ref
          .read(notebookRepositoryProvider)
          .recipeDetail(recipe['id'] as String),
      builder: (context, s) {
        if (s.connectionState == ConnectionState.waiting)
          return const SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator()),
          );
        final d = s.data ?? recipe;
        final originalServings = (d['servings'] as num?)?.toDouble() ?? 0;
        var adjustedServings = originalServings > 0 ? originalServings : 1.0;
        final duration = RecipeCalculations.totalDurationSeconds(
          (d['steps'] as List? ?? []).cast<Map<String, Object?>>(),
        );
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: .85,
          builder: (context, scroll) => StatefulBuilder(
            builder: (context, refresh) => ListView(
              controller: scroll,
              padding: const EdgeInsets.all(20),
              children: [
                if (d['cover_local_path'] != null ||
                    d['cover_remote_url'] != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: d['cover_local_path'] != null
                          ? FutureBuilder<Directory>(
                              future: getApplicationSupportDirectory(),
                              builder: (context, snapshot) => snapshot.hasData
                                  ? Image.file(
                                      File(
                                        p.join(
                                          snapshot.data!.path,
                                          '${d['cover_local_path']}',
                                        ),
                                      ),
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __, ___) =>
                                          const SizedBox(
                                            height: 150,
                                            child: Center(
                                              child: Icon(
                                                Icons.restaurant_menu,
                                              ),
                                            ),
                                          ),
                                    )
                                  : const SizedBox(height: 150),
                            )
                          : Image.network(
                              '${d['cover_remote_url']}',
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const SizedBox(
                                height: 150,
                                child: Center(
                                  child: Icon(Icons.restaurant_menu),
                                ),
                              ),
                            ),
                    ),
                  )
                else
                  const SizedBox(
                    height: 150,
                    child: Center(child: Icon(Icons.restaurant_menu)),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        '${d['title']}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: const Color(0xFFFC8F8A),
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    IconButton(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit, color: Color(0xFFFC8F8A)),
                    ),
                  ],
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 5,
                  children: [
                    Text(
                      '${d['category_icon'] ?? ''} ${d['category_name'] ?? 'Chưa phân loại'}',
                    ),
                    const Text('-'),
                    Text(
                      'Tổng thời gian: ${RecipeCalculations.formatDuration(duration)}',
                    ),
                  ],
                ),
                Row(
                  children: [
                    const Text('Khẩu phần'),
                    IconButton(
                      onPressed: adjustedServings > 1
                          ? () => refresh(() => adjustedServings--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                    ),
                    Text(
                      adjustedServings.toStringAsFixed(
                        adjustedServings % 1 == 0 ? 0 : 1,
                      ),
                    ),
                    IconButton(
                      onPressed: () => refresh(() => adjustedServings++),
                      icon: const Icon(Icons.add_circle_outline),
                    ),
                    const Spacer(),
                    Chip(
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: EdgeInsets.zero,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                      backgroundColor: switch (d['difficulty']) {
                        'easy' => const Color(0xFFD8F3DE),
                        'hard' => const Color(0xFFFFD9D8),
                        _ => const Color(0xFFFFE9C5),
                      },
                      label: Text(
                        'Độ khó: ${switch (d['difficulty']) {
                          'easy' => 'Dễ',
                          'hard' => 'Khó',
                          _ => 'Trung bình',
                        }}',
                      ),
                    ),
                  ],
                ),
                if (originalServings > 0 &&
                    adjustedServings != originalServings)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () =>
                          refresh(() => adjustedServings = originalServings),
                      child: const Text('Về ban đầu'),
                    ),
                  ),
                if (d['description'] != null) Text('${d['description']}'),
                const SizedBox(height: 16),
                const Text(
                  'Nguyên liệu',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8C63DA),
                  ),
                ),
                for (final x in (d['ingredients'] as List? ?? []))
                  Text(
                    [
                      '${x['dm3_icon'] == '•' ? x['dm2_icon'] ?? '' : x['dm3_icon'] ?? x['dm2_icon'] ?? ''} ${x['dm3_name'] ?? x['dm2_name'] ?? x['name']}',
                      if (x['quantity'] is num)
                        '${_amount(originalServings > 0 ? (x['quantity'] as num).toDouble() * adjustedServings / originalServings : x['quantity'] as num)}${x['unit_name'] == null ? '' : ' ${x['unit_name']}'}'
                      else if ('${x['quantity_text'] ?? ''}'.isNotEmpty)
                        '${x['quantity_text']}',
                      if ('${x['note'] ?? ''}'.trim().isNotEmpty)
                        '${x['note']}',
                    ].join(' - '),
                  ),
                const SizedBox(height: 16),
                const Text(
                  'Công đoạn',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF8C63DA),
                  ),
                ),
                for (final x in (d['steps'] as List? ?? []))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${(d['steps'] as List).indexOf(x) + 1}. ${x['title'] ?? ''}',
                        ),
                        Text('${x['instruction']}'),
                        if (x['time_value'] != null)
                          Text(
                            'Thời gian ${_timeTypeLabel(x['time_type']).toLowerCase()} ${_amount(x['time_value'] as num)} ${_timeUnitLabel(x['time_unit'])}',
                          ),
                      ],
                    ),
                  ),
                if ('${d['source'] ?? ''}'.isNotEmpty)
                  {
                        'http',
                        'https',
                      }.contains(Uri.tryParse('${d['source']}')?.scheme)
                      ? TextButton.icon(
                          onPressed: () async {
                            final uri = Uri.tryParse('${d['source']}');
                            if (uri != null &&
                                {'http', 'https'}.contains(uri.scheme)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                          icon: const Icon(Icons.open_in_new),
                          label: Text('Nguồn: ${d['source']}'),
                        )
                      : Text('Nguồn: ${d['source']}'),
                RecipeMediaGallery(
                  recipeId: d['id'] as String,
                  readOnly: true,
                  videoOnly: true,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final next = (d['is_favorite'] ?? 0) == 0;
                        await ref
                            .read(notebookRepositoryProvider)
                            .setRecipeFlag(d['id'], 'is_favorite', next);
                        refresh(() => d['is_favorite'] = next ? 1 : 0);
                      },
                      icon: Icon(
                        (d['is_favorite'] ?? 0) == 1
                            ? Icons.favorite
                            : Icons.favorite_border,
                      ),
                      label: const Text('Yêu thích'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final next = (d['is_tried'] ?? 0) == 0;
                        await ref
                            .read(notebookRepositoryProvider)
                            .setRecipeFlag(d['id'], 'is_tried', next);
                        refresh(() => d['is_tried'] = next ? 1 : 0);
                      },
                      icon: const Icon(Icons.check),
                      label: Text(
                        (d['is_tried'] ?? 0) == 1
                            ? 'Đã thử'
                            : 'Đánh dấu đã thử',
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final id =
                            'recipe-${DateTime.now().microsecondsSinceEpoch}';
                        await ref
                            .read(notebookRepositoryProvider)
                            .duplicateRecipe(d['id'] as String, id);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Nhân bản'),
                    ),
                    TextButton(
                      onPressed: () => _delete(context, ref, d['id'] as String),
                      child: const Text(
                        'Xóa',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Xóa công thức?'),
        content: const Text('Không thể hoàn tác thao tác này.'),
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
    if (ok == true) {
      await ref.read(notebookRepositoryProvider).deleteRecipe(id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _MediaStorageCard extends ConsumerWidget {
  const _MediaStorageCard();

  String _size(Object? value) {
    final bytes = (value as num?)?.toInt() ?? 0;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024)
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: FutureBuilder<Map<String, dynamic>>(
      future: ref.read(recipeMediaRepositoryProvider).storageStats(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const ListTile(
            leading: Icon(Icons.error_outline),
            title: Text('Không tải được thống kê media'),
          );
        if (!snapshot.hasData)
          return const ListTile(
            title: Text('Dung lượng media'),
            subtitle: LinearProgressIndicator(),
          );
        final s = snapshot.data!;
        return ExpansionTile(
          leading: const Icon(Icons.storage_outlined, color: _purple),
          title: Text('Media local · ${_size(s['total_bytes'])}'),
          subtitle: Text('${s['images']} ảnh · ${s['videos']} video'),
          children: [
            ListTile(
              title: const Text('Hình ảnh'),
              trailing: Text('${s['images']} · ${_size(s['image_bytes'])}'),
            ),
            ListTile(
              title: const Text('Video'),
              trailing: Text('${s['videos']} · ${_size(s['video_bytes'])}'),
            ),
          ],
        );
      },
    ),
  );
}

class NotebookManagementPage extends ConsumerStatefulWidget {
  const NotebookManagementPage({super.key});
  @override
  ConsumerState<NotebookManagementPage> createState() =>
      _NotebookManagementPageState();
}

class _NotebookManagementPageState
    extends ConsumerState<NotebookManagementPage> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static const _entries = [
    ('Nhóm nguyên liệu', 'ingredient_categories'),
    ('Nhóm món ăn', 'recipe_categories'),
    ('Đơn vị đo', 'measurement_unit_groups'),
  ];
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(12),
    children: [
      TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.search),
          labelText: 'Tìm trong mục quản lý',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 8),
      const _MediaStorageCard(),
      Card(
        child: ListTile(
          leading: const Icon(Icons.folder_outlined, color: _purple),
          title: const Text('Quản lý file media'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotebookStoragePage()),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.straighten, color: _purple),
          title: const Text('Quản lý số đo'),
          subtitle: const Text('Nhóm, chỉ số, preset và hướng dẫn'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const BodyMeasurementManagementPage(),
            ),
          ),
        ),
      ),
      for (final e in _entries)
        Card(
          child: ExpansionTile(
            title: Text(e.$1),
            children: [
              NotebookCatalogManagementPage(
                table: e.$2,
                query: _search.text.trim(),
              ),
            ],
          ),
        ),
    ],
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title, required this.icon});
  final String title;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 52, color: _purple),
        const SizedBox(height: 12),
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        const Text(
          'Sẽ được triển khai ở phase tương ứng.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ],
    ),
  );
}
