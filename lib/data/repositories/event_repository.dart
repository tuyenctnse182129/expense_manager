import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/utils/budget_utils.dart';
import '../../core/utils/event_category.dart';
import '../../features/event/domain/models/event.dart';
import '../../features/event/domain/models/event_expense.dart';
import '../../features/event/domain/models/event_expense_contribution.dart';
import '../../features/event/domain/models/event_participant.dart';
import '../../features/event/domain/models/event_todo.dart';

class EventRepository {
  final AppDatabase _db;

  EventRepository(this._db);

  Future<List<Event>> getAllEvents() async {
    final results = await _db
        .customSelect('SELECT * FROM events ORDER BY created_at DESC')
        .get();
    return results.map((row) => Event.fromRow(row.data)).toList();
  }

  Future<Event?> getEventById(int id) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM events WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .get();
    if (results.isEmpty) return null;
    return Event.fromRow(results.first.data);
  }

  Future<List<EventParticipant>> getParticipantsByEventId(int eventId) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM event_participants WHERE event_id = ? ORDER BY id ASC',
          variables: [Variable.withInt(eventId)],
        )
        .get();
    final list = results
        .map((row) => EventParticipant.fromRow(row.data))
        .toList();
    if (list.isNotEmpty) return list;

    // Fallback for single-member events that have no participant rows inserted yet
    final event = await getEventById(eventId);
    if (event == null) return [];

    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customInsert(
      'INSERT INTO event_participants (event_id, name, personal_budget, created_at) VALUES (?, ?, ?, ?)',
      variables: [
        Variable.withInt(eventId),
        Variable.withString('Người tạo sự kiện'),
        Variable.withInt(event.totalBudget),
        Variable.withInt(now),
      ],
    );

    final newResults = await _db
        .customSelect(
          'SELECT * FROM event_participants WHERE event_id = ? ORDER BY id ASC',
          variables: [Variable.withInt(eventId)],
        )
        .get();
    return newResults.map((row) => EventParticipant.fromRow(row.data)).toList();
  }

  Future<int> getEventTotalExpense(int eventId) async {
    final event = await getEventById(eventId);
    final String sql;
    if (event != null && !event.hasMultipleParticipants) {
      sql = "SELECT COALESCE(SUM(amount), 0) AS total FROM event_expenses WHERE event_id = ?";
    } else {
      sql = "SELECT COALESCE(SUM(amount), 0) AS total FROM event_expenses WHERE event_id = ? AND expense_type = 'general'";
    }
    final results = await _db
        .customSelect(sql, variables: [Variable.withInt(eventId)])
        .get();
    if (results.isEmpty) return 0;
    return (results.first.data['total'] as int?) ?? 0;
  }

  Future<int> createEvent({
    required String name,
    required String categoryKey,
    required DateTime startDate,
    DateTime? endDate,
    required String budgetType,
    required int totalBudget,
    required bool hasMultipleParticipants,
    required bool isSplitEqually,
    List<Map<String, dynamic>>? participants,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final startMs = startDate.millisecondsSinceEpoch;
    final endMs = endDate?.millisecondsSinceEpoch;

    return await _db.transaction(() async {
      await _db.customInsert(
        'INSERT INTO events (name, category_key, start_date, end_date, budget_type, total_budget, has_multiple_participants, is_split_equally, status, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withString(name),
          Variable.withString(categoryKey),
          Variable.withInt(startMs),
          Variable<int>(endMs),
          Variable.withString(budgetType),
          Variable.withInt(totalBudget),
          Variable.withInt(hasMultipleParticipants ? 1 : 0),
          Variable.withInt(isSplitEqually ? 1 : 0),
          Variable.withString('ongoing'),
          Variable.withInt(now),
          Variable.withInt(now),
        ],
      );

      final lastIdResult = await _db
          .customSelect('SELECT last_insert_rowid() AS id')
          .get();
      final eventId = lastIdResult.first.data['id'] as int;

      if (hasMultipleParticipants &&
          participants != null &&
          participants.isNotEmpty) {
        for (var p in participants) {
          final pName = p['name'] as String;
          final pBudget = (p['personalBudget'] as int?) ?? 0;
          await _db.customInsert(
            'INSERT INTO event_participants (event_id, name, personal_budget, created_at) VALUES (?, ?, ?, ?)',
            variables: [
              Variable.withInt(eventId),
              Variable.withString(pName),
              Variable.withInt(pBudget),
              Variable.withInt(now),
            ],
          );
        }
      } else {
        await _db.customInsert(
          'INSERT INTO event_participants (event_id, name, personal_budget, created_at) VALUES (?, ?, ?, ?)',
          variables: [
            Variable.withInt(eventId),
            Variable.withString('Người tạo sự kiện'),
            Variable.withInt(totalBudget),
            Variable.withInt(now),
          ],
        );
      }

      return eventId;
    });
  }

  Future<void> endEvent(int eventId) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE events SET status = ?, updated_at = ? WHERE id = ?',
      ['ended', now, eventId],
    );
  }

  Future<void> deleteEvent(int eventId) async {
    await _db.customStatement('DELETE FROM events WHERE id = ?', [eventId]);
  }

  Future<int> addParticipantToEvent({
    required int eventId,
    required String name,
    int personalBudget = 0,
    required bool recalculatePastGeneralExpenses,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    return await _db.transaction(() async {
      await _db.customInsert(
        'INSERT INTO event_participants (event_id, name, personal_budget, created_at) VALUES (?, ?, ?, ?)',
        variables: [
          Variable.withInt(eventId),
          Variable.withString(name),
          Variable.withInt(personalBudget),
          Variable.withInt(now),
        ],
      );

      final lastIdResult = await _db
          .customSelect('SELECT last_insert_rowid() AS id')
          .get();
      final newParticipantId = lastIdResult.first.data['id'] as int;

      if (recalculatePastGeneralExpenses) {
        final expResults = await _db
            .customSelect(
              "SELECT * FROM event_expenses WHERE event_id = ? AND expense_type = 'general'",
              variables: [Variable.withInt(eventId)],
            )
            .get();

        final generalExpenses = expResults
            .map((r) => EventExpense.fromRow(r.data))
            .toList();

        for (var exp in generalExpenses) {
          final contribResults = await _db
              .customSelect(
                'SELECT * FROM event_expense_contributions WHERE expense_id = ? ORDER BY id ASC',
                variables: [Variable.withInt(exp.id)],
              )
              .get();

          final existingContribs = contribResults
              .map((r) => EventExpenseContribution.fromRow(r.data))
              .toList();

          final totalMembers = existingContribs.length + 1;
          final shares = BudgetUtils.distributeAmountEqually(
            exp.amount,
            totalMembers,
          );

          for (int i = 0; i < existingContribs.length; i++) {
            final c = existingContribs[i];
            final newShare = shares[i];
            final paid = c.paidAmount;

            String status = 'full';
            if (newShare == 0) {
              status = paid == 0 ? 'full' : 'over';
            } else {
              if (paid < newShare) {
                status = 'partial';
              } else if (paid == newShare) {
                status = 'full';
              } else {
                status = 'over';
              }
            }

            await _db.customStatement(
              'UPDATE event_expense_contributions SET cost_share = ?, status = ?, updated_at = ? WHERE id = ?',
              [newShare, status, now, c.id],
            );
          }

          final newMemberShare = shares[totalMembers - 1];
          String newMemberStatus = newMemberShare == 0 ? 'full' : 'partial';

          await _db.customInsert(
            'INSERT INTO event_expense_contributions (expense_id, participant_id, cost_share, paid_amount, status, created_at, updated_at) VALUES (?, ?, ?, 0, ?, ?, ?)',
            variables: [
              Variable.withInt(exp.id),
              Variable.withInt(newParticipantId),
              Variable.withInt(newMemberShare),
              Variable.withString(newMemberStatus),
              Variable.withInt(now),
              Variable.withInt(now),
            ],
          );
        }
      }

      return newParticipantId;
    });
  }

  Future<void> deleteParticipantFromEvent(int participantId) async {
    await _db.customStatement('DELETE FROM event_participants WHERE id = ?', [
      participantId,
    ]);
  }

  Future<List<EventExpenseContribution>> getAllEventContributions(
    int eventId,
  ) async {
    final results = await _db
        .customSelect(
          'SELECT c.* FROM event_expense_contributions c JOIN event_expenses e ON c.expense_id = e.id WHERE e.event_id = ?',
          variables: [Variable.withInt(eventId)],
        )
        .get();

    return results
        .map((row) => EventExpenseContribution.fromRow(row.data))
        .toList();
  }

  // --- EVENT EXPENSES ---

  Future<List<EventExpense>> getEventExpenses(int eventId) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM event_expenses WHERE event_id = ? ORDER BY date DESC, id DESC',
          variables: [Variable.withInt(eventId)],
        )
        .get();
    return results.map((row) => EventExpense.fromRow(row.data)).toList();
  }

  Future<List<EventExpenseContribution>> getExpenseContributions(
    int expenseId,
  ) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM event_expense_contributions WHERE expense_id = ? ORDER BY id ASC',
          variables: [Variable.withInt(expenseId)],
        )
        .get();
    return results
        .map((row) => EventExpenseContribution.fromRow(row.data))
        .toList();
  }

  Future<int> createExpense({
    required int eventId,
    required String title,
    required String categoryKey,
    required int amount,
    required DateTime date,
    required String expenseType,
    int? ownerParticipantId,
    List<Map<String, dynamic>>? contributions,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final dateMs = date.millisecondsSinceEpoch;

    return await _db.transaction(() async {
      await _db.customInsert(
        'INSERT INTO event_expenses (event_id, title, category_key, amount, date, expense_type, owner_participant_id, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(eventId),
          Variable.withString(title),
          Variable.withString(categoryKey),
          Variable.withInt(amount),
          Variable.withInt(dateMs),
          Variable.withString(expenseType),
          Variable<int>(ownerParticipantId),
          Variable.withInt(now),
          Variable.withInt(now),
        ],
      );

      final lastIdResult = await _db
          .customSelect('SELECT last_insert_rowid() AS id')
          .get();
      final expenseId = lastIdResult.first.data['id'] as int;

      if (contributions != null && contributions.isNotEmpty) {
        for (var c in contributions) {
          final pId = c['participantId'] as int;
          final costShare = c['costShare'] as int;
          final paidAmount = c['paidAmount'] as int;
          final status = c['status'] as String;

          await _db.customInsert(
            'INSERT INTO event_expense_contributions (expense_id, participant_id, cost_share, paid_amount, status, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
            variables: [
              Variable.withInt(expenseId),
              Variable.withInt(pId),
              Variable.withInt(costShare),
              Variable.withInt(paidAmount),
              Variable.withString(status),
              Variable.withInt(now),
              Variable.withInt(now),
            ],
          );
        }
      }

      return expenseId;
    });
  }

  Future<void> updateExpense({
    required int expenseId,
    required String title,
    required String categoryKey,
    required int amount,
    required DateTime date,
    required String expenseType,
    int? ownerParticipantId,
    List<Map<String, dynamic>>? contributions,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final dateMs = date.millisecondsSinceEpoch;

    await _db.transaction(() async {
      await _db.customStatement(
        'UPDATE event_expenses SET title = ?, category_key = ?, amount = ?, date = ?, expense_type = ?, owner_participant_id = ?, updated_at = ? WHERE id = ?',
        [
          title,
          categoryKey,
          amount,
          dateMs,
          expenseType,
          ownerParticipantId,
          now,
          expenseId,
        ],
      );

      await _db.customStatement(
        'DELETE FROM event_expense_contributions WHERE expense_id = ?',
        [expenseId],
      );

      if (contributions != null && contributions.isNotEmpty) {
        for (var c in contributions) {
          final pId = c['participantId'] as int;
          final costShare = c['costShare'] as int;
          final paidAmount = c['paidAmount'] as int;
          final status = c['status'] as String;

          await _db.customInsert(
            'INSERT INTO event_expense_contributions (expense_id, participant_id, cost_share, paid_amount, status, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
            variables: [
              Variable.withInt(expenseId),
              Variable.withInt(pId),
              Variable.withInt(costShare),
              Variable.withInt(paidAmount),
              Variable.withString(status),
              Variable.withInt(now),
              Variable.withInt(now),
            ],
          );
        }
      }
    });
  }

  Future<void> deleteExpense(int expenseId) async {
    await _db.customStatement('DELETE FROM event_expenses WHERE id = ?', [
      expenseId,
    ]);
  }

  // --- EVENT TODOS & SHOPPING ---

  Future<List<EventTodo>> getEventTodos(int eventId, String type) async {
    final results = await _db
        .customSelect(
          'SELECT * FROM event_todos WHERE event_id = ? AND type = ? ORDER BY is_completed ASC, created_at DESC',
          variables: [Variable.withInt(eventId), Variable.withString(type)],
        )
        .get();
    return results.map((row) => EventTodo.fromRow(row.data)).toList();
  }

  Future<void> addEventTodo({
    required int eventId,
    required String title,
    required String type,
    String priority = 'medium',
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customInsert(
      'INSERT INTO event_todos (event_id, title, type, is_completed, priority, created_at) VALUES (?, ?, ?, 0, ?, ?)',
      variables: [
        Variable.withInt(eventId),
        Variable.withString(title),
        Variable.withString(type),
        Variable.withString(priority),
        Variable.withInt(now),
      ],
    );
  }

  Future<void> updateEventTodo({
    required int todoId,
    required String title,
    required String priority,
  }) async {
    await _db.customStatement(
      'UPDATE event_todos SET title = ?, priority = ? WHERE id = ?',
      [title, priority, todoId],
    );
  }

  Future<void> toggleEventTodoStatus(int todoId, bool isCompleted) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE event_todos SET is_completed = ?, completed_at = ? WHERE id = ?',
      [isCompleted ? 1 : 0, isCompleted ? now : null, todoId],
    );
  }

  Future<void> deleteEventTodo(int todoId) async {
    await _db.customStatement('DELETE FROM event_todos WHERE id = ?', [todoId]);
  }

  Future<void> updateEventBudget(int eventId, int newTotalBudget) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _db.customStatement(
      'UPDATE events SET total_budget = ?, updated_at = ? WHERE id = ?',
      [newTotalBudget, now, eventId],
    );
  }

  Future<void> updateEventDates({
    required int eventId,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final startMs = startDate.millisecondsSinceEpoch;
    final endMs = endDate?.millisecondsSinceEpoch;

    await _db.customStatement(
      'UPDATE events SET start_date = ?, end_date = ?, updated_at = ? WHERE id = ?',
      [startMs, endMs, now, eventId],
    );
  }

  // --- CUSTOM CATEGORIES ---

  static IconData _getIconFromCode(int? codePoint) {
    if (codePoint == null) return Icons.category;
    switch (codePoint) {
      case 58055:
        return Icons.category;
      case 58284:
        return Icons.local_activity;
      case 59093:
        return Icons.shopping_bag;
      case 57771:
        return Icons.directions_car;
      case 58710:
        return Icons.restaurant;
      case 58288:
        return Icons.local_bar;
      case 58833:
        return Icons.sports_esports;
      case 57422:
        return Icons.camera_alt;
      case 58380:
        return Icons.medical_services;
      case 57523:
        return Icons.build;
      case 57437:
        return Icons.card_giftcard;
      case 57418:
        return Icons.beach_access;
      default:
        return Icons.category;
    }
  }

  Future<List<EventCategoryDm2>> getCustomCategories(
    String? dm1Key, {
    int? eventId,
  }) async {
    final List<QueryRow> results;
    if (eventId != null && dm1Key != null) {
      results = await _db
          .customSelect(
            'SELECT * FROM custom_event_categories WHERE dm1_key = ? AND (event_id = ? OR event_id IS NULL) ORDER BY created_at ASC',
            variables: [Variable.withString(dm1Key), Variable.withInt(eventId)],
          )
          .get();
    } else if (dm1Key != null) {
      results = await _db
          .customSelect(
            'SELECT * FROM custom_event_categories WHERE dm1_key = ? ORDER BY created_at ASC',
            variables: [Variable.withString(dm1Key)],
          )
          .get();
    } else {
      results = await _db
          .customSelect(
            'SELECT * FROM custom_event_categories ORDER BY created_at ASC',
          )
          .get();
    }

    return results.map((row) {
      final data = row.data;
      final iconCode = (data['icon_code'] as int?) ?? 58055;
      return EventCategoryDm2(
        key: data['key'] as String,
        dm1Key: data['dm1_key'] as String,
        label: data['label'] as String,
        emoji: (data['emoji'] as String?) ?? '🏷️',
        icon: _getIconFromCode(iconCode),
      );
    }).toList();
  }

  Future<EventCategoryDm2?> addCustomCategory({
    required int eventId,
    required String dm1Key,
    required String label,
    required String emoji,
    required int iconCode,
  }) async {
    final trimmedLabel = label.trim();
    if (trimmedLabel.isEmpty) return null;

    final existingCustoms = await getCustomCategories(dm1Key, eventId: eventId);
    final builtInList = EventCategory.getDm2Categories(dm1Key);

    final isDuplicateCustom = existingCustoms.any(
      (c) => c.label.toLowerCase() == trimmedLabel.toLowerCase(),
    );
    final isDuplicateBuiltIn = builtInList.any(
      (c) => c.label.toLowerCase() == trimmedLabel.toLowerCase(),
    );

    if (isDuplicateCustom || isDuplicateBuiltIn) {
      return null;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final key = 'custom_$now';

    await _db.customInsert(
      'INSERT INTO custom_event_categories (event_id, dm1_key, key, label, emoji, icon_code, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      variables: [
        Variable.withInt(eventId),
        Variable.withString(dm1Key),
        Variable.withString(key),
        Variable.withString(trimmedLabel),
        Variable.withString(emoji.isEmpty ? '🏷️' : emoji),
        Variable.withInt(iconCode),
        Variable.withInt(now),
      ],
    );

    return EventCategoryDm2(
      key: key,
      dm1Key: dm1Key,
      label: trimmedLabel,
      emoji: emoji.isEmpty ? '🏷️' : emoji,
      icon: _getIconFromCode(iconCode),
    );
  }
}

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return EventRepository(db);
});
