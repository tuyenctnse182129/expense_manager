import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ingredient_catalog.dart';
import 'recipe_catalog_v20.dart';
import 'legacy_catalog_cleanup_v21.dart';
import 'remove_dry_food_v22.dart';
import 'body_metric_catalog_v23.dart';
import 'body_metric_guides_v24.dart';
import '../../features/book/domain/models/country_data.dart';
import '../utils/expense_category.dart';

class AppDatabase extends GeneratedDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(QueryExecutor executor) : super(executor);

  @override
  int get schemaVersion => 26;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'expense_manager_db');
  }

  @override
  Iterable<TableInfo<Table, dynamic>> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await customStatement('''
        CREATE TABLE budget_cycles (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          start_date INTEGER NOT NULL,
          end_date INTEGER NOT NULL,
          total_budget INTEGER NOT NULL,
          base_daily_budget INTEGER NOT NULL,
          total_spent INTEGER NOT NULL DEFAULT 0,
          remaining_budget INTEGER NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          status TEXT NOT NULL DEFAULT 'active'
        );
      ''');

      await customStatement('''
        CREATE TABLE daily_budgets (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          budget_cycle_id INTEGER NOT NULL,
          date INTEGER NOT NULL,
          base_budget INTEGER NOT NULL,
          adjustment INTEGER NOT NULL DEFAULT 0,
          planned_budget INTEGER NOT NULL,
          actual_spent INTEGER NOT NULL DEFAULT 0,
          difference INTEGER NOT NULL DEFAULT 0,
          is_closed INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (budget_cycle_id) REFERENCES budget_cycles (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE expenses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          daily_budget_id INTEGER NOT NULL,
          date INTEGER NOT NULL,
          amount INTEGER NOT NULL,
          note TEXT,
          category_key TEXT NOT NULL DEFAULT 'custom',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (daily_budget_id) REFERENCES daily_budgets (id) ON DELETE CASCADE
        );
      ''');
      await _createExpenseCategories(this);

      await customStatement('''
        CREATE TABLE adjustment_transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          budget_cycle_id INTEGER NOT NULL,
          source_daily_budget_id INTEGER,
          amount INTEGER NOT NULL,
          type TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          note TEXT,
          FOREIGN KEY (budget_cycle_id) REFERENCES budget_cycles (id) ON DELETE CASCADE,
          FOREIGN KEY (source_daily_budget_id) REFERENCES daily_budgets (id) ON DELETE SET NULL
        );
      ''');

      await customStatement('''
        CREATE TABLE shopping_todos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          budget_cycle_id INTEGER,
          title TEXT NOT NULL,
          priority TEXT NOT NULL DEFAULT 'medium',
          is_purchased INTEGER NOT NULL DEFAULT 0,
          purchased_at INTEGER,
          created_at INTEGER NOT NULL,
          FOREIGN KEY (budget_cycle_id) REFERENCES budget_cycles (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE task_todos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          budget_cycle_id INTEGER,
          title TEXT NOT NULL,
          priority TEXT NOT NULL DEFAULT 'medium',
          is_completed INTEGER NOT NULL DEFAULT 0,
          completed_at INTEGER,
          created_at INTEGER NOT NULL,
          FOREIGN KEY (budget_cycle_id) REFERENCES budget_cycles (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE other_money_entries (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          budget_cycle_id INTEGER,
          type TEXT NOT NULL,
          category TEXT NOT NULL,
          amount INTEGER NOT NULL,
          note TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (budget_cycle_id) REFERENCES budget_cycles (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE other_money_edit_histories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          other_money_entry_id INTEGER NOT NULL,
          changed_at INTEGER NOT NULL,
          old_type TEXT NOT NULL,
          new_type TEXT NOT NULL,
          old_category TEXT NOT NULL,
          new_category TEXT NOT NULL,
          old_amount INTEGER NOT NULL,
          new_amount INTEGER NOT NULL,
          old_note TEXT,
          new_note TEXT,
          FOREIGN KEY (other_money_entry_id) REFERENCES other_money_entries (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE events (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          category_key TEXT NOT NULL,
          start_date INTEGER NOT NULL,
          end_date INTEGER,
          budget_type TEXT NOT NULL,
          total_budget INTEGER NOT NULL DEFAULT 0,
          has_multiple_participants INTEGER NOT NULL DEFAULT 0,
          is_split_equally INTEGER NOT NULL DEFAULT 0,
          status TEXT NOT NULL DEFAULT 'ongoing',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''');

      await customStatement('''
        CREATE TABLE event_participants (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          personal_budget INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL,
          FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE event_expenses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_id INTEGER NOT NULL,
          title TEXT NOT NULL DEFAULT '',
          category_key TEXT NOT NULL DEFAULT 'custom',
          amount INTEGER NOT NULL DEFAULT 0,
          date INTEGER NOT NULL DEFAULT 0,
          expense_type TEXT NOT NULL DEFAULT 'general',
          owner_participant_id INTEGER,
          created_at INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL DEFAULT 0,
          FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE,
          FOREIGN KEY (owner_participant_id) REFERENCES event_participants (id) ON DELETE SET NULL
        );
      ''');

      await customStatement('''
        CREATE TABLE event_expense_contributions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          expense_id INTEGER NOT NULL,
          participant_id INTEGER NOT NULL,
          cost_share INTEGER NOT NULL DEFAULT 0,
          paid_amount INTEGER NOT NULL DEFAULT 0,
          status TEXT NOT NULL DEFAULT 'full',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL,
          FOREIGN KEY (expense_id) REFERENCES event_expenses (id) ON DELETE CASCADE,
          FOREIGN KEY (participant_id) REFERENCES event_participants (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE event_todos (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_id INTEGER NOT NULL,
          title TEXT NOT NULL,
          type TEXT NOT NULL DEFAULT 'task',
          is_completed INTEGER NOT NULL DEFAULT 0,
          priority TEXT NOT NULL DEFAULT 'medium',
          completed_at INTEGER,
          created_at INTEGER NOT NULL,
          FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
        );
      ''');

      await customStatement('''
        CREATE TABLE custom_event_categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_id INTEGER,
          dm1_key TEXT NOT NULL,
          key TEXT NOT NULL,
          label TEXT NOT NULL,
          emoji TEXT NOT NULL DEFAULT '🏷️',
          icon_code INTEGER NOT NULL DEFAULT 58055,
          created_at INTEGER NOT NULL,
          FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
        );
      ''');

      await _createBookTablesAndSeed(this);
      await _upgradeBookCatalogV25(this, fresh: true);
      await _createNotebookTablesAndSeed(this);
      await _upgradeNotebookRecipeSchema(this);
      await _createNotebookDeleteGuards(this);
      await _upgradeNotebookMediaSchema(this);
      await _upgradeBodyMeasurements(this);
      await _upgradeIngredientHierarchy(this);
      await upgradeRecipeCatalogV20(this);
      await cleanupLegacyCatalogV21(this);
      await removeDryFoodBranchV22(this);
      await upgradeBodyMetricCatalogV23(this);
      await upgradeBodyMetricGuidesV24(this);
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await customStatement(
          "ALTER TABLE expenses ADD COLUMN category_key TEXT NOT NULL DEFAULT 'custom';",
        );
      }
      if (from < 3) {
        await customStatement('''
          CREATE TABLE IF NOT EXISTS shopping_todos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            created_at INTEGER NOT NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS other_money_entries (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            category TEXT NOT NULL,
            amount INTEGER NOT NULL,
            note TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS other_money_edit_histories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            other_money_entry_id INTEGER NOT NULL,
            changed_at INTEGER NOT NULL,
            old_type TEXT NOT NULL,
            new_type TEXT NOT NULL,
            old_category TEXT NOT NULL,
            new_category TEXT NOT NULL,
            old_amount INTEGER NOT NULL,
            new_amount INTEGER NOT NULL,
            old_note TEXT,
            new_note TEXT,
            FOREIGN KEY (other_money_entry_id) REFERENCES other_money_entries (id) ON DELETE CASCADE
          );
        ''');
      }
      if (from < 4) {
        await customStatement(
          "ALTER TABLE shopping_todos ADD COLUMN budget_cycle_id INTEGER;",
        );
        await customStatement(
          "ALTER TABLE other_money_entries ADD COLUMN budget_cycle_id INTEGER;",
        );
      }
      if (from < 5) {
        await customStatement(
          "ALTER TABLE shopping_todos ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium';",
        );
      }
      if (from < 6) {
        await customStatement(
          "ALTER TABLE shopping_todos ADD COLUMN is_purchased INTEGER NOT NULL DEFAULT 0;",
        );
        await customStatement(
          "ALTER TABLE shopping_todos ADD COLUMN purchased_at INTEGER;",
        );
      }
      if (from < 7) {
        await customStatement('''
          CREATE TABLE IF NOT EXISTS task_todos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            budget_cycle_id INTEGER,
            title TEXT NOT NULL,
            priority TEXT NOT NULL DEFAULT 'medium',
            is_completed INTEGER NOT NULL DEFAULT 0,
            completed_at INTEGER,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (budget_cycle_id) REFERENCES budget_cycles (id) ON DELETE CASCADE
          );
        ''');
      }
      if (from < 8) {
        await customStatement('''
          CREATE TABLE IF NOT EXISTS events (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            category_key TEXT NOT NULL,
            start_date INTEGER NOT NULL,
            end_date INTEGER,
            budget_type TEXT NOT NULL,
            total_budget INTEGER NOT NULL DEFAULT 0,
            has_multiple_participants INTEGER NOT NULL DEFAULT 0,
            is_split_equally INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'ongoing',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS event_participants (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id INTEGER NOT NULL,
            name TEXT NOT NULL,
            personal_budget INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS event_expenses (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id INTEGER NOT NULL,
            title TEXT NOT NULL DEFAULT '',
            category_key TEXT NOT NULL DEFAULT 'custom',
            amount INTEGER NOT NULL DEFAULT 0,
            date INTEGER NOT NULL DEFAULT 0,
            expense_type TEXT NOT NULL DEFAULT 'general',
            owner_participant_id INTEGER,
            created_at INTEGER NOT NULL DEFAULT 0,
            updated_at INTEGER NOT NULL DEFAULT 0,
            FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE,
            FOREIGN KEY (owner_participant_id) REFERENCES event_participants (id) ON DELETE SET NULL
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS event_expense_contributions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            expense_id INTEGER NOT NULL,
            participant_id INTEGER NOT NULL,
            cost_share INTEGER NOT NULL DEFAULT 0,
            paid_amount INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'full',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            FOREIGN KEY (expense_id) REFERENCES event_expenses (id) ON DELETE CASCADE,
            FOREIGN KEY (participant_id) REFERENCES event_participants (id) ON DELETE CASCADE
          );
        ''');
        await customStatement('''
          CREATE TABLE IF NOT EXISTS event_todos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id INTEGER NOT NULL,
            title TEXT NOT NULL,
            type TEXT NOT NULL DEFAULT 'task',
            is_completed INTEGER NOT NULL DEFAULT 0,
            priority TEXT NOT NULL DEFAULT 'medium',
            completed_at INTEGER,
            created_at INTEGER NOT NULL,
            FOREIGN KEY (event_id) REFERENCES events (id) ON DELETE CASCADE
          );
        ''');
      }
      if (from < 9) {
        final expenseInfo = await m.database
            .customSelect('PRAGMA table_info(event_expenses)')
            .get();
        final expenseCols = expenseInfo
            .map((row) => row.data['name'] as String)
            .toSet();

        if (!expenseCols.contains('title')) {
          await customStatement(
            "ALTER TABLE event_expenses ADD COLUMN title TEXT NOT NULL DEFAULT '';",
          );
        }
        if (!expenseCols.contains('expense_type')) {
          await customStatement(
            "ALTER TABLE event_expenses ADD COLUMN expense_type TEXT NOT NULL DEFAULT 'general';",
          );
        }
        if (!expenseCols.contains('owner_participant_id')) {
          await customStatement(
            "ALTER TABLE event_expenses ADD COLUMN owner_participant_id INTEGER;",
          );
        }
        if (!expenseCols.contains('updated_at')) {
          await customStatement(
            "ALTER TABLE event_expenses ADD COLUMN updated_at INTEGER NOT NULL DEFAULT 0;",
          );
        }

        await customStatement('''
          CREATE TABLE IF NOT EXISTS event_expense_contributions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            expense_id INTEGER NOT NULL,
            participant_id INTEGER NOT NULL,
            cost_share INTEGER NOT NULL DEFAULT 0,
            paid_amount INTEGER NOT NULL DEFAULT 0,
            status TEXT NOT NULL DEFAULT 'full',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            FOREIGN KEY (expense_id) REFERENCES event_expenses (id) ON DELETE CASCADE,
            FOREIGN KEY (participant_id) REFERENCES event_participants (id) ON DELETE CASCADE
          );
        ''');

        final todoInfo = await m.database
            .customSelect('PRAGMA table_info(event_todos)')
            .get();
        final todoCols = todoInfo
            .map((row) => row.data['name'] as String)
            .toSet();

        if (!todoCols.contains('priority')) {
          await customStatement(
            "ALTER TABLE event_todos ADD COLUMN priority TEXT NOT NULL DEFAULT 'medium';",
          );
        }
        if (!todoCols.contains('completed_at')) {
          await customStatement(
            "ALTER TABLE event_todos ADD COLUMN completed_at INTEGER;",
          );
        }
      }
      if (from < 10) {
        await customStatement('''
          CREATE TABLE IF NOT EXISTS custom_event_categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dm1_key TEXT NOT NULL,
            key TEXT NOT NULL,
            label TEXT NOT NULL,
            emoji TEXT NOT NULL DEFAULT '🏷️',
            icon_code INTEGER NOT NULL DEFAULT 58055,
            created_at INTEGER NOT NULL
          );
        ''');
      }
      if (from < 11) {
        final categoryInfo = await m.database
            .customSelect('PRAGMA table_info(custom_event_categories)')
            .get();
        final categoryCols = categoryInfo
            .map((row) => row.data['name'] as String)
            .toSet();

        if (!categoryCols.contains('event_id')) {
          await customStatement(
            "ALTER TABLE custom_event_categories ADD COLUMN event_id INTEGER;",
          );
        }
      }
      if (from < 12) {
        final eventTableInfo = await m.database
            .customSelect('PRAGMA table_info(events)')
            .get();
        if (eventTableInfo.isNotEmpty) {
          final isEndDateNotNull = eventTableInfo.any(
            (row) => row.data['name'] == 'end_date' && row.data['notnull'] == 1,
          );
          if (isEndDateNotNull) {
            await customStatement('PRAGMA foreign_keys=OFF;');
            await customStatement('''
              CREATE TABLE events_temp (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                category_key TEXT NOT NULL,
                start_date INTEGER NOT NULL,
                end_date INTEGER,
                budget_type TEXT NOT NULL,
                total_budget INTEGER NOT NULL DEFAULT 0,
                has_multiple_participants INTEGER NOT NULL DEFAULT 0,
                is_split_equally INTEGER NOT NULL DEFAULT 0,
                status TEXT NOT NULL DEFAULT 'ongoing',
                created_at INTEGER NOT NULL,
                updated_at INTEGER NOT NULL
              );
            ''');
            await customStatement(
              'INSERT INTO events_temp SELECT * FROM events;',
            );
            await customStatement('DROP TABLE events;');
            await customStatement('ALTER TABLE events_temp RENAME TO events;');
            await customStatement('PRAGMA foreign_keys=ON;');
          }
        }
      }
      if (from < 13) {
        await _createBookTablesAndSeed(this);
      }
      if (from < 14) {
        await _createNotebookTablesAndSeed(this);
      }
      if (from < 15) {
        await _upgradeNotebookRecipeSchema(this);
      }
      if (from < 16) await _createNotebookDeleteGuards(this);
      if (from < 17) await _upgradeNotebookMediaSchema(this);
      if (from < 18) await _upgradeBodyMeasurements(this);
      if (from < 19) await _upgradeIngredientHierarchy(this);
      if (from < 20) await upgradeRecipeCatalogV20(this);
      if (from < 21) {
        await _removeRecipeNotes(this);
        await cleanupLegacyCatalogV21(this);
      }
      if (from < 22) await removeDryFoodBranchV22(this);
      if (from < 23) await upgradeBodyMetricCatalogV23(this);
      if (from < 24) await upgradeBodyMetricGuidesV24(this);
      if (from < 25) await _upgradeBookCatalogV25(this);
      if (from < 26) await _createExpenseCategories(this);
    },
  );
}

Future<void> _createExpenseCategories(AppDatabase db) async {
  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS expense_categories (
      key TEXT PRIMARY KEY,
      label TEXT NOT NULL,
      emoji TEXT NOT NULL,
      icon_code INTEGER NOT NULL,
      color_value INTEGER NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1
    )
  ''');
  for (final category in ExpenseCategory.values) {
    await db.customInsert(
      'INSERT OR IGNORE INTO expense_categories '
      '(key, label, emoji, icon_code, color_value, is_active) '
      'VALUES (?, ?, ?, ?, ?, 1)',
      variables: [
        Variable.withString(category.key),
        Variable.withString(category.label),
        Variable.withString(category.emoji),
        Variable.withInt(category.icon.codePoint),
        Variable.withInt(category.color.toARGB32()),
      ],
    );
  }
}

Future<void> _upgradeBookCatalogV25(
  DatabaseConnectionUser db, {
  bool fresh = false,
}) async {
  await db.customStatement(
    'CREATE TABLE IF NOT EXISTS book_countries (id INTEGER PRIMARY KEY AUTOINCREMENT, code TEXT NOT NULL UNIQUE, name TEXT NOT NULL, flag TEXT NOT NULL)',
  );
  await db.customStatement(
    'CREATE TABLE IF NOT EXISTS book_series (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL)',
  );
  if (!fresh) {
    await db.customStatement(
      'ALTER TABLE books ADD COLUMN country_id INTEGER REFERENCES book_countries(id) ON DELETE RESTRICT',
    );
    await db.customStatement(
      'ALTER TABLE books ADD COLUMN series_id INTEGER REFERENCES book_series(id) ON DELETE RESTRICT',
    );
  }
  for (final country in CountryData.countries) {
    await db.customStatement(
      'INSERT OR IGNORE INTO book_countries (code, name, flag) VALUES (?, ?, ?)',
      [country.code, country.name, country.flag],
    );
  }
  await db.customStatement(
    'UPDATE books SET country_id = (SELECT id FROM book_countries WHERE code = books.country_code COLLATE NOCASE) WHERE country_code IS NOT NULL AND country_id IS NULL',
  );
}

Future<void> _removeRecipeNotes(DatabaseConnectionUser db) async {
  final columns = await db.customSelect('PRAGMA table_info(recipes)').get();
  if (columns.any((row) => row.read<String>('name') == 'notes')) {
    await db.customStatement('ALTER TABLE recipes DROP COLUMN notes');
  }
}

Future<void> _upgradeIngredientHierarchy(DatabaseConnectionUser db) async {
  await db.customStatement('''CREATE TABLE IF NOT EXISTS ingredient_categories (
    id TEXT PRIMARY KEY,
    parent_id TEXT REFERENCES ingredient_categories(id) ON DELETE RESTRICT,
    level INTEGER NOT NULL CHECK(level IN (1,2,3)),
    name TEXT NOT NULL,
    icon TEXT NOT NULL,
    sort_order INTEGER NOT NULL DEFAULT 0,
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
  )''');
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_ingredient_categories_parent ON ingredient_categories(parent_id,sort_order)',
  );
  for (final column in ['dm1_id', 'dm2_id', 'dm3_id']) {
    await db.customStatement(
      'ALTER TABLE recipe_ingredients ADD COLUMN $column TEXT',
    );
  }
  await seedIngredientCatalog(db);
}

Future<void> _createNotebookTablesAndSeed(DatabaseConnectionUser db) async {
  const statements = [
    '''CREATE TABLE IF NOT EXISTS recipe_categories (id TEXT PRIMARY KEY, parent_id TEXT, name TEXT NOT NULL, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(parent_id) REFERENCES recipe_categories(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE IF NOT EXISTS ingredient_groups (id TEXT PRIMARY KEY, name TEXT NOT NULL, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS ingredients (id TEXT PRIMARY KEY, group_id TEXT, name TEXT NOT NULL, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(group_id) REFERENCES ingredient_groups(id) ON DELETE SET NULL)''',
    '''CREATE TABLE IF NOT EXISTS measurement_units (id TEXT PRIMARY KEY, name TEXT NOT NULL, abbreviation TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS recipes (id TEXT PRIMARY KEY, category_id TEXT, title TEXT NOT NULL, description TEXT, servings REAL, prep_minutes INTEGER, cook_minutes INTEGER, is_archived INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(category_id) REFERENCES recipe_categories(id) ON DELETE SET NULL)''',
    '''CREATE TABLE IF NOT EXISTS recipe_tags (id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS recipe_recipe_tags (recipe_id TEXT NOT NULL, tag_id TEXT NOT NULL, PRIMARY KEY(recipe_id,tag_id), FOREIGN KEY(recipe_id) REFERENCES recipes(id) ON DELETE CASCADE, FOREIGN KEY(tag_id) REFERENCES recipe_tags(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE IF NOT EXISTS ingredient_groups_by_recipe (id TEXT PRIMARY KEY, recipe_id TEXT NOT NULL, name TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(recipe_id) REFERENCES recipes(id) ON DELETE CASCADE)''',
    '''CREATE TABLE IF NOT EXISTS recipe_ingredients (id TEXT PRIMARY KEY, recipe_id TEXT NOT NULL, group_id TEXT, ingredient_id TEXT, name TEXT NOT NULL, quantity REAL, unit_id TEXT, note TEXT, sort_order INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(recipe_id) REFERENCES recipes(id) ON DELETE CASCADE, FOREIGN KEY(group_id) REFERENCES ingredient_groups_by_recipe(id) ON DELETE SET NULL, FOREIGN KEY(ingredient_id) REFERENCES ingredients(id) ON DELETE SET NULL, FOREIGN KEY(unit_id) REFERENCES measurement_units(id) ON DELETE SET NULL)''',
    '''CREATE TABLE IF NOT EXISTS recipe_steps (id TEXT PRIMARY KEY, recipe_id TEXT NOT NULL, title TEXT, instruction TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(recipe_id) REFERENCES recipes(id) ON DELETE CASCADE)''',
    '''CREATE TABLE IF NOT EXISTS media_assets (id TEXT PRIMARY KEY, uri TEXT NOT NULL, mime_type TEXT, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS recipe_media (recipe_id TEXT NOT NULL, media_id TEXT NOT NULL, PRIMARY KEY(recipe_id,media_id), FOREIGN KEY(recipe_id) REFERENCES recipes(id) ON DELETE CASCADE, FOREIGN KEY(media_id) REFERENCES media_assets(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE IF NOT EXISTS recipe_step_media (step_id TEXT NOT NULL, media_id TEXT NOT NULL, PRIMARY KEY(step_id,media_id), FOREIGN KEY(step_id) REFERENCES recipe_steps(id) ON DELETE CASCADE, FOREIGN KEY(media_id) REFERENCES media_assets(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE IF NOT EXISTS body_metric_groups (id TEXT PRIMARY KEY, name TEXT NOT NULL, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS body_metrics (id TEXT PRIMARY KEY, group_id TEXT, name TEXT NOT NULL, icon TEXT NOT NULL, unit TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(group_id) REFERENCES body_metric_groups(id) ON DELETE SET NULL)''',
    '''CREATE TABLE IF NOT EXISTS body_metric_guides (id TEXT PRIMARY KEY, metric_id TEXT NOT NULL, title TEXT NOT NULL, content TEXT NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, FOREIGN KEY(metric_id) REFERENCES body_metrics(id) ON DELETE CASCADE)''',
    '''CREATE TABLE IF NOT EXISTS measurement_sessions (id TEXT PRIMARY KEY, measured_at INTEGER NOT NULL, note TEXT, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS measurement_values (id TEXT PRIMARY KEY, session_id TEXT NOT NULL, metric_id TEXT NOT NULL, value REAL NOT NULL, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, UNIQUE(session_id,metric_id), FOREIGN KEY(session_id) REFERENCES measurement_sessions(id) ON DELETE CASCADE, FOREIGN KEY(metric_id) REFERENCES body_metrics(id) ON DELETE RESTRICT)''',
    '''CREATE TABLE IF NOT EXISTS measurement_presets (id TEXT PRIMARY KEY, name TEXT NOT NULL, icon TEXT NOT NULL, is_active INTEGER NOT NULL DEFAULT 1, created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL)''',
    '''CREATE TABLE IF NOT EXISTS measurement_preset_items (preset_id TEXT NOT NULL, metric_id TEXT NOT NULL, sort_order INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(preset_id,metric_id), FOREIGN KEY(preset_id) REFERENCES measurement_presets(id) ON DELETE CASCADE, FOREIGN KEY(metric_id) REFERENCES body_metrics(id) ON DELETE RESTRICT)''',
    'CREATE INDEX IF NOT EXISTS idx_recipes_category ON recipes(category_id)',
    'CREATE INDEX IF NOT EXISTS idx_recipe_steps_recipe ON recipe_steps(recipe_id,sort_order)',
    'CREATE INDEX IF NOT EXISTS idx_recipe_ingredients_recipe ON recipe_ingredients(recipe_id,sort_order)',
    'CREATE INDEX IF NOT EXISTS idx_measurement_sessions_date ON measurement_sessions(measured_at)',
    'CREATE INDEX IF NOT EXISTS idx_measurement_values_metric ON measurement_values(metric_id,session_id)',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  Future<void> insert(
    String table,
    String id,
    String name,
    String icon, [
    String? parent,
  ]) async {
    await db.customStatement(
      'INSERT OR IGNORE INTO $table (id,${parent == null ? '' : 'parent_id,'}name,icon,is_active,created_at,updated_at) VALUES (?,${parent == null ? '' : '?,'}?,?,1,?,?)',
      [id, if (parent != null) parent, name, icon, now, now],
    );
  }

  for (final item in [
    ('metric-upper', 'Phần thân trên', '👚'),
    ('metric-lower', 'Phần thân dưới', '👖'),
    ('metric-general', 'Chỉ số chung', '📏'),
  ]) {
    await insert('body_metric_groups', item.$1, item.$2, item.$3);
  }
  for (final item in [
    ('metric-chest', 'Vòng ngực', '📏', 'cm'),
    ('metric-waist', 'Vòng eo', '📐', 'cm'),
    ('metric-hip', 'Vòng hông', '📏', 'cm'),
    ('metric-arm', 'Vòng bắp tay', '💪', 'cm'),
    ('metric-thigh', 'Vòng đùi', '🦵', 'cm'),
    ('metric-weight', 'Cân nặng', '⚖️', 'kg'),
    ('metric-height', 'Chiều cao', '📏', 'cm'),
  ]) {
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metrics (id,group_id,name,icon,unit,is_active,created_at,updated_at) VALUES (?,?,?,?,?,1,?,?)',
      [
        item.$1,
        item.$1 == 'metric-weight' || item.$1 == 'metric-height'
            ? 'metric-general'
            : 'metric-upper',
        item.$2,
        item.$3,
        item.$4,
        now,
        now,
      ],
    );
  }
  for (final item in [
    (
      'preset-full',
      'Đo toàn thân',
      '📏',
      [
        'metric-chest',
        'metric-waist',
        'metric-hip',
        'metric-arm',
        'metric-thigh',
        'metric-weight',
        'metric-height',
      ],
    ),
    (
      'preset-basic',
      'Đo cơ bản',
      '✨',
      ['metric-waist', 'metric-hip', 'metric-weight'],
    ),
  ]) {
    await db.customStatement(
      'INSERT OR IGNORE INTO measurement_presets (id,name,icon,is_active,created_at,updated_at) VALUES (?,?,?,1,?,?)',
      [item.$1, item.$2, item.$3, now, now],
    );
    for (var i = 0; i < item.$4.length; i++) {
      await db.customStatement(
        'INSERT OR IGNORE INTO measurement_preset_items (preset_id,metric_id,sort_order) VALUES (?,?,?)',
        [item.$1, item.$4[i], i],
      );
    }
  }
}

Future<void> _upgradeNotebookRecipeSchema(DatabaseConnectionUser db) async {
  const statements = [
    'ALTER TABLE recipe_categories ADD COLUMN description TEXT',
    'ALTER TABLE recipe_categories ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipe_categories ADD COLUMN archived_at INTEGER',
    'ALTER TABLE ingredients ADD COLUMN description TEXT',
    'ALTER TABLE ingredients ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE ingredient_groups ADD COLUMN description TEXT',
    'ALTER TABLE ingredient_groups ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE measurement_units ADD COLUMN category TEXT NOT NULL DEFAULT \'other\'',
    'ALTER TABLE measurement_units ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipes ADD COLUMN difficulty TEXT NOT NULL DEFAULT \'medium\'',
    'ALTER TABLE recipes ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipes ADD COLUMN is_tried INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipes ADD COLUMN source TEXT',
    'ALTER TABLE recipes ADD COLUMN cover_media_id TEXT',
    'ALTER TABLE recipes ADD COLUMN servings_text TEXT',
    'ALTER TABLE recipe_ingredients ADD COLUMN quantity_text TEXT',
    'ALTER TABLE recipe_steps ADD COLUMN time_type TEXT',
    'ALTER TABLE recipe_steps ADD COLUMN time_value REAL',
    'ALTER TABLE recipe_steps ADD COLUMN time_unit TEXT',
    'ALTER TABLE recipe_steps ADD COLUMN note TEXT',
    'ALTER TABLE media_assets ADD COLUMN is_cover INTEGER NOT NULL DEFAULT 0',
  ];
  for (final sql in statements) {
    await db.customStatement(sql);
  }
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_recipe_categories_parent ON recipe_categories(parent_id,sort_order,is_active)',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_ingredients_group ON ingredients(group_id,is_active)',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_recipe_ingredient_group ON recipe_ingredients(group_id,sort_order)',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_recipes_updated ON recipes(updated_at)',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_recipes_flags ON recipes(is_favorite,is_tried)',
  );
}

Future<void> _createNotebookDeleteGuards(DatabaseConnectionUser db) async {
  await db.customStatement(
    "CREATE TRIGGER IF NOT EXISTS prevent_used_recipe_category_delete BEFORE DELETE ON recipe_categories WHEN EXISTS(SELECT 1 FROM recipes WHERE category_id=OLD.id) OR EXISTS(SELECT 1 FROM recipe_categories WHERE parent_id=OLD.id) BEGIN SELECT RAISE(ABORT,'Recipe category is still referenced'); END",
  );
  await db.customStatement(
    "CREATE TRIGGER IF NOT EXISTS prevent_used_ingredient_delete BEFORE DELETE ON ingredients WHEN EXISTS(SELECT 1 FROM recipe_ingredients WHERE ingredient_id=OLD.id) BEGIN SELECT RAISE(ABORT,'Ingredient is still referenced'); END",
  );
  await db.customStatement(
    "CREATE TRIGGER IF NOT EXISTS prevent_used_unit_delete BEFORE DELETE ON measurement_units WHEN EXISTS(SELECT 1 FROM recipe_ingredients WHERE unit_id=OLD.id) BEGIN SELECT RAISE(ABORT,'Measurement unit is still referenced'); END",
  );
}

Future<void> _upgradeNotebookMediaSchema(DatabaseConnectionUser db) async {
  const statements = [
    "ALTER TABLE media_assets ADD COLUMN media_type TEXT NOT NULL DEFAULT 'image'",
    "ALTER TABLE media_assets ADD COLUMN source TEXT NOT NULL DEFAULT 'url'",
    'ALTER TABLE media_assets ADD COLUMN local_path TEXT',
    'ALTER TABLE media_assets ADD COLUMN remote_url TEXT',
    'ALTER TABLE media_assets ADD COLUMN file_name TEXT',
    'ALTER TABLE media_assets ADD COLUMN display_name TEXT',
    'ALTER TABLE media_assets ADD COLUMN size_bytes INTEGER',
    'ALTER TABLE recipe_media ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipe_media ADD COLUMN created_at INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipe_step_media ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE recipe_step_media ADD COLUMN created_at INTEGER NOT NULL DEFAULT 0',
    'CREATE INDEX IF NOT EXISTS idx_recipe_media_order ON recipe_media(recipe_id,sort_order)',
    'CREATE INDEX IF NOT EXISTS idx_recipe_step_media_order ON recipe_step_media(step_id,sort_order)',
    'CREATE INDEX IF NOT EXISTS idx_media_source_type ON media_assets(source,media_type)',
  ];
  for (final sql in statements) {
    if (sql.startsWith('ALTER TABLE')) {
      final pieces = sql.split(' ');
      final table = pieces[2];
      final info = await db.customSelect('PRAGMA table_info($table)').get();
      final column = pieces[5];
      if (info.any((row) => row.data['name'] == column)) continue;
    }
    await db.customStatement(sql);
  }
}

Future<void> _upgradeBodyMeasurements(DatabaseConnectionUser db) async {
  const columns = [
    'ALTER TABLE body_metric_groups ADD COLUMN description TEXT',
    'ALTER TABLE body_metric_groups ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE body_metrics ADD COLUMN description TEXT',
    'ALTER TABLE body_metrics ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
    'ALTER TABLE body_metrics ADD COLUMN precision INTEGER NOT NULL DEFAULT 1',
    'ALTER TABLE body_metric_guides ADD COLUMN tools TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN posture TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN placement TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN steps TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN tips TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN image_source TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN image_path TEXT',
    'ALTER TABLE body_metric_guides ADD COLUMN image_url TEXT',
    'ALTER TABLE measurement_values ADD COLUMN unit TEXT',
    'ALTER TABLE measurement_presets ADD COLUMN sort_order INTEGER NOT NULL DEFAULT 0',
  ];
  for (final sql in columns) {
    final words = sql.split(' ');
    final existing = await db
        .customSelect('PRAGMA table_info(${words[2]})')
        .get();
    if (!existing.any((row) => row.data['name'] == words[5]))
      await db.customStatement(sql);
  }
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_body_metrics_group_order ON body_metrics(group_id,sort_order)',
  );
  await db.customStatement(
    'CREATE INDEX IF NOT EXISTS idx_measurement_values_metric_date ON measurement_values(metric_id,session_id)',
  );
  final now = DateTime.now().millisecondsSinceEpoch;
  const groups = [
    ('body-basic', 'Cơ bản', '⚖️'),
    ('body-upper', 'Thân trên', '👤'),
    ('body-arms', 'Tay', '💪'),
    ('body-legs', 'Chân', '🦵'),
    ('body-hands', 'Bàn tay', '✋'),
    ('body-feet', 'Bàn chân', '🦶'),
    ('body-clothes', 'Trang phục', '👕'),
  ];
  for (var i = 0; i < groups.length; i++) {
    final g = groups[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metric_groups(id,name,icon,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,1,?,?,?)',
      [g.$1, g.$2, g.$3, now, now, i],
    );
  }
  const metrics = [
    ('metric-height', 'body-basic', 'Chiều cao', '📏', 'cm'),
    ('metric-weight', 'body-basic', 'Cân nặng', '⚖️', 'kg'),
    ('metric-neck', 'body-upper', 'Vòng cổ', '🧣', 'cm'),
    ('metric-chest', 'body-upper', 'Vòng ngực', '👕', 'cm'),
    ('metric-waist', 'body-upper', 'Vòng eo', '📐', 'cm'),
    ('metric-belly', 'body-upper', 'Vòng bụng', '🪡', 'cm'),
    ('metric-buttock', 'body-upper', 'Vòng mông', '🍑', 'cm'),
    ('metric-hip', 'body-upper', 'Vòng hông', '📏', 'cm'),
    ('metric-arm-length', 'body-arms', 'Chiều dài cánh tay', '💪', 'cm'),
    ('metric-arm', 'body-arms', 'Vòng bắp tay', '💪', 'cm'),
    ('metric-forearm', 'body-arms', 'Vòng cẳng tay', '🦾', 'cm'),
    ('metric-shoulder-elbow', 'body-arms', 'Dài vai–khuỷu', '📏', 'cm'),
    ('metric-elbow-wrist', 'body-arms', 'Dài khuỷu–cổ tay', '📏', 'cm'),
    ('metric-shoulder-width', 'body-arms', 'Rộng vai', '👕', 'cm'),
    ('metric-leg-length', 'body-legs', 'Chiều dài chân', '🦵', 'cm'),
    ('metric-thigh', 'body-legs', 'Vòng đùi', '🦵', 'cm'),
    ('metric-calf', 'body-legs', 'Vòng bắp chân', '🦵', 'cm'),
    ('metric-ankle', 'body-legs', 'Vòng cổ chân', '🦶', 'cm'),
    ('metric-knee', 'body-legs', 'Vòng đầu gối', '🦵', 'cm'),
    ('metric-hand-length', 'body-hands', 'Dài bàn tay', '✋', 'cm'),
    ('metric-hand-width', 'body-hands', 'Rộng bàn tay', '✋', 'cm'),
    ('metric-wrist', 'body-hands', 'Vòng cổ tay', '⌚', 'cm'),
    ('metric-finger', 'body-hands', 'Vòng ngón tay', '💍', 'cm'),
    ('metric-foot-length', 'body-feet', 'Chiều dài bàn chân', '🦶', 'cm'),
    ('metric-clothes-shoulder', 'body-clothes', 'Ngang vai', '👕', 'cm'),
    ('metric-clothes-chest', 'body-clothes', 'Ngang ngực', '👕', 'cm'),
    ('metric-clothes-waist', 'body-clothes', 'Ngang eo', '👗', 'cm'),
    ('metric-clothes-hip', 'body-clothes', 'Ngang mông', '👖', 'cm'),
    ('metric-shirt-length', 'body-clothes', 'Dài áo', '👕', 'cm'),
    ('metric-front-length', 'body-clothes', 'Dài thân trước', '👚', 'cm'),
    ('metric-back-length', 'body-clothes', 'Dài thân sau', '👚', 'cm'),
    ('metric-pants-length', 'body-clothes', 'Dài quần', '👖', 'cm'),
    ('metric-leg-opening', 'body-clothes', 'Dài ống quần', '👖', 'cm'),
  ];
  for (var i = 0; i < metrics.length; i++) {
    final m = metrics[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO body_metrics(id,group_id,name,icon,unit,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,?,?,1,?,?,?)',
      [m.$1, m.$2, m.$3, m.$4, m.$5, now, now, i],
    );
    await db.customStatement(
      'UPDATE body_metrics SET group_id=? WHERE id=? AND group_id IN (\'metric-general\',\'metric-upper\',\'metric-lower\')',
      [m.$2, m.$1],
    );
  }
  const presets = [
    (
      'body-preset-basic',
      'Đo cơ bản',
      '📏',
      ['metric-height', 'metric-weight'],
    ),
    (
      'body-preset-clothes',
      'Đo mua quần áo',
      '👕',
      [
        'metric-chest',
        'metric-waist',
        'metric-hip',
        'metric-shoulder-width',
        'metric-shirt-length',
        'metric-pants-length',
      ],
    ),
    (
      'body-preset-upper',
      'Đo thân trên',
      '💪',
      ['metric-neck', 'metric-chest', 'metric-waist', 'metric-arm'],
    ),
    (
      'body-preset-legs',
      'Đo chân',
      '🦵',
      ['metric-leg-length', 'metric-thigh', 'metric-calf', 'metric-ankle'],
    ),
  ];
  for (var i = 0; i < presets.length; i++) {
    final p = presets[i];
    await db.customStatement(
      'INSERT OR IGNORE INTO measurement_presets(id,name,icon,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,1,?,?,?)',
      [p.$1, p.$2, p.$3, now, now, i],
    );
    for (var j = 0; j < p.$4.length; j++) {
      await db.customStatement(
        'INSERT OR IGNORE INTO measurement_preset_items(preset_id,metric_id,sort_order) VALUES(?,?,?)',
        [p.$1, p.$4[j], j],
      );
    }
  }
}

Future<void> _createBookTablesAndSeed(DatabaseConnectionUser db) async {
  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS book_types (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      is_default INTEGER NOT NULL DEFAULT 0,
      is_hidden INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS reading_formats (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      is_default INTEGER NOT NULL DEFAULT 0,
      is_hidden INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS book_sources (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      is_default INTEGER NOT NULL DEFAULT 0,
      is_hidden INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS books (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      cover_image_path TEXT,
      country_code TEXT,
      country_id INTEGER REFERENCES book_countries(id) ON DELETE RESTRICT,
      series_id INTEGER REFERENCES book_series(id) ON DELETE RESTRICT,
      page_count INTEGER,
      book_type_id INTEGER,
      reading_format_id INTEGER,
      source_id INTEGER,
      status TEXT NOT NULL DEFAULT 'to_read',
      start_date INTEGER,
      end_date INTEGER,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (book_type_id) REFERENCES book_types (id) ON DELETE SET NULL,
      FOREIGN KEY (reading_format_id) REFERENCES reading_formats (id) ON DELETE SET NULL,
      FOREIGN KEY (source_id) REFERENCES book_sources (id) ON DELETE SET NULL
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS authors (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      created_at INTEGER NOT NULL
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS book_authors (
      book_id INTEGER NOT NULL,
      author_id INTEGER NOT NULL,
      PRIMARY KEY (book_id, author_id),
      FOREIGN KEY (book_id) REFERENCES books (id) ON DELETE CASCADE,
      FOREIGN KEY (author_id) REFERENCES authors (id) ON DELETE CASCADE
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS genres (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      is_default INTEGER NOT NULL DEFAULT 0,
      is_hidden INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    );
  ''');

  await db.customStatement('''
    CREATE TABLE IF NOT EXISTS book_genres (
      book_id INTEGER NOT NULL,
      genre_id INTEGER NOT NULL,
      PRIMARY KEY (book_id, genre_id),
      FOREIGN KEY (book_id) REFERENCES books (id) ON DELETE CASCADE,
      FOREIGN KEY (genre_id) REFERENCES genres (id) ON DELETE CASCADE
    );
  ''');

  final now = DateTime.now().millisecondsSinceEpoch;

  // Seed default genres
  final genreCountRow = await db
      .customSelect('SELECT COUNT(*) as cnt FROM genres')
      .getSingle();
  if ((genreCountRow.data['cnt'] as num? ?? 0) == 0) {
    final defaultGenres = [
      'Văn học',
      'Tiểu thuyết',
      'Truyện ngắn',
      'Thơ',
      'Lãng mạn',
      'Trinh thám',
      'Kinh dị',
      'Fantasy',
      'Khoa học viễn tưởng',
      'Phiêu lưu',
      'Khoa học',
      'Lịch sử',
      'Công nghệ',
      'Kỹ năng sống',
      'Phát triển bản thân',
      'Tâm lý học',
      'Kinh doanh',
      'Tài chính',
      'Giáo dục',
      'Thiếu nhi',
      'Du ký',
      'Nghệ thuật',
      'Sức khỏe',
    ];
    for (final genre in defaultGenres) {
      await db.customInsert(
        'INSERT INTO genres (name, is_default, is_hidden, created_at) VALUES (?, 1, 0, ?)',
        variables: [Variable.withString(genre), Variable.withInt(now)],
      );
    }
  }

  // Seed default book_types
  final typeCountRow = await db
      .customSelect('SELECT COUNT(*) as cnt FROM book_types')
      .getSingle();
  if ((typeCountRow.data['cnt'] as num? ?? 0) == 0) {
    final defaultTypes = [
      'Sách chữ',
      'Sách tranh',
      'Truyện tranh',
      'Manga',
      'Manhwa',
      'Manhua',
      'Light novel',
      'Sách tô màu',
      'Sách tương tác',
      'Sách giáo khoa',
      'Sách tham khảo',
      'Sách bài tập',
      'Từ điển',
      'Khác',
    ];
    for (final type in defaultTypes) {
      await db.customInsert(
        'INSERT INTO book_types (name, is_default, is_hidden, created_at) VALUES (?, 1, 0, ?)',
        variables: [Variable.withString(type), Variable.withInt(now)],
      );
    }
  }

  // Seed default reading_formats
  final formatCountRow = await db
      .customSelect('SELECT COUNT(*) as cnt FROM reading_formats')
      .getSingle();
  if ((formatCountRow.data['cnt'] as num? ?? 0) == 0) {
    final defaultFormats = [
      'Sách giấy',
      'eBook',
      'Audiobook',
      'Đọc trực tuyến',
      'Tài liệu PDF',
      'Khác',
    ];
    for (final format in defaultFormats) {
      await db.customInsert(
        'INSERT INTO reading_formats (name, is_default, is_hidden, created_at) VALUES (?, 1, 0, ?)',
        variables: [Variable.withString(format), Variable.withInt(now)],
      );
    }
  }

  // Seed default book_sources
  final sourceCountRow = await db
      .customSelect('SELECT COUNT(*) as cnt FROM book_sources')
      .getSingle();
  if ((sourceCountRow.data['cnt'] as num? ?? 0) == 0) {
    final defaultSources = [
      'Mua sách',
      'Mượn từ bạn bè/người thân',
      'Thư viện trường',
      'Thư viện công cộng',
      'Được tặng',
      'Website',
      'Ứng dụng đọc sách',
      'Khác',
    ];
    for (final source in defaultSources) {
      await db.customInsert(
        'INSERT INTO book_sources (name, is_default, is_hidden, created_at) VALUES (?, 1, 0, ?)',
        variables: [Variable.withString(source), Variable.withInt(now)],
      );
    }
  }
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});
