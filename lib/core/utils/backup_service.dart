import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import 'expense_category.dart';

class BackupService {
  final AppDatabase _db;
  BackupService(this._db, {this.documentsDirectory});
  final Directory? documentsDirectory;

  Future<String> exportAllToJson() async {
    final cycles = await _db.customSelect('SELECT * FROM budget_cycles').get();
    final daily = await _db.customSelect('SELECT * FROM daily_budgets').get();
    final expenses = await _db.customSelect('SELECT * FROM expenses').get();
    final expenseCategories = await _db
        .customSelect('SELECT * FROM expense_categories')
        .get();
    final adjustments = await _db
        .customSelect('SELECT * FROM adjustment_transactions')
        .get();
    final shoppingTodos = await _db
        .customSelect('SELECT * FROM shopping_todos')
        .get();
    final taskTodos = await _db.customSelect('SELECT * FROM task_todos').get();
    final otherMoneyEntries = await _db
        .customSelect('SELECT * FROM other_money_entries')
        .get();
    final otherMoneyHistories = await _db
        .customSelect('SELECT * FROM other_money_edit_histories')
        .get();

    final events = await _db.customSelect('SELECT * FROM events').get();
    final eventParticipants = await _db
        .customSelect('SELECT * FROM event_participants')
        .get();
    final eventExpenses = await _db
        .customSelect('SELECT * FROM event_expenses')
        .get();
    final eventContributions = await _db
        .customSelect('SELECT * FROM event_expense_contributions')
        .get();
    final eventTodos = await _db
        .customSelect('SELECT * FROM event_todos')
        .get();
    final customCategories = await _db
        .customSelect('SELECT * FROM custom_event_categories')
        .get();

    final books = await _db.customSelect('SELECT * FROM books').get();
    final authors = await _db.customSelect('SELECT * FROM authors').get();
    final bookAuthors = await _db
        .customSelect('SELECT * FROM book_authors')
        .get();
    final genres = await _db.customSelect('SELECT * FROM genres').get();
    final bookGenres = await _db
        .customSelect('SELECT * FROM book_genres')
        .get();
    final bookTypes = await _db.customSelect('SELECT * FROM book_types').get();
    final readingFormats = await _db
        .customSelect('SELECT * FROM reading_formats')
        .get();
    final bookSources = await _db
        .customSelect('SELECT * FROM book_sources')
        .get();
    final bookCountries = await _db
        .customSelect('SELECT * FROM book_countries')
        .get();
    final bookSeries = await _db
        .customSelect('SELECT * FROM book_series')
        .get();

    // Package cover images into base64 strings
    final bookCoverImages = <String, String>{};
    final booksData = <Map<String, dynamic>>[];

    for (final row in books) {
      final map = Map<String, dynamic>.from(row.data);
      final rawPath = map['cover_image_path'] as String?;
      if (rawPath != null && rawPath.isNotEmpty) {
        final file = File(rawPath);
        if (!await file.exists()) {
          throw FileSystemException('Thiếu ảnh bìa sách', rawPath);
        }
        final bytes = await file.readAsBytes();
        final fileName = 'book-${map['id']}-${p.basename(rawPath)}';
        bookCoverImages[fileName] = base64Encode(bytes);
        map['cover_image_path'] = fileName;
      }
      booksData.add(map);
    }

    final data = {
      "backupVersion": 6,
      "appVersion": "1.2.0",
      "exportedAt": DateTime.now().toIso8601String(),
      "data": {
        "budget_cycles": cycles.map((r) => r.data).toList(),
        "daily_budgets": daily.map((r) => r.data).toList(),
        "expenses": expenses.map((r) => r.data).toList(),
        "expense_categories": expenseCategories.map((r) => r.data).toList(),
        "adjustment_transactions": adjustments.map((r) => r.data).toList(),
        "shopping_todos": shoppingTodos.map((r) => r.data).toList(),
        "task_todos": taskTodos.map((r) => r.data).toList(),
        "other_money_entries": otherMoneyEntries.map((r) => r.data).toList(),
        "other_money_edit_histories": otherMoneyHistories
            .map((r) => r.data)
            .toList(),
        "events": events.map((r) => r.data).toList(),
        "event_participants": eventParticipants.map((r) => r.data).toList(),
        "event_expenses": eventExpenses.map((r) => r.data).toList(),
        "event_expense_contributions": eventContributions
            .map((r) => r.data)
            .toList(),
        "event_todos": eventTodos.map((r) => r.data).toList(),
        "custom_event_categories": customCategories.map((r) => r.data).toList(),
        "books": booksData,
        "authors": authors.map((r) => r.data).toList(),
        "book_authors": bookAuthors.map((r) => r.data).toList(),
        "genres": genres.map((r) => r.data).toList(),
        "book_genres": bookGenres.map((r) => r.data).toList(),
        "book_types": bookTypes.map((r) => r.data).toList(),
        "reading_formats": readingFormats.map((r) => r.data).toList(),
        "book_sources": bookSources.map((r) => r.data).toList(),
        "book_countries": bookCountries.map((r) => r.data).toList(),
        "book_series": bookSeries.map((r) => r.data).toList(),
        "book_cover_images": bookCoverImages,
      },
    };

    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<String> exportToJson([int? cycleId]) async {
    return exportAllToJson();
  }

  Future<File> saveBackupToFile([int? cycleId]) async {
    final jsonString = await exportAllToJson();
    final directory =
        documentsDirectory ?? await getApplicationDocumentsDirectory();
    final file = File(
      '${directory.path}/expense_manager_backup_${DateTime.now().millisecondsSinceEpoch}.json',
    );
    await file.writeAsString(jsonString);
    return file;
  }

  bool validateJsonBackup(String jsonString) {
    try {
      final Map<String, dynamic> decoded = jsonDecode(jsonString);
      final data = decoded['data'] as Map<String, dynamic>?;
      if (data == null) return false;

      if (!data.containsKey('budget_cycles') ||
          !data.containsKey('daily_budgets') ||
          !data.containsKey('expenses')) {
        return false;
      }
      const v4Tables = <String>{
        'budget_cycles',
        'daily_budgets',
        'expenses',
        'adjustment_transactions',
        'shopping_todos',
        'task_todos',
        'other_money_entries',
        'other_money_edit_histories',
        'events',
        'event_participants',
        'event_expenses',
        'event_expense_contributions',
        'event_todos',
        'custom_event_categories',
        'books',
        'authors',
        'book_authors',
        'genres',
        'book_genres',
        'book_types',
        'reading_formats',
        'book_sources',
      };
      if ((decoded['backupVersion'] as int? ?? 0) >= 4 &&
          (!data.keys.toSet().containsAll(v4Tables) ||
              data['book_cover_images'] is! Map)) {
        return false;
      }
      if ((decoded['backupVersion'] as int? ?? 0) >= 5 &&
          (!data.containsKey('book_countries') ||
              !data.containsKey('book_series'))) {
        return false;
      }
      if ((decoded['backupVersion'] as int? ?? 0) >= 6 &&
          !data.containsKey('expense_categories'))
        return false;
      for (final entry in data.entries) {
        if (entry.key == 'book_cover_images') continue;
        if (entry.value is! List ||
            (entry.value as List).any((row) => row is! Map)) {
          return false;
        }
      }
      const eventTables = {
        'events',
        'event_participants',
        'event_expenses',
        'event_expense_contributions',
        'event_todos',
        'custom_event_categories',
      };
      const bookTables = {
        'books',
        'authors',
        'book_authors',
        'genres',
        'book_genres',
        'book_types',
        'reading_formats',
        'book_sources',
        'book_cover_images',
      };
      for (final section in [eventTables, bookTables]) {
        final present = data.keys.toSet().intersection(section);
        if (present.isNotEmpty && present.length != section.length) {
          return false;
        }
      }
      if (data['book_cover_images'] is Map) {
        final covers = data['book_cover_images'] as Map;
        for (final entry in covers.entries) {
          if (entry.key is! String ||
              entry.value is! String ||
              entry.key == '.' ||
              entry.key == '..' ||
              p.basename(entry.key as String) != entry.key) {
            return false;
          }
          base64Decode(entry.value as String);
        }
        if ((decoded['backupVersion'] as int? ?? 0) >= 4) {
          for (final book in data['books'] as List) {
            final path = (book as Map)['cover_image_path'];
            if (path is String &&
                path.isNotEmpty &&
                !covers.containsKey(path)) {
              return false;
            }
          }
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> restoreFromJson(String jsonString) async {
    if (!validateJsonBackup(jsonString)) return false;

    try {
      final Map<String, dynamic> decoded = jsonDecode(jsonString);
      final data = decoded['data'] as Map<String, dynamic>;

      // Older backups may omit later budget tables. Replacing a cycle would
      // cascade-delete those current rows, so reject that unsafe case.
      for (final table in const [
        'adjustment_transactions',
        'shopping_todos',
        'task_todos',
        'other_money_entries',
        'other_money_edit_histories',
      ]) {
        if (!data.containsKey(table)) {
          final count = await _db
              .customSelect('SELECT count(*) AS n FROM $table')
              .getSingle();
          if (count.read<int>('n') > 0) return false;
        }
      }

      await _db.transaction(() async {
        // Delete all data from child to parent tables
        for (final table in const [
          'book_genres',
          'book_authors',
          'books',
          'authors',
          'genres',
          'book_types',
          'reading_formats',
          'book_sources',
          'book_countries',
          'book_series',
          'event_expense_contributions',
          'event_expenses',
          'event_todos',
          'event_participants',
          'events',
          'custom_event_categories',
          'other_money_edit_histories',
          'other_money_entries',
          'task_todos',
          'shopping_todos',
          'expenses',
          'expense_categories',
          'adjustment_transactions',
          'daily_budgets',
          'budget_cycles',
        ]) {
          if (data.containsKey(table)) {
            await _db.customStatement('DELETE FROM $table');
          }
        }
        final restoredCategories = data['expense_categories'] as List?;
        if (restoredCategories == null) {
          await _db.customStatement('DELETE FROM expense_categories');
        }
        for (final row
            in restoredCategories?.cast<Map>() ??
                ExpenseCategory.values.map(
                  (c) => <String, dynamic>{
                    'key': c.key,
                    'label': c.label,
                    'emoji': c.emoji,
                    'icon_code': c.icon.codePoint,
                    'color_value': c.color.toARGB32(),
                    'is_active': 1,
                  },
                )) {
          final categoryRow = Map<String, dynamic>.from(row! as Map);
          await _db.customInsert(
            'INSERT INTO expense_categories (key, label, emoji, icon_code, color_value, is_active) VALUES (?, ?, ?, ?, ?, ?)',
            variables: [
              Variable.withString(categoryRow['key'] as String),
              Variable.withString(categoryRow['label'] as String),
              Variable.withString(categoryRow['emoji'] as String),
              Variable.withInt(categoryRow['icon_code'] as int),
              Variable.withInt(categoryRow['color_value'] as int),
              Variable.withInt(categoryRow['is_active'] as int),
            ],
          );
        }

        // Restore budget_cycles
        for (var row in (data['budget_cycles'] as List)) {
          await _db.customInsert(
            '''
            INSERT INTO budget_cycles (id, start_date, end_date, total_budget, base_daily_budget, total_spent, remaining_budget, created_at, updated_at, status)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
            variables: [
              Variable.withInt(row['id']),
              Variable.withInt(row['start_date']),
              Variable.withInt(row['end_date']),
              Variable.withInt(row['total_budget']),
              Variable.withInt(row['base_daily_budget']),
              Variable.withInt(row['total_spent']),
              Variable.withInt(row['remaining_budget']),
              Variable.withInt(row['created_at']),
              Variable.withInt(row['updated_at']),
              Variable.withString(row['status']),
            ],
          );
        }

        // Restore daily_budgets
        for (var row in (data['daily_budgets'] as List)) {
          await _db.customInsert(
            '''
            INSERT INTO daily_budgets (id, budget_cycle_id, date, base_budget, adjustment, planned_budget, actual_spent, difference, is_closed, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
            variables: [
              Variable.withInt(row['id']),
              Variable.withInt(row['budget_cycle_id']),
              Variable.withInt(row['date']),
              Variable.withInt(row['base_budget']),
              Variable.withInt(row['adjustment']),
              Variable.withInt(row['planned_budget']),
              Variable.withInt(row['actual_spent']),
              Variable.withInt(row['difference']),
              Variable.withInt(row['is_closed']),
              Variable.withInt(row['created_at']),
              Variable.withInt(row['updated_at']),
            ],
          );
        }

        // Restore expenses
        for (var row in (data['expenses'] as List)) {
          await _db.customInsert(
            '''
            INSERT INTO expenses (id, daily_budget_id, date, amount, note, category_key, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
          ''',
            variables: [
              Variable.withInt(row['id']),
              Variable.withInt(row['daily_budget_id']),
              Variable.withInt(row['date']),
              Variable.withInt(row['amount']),
              Variable.withString(row['note'] ?? ''),
              Variable.withString(row['category_key'] ?? 'custom'),
              Variable.withInt(row['created_at']),
              Variable.withInt(row['updated_at']),
            ],
          );
        }

        // Restore adjustment_transactions
        if (data.containsKey('adjustment_transactions')) {
          for (var row in (data['adjustment_transactions'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO adjustment_transactions (id, budget_cycle_id, source_daily_budget_id, amount, type, created_at, note)
              VALUES (?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withInt(row['budget_cycle_id']),
                row['source_daily_budget_id'] != null
                    ? Variable.withInt(row['source_daily_budget_id'])
                    : Variable(null),
                Variable.withInt(row['amount']),
                Variable.withString(row['type']),
                Variable.withInt(row['created_at']),
                Variable.withString(row['note'] ?? ''),
              ],
            );
          }
        }

        // Restore shopping_todos
        if (data.containsKey('shopping_todos')) {
          for (var row in (data['shopping_todos'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO shopping_todos (id, budget_cycle_id, title, priority, is_purchased, purchased_at, created_at)
              VALUES (?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                row['budget_cycle_id'] != null
                    ? Variable.withInt(row['budget_cycle_id'])
                    : Variable(null),
                Variable.withString(row['title']),
                Variable.withString(row['priority'] ?? 'medium'),
                Variable.withInt(row['is_purchased'] ?? 0),
                row['purchased_at'] != null
                    ? Variable.withInt(row['purchased_at'])
                    : Variable(null),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        // Restore task_todos
        if (data.containsKey('task_todos')) {
          for (var row in (data['task_todos'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO task_todos (id, budget_cycle_id, title, priority, is_completed, completed_at, created_at)
              VALUES (?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                row['budget_cycle_id'] != null
                    ? Variable.withInt(row['budget_cycle_id'])
                    : Variable(null),
                Variable.withString(row['title']),
                Variable.withString(row['priority'] ?? 'medium'),
                Variable.withInt(row['is_completed'] ?? 0),
                row['completed_at'] != null
                    ? Variable.withInt(row['completed_at'])
                    : Variable(null),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        // Restore other_money_entries
        if (data.containsKey('other_money_entries')) {
          for (var row in (data['other_money_entries'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO other_money_entries (id, budget_cycle_id, type, category, amount, note, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                row['budget_cycle_id'] != null
                    ? Variable.withInt(row['budget_cycle_id'])
                    : Variable(null),
                Variable.withString(row['type']),
                Variable.withString(row['category']),
                Variable.withInt(row['amount']),
                Variable.withString(row['note'] ?? ''),
                Variable.withInt(row['created_at']),
                Variable.withInt(row['updated_at']),
              ],
            );
          }
        }

        // Restore other_money_edit_histories
        if (data.containsKey('other_money_edit_histories')) {
          for (var row in (data['other_money_edit_histories'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO other_money_edit_histories (id, other_money_entry_id, changed_at, old_type, new_type, old_category, new_category, old_amount, new_amount, old_note, new_note)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withInt(row['other_money_entry_id']),
                Variable.withInt(row['changed_at']),
                Variable.withString(row['old_type']),
                Variable.withString(row['new_type']),
                Variable.withString(row['old_category']),
                Variable.withString(row['new_category']),
                Variable.withInt(row['old_amount']),
                Variable.withInt(row['new_amount']),
                Variable.withString(row['old_note'] ?? ''),
                Variable.withString(row['new_note'] ?? ''),
              ],
            );
          }
        }

        // Restore events
        if (data.containsKey('events')) {
          for (var row in (data['events'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO events (id, name, category_key, start_date, end_date, budget_type, total_budget, has_multiple_participants, is_split_equally, status, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['name']),
                Variable.withString(row['category_key']),
                Variable.withInt(row['start_date']),
                row['end_date'] == null
                    ? const Variable<int>(null)
                    : Variable.withInt(row['end_date']),
                Variable.withString(row['budget_type']),
                Variable.withInt(row['total_budget'] ?? 0),
                Variable.withInt(row['has_multiple_participants'] ?? 0),
                Variable.withInt(row['is_split_equally'] ?? 0),
                Variable.withString(row['status'] ?? 'ongoing'),
                Variable.withInt(row['created_at']),
                Variable.withInt(row['updated_at']),
              ],
            );
          }
        }

        // Restore event_participants
        if (data.containsKey('event_participants')) {
          for (var row in (data['event_participants'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO event_participants (id, event_id, name, personal_budget, created_at)
              VALUES (?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withInt(row['event_id']),
                Variable.withString(row['name']),
                Variable.withInt(row['personal_budget'] ?? 0),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        // Restore event_expenses
        if (data.containsKey('event_expenses')) {
          for (var row in (data['event_expenses'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO event_expenses (id, event_id, title, category_key, amount, date, expense_type, owner_participant_id, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withInt(row['event_id']),
                Variable.withString(row['title'] ?? ''),
                Variable.withString(row['category_key'] ?? 'custom'),
                Variable.withInt(row['amount'] ?? 0),
                Variable.withInt(row['date'] ?? 0),
                Variable.withString(row['expense_type'] ?? 'general'),
                row['owner_participant_id'] != null
                    ? Variable.withInt(row['owner_participant_id'])
                    : Variable(null),
                Variable.withInt(row['created_at'] ?? 0),
                Variable.withInt(row['updated_at'] ?? 0),
              ],
            );
          }
        }

        // Restore event_expense_contributions
        if (data.containsKey('event_expense_contributions')) {
          for (var row in (data['event_expense_contributions'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO event_expense_contributions (id, expense_id, participant_id, cost_share, paid_amount, status, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withInt(row['expense_id']),
                Variable.withInt(row['participant_id']),
                Variable.withInt(row['cost_share'] ?? 0),
                Variable.withInt(row['paid_amount'] ?? 0),
                Variable.withString(row['status'] ?? 'full'),
                Variable.withInt(row['created_at']),
                Variable.withInt(row['updated_at']),
              ],
            );
          }
        }

        // Restore event_todos
        if (data.containsKey('event_todos')) {
          for (var row in (data['event_todos'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO event_todos (id, event_id, title, type, is_completed, priority, completed_at, created_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withInt(row['event_id']),
                Variable.withString(row['title']),
                Variable.withString(row['type'] ?? 'task'),
                Variable.withInt(row['is_completed'] ?? 0),
                Variable.withString(row['priority'] ?? 'medium'),
                row['completed_at'] != null
                    ? Variable.withInt(row['completed_at'])
                    : Variable(null),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        // Restore custom_event_categories
        if (data.containsKey('custom_event_categories')) {
          for (var row in (data['custom_event_categories'] as List)) {
            await _db.customInsert(
              '''
              INSERT INTO custom_event_categories (id, event_id, dm1_key, key, label, emoji, icon_code, created_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                row['event_id'] != null
                    ? Variable.withInt(row['event_id'])
                    : Variable<int>(null),
                Variable.withString(row['dm1_key']),
                Variable.withString(row['key']),
                Variable.withString(row['label']),
                Variable.withString(row['emoji'] ?? '🏷️'),
                Variable.withInt(row['icon_code'] ?? 58055),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        // Restore book cover image files
        String? coversDirPath;
        if (data.containsKey('book_cover_images')) {
          final appDir =
              documentsDirectory ?? await getApplicationDocumentsDirectory();
          final coversDir = Directory(
            p.join(
              appDir.path,
              'book_covers',
              'restored_${DateTime.now().microsecondsSinceEpoch}',
            ),
          );
          if (!await coversDir.exists()) {
            await coversDir.create(recursive: true);
          }
          coversDirPath = coversDir.path;

          final imagesMap = data['book_cover_images'] as Map<String, dynamic>;
          for (final entry in imagesMap.entries) {
            final fileName = entry.key;
            if (p.basename(fileName) != fileName ||
                fileName == '.' ||
                fileName == '..') {
              throw const FormatException('Tên ảnh bìa không hợp lệ');
            }
            final base64Str = entry.value as String;
            if (base64Str.isNotEmpty) {
              final bytes = base64Decode(base64Str);
              final imgFile = File(p.join(coversDirPath, fileName));
              await imgFile.writeAsBytes(bytes);
            }
          }
        }

        // Restore Book categories
        if (data.containsKey('book_countries')) {
          for (final row in (data['book_countries'] as List)) {
            await _db.customStatement(
              'INSERT INTO book_countries (id, code, name, flag) VALUES (?, ?, ?, ?)',
              [row['id'], row['code'], row['name'], row['flag']],
            );
          }
        }
        if (data.containsKey('book_series')) {
          for (final row in (data['book_series'] as List)) {
            await _db.customStatement(
              'INSERT INTO book_series (id, name) VALUES (?, ?)',
              [row['id'], row['name']],
            );
          }
        }
        if (data.containsKey('book_types')) {
          for (var row in (data['book_types'] as List)) {
            await _db.customInsert(
              'INSERT INTO book_types (id, name, is_default, is_hidden, created_at) VALUES (?, ?, ?, ?, ?)',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['name']),
                Variable.withInt(row['is_default'] ?? 0),
                Variable.withInt(row['is_hidden'] ?? 0),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        if (data.containsKey('reading_formats')) {
          for (var row in (data['reading_formats'] as List)) {
            await _db.customInsert(
              'INSERT INTO reading_formats (id, name, is_default, is_hidden, created_at) VALUES (?, ?, ?, ?, ?)',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['name']),
                Variable.withInt(row['is_default'] ?? 0),
                Variable.withInt(row['is_hidden'] ?? 0),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        if (data.containsKey('book_sources')) {
          for (var row in (data['book_sources'] as List)) {
            await _db.customInsert(
              'INSERT INTO book_sources (id, name, is_default, is_hidden, created_at) VALUES (?, ?, ?, ?, ?)',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['name']),
                Variable.withInt(row['is_default'] ?? 0),
                Variable.withInt(row['is_hidden'] ?? 0),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        if (data.containsKey('genres')) {
          for (var row in (data['genres'] as List)) {
            await _db.customInsert(
              'INSERT INTO genres (id, name, is_default, is_hidden, created_at) VALUES (?, ?, ?, ?, ?)',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['name']),
                Variable.withInt(row['is_default'] ?? 0),
                Variable.withInt(row['is_hidden'] ?? 0),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        if (data.containsKey('authors')) {
          for (var row in (data['authors'] as List)) {
            await _db.customInsert(
              'INSERT INTO authors (id, name, created_at) VALUES (?, ?, ?)',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['name']),
                Variable.withInt(row['created_at']),
              ],
            );
          }
        }

        if (data.containsKey('books')) {
          for (var row in (data['books'] as List)) {
            String? resolvedCoverPath = row['cover_image_path'] as String?;
            if (resolvedCoverPath != null &&
                resolvedCoverPath.isNotEmpty &&
                coversDirPath != null) {
              final fileName = p.basename(resolvedCoverPath);
              final targetFile = File(p.join(coversDirPath, fileName));
              if (targetFile.existsSync()) {
                resolvedCoverPath = targetFile.path;
              } else if (!File(resolvedCoverPath).existsSync()) {
                resolvedCoverPath = null;
              }
            }

            await _db.customInsert(
              '''
              INSERT INTO books (id, title, cover_image_path, country_code, page_count, book_type_id, reading_format_id, source_id, status, start_date, end_date, created_at, updated_at)
              VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''',
              variables: [
                Variable.withInt(row['id']),
                Variable.withString(row['title']),
                resolvedCoverPath != null
                    ? Variable.withString(resolvedCoverPath)
                    : Variable(null),
                row['country_code'] != null
                    ? Variable.withString(row['country_code'])
                    : Variable(null),
                row['page_count'] != null
                    ? Variable.withInt(row['page_count'])
                    : Variable(null),
                row['book_type_id'] != null
                    ? Variable.withInt(row['book_type_id'])
                    : Variable(null),
                row['reading_format_id'] != null
                    ? Variable.withInt(row['reading_format_id'])
                    : Variable(null),
                row['source_id'] != null
                    ? Variable.withInt(row['source_id'])
                    : Variable(null),
                Variable.withString(row['status'] ?? 'to_read'),
                row['start_date'] != null
                    ? Variable.withInt(row['start_date'])
                    : Variable(null),
                row['end_date'] != null
                    ? Variable.withInt(row['end_date'])
                    : Variable(null),
                Variable.withInt(row['created_at']),
                Variable.withInt(row['updated_at']),
              ],
            );
            final countryId =
                row['country_id'] ??
                (await _db
                        .customSelect(
                          'SELECT id FROM book_countries WHERE code = ? COLLATE NOCASE',
                          variables: [
                            Variable.withString(
                              row['country_code'] as String? ?? '',
                            ),
                          ],
                        )
                        .get())
                    .firstOrNull
                    ?.read<int>('id');
            await _db.customStatement(
              'UPDATE books SET country_id = ?, series_id = ? WHERE id = ?',
              [countryId, row['series_id'], row['id']],
            );
          }
        }

        if (data.containsKey('book_authors')) {
          for (var row in (data['book_authors'] as List)) {
            await _db.customInsert(
              'INSERT INTO book_authors (book_id, author_id) VALUES (?, ?)',
              variables: [
                Variable.withInt(row['book_id']),
                Variable.withInt(row['author_id']),
              ],
            );
          }
        }

        if (data.containsKey('book_genres')) {
          for (var row in (data['book_genres'] as List)) {
            await _db.customInsert(
              'INSERT INTO book_genres (book_id, genre_id) VALUES (?, ?)',
              variables: [
                Variable.withInt(row['book_id']),
                Variable.withInt(row['genre_id']),
              ],
            );
          }
        }
      });

      return true;
    } catch (_) {
      return false;
    }
  }
}
