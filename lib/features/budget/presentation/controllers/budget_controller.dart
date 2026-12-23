import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/budget_repository.dart';

final selectedBudgetCycleIdProvider = StateProvider<int?>((ref) => null);

final activeBudgetCycleProvider = FutureProvider<BudgetCycle?>((ref) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getActiveBudgetCycle();
});

final allBudgetCyclesProvider = FutureProvider<List<BudgetCycle>>((ref) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getAllBudgetCycles();
});

final currentOrSelectedBudgetCycleProvider = FutureProvider<BudgetCycle?>((
  ref,
) async {
  final repo = ref.watch(budgetRepositoryProvider);
  final selectedId = ref.watch(selectedBudgetCycleIdProvider);
  if (selectedId != null) {
    final cycles = await repo.getAllBudgetCycles();
    for (var c in cycles) {
      if (c.id == selectedId) return c;
    }
  }
  return repo.getActiveBudgetCycle();
});

final dailyBudgetsProvider = FutureProvider.family<List<DailyBudget>, int>((
  ref,
  cycleId,
) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getDailyBudgets(cycleId);
});

final cycleExpensesProvider = FutureProvider.family<List<Expense>, int>((
  ref,
  cycleId,
) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getExpensesForCycle(cycleId);
});

final historyFeedProvider = FutureProvider.family<List<HistoryItem>, int>((
  ref,
  cycleId,
) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getHistoryFeed(cycleId);
});

final walletBalanceProvider = FutureProvider.family<int, int>((
  ref,
  cycleId,
) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getWalletBalance(cycleId);
});

final unpurchasedShoppingTodosProvider =
    FutureProvider.family<List<ShoppingTodo>, int>((ref, cycleId) async {
      final repo = ref.watch(budgetRepositoryProvider);
      return repo.getUnpurchasedShoppingTodos(cycleId);
    });

final purchasedShoppingTodosProvider =
    FutureProvider.family<List<ShoppingTodo>, int>((ref, cycleId) async {
      final repo = ref.watch(budgetRepositoryProvider);
      return repo.getPurchasedShoppingTodos(cycleId);
    });

final uncompletedTaskTodosProvider = FutureProvider.family<List<TaskTodo>, int>(
  (ref, cycleId) async {
    final repo = ref.watch(budgetRepositoryProvider);
    return repo.getUncompletedTaskTodos(cycleId);
  },
);

final completedTaskTodosProvider = FutureProvider.family<List<TaskTodo>, int>((
  ref,
  cycleId,
) async {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.getCompletedTaskTodos(cycleId);
});

final otherMoneyEntriesProvider =
    FutureProvider.family<List<OtherMoneyEntry>, int>((ref, cycleId) async {
      final repo = ref.watch(budgetRepositoryProvider);
      return repo.getOtherMoneyEntries(cycleId);
    });

final otherMoneyHistoryProvider =
    FutureProvider.family<List<OtherMoneyEditHistoryItem>, int>((
      ref,
      entryId,
    ) async {
      final repo = ref.watch(budgetRepositoryProvider);
      return repo.getOtherMoneyHistory(entryId);
    });

class BudgetCycleNotifier extends StateNotifier<AsyncValue<void>> {
  final BudgetRepository _repository;
  final Ref _ref;

  BudgetCycleNotifier(this._repository, this._ref)
    : super(const AsyncValue.data(null));

  Future<bool> createCycle({
    required DateTime startDate,
    required DateTime endDate,
    required int totalBudget,
  }) async {
    state = const AsyncValue.loading();
    try {
      final newId = await _repository.createBudgetCycle(
        startDate: startDate,
        endDate: endDate,
        totalBudget: totalBudget,
      );
      _ref.read(selectedBudgetCycleIdProvider.notifier).state = newId;
      _ref.invalidate(activeBudgetCycleProvider);
      _ref.invalidate(allBudgetCyclesProvider);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<void> deleteExpense(int expenseId, int cycleId) async {
    await _repository.deleteExpense(expenseId, cycleId);
    _ref.invalidate(activeBudgetCycleProvider);
    _ref.invalidate(allBudgetCyclesProvider);
    _ref.invalidate(currentOrSelectedBudgetCycleProvider);
    _ref.invalidate(dailyBudgetsProvider(cycleId));
    _ref.invalidate(cycleExpensesProvider(cycleId));
    _ref.invalidate(historyFeedProvider(cycleId));
  }

  Future<bool> updateTotalBudget(
    int cycleId,
    int newTotalBudget, {
    bool putDifferenceInWallet = false,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateTotalBudget(
        cycleId,
        newTotalBudget,
        putDifferenceInWallet: putDifferenceInWallet,
      );
      _ref.invalidate(activeBudgetCycleProvider);
      _ref.invalidate(allBudgetCyclesProvider);
      _ref.invalidate(currentOrSelectedBudgetCycleProvider);
      _ref.invalidate(dailyBudgetsProvider(cycleId));
      _ref.invalidate(cycleExpensesProvider(cycleId));
      _ref.invalidate(historyFeedProvider(cycleId));
      _ref.invalidate(walletBalanceProvider(cycleId));
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> deleteBudgetCycle(int cycleId) async {
    state = const AsyncValue.loading();
    try {
      final selectedId = _ref.read(selectedBudgetCycleIdProvider);

      await _repository.deleteBudgetCycle(cycleId);

      final remainingCycles = await _repository.getAllBudgetCycles();

      if (selectedId == cycleId) {
        if (remainingCycles.isNotEmpty) {
          _ref.read(selectedBudgetCycleIdProvider.notifier).state =
              remainingCycles.first.id;
        } else {
          _ref.read(selectedBudgetCycleIdProvider.notifier).state = null;
        }
      } else if (selectedId == null) {
        if (remainingCycles.isNotEmpty) {
          _ref.read(selectedBudgetCycleIdProvider.notifier).state =
              remainingCycles.first.id;
        } else {
          _ref.read(selectedBudgetCycleIdProvider.notifier).state = null;
        }
      } else {
        final exists = remainingCycles.any((c) => c.id == selectedId);
        if (!exists) {
          if (remainingCycles.isNotEmpty) {
            _ref.read(selectedBudgetCycleIdProvider.notifier).state =
                remainingCycles.first.id;
          } else {
            _ref.read(selectedBudgetCycleIdProvider.notifier).state = null;
          }
        }
      }

      final activeCycle = await _repository.getActiveBudgetCycle();
      if (activeCycle == null && remainingCycles.isNotEmpty) {
        await _repository.setActiveCycle(remainingCycles.first.id);
      }

      _ref.invalidate(activeBudgetCycleProvider);
      _ref.invalidate(allBudgetCyclesProvider);
      _ref.invalidate(currentOrSelectedBudgetCycleProvider);
      _ref.invalidate(dailyBudgetsProvider(cycleId));
      _ref.invalidate(cycleExpensesProvider(cycleId));
      _ref.invalidate(historyFeedProvider(cycleId));
      _ref.invalidate(walletBalanceProvider(cycleId));
      _ref.invalidate(unpurchasedShoppingTodosProvider(cycleId));
      _ref.invalidate(purchasedShoppingTodosProvider(cycleId));
      _ref.invalidate(otherMoneyEntriesProvider(cycleId));

      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final budgetCycleNotifierProvider =
    StateNotifierProvider<BudgetCycleNotifier, AsyncValue<void>>((ref) {
      final repo = ref.watch(budgetRepositoryProvider);
      return BudgetCycleNotifier(repo, ref);
    });
