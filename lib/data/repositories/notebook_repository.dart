import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' show Variable;

import '../../core/database/app_database.dart';
import '../../features/notebook/domain/recipe_calculations.dart';
import 'recipe_media_repository.dart';

class NotebookRepository {
  NotebookRepository(this.db, {RecipeMediaRepository? mediaRepository})
    : _mediaRepository = mediaRepository;
  final AppDatabase db;
  final RecipeMediaRepository? _mediaRepository;

  Future<List<Map<String, dynamic>>> listActive(
    String table, {
    bool includeArchived = false,
  }) async {
    _checkTable(table);
    final order =
        {
          'recipe_categories',
          'ingredient_groups',
          'ingredients',
          'measurement_units',
          'measurement_unit_groups',
          'ingredient_categories',
        }.contains(table)
        ? 'sort_order,name COLLATE NOCASE'
        : 'name COLLATE NOCASE';
    final where = includeArchived ? '' : ' WHERE is_active=1';
    final rows = await db
        .customSelect('SELECT * FROM $table$where ORDER BY $order')
        .get();
    return rows.map((r) => r.data).toList();
  }

  Future<void> saveNamed({
    required String table,
    required String id,
    required String name,
    String icon = '',
    String? parentId,
    String? description,
    String? abbreviation,
    String? category,
    int sortOrder = 0,
  }) async {
    _checkTable(table);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (table == 'recipe_categories' && parentId != null) {
      final parents = await db
          .customSelect(
            'SELECT id FROM recipe_categories WHERE id=? AND parent_id IS NULL AND is_active=1',
            variables: [Variable.withString(parentId)],
          )
          .get();
      if (parents.isEmpty) {
        throw ArgumentError(
          'Danh mục con cần một danh mục cha đang hoạt động.',
        );
      }
    }
    if (table == 'measurement_units') {
      await db.customStatement(
        'INSERT INTO measurement_units(id,name,abbreviation,is_active,created_at,updated_at,category,sort_order) VALUES(?,?,?,1,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,abbreviation=excluded.abbreviation,category=excluded.category,sort_order=excluded.sort_order,updated_at=excluded.updated_at',
        [
          id,
          name,
          abbreviation ?? name,
          now,
          now,
          category ?? 'other',
          sortOrder,
        ],
      );
      return;
    }
    final parentCol = table == 'recipe_categories'
        ? 'parent_id'
        : table == 'ingredients'
        ? 'group_id'
        : null;
    final iconCol =
        table == 'recipe_categories' ||
            table == 'ingredients' ||
            table == 'ingredient_groups' ||
            table == 'recipe_tags'
        ? 'icon'
        : null;
    final cols = [
      'id',
      if (parentCol != null) parentCol,
      'name',
      if (iconCol != null) iconCol,
      if (table == 'recipe_categories' ||
          table == 'ingredients' ||
          table == 'ingredient_groups')
        'description',
      'is_active',
      'created_at',
      'updated_at',
      if (table == 'recipe_categories' ||
          table == 'ingredients' ||
          table == 'ingredient_groups')
        'sort_order',
    ];
    final vals = <Object?>[
      id,
      if (parentCol != null) parentId,
      name,
      if (iconCol != null) icon,
      if (table == 'recipe_categories' ||
          table == 'ingredients' ||
          table == 'ingredient_groups')
        description,
      1,
      now,
      now,
      if (table == 'recipe_categories' ||
          table == 'ingredients' ||
          table == 'ingredient_groups')
        sortOrder,
    ];
    final updates = [
      'name=excluded.name',
      'is_active=1',
      'updated_at=excluded.updated_at',
      if (parentCol != null) '$parentCol=excluded.$parentCol',
      if (iconCol != null) '$iconCol=excluded.$iconCol',
      if (table == 'recipe_categories' ||
          table == 'ingredients' ||
          table == 'ingredient_groups')
        'description=excluded.description,sort_order=excluded.sort_order',
    ];
    await db.customStatement(
      'INSERT INTO $table(${cols.join(',')}) VALUES(${List.filled(cols.length, '?').join(',')}) ON CONFLICT(id) DO UPDATE SET ${updates.join(',')}',
      vals,
    );
  }

  Future<void> archive(String table, String id, {bool archived = true}) async {
    _checkTable(table);
    await db.customStatement(
      'UPDATE $table SET is_active=?,updated_at=? WHERE id=?',
      [archived ? 0 : 1, DateTime.now().millisecondsSinceEpoch, id],
    );
  }

  Future<List<Map<String, dynamic>>> searchRecipes({
    String query = '',
    String? categoryId,
    String? parentCategoryId,
    String? difficulty,
    bool? favorite,
    bool? tried,
    String sort = 'newest',
    int? from,
    int? to,
    String dateField = 'updated_at',
  }) async {
    final conditions = <String>["r.is_archived=0"];
    final vars = <Object?>[];
    if (query.trim().isNotEmpty) {
      conditions.add('r.title LIKE ?');
      vars.add('%${query.trim()}%');
    }
    if (categoryId != null) {
      conditions.add('r.category_id=?');
      vars.add(categoryId);
    }
    if (parentCategoryId != null) {
      conditions.add('(r.category_id=? OR c.parent_id=?)');
      vars
        ..add(parentCategoryId)
        ..add(parentCategoryId);
    }
    if (difficulty != null) {
      conditions.add('r.difficulty=?');
      vars.add(difficulty);
    }
    if (favorite != null) {
      conditions.add('r.is_favorite=?');
      vars.add(favorite ? 1 : 0);
    }
    if (tried != null) {
      conditions.add('r.is_tried=?');
      vars.add(tried ? 1 : 0);
    }
    final safeDateField = dateField == 'created_at'
        ? 'created_at'
        : 'updated_at';
    if (from != null) {
      conditions.add('r.$safeDateField>=?');
      vars.add(from);
    }
    if (to != null) {
      conditions.add('r.$safeDateField<=?');
      vars.add(to);
    }
    final order = switch (sort) {
      'oldest' => 'r.created_at ASC',
      'name' => 'r.title COLLATE NOCASE ASC',
      'time_asc' => 'COALESCE(r.prep_minutes,0)+COALESCE(r.cook_minutes,0) ASC',
      'time_desc' =>
        'COALESCE(r.prep_minutes,0)+COALESCE(r.cook_minutes,0) DESC',
      _ => 'r.created_at DESC',
    };
    final rows = await db
        .customSelect(
          'SELECT r.*,c.name AS category_name,c.icon AS category_icon,cm.media_type AS cover_media_type,cm.source AS cover_source,cm.local_path AS cover_local_path,cm.remote_url AS cover_remote_url FROM recipes r LEFT JOIN recipe_categories c ON c.id=r.category_id LEFT JOIN media_assets cm ON cm.id=r.cover_media_id WHERE ${conditions.join(' AND ')} ORDER BY $order',
          variables: vars
              .map(
                (v) => v is int
                    ? Variable.withInt(v)
                    : Variable.withString(v.toString()),
              )
              .toList(),
        )
        .get();
    final recipes = rows.map((r) => r.data).toList();
    if (recipes.isEmpty) return recipes;
    final ids = recipes.map((r) => r['id'] as String).toList();
    final byRecipe = <String, List<Map<String, Object?>>>{};
    for (var start = 0; start < ids.length; start += 400) {
      final batch = ids.skip(start).take(400).toList();
      final stepRows = await db
          .customSelect(
            'SELECT recipe_id,time_value,time_unit FROM recipe_steps WHERE recipe_id IN (${List.filled(batch.length, '?').join(',')})',
            variables: batch.map(Variable.withString).toList(),
          )
          .get();
      for (final step in stepRows) {
        (byRecipe[step.read<String>('recipe_id')] ??= []).add(step.data);
      }
    }
    for (final recipe in recipes) {
      recipe['step_duration_seconds'] = RecipeCalculations.totalDurationSeconds(
        byRecipe[recipe['id']] ?? const [],
      );
    }
    return recipes;
  }

  Future<List<Map<String, dynamic>>> categories({
    String query = '',
    String? parentId,
    bool includeArchived = false,
  }) async {
    final clauses = <String>[];
    final vars = <Variable>[];
    if (!includeArchived) clauses.add('is_active=1');
    if (parentId == null) {
      clauses.add('parent_id IS NULL');
    } else {
      clauses.add('parent_id=?');
      vars.add(Variable.withString(parentId));
    }
    if (query.trim().isNotEmpty) {
      clauses.add('name LIKE ?');
      vars.add(Variable.withString('%${query.trim()}%'));
    }
    final rows = await db
        .customSelect(
          'SELECT * FROM recipe_categories WHERE ${clauses.join(' AND ')} ORDER BY sort_order,name COLLATE NOCASE',
          variables: vars,
        )
        .get();
    return rows.map((e) => e.data).toList();
  }

  Future<List<Map<String, dynamic>>> ingredientCategories(
    String? parentId, {
    bool includeArchived = false,
  }) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM ingredient_categories WHERE ${includeArchived ? '1=1' : 'is_active=1'} AND ${parentId == null ? 'parent_id IS NULL' : 'parent_id=?'} ORDER BY sort_order,id',
          variables: parentId == null ? [] : [Variable.withString(parentId)],
        )
        .get();
    return rows.map((row) => row.data).toList();
  }

  Future<List<Map<String, dynamic>>> unitGroups() =>
      listActive('measurement_unit_groups');

  Future<List<Map<String, dynamic>>> unitsForPicker(String? selectedId) async {
    final rows = await db
        .customSelect(
          '''SELECT u.*,g.name AS group_name FROM measurement_units u
      LEFT JOIN measurement_unit_groups g ON g.id=u.category
      WHERE (u.is_active=1 AND COALESCE(g.is_active,1)=1) OR u.id=?
      ORDER BY COALESCE(g.sort_order,999),u.sort_order,u.name COLLATE NOCASE''',
          variables: [Variable.withString(selectedId ?? '')],
        )
        .get();
    return rows.map((row) => row.data).toList();
  }

  Future<void> saveIngredientCategory({
    required String id,
    required String name,
    required String icon,
    String? parentId,
    int sortOrder = 0,
  }) async {
    var level = 1;
    if (parentId != null) {
      final parent = await db
          .customSelect(
            'SELECT level FROM ingredient_categories WHERE id=? AND is_active=1',
            variables: [Variable.withString(parentId)],
          )
          .getSingleOrNull();
      if (parent == null || parent.read<int>('level') >= 3) {
        throw const FormatException('Danh mục cha không hợp lệ');
      }
      level = parent.read<int>('level') + 1;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      '''INSERT INTO ingredient_categories
      (id,parent_id,level,name,icon,sort_order,is_active,created_at,updated_at)
      VALUES(?,?,?,?,?,?,1,?,?) ON CONFLICT(id) DO UPDATE SET
      name=excluded.name,icon=excluded.icon,sort_order=excluded.sort_order,updated_at=excluded.updated_at''',
      [id, parentId, level, name, icon, sortOrder, now, now],
    );
  }

  Future<void> saveUnitGroup(String id, String name, int sortOrder) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      '''INSERT INTO measurement_unit_groups
      (id,name,sort_order,is_active,created_at,updated_at) VALUES(?,?,?,1,?,?)
      ON CONFLICT(id) DO UPDATE SET name=excluded.name,sort_order=excluded.sort_order,
      updated_at=excluded.updated_at''',
      [id, name, sortOrder, now, now],
    );
  }

  Future<void> deleteNamed(String table, String id) async {
    _checkTable(table);
    if (table == 'ingredient_categories') {
      final used = await db.customSelect(
        '''SELECT 1 FROM recipe_ingredients
        WHERE dm1_id=? OR dm2_id=? OR dm3_id=? LIMIT 1''',
        variables: List.generate(3, (_) => Variable.withString(id)),
      ).getSingleOrNull();
      final child = await db
          .customSelect(
            'SELECT 1 FROM ingredient_categories WHERE parent_id=? LIMIT 1',
            variables: [Variable.withString(id)],
          )
          .getSingleOrNull();
      if (used != null || child != null)
        throw StateError('Danh mục đang được sử dụng');
    }
    if (table == 'measurement_unit_groups') {
      final used = await db
          .customSelect(
            'SELECT 1 FROM measurement_units WHERE category=? LIMIT 1',
            variables: [Variable.withString(id)],
          )
          .getSingleOrNull();
      if (used != null) throw StateError('Nhóm đơn vị đang được sử dụng');
    }
    await db.customStatement('DELETE FROM $table WHERE id=?', [id]);
  }

  Future<String> ensureTag(String name) async {
    final existing = await db
        .customSelect(
          'SELECT id FROM recipe_tags WHERE lower(name)=lower(?) LIMIT 1',
          variables: [Variable.withString(name.trim())],
        )
        .getSingleOrNull();
    if (existing != null) return existing.read<String>('id');
    final id =
        'tag-${DateTime.now().microsecondsSinceEpoch}-${name.hashCode.abs()}';
    await saveNamed(
      table: 'recipe_tags',
      id: id,
      name: name.trim(),
      icon: '🏷️',
    );
    return id;
  }

  Future<Map<String, dynamic>?> recipeDetail(String id) async {
    final row = await db
        .customSelect(
          'SELECT r.*,c.name AS category_name,c.icon AS category_icon,cm.source AS cover_source,cm.local_path AS cover_local_path,cm.remote_url AS cover_remote_url FROM recipes r LEFT JOIN recipe_categories c ON c.id=r.category_id LEFT JOIN media_assets cm ON cm.id=r.cover_media_id WHERE r.id=?',
          variables: [Variable.withString(id)],
        )
        .get();
    if (row.isEmpty) return null;
    final data = Map<String, dynamic>.from(row.first.data);
    final v = [Variable.withString(id)];
    data['groups'] =
        (await db
                .customSelect(
                  'SELECT * FROM ingredient_groups_by_recipe WHERE recipe_id=? ORDER BY sort_order',
                  variables: v,
                )
                .get())
            .map((r) => r.data)
            .toList();
    data['ingredients'] =
        (await db
                .customSelect(
                  'SELECT ri.*,u.name AS unit_name,d1.name AS dm1_name,d2.name AS dm2_name,d2.icon AS dm2_icon,d3.name AS dm3_name,d3.icon AS dm3_icon FROM recipe_ingredients ri LEFT JOIN measurement_units u ON u.id=ri.unit_id LEFT JOIN ingredient_categories d1 ON d1.id=ri.dm1_id LEFT JOIN ingredient_categories d2 ON d2.id=ri.dm2_id LEFT JOIN ingredient_categories d3 ON d3.id=ri.dm3_id WHERE ri.recipe_id=? ORDER BY ri.sort_order',
                  variables: v,
                )
                .get())
            .map((r) => r.data)
            .toList();
    data['steps'] =
        (await db
                .customSelect(
                  'SELECT * FROM recipe_steps WHERE recipe_id=? ORDER BY sort_order',
                  variables: v,
                )
                .get())
            .map((r) => r.data)
            .toList();
    data['tags'] =
        (await db
                .customSelect(
                  'SELECT t.* FROM recipe_tags t JOIN recipe_recipe_tags rt ON rt.tag_id=t.id WHERE rt.recipe_id=?',
                  variables: v,
                )
                .get())
            .map((r) => r.data)
            .toList();
    return data;
  }

  Future<void> saveRecipe(
    Map<String, dynamic> recipe,
    List<Map<String, dynamic>> groups,
    List<Map<String, dynamic>> ingredients,
    List<Map<String, dynamic>> steps,
    List<String> tags,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = recipe['id'] as String;
    final times = RecipeCalculations.totalMinutes(steps);
    final hasStepTime = steps.any((step) => step['time_value'] != null);
    final prepMinutes =
        recipe['prep_minutes'] ?? (hasStepTime ? times['work']!.round() : null);
    final cookMinutes =
        recipe['cook_minutes'] ??
        (hasStepTime
            ? (times['wait']! +
                      times['cook']! +
                      times['chill']! +
                      times['other']!)
                  .round()
            : null);
    await db.transaction(() async {
      await db.customStatement(
        'INSERT INTO recipes(id,category_id,title,description,servings,prep_minutes,cook_minutes,is_archived,created_at,updated_at,difficulty,is_favorite,is_tried,source,servings_text) VALUES(?,?,?,?,?,?,?,0,?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET category_id=excluded.category_id,title=excluded.title,description=excluded.description,servings=excluded.servings,prep_minutes=excluded.prep_minutes,cook_minutes=excluded.cook_minutes,updated_at=excluded.updated_at,difficulty=excluded.difficulty,is_favorite=excluded.is_favorite,is_tried=excluded.is_tried,source=excluded.source,servings_text=excluded.servings_text',
        [
          id,
          recipe['category_id'],
          recipe['title'],
          recipe['description'],
          recipe['servings'],
          prepMinutes,
          cookMinutes,
          now,
          now,
          recipe['difficulty'] ?? 'medium',
          recipe['is_favorite'] ?? 0,
          recipe['is_tried'] ?? 0,
          recipe['source'],
          recipe['servings_text'],
        ],
      );
      await db.customStatement(
        'DELETE FROM recipe_ingredients WHERE recipe_id=?',
        [id],
      );
      await db.customStatement(
        'DELETE FROM ingredient_groups_by_recipe WHERE recipe_id=?',
        [id],
      );
      for (var i = 0; i < groups.length; i++) {
        final g = groups[i];
        await db.customStatement(
          'INSERT INTO ingredient_groups_by_recipe(id,recipe_id,name,sort_order,created_at,updated_at) VALUES(?,?,?,?,?,?)',
          [g['id'], id, g['name'], i, now, now],
        );
      }
      for (var i = 0; i < ingredients.length; i++) {
        final x = ingredients[i];
        await db.customStatement(
          'INSERT INTO recipe_ingredients(id,recipe_id,group_id,ingredient_id,name,quantity,quantity_text,unit_id,note,sort_order,created_at,updated_at,dm1_id,dm2_id,dm3_id) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
          [
            x['id'],
            id,
            x['group_id'],
            x['ingredient_id'],
            x['name'],
            x['quantity'],
            x['quantity_text'],
            x['unit_id'],
            x['note'],
            i,
            now,
            now,
            x['dm1_id'],
            x['dm2_id'],
            x['dm3_id'],
          ],
        );
      }
      final oldStepMedia = await db
          .customSelect(
            'SELECT sm.step_id,sm.media_id,sm.sort_order,sm.created_at FROM recipe_step_media sm JOIN recipe_steps s ON s.id=sm.step_id WHERE s.recipe_id=?',
            variables: [Variable.withString(id)],
          )
          .get();
      await db.customStatement('DELETE FROM recipe_steps WHERE recipe_id=?', [
        id,
      ]);
      for (var i = 0; i < steps.length; i++) {
        final x = steps[i];
        await db.customStatement(
          'INSERT INTO recipe_steps(id,recipe_id,title,instruction,sort_order,created_at,updated_at,time_type,time_value,time_unit,note) VALUES(?,?,?,?,?,?,?,?,?,?,?)',
          [
            x['id'],
            id,
            x['title'],
            x['instruction'],
            i,
            now,
            now,
            x['time_type'],
            x['time_value'],
            x['time_unit'],
            x['note'],
          ],
        );
      }
      final survivingStepIds = steps
          .map((step) => step['id'] as String)
          .toSet();
      for (final relation in oldStepMedia) {
        final stepId = relation.read<String>('step_id');
        if (survivingStepIds.contains(stepId)) {
          await db.customStatement(
            'INSERT OR IGNORE INTO recipe_step_media(step_id,media_id,sort_order,created_at) VALUES(?,?,?,?)',
            [
              stepId,
              relation.read<String>('media_id'),
              relation.read<int>('sort_order'),
              relation.read<int>('created_at'),
            ],
          );
        }
      }
      await db.customStatement(
        'DELETE FROM recipe_recipe_tags WHERE recipe_id=?',
        [id],
      );
      for (final tag in tags) {
        await db.customStatement(
          'INSERT OR IGNORE INTO recipe_recipe_tags(recipe_id,tag_id) VALUES(?,?)',
          [id, tag],
        );
      }
    });
  }

  Future<void> setRecipeFlag(String id, String field, bool value) async {
    if (!{'is_tried', 'is_favorite'}.contains(field))
      throw ArgumentError(field);
    await db.customStatement(
      'UPDATE recipes SET $field=?,updated_at=? WHERE id=?',
      [value ? 1 : 0, DateTime.now().millisecondsSinceEpoch, id],
    );
  }

  Future<void> deleteRecipe(String id) async {
    final rows = await db
        .customSelect(
          'SELECT media_id FROM recipe_media WHERE recipe_id=? UNION SELECT sm.media_id FROM recipe_step_media sm JOIN recipe_steps s ON s.id=sm.step_id WHERE s.recipe_id=? UNION SELECT cover_media_id AS media_id FROM recipes WHERE id=? AND cover_media_id IS NOT NULL',
          variables: [
            Variable.withString(id),
            Variable.withString(id),
            Variable.withString(id),
          ],
        )
        .get();
    await db.transaction(() async {
      await db.customStatement(
        'DELETE FROM recipe_step_media WHERE step_id IN (SELECT id FROM recipe_steps WHERE recipe_id=?)',
        [id],
      );
      await db.customStatement('DELETE FROM recipe_media WHERE recipe_id=?', [
        id,
      ]);
      await db.customStatement(
        'DELETE FROM recipe_recipe_tags WHERE recipe_id=?',
        [id],
      );
      await db.customStatement(
        'DELETE FROM recipe_ingredients WHERE recipe_id=?',
        [id],
      );
      await db.customStatement('DELETE FROM recipe_steps WHERE recipe_id=?', [
        id,
      ]);
      await db.customStatement(
        'DELETE FROM ingredient_groups_by_recipe WHERE recipe_id=?',
        [id],
      );
      await db.customStatement('DELETE FROM recipes WHERE id=?', [id]);
    });
    final media = _mediaRepository ?? RecipeMediaRepository(db);
    for (final row in rows) {
      final mediaId = row.read<String>('media_id');
      final details = await db
          .customSelect(
            'SELECT source FROM media_assets WHERE id=?',
            variables: [Variable.withString(mediaId)],
          )
          .getSingleOrNull();
      if (details == null) continue;
      if (details.read<String>('source') == 'local') {
        try {
          await media.deleteOrphanMedia(mediaId);
        } on StateError {
          /* still referenced */
        }
      } else {
        await db.customStatement(
          'DELETE FROM media_assets WHERE id=? AND NOT EXISTS(SELECT 1 FROM recipe_media WHERE media_id=?) AND NOT EXISTS(SELECT 1 FROM recipe_step_media WHERE media_id=?) AND NOT EXISTS(SELECT 1 FROM recipes WHERE cover_media_id=?)',
          [mediaId, mediaId, mediaId, mediaId],
        );
      }
    }
  }

  Future<void> duplicateRecipe(String source, String target) async {
    final d = await recipeDetail(source);
    if (d == null) return;
    final groupMap = <String, String>{};
    final groups = (d['groups'] as List<Map<String, dynamic>>).map((g) {
      final newId = '$target-${g['id']}';
      groupMap[g['id'] as String] = newId;
      return {...g, 'id': newId};
    }).toList();
    final ingredients = (d['ingredients'] as List<Map<String, dynamic>>)
        .map(
          (x) => {
            ...x,
            'id': '$target-${x['id']}',
            'group_id': groupMap[x['group_id']],
          },
        )
        .toList();
    final steps = (d['steps'] as List<Map<String, dynamic>>)
        .map((x) => {...x, 'id': '$target-${x['id']}'})
        .toList();
    d['id'] = target;
    d['title'] = '${d['title']} (bản sao)';
    d['is_favorite'] = 0;
    d['is_tried'] = 0;
    await saveRecipe(
      d,
      groups,
      ingredients,
      steps,
      List<String>.from((d['tags'] as List).map((e) => e['id'])),
    );
    await db.transaction(() async {
      await db.customStatement(
        'INSERT INTO recipe_media(recipe_id,media_id,sort_order,created_at) SELECT ?,media_id,sort_order,created_at FROM recipe_media WHERE recipe_id=?',
        [target, source],
      );
      await db.customStatement(
        'UPDATE recipes SET cover_media_id=(SELECT cover_media_id FROM recipes WHERE id=?) WHERE id=?',
        [source, target],
      );
      for (final original in (d['steps'] as List<Map<String, dynamic>>)) {
        await db.customStatement(
          'INSERT INTO recipe_step_media(step_id,media_id,sort_order,created_at) SELECT ?,media_id,sort_order,created_at FROM recipe_step_media WHERE step_id=?',
          ['$target-${original['id']}', original['id']],
        );
      }
    });
  }

  void _checkTable(String table) {
    const allowed = {
      'recipe_categories',
      'ingredient_groups',
      'ingredients',
      'measurement_units',
      'measurement_unit_groups',
      'ingredient_categories',
      'recipe_tags',
      'body_metric_groups',
      'body_metrics',
      'measurement_presets',
    };
    if (!allowed.contains(table)) throw ArgumentError.value(table, 'table');
  }
}

final notebookRepositoryProvider = Provider<NotebookRepository>(
  (ref) => NotebookRepository(ref.watch(databaseProvider)),
);
