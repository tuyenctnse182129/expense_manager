import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/event_category.dart';
import '../../../../data/repositories/event_repository.dart';
import '../../domain/models/event.dart';
import '../../domain/models/event_expense.dart';
import '../../domain/models/event_expense_contribution.dart';
import '../../domain/models/event_participant.dart';
import '../../domain/models/event_todo.dart';

final allEventsProvider = FutureProvider<List<Event>>((ref) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getAllEvents();
});

final eventDetailProvider = FutureProvider.family<Event?, int>((
  ref,
  eventId,
) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getEventById(eventId);
});

final eventParticipantsProvider =
    FutureProvider.family<List<EventParticipant>, int>((ref, eventId) async {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getParticipantsByEventId(eventId);
    });

final eventTotalExpenseProvider = FutureProvider.family<int, int>((
  ref,
  eventId,
) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getEventTotalExpense(eventId);
});

final eventExpensesProvider = FutureProvider.family<List<EventExpense>, int>((
  ref,
  eventId,
) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getEventExpenses(eventId);
});

final expenseContributionsProvider =
    FutureProvider.family<List<EventExpenseContribution>, int>((
      ref,
      expenseId,
    ) async {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getExpenseContributions(expenseId);
    });

final eventAllContributionsProvider =
    FutureProvider.family<List<EventExpenseContribution>, int>((
      ref,
      eventId,
    ) async {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getAllEventContributions(eventId);
    });

class EventTodoFamilyKey {
  final int eventId;
  final String type; // 'shopping' or 'task'

  EventTodoFamilyKey(this.eventId, this.type);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventTodoFamilyKey &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          type == other.type;

  @override
  int get hashCode => eventId.hashCode ^ type.hashCode;
}

final eventTodosProvider =
    FutureProvider.family<List<EventTodo>, EventTodoFamilyKey>((
      ref,
      key,
    ) async {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getEventTodos(key.eventId, key.type);
    });

class EventCategoryFamilyKey {
  final int? eventId;
  final String? dm1Key;

  const EventCategoryFamilyKey({this.eventId, this.dm1Key});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EventCategoryFamilyKey &&
          runtimeType == other.runtimeType &&
          eventId == other.eventId &&
          dm1Key == other.dm1Key;

  @override
  int get hashCode => eventId.hashCode ^ dm1Key.hashCode;
}

final customCategoriesProvider =
    FutureProvider.family<List<EventCategoryDm2>, EventCategoryFamilyKey>((
      ref,
      key,
    ) async {
      final repo = ref.watch(eventRepositoryProvider);
      return repo.getCustomCategories(key.dm1Key, eventId: key.eventId);
    });
