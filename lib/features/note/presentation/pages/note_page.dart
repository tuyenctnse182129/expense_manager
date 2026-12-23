import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/utils/currency_input_formatter.dart';
import '../../../budget/presentation/controllers/budget_controller.dart';
import '../../../../data/repositories/budget_repository.dart';

class NotePage extends ConsumerStatefulWidget {
  const NotePage({super.key});

  @override
  ConsumerState<NotePage> createState() => _NotePageState();
}

class _NotePageState extends ConsumerState<NotePage> {
  String _currentTab = 'shopping'; // 'shopping' or 'task'
  bool _isShoppingExpanded = false;
  bool _isTaskExpanded = false;

  final Set<int> _dismissedShoppingIds = {};
  final Set<int> _dismissedTaskIds = {};
  final Set<int> _dismissedOtherMoneyIds = {};

  bool _isSelecting = false;
  final Set<int> _selectedIds = {};

  Future<bool?> _showDeleteConfirmDialog(BuildContext context, String title) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xác nhận xóa'),
        content: Text(
          'Bạn có chắc muốn xóa "$title"? Hành động này không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Xác nhận',
              style: TextStyle(
                color: Color(0xFFfc8f8a),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cycleAsync = ref.watch(currentOrSelectedBudgetCycleProvider);
    final currencyFormat = NumberFormat('#,###', 'vi_VN');
    final dateTimeFormat = DateFormat('dd/MM/yyyy • HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isSelecting ? 'Đã chọn (${_selectedIds.length})' : 'Ghi chú (Note)',
        ),
        actions: [
          if (_isSelecting) ...[
            TextButton(
              onPressed: () {
                setState(() {
                  _isSelecting = false;
                  _selectedIds.clear();
                });
              },
              child: const Text(
                'Hủy',
                style: TextStyle(
                  color: Color(0xFF654032),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () async {
                if (_selectedIds.isEmpty) return;
                final cycle = await ref.read(
                  currentOrSelectedBudgetCycleProvider.future,
                );
                if (cycle == null) return;

                final cycles = await ref.read(allBudgetCyclesProvider.future);
                final nextCycles =
                    cycles
                        .where((c) => c.startDate.isAfter(cycle.startDate))
                        .toList()
                      ..sort((a, b) => a.startDate.compareTo(b.startDate));

                if (nextCycles.isEmpty) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Không tìm thấy chu kỳ ngân sách kế tiếp để di chuyển.',
                        ),
                      ),
                    );
                  }
                  return;
                }

                final nextCycle = nextCycles.first;
                final repo = ref.read(budgetRepositoryProvider);

                if (_currentTab == 'shopping') {
                  await repo.moveShoppingTodosToNextCycle(
                    _selectedIds.toList(),
                    nextCycle.id,
                  );
                  ref.invalidate(unpurchasedShoppingTodosProvider(cycle.id));
                } else {
                  await repo.moveTaskTodosToNextCycle(
                    _selectedIds.toList(),
                    nextCycle.id,
                  );
                  ref.invalidate(uncompletedTaskTodosProvider(cycle.id));
                }

                setState(() {
                  _isSelecting = false;
                  _selectedIds.clear();
                });

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Đã di chuyển sang chu kỳ ${DateFormat('dd/MM/yyyy').format(nextCycle.startDate)} - ${DateFormat('dd/MM/yyyy').format(nextCycle.endDate)}',
                      ),
                    ),
                  );
                }
              },
              child: const Text(
                'Di chuyển',
                style: TextStyle(
                  color: Color(0xFFfc8f8a),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ],
      ),
      body: cycleAsync.when(
        data: (cycle) {
          if (cycle == null) {
            return const Center(
              child: Text(
                'Chưa có chu kỳ ngân sách nào.',
                style: AppTextStyles.bodyMedium,
              ),
            );
          }

          final todosAsync = ref.watch(
            unpurchasedShoppingTodosProvider(cycle.id),
          );
          final tasksAsync = ref.watch(uncompletedTaskTodosProvider(cycle.id));
          final otherMoneyAsync = ref.watch(
            otherMoneyEntriesProvider(cycle.id),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // TOP FRAME: Đồ cần mua & Việc cần làm (Card 1)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Switcher Tabs
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() {
                                  _currentTab = 'shopping';
                                  _isSelecting = false;
                                  _selectedIds.clear();
                                }),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _currentTab == 'shopping'
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '🛍️ Đồ cần mua',
                                    style: TextStyle(
                                      color: _currentTab == 'shopping'
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: InkWell(
                                onTap: () => setState(() {
                                  _currentTab = 'task';
                                  _isSelecting = false;
                                  _selectedIds.clear();
                                }),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _currentTab == 'task'
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    '📝 Việc cần làm',
                                    style: TextStyle(
                                      color: _currentTab == 'task'
                                          ? Colors.white
                                          : AppColors.textSecondary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Content of Selected Tab
                      if (_currentTab == 'shopping') ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Danh sách đồ cần mua',
                              style: AppTextStyles.titleMedium,
                            ),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: () => _showPurchasedSheet(
                                    context,
                                    ref,
                                    cycle.id,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Đã mua',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _showAddShoppingTodoDialog(
                                    context,
                                    ref,
                                    cycle.id,
                                  ),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text(
                                    'Thêm',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        todosAsync.when(
                          data: (todos) {
                            if (todos.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(24.0),
                                child: Center(
                                  child: Text(
                                    'Chưa có đồ cần mua nào.',
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ),
                              );
                            }
                            final filteredTodos = todos
                                .where(
                                  (t) => !_dismissedShoppingIds.contains(t.id),
                                )
                                .toList();
                            final sortedTodos =
                                List<ShoppingTodo>.from(filteredTodos)
                                  ..sort((a, b) {
                                    final pWeight = {
                                      'high': 0,
                                      'medium': 1,
                                      'low': 2,
                                    };
                                    final wA = pWeight[a.priority] ?? 1;
                                    final wB = pWeight[b.priority] ?? 1;
                                    if (wA != wB) return wA.compareTo(wB);
                                    return b.createdAt.compareTo(a.createdAt);
                                  });

                            final visibleTodos = _isShoppingExpanded
                                ? sortedTodos
                                : sortedTodos.take(5).toList();
                            return Column(
                              children: [
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: visibleTodos.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    height: 1,
                                    color: AppColors.divider,
                                  ),
                                  itemBuilder: (context, index) {
                                    final todo = visibleTodos[index];
                                    final isSelected = _selectedIds.contains(
                                      todo.id,
                                    );

                                    return Dismissible(
                                      key: Key(
                                        'dismissible_shopping_${todo.id}',
                                      ),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(
                                          right: 16,
                                        ),
                                        color: Colors.red,
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                        ),
                                      ),
                                      confirmDismiss: (_) async {
                                        final confirmed =
                                            await _showDeleteConfirmDialog(
                                              context,
                                              todo.title,
                                            );
                                        if (confirmed == true) {
                                          setState(() {
                                            _dismissedShoppingIds.add(todo.id);
                                          });
                                          return true;
                                        }
                                        return false;
                                      },
                                      onDismissed: (_) async {
                                        final repo = ref.read(
                                          budgetRepositoryProvider,
                                        );
                                        await repo.deleteShoppingTodo(todo.id);
                                        ref.invalidate(
                                          unpurchasedShoppingTodosProvider(
                                            cycle.id,
                                          ),
                                        );
                                      },
                                      child: InkWell(
                                        onLongPress: () {
                                          setState(() {
                                            _isSelecting = true;
                                            _selectedIds.add(todo.id);
                                          });
                                        },
                                        onTap: () {
                                          if (_isSelecting) {
                                            setState(() {
                                              if (_selectedIds.contains(
                                                todo.id,
                                              )) {
                                                _selectedIds.remove(todo.id);
                                                if (_selectedIds.isEmpty) {
                                                  _isSelecting = false;
                                                }
                                              } else {
                                                _selectedIds.add(todo.id);
                                              }
                                            });
                                          } else {
                                            _showEditShoppingTodoDialog(
                                              context,
                                              ref,
                                              cycle.id,
                                              todo,
                                            );
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                            horizontal: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.primary.withValues(
                                                    alpha: 0.1,
                                                  )
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              if (_isSelecting)
                                                Checkbox(
                                                  value: isSelected,
                                                  activeColor:
                                                      AppColors.primary,
                                                  onChanged: (val) {
                                                    setState(() {
                                                      if (val == true) {
                                                        _selectedIds.add(
                                                          todo.id,
                                                        );
                                                      } else {
                                                        _selectedIds.remove(
                                                          todo.id,
                                                        );
                                                        if (_selectedIds
                                                            .isEmpty) {
                                                          _isSelecting = false;
                                                        }
                                                      }
                                                    });
                                                  },
                                                ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      todo.title,
                                                      style: AppTextStyles
                                                          .bodyLarge,
                                                    ),
                                                    Text(
                                                      dateTimeFormat.format(
                                                        todo.createdAt
                                                            .toLocal(),
                                                      ),
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color:
                                                            AppColors.textHint,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              _buildPriorityBadge(
                                                todo.priority,
                                              ),
                                              if (!_isSelecting)
                                                Checkbox(
                                                  value: false,
                                                  activeColor:
                                                      AppColors.primary,
                                                  onChanged: (val) async {
                                                    if (val == true) {
                                                      final repo = ref.read(
                                                        budgetRepositoryProvider,
                                                      );
                                                      await repo
                                                          .markShoppingTodoAsPurchased(
                                                            todo.id,
                                                          );
                                                      ref.invalidate(
                                                        unpurchasedShoppingTodosProvider(
                                                          cycle.id,
                                                        ),
                                                      );
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(
                                                          context,
                                                        ).showSnackBar(
                                                          const SnackBar(
                                                            content: Text(
                                                              'Đã đánh dấu hoàn thành',
                                                            ),
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  },
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                if (sortedTodos.length > 5)
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _isShoppingExpanded =
                                          !_isShoppingExpanded,
                                    ),
                                    child: Text(
                                      _isShoppingExpanded
                                          ? 'Thu gọn'
                                          : 'Xem thêm (${sortedTodos.length - 5})',
                                    ),
                                  ),
                              ],
                            );
                          },
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Danh sách việc cần làm',
                              style: AppTextStyles.titleMedium,
                            ),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: () => _showCompletedTasksSheet(
                                    context,
                                    ref,
                                    cycle.id,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.primary,
                                    side: const BorderSide(
                                      color: AppColors.primary,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Đã làm',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _showAddTaskTodoDialog(
                                    context,
                                    ref,
                                    cycle.id,
                                  ),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text(
                                    'Thêm',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        tasksAsync.when(
                          data: (tasks) {
                            if (tasks.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(24.0),
                                child: Center(
                                  child: Text(
                                    'Chưa có việc cần làm nào.',
                                    style: AppTextStyles.bodyMedium,
                                  ),
                                ),
                              );
                            }
                            final filteredTasks = tasks
                                .where((t) => !_dismissedTaskIds.contains(t.id))
                                .toList();
                            final sortedTasks =
                                List<TaskTodo>.from(filteredTasks)
                                  ..sort((a, b) {
                                    final pWeight = {
                                      'high': 0,
                                      'medium': 1,
                                      'low': 2,
                                    };
                                    final wA = pWeight[a.priority] ?? 1;
                                    final wB = pWeight[b.priority] ?? 1;
                                    if (wA != wB) return wA.compareTo(wB);
                                    return b.createdAt.compareTo(a.createdAt);
                                  });

                            final visibleTasks = _isTaskExpanded
                                ? sortedTasks
                                : sortedTasks.take(5).toList();
                            return Column(
                              children: [
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: visibleTasks.length,
                                  separatorBuilder: (_, _) => const Divider(
                                    height: 1,
                                    color: AppColors.divider,
                                  ),
                                  itemBuilder: (context, index) {
                                    final task = visibleTasks[index];
                                    final isSelected = _selectedIds.contains(
                                      task.id,
                                    );

                                    return Dismissible(
                                      key: Key('dismissible_task_${task.id}'),
                                      direction: DismissDirection.endToStart,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.only(
                                          right: 16,
                                        ),
                                        color: Colors.red,
                                        child: const Icon(
                                          Icons.delete,
                                          color: Colors.white,
                                        ),
                                      ),
                                      confirmDismiss: (_) async {
                                        final confirmed =
                                            await _showDeleteConfirmDialog(
                                              context,
                                              task.title,
                                            );
                                        if (confirmed == true) {
                                          setState(() {
                                            _dismissedTaskIds.add(task.id);
                                          });
                                          return true;
                                        }
                                        return false;
                                      },
                                      onDismissed: (_) async {
                                        final repo = ref.read(
                                          budgetRepositoryProvider,
                                        );
                                        await repo.deleteTaskTodo(task.id);
                                        ref.invalidate(
                                          uncompletedTaskTodosProvider(
                                            cycle.id,
                                          ),
                                        );
                                      },
                                      child: InkWell(
                                        onLongPress: () {
                                          setState(() {
                                            _isSelecting = true;
                                            _selectedIds.add(task.id);
                                          });
                                        },
                                        onTap: () {
                                          if (_isSelecting) {
                                            setState(() {
                                              if (_selectedIds.contains(
                                                task.id,
                                              )) {
                                                _selectedIds.remove(task.id);
                                                if (_selectedIds.isEmpty) {
                                                  _isSelecting = false;
                                                }
                                              } else {
                                                _selectedIds.add(task.id);
                                              }
                                            });
                                          } else {
                                            _showEditTaskDialog(
                                              context,
                                              ref,
                                              cycle.id,
                                              task,
                                            );
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                            horizontal: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isSelected
                                                ? AppColors.primary.withValues(
                                                    alpha: 0.1,
                                                  )
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              if (_isSelecting)
                                                Checkbox(
                                                  value: isSelected,
                                                  activeColor:
                                                      AppColors.primary,
                                                  onChanged: (val) {
                                                    setState(() {
                                                      if (val == true) {
                                                        _selectedIds.add(
                                                          task.id,
                                                        );
                                                      } else {
                                                        _selectedIds.remove(
                                                          task.id,
                                                        );
                                                        if (_selectedIds
                                                            .isEmpty) {
                                                          _isSelecting = false;
                                                        }
                                                      }
                                                    });
                                                  },
                                                ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      task.title,
                                                      style: AppTextStyles
                                                          .bodyLarge,
                                                    ),
                                                    Text(
                                                      dateTimeFormat.format(
                                                        task.createdAt
                                                            .toLocal(),
                                                      ),
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color:
                                                            AppColors.textHint,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              _buildPriorityBadge(
                                                task.priority,
                                              ),
                                              if (!_isSelecting)
                                                Checkbox(
                                                  value: false,
                                                  activeColor:
                                                      AppColors.primary,
                                                  onChanged: (val) async {
                                                    if (val == true) {
                                                      final repo = ref.read(
                                                        budgetRepositoryProvider,
                                                      );
                                                      await repo
                                                          .markTaskTodoAsCompleted(
                                                            task.id,
                                                          );
                                                      ref.invalidate(
                                                        uncompletedTaskTodosProvider(
                                                          cycle.id,
                                                        ),
                                                      );
                                                      if (context.mounted) {
                                                        ScaffoldMessenger.of(
                                                          context,
                                                        ).showSnackBar(
                                                          const SnackBar(
                                                            content: Text(
                                                              'Đã đánh dấu hoàn thành',
                                                            ),
                                                          ),
                                                        );
                                                      }
                                                    }
                                                  },
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                if (sortedTasks.length > 5)
                                  TextButton(
                                    onPressed: () => setState(
                                      () => _isTaskExpanded = !_isTaskExpanded,
                                    ),
                                    child: Text(
                                      _isTaskExpanded
                                          ? 'Thu gọn'
                                          : 'Xem thêm (${sortedTasks.length - 5})',
                                    ),
                                  ),
                              ],
                            );
                          },
                          loading: () => const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                          error: (_, _) => const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // BOTTOM FRAME: Các khoản tiền khác
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Các khoản tiền khác',
                      style: AppTextStyles.titleLarge,
                    ),
                    ElevatedButton.icon(
                      onPressed: () =>
                          _showAddOtherMoneyDialog(context, ref, cycle.id),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Thêm'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                otherMoneyAsync.when(
                  data: (entries) {
                    final incomes = entries
                        .where(
                          (e) =>
                              e.type == 'income' &&
                              !_dismissedOtherMoneyIds.contains(e.id),
                        )
                        .toList();
                    final expenses = entries
                        .where(
                          (e) =>
                              e.type == 'expense' &&
                              !_dismissedOtherMoneyIds.contains(e.id),
                        )
                        .toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tiền vào',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (incomes.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Chưa có khoản tiền vào.',
                              style: AppTextStyles.bodyMedium,
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: incomes.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                  thickness: 0.5,
                                  color: Color(0xFFEEEEEE),
                                ),
                                itemBuilder: (context, index) =>
                                    _buildOtherMoneyItem(
                                      context,
                                      ref,
                                      cycle.id,
                                      incomes[index],
                                      true,
                                      dateTimeFormat,
                                      currencyFormat,
                                    ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        const Text(
                          'Tiền ra',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (expenses.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              'Chưa có khoản tiền ra.',
                              style: AppTextStyles.bodyMedium,
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: expenses.length,
                                separatorBuilder: (_, _) => const Divider(
                                  height: 1,
                                  thickness: 0.5,
                                  color: Color(0xFFEEEEEE),
                                ),
                                itemBuilder: (context, index) =>
                                    _buildOtherMoneyItem(
                                      context,
                                      ref,
                                      cycle.id,
                                      expenses[index],
                                      false,
                                      dateTimeFormat,
                                      currencyFormat,
                                    ),
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (err, _) => Center(child: Text('Lỗi: $err')),
      ),
    );
  }

  Widget _buildOtherMoneyItem(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
    dynamic item,
    bool isIncome,
    DateFormat dateTimeFormat,
    NumberFormat currencyFormat,
  ) {
    return Dismissible(
      key: Key(
        'dismissible_other_${isIncome ? 'income' : 'expense'}_${item.id}',
      ),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final confirmed = await _showDeleteConfirmDialog(
          context,
          item.category,
        );
        if (confirmed == true) {
          setState(() {
            _dismissedOtherMoneyIds.add(item.id);
          });
          return true;
        }
        return false;
      },
      onDismissed: (_) async {
        final repo = ref.read(budgetRepositoryProvider);
        await repo.deleteOtherMoneyEntry(item.id);
        ref.invalidate(otherMoneyEntriesProvider(cycleId));
      },
      child: InkWell(
        onTap: () => _showEditOtherMoneyDialog(context, ref, cycleId, item),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.category,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (item.note != null && item.note!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.note!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      dateTimeFormat.format(item.createdAt.toLocal()),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${isIncome ? '+' : '-'}${currencyFormat.format(item.amount)} đ',
                style: TextStyle(
                  color: isIncome ? AppColors.positive : AppColors.negative,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String priority) {
    Color color;
    String label;
    switch (priority) {
      case 'high':
        color = Colors.red;
        label = 'Cao';
        break;
      case 'low':
        color = Colors.green;
        label = 'Thấp';
        break;
      default:
        color = Colors.orange;
        label = 'Trung bình';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  void _showAddShoppingTodoDialog(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
  ) {
    final titleController = TextEditingController();
    String priority = 'medium';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Thêm đồ cần mua'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Tên món đồ'),
              ),
              const SizedBox(height: 16),
              const Text('Mức độ ưu tiên:', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Cao'),
                        selected: priority == 'high',
                        selectedColor: Colors.red,
                        backgroundColor: Colors.red.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'high' ? Colors.white : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'high'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Trung bình'),
                        selected: priority == 'medium',
                        selectedColor: Colors.orange,
                        backgroundColor: Colors.orange.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'medium'
                              ? Colors.white
                              : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'medium'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Thấp'),
                        selected: priority == 'low',
                        selectedColor: Colors.green,
                        backgroundColor: Colors.green.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'low'
                              ? Colors.white
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'low'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                final repo = ref.read(budgetRepositoryProvider);
                await repo.addShoppingTodo(cycleId, title, priority);
                ref.invalidate(unpurchasedShoppingTodosProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditShoppingTodoDialog(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
    dynamic todo,
  ) {
    final titleController = TextEditingController(text: todo.title);
    String priority = todo.priority;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Chỉnh sửa đồ cần mua'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Tên món đồ'),
              ),
              const SizedBox(height: 16),
              const Text('Mức độ ưu tiên:', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Cao'),
                        selected: priority == 'high',
                        selectedColor: Colors.red,
                        backgroundColor: Colors.red.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'high' ? Colors.white : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'high'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Trung bình'),
                        selected: priority == 'medium',
                        selectedColor: Colors.orange,
                        backgroundColor: Colors.orange.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'medium'
                              ? Colors.white
                              : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'medium'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Thấp'),
                        selected: priority == 'low',
                        selectedColor: Colors.green,
                        backgroundColor: Colors.green.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'low'
                              ? Colors.white
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'low'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final repo = ref.read(budgetRepositoryProvider);
                await repo.deleteShoppingTodo(todo.id);
                ref.invalidate(unpurchasedShoppingTodosProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text(
                'Xóa',
                style: TextStyle(color: AppColors.negative),
              ),
            ),
            TextButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                final repo = ref.read(budgetRepositoryProvider);
                await repo.updateShoppingTodo(
                  id: todo.id,
                  title: title,
                  priority: priority,
                );
                ref.invalidate(unpurchasedShoppingTodosProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTaskTodoDialog(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
  ) {
    final titleController = TextEditingController();
    String priority = 'medium';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Thêm việc cần làm'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Tên công việc'),
              ),
              const SizedBox(height: 16),
              const Text('Mức độ ưu tiên:', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Cao'),
                        selected: priority == 'high',
                        selectedColor: Colors.red,
                        backgroundColor: Colors.red.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'high' ? Colors.white : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'high'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Trung bình'),
                        selected: priority == 'medium',
                        selectedColor: Colors.orange,
                        backgroundColor: Colors.orange.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'medium'
                              ? Colors.white
                              : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'medium'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Thấp'),
                        selected: priority == 'low',
                        selectedColor: Colors.green,
                        backgroundColor: Colors.green.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'low'
                              ? Colors.white
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'low'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                final repo = ref.read(budgetRepositoryProvider);
                await repo.addTaskTodo(cycleId, title, priority);
                ref.invalidate(uncompletedTaskTodosProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditTaskDialog(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
    dynamic task,
  ) {
    final titleController = TextEditingController(text: task.title);
    String priority = task.priority;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Chỉnh sửa việc cần làm'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Tên công việc'),
              ),
              const SizedBox(height: 16),
              const Text('Mức độ ưu tiên:', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Cao'),
                        selected: priority == 'high',
                        selectedColor: Colors.red,
                        backgroundColor: Colors.red.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'high' ? Colors.white : Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'high'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Trung bình'),
                        selected: priority == 'medium',
                        selectedColor: Colors.orange,
                        backgroundColor: Colors.orange.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'medium'
                              ? Colors.white
                              : Colors.orange,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'medium'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: ChoiceChip(
                        label: const Text('Thấp'),
                        selected: priority == 'low',
                        selectedColor: Colors.green,
                        backgroundColor: Colors.green.withValues(alpha: 0.15),
                        labelStyle: TextStyle(
                          color: priority == 'low'
                              ? Colors.white
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        onSelected: (_) =>
                            setStateModal(() => priority = 'low'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final repo = ref.read(budgetRepositoryProvider);
                await repo.deleteTaskTodo(task.id);
                ref.invalidate(uncompletedTaskTodosProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text(
                'Xóa',
                style: TextStyle(color: AppColors.negative),
              ),
            ),
            TextButton(
              onPressed: () async {
                final title = titleController.text.trim();
                if (title.isEmpty) return;
                final repo = ref.read(budgetRepositoryProvider);
                await repo.updateTaskTodo(
                  id: task.id,
                  title: title,
                  priority: priority,
                );
                ref.invalidate(uncompletedTaskTodosProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddOtherMoneyDialog(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
  ) {
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    String type = 'income';
    List<String> categories = ['Lương', 'Phụ cấp'];
    String category = 'Lương';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Thêm khoản tiền khác'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  items: const [
                    DropdownMenuItem(value: 'income', child: Text('Tiền vào')),
                    DropdownMenuItem(value: 'expense', child: Text('Tiền ra')),
                  ],
                  onChanged: (val) {
                    setStateModal(() {
                      type = val ?? 'income';
                      categories = type == 'income'
                          ? ['Lương', 'Phụ cấp']
                          : ['Tiết kiệm', 'Phát sinh'];
                      category = categories.first;
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: categories.contains(category)
                      ? category
                      : categories.first,
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) =>
                      setStateModal(() => category = val ?? categories.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  decoration: const InputDecoration(labelText: 'Số tiền (đ)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (tùy chọn)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Hủy'),
            ),
            TextButton(
              onPressed: () async {
                final amount = CurrencyInputFormatter.parse(
                  amountController.text,
                );
                if (amount <= 0) return;
                final repo = ref.read(budgetRepositoryProvider);
                await repo.addOtherMoneyEntry(
                  cycleId: cycleId,
                  type: type,
                  category: category,
                  amount: amount,
                  note: noteController.text.trim().isEmpty
                      ? null
                      : noteController.text.trim(),
                );
                ref.invalidate(otherMoneyEntriesProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditOtherMoneyDialog(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
    dynamic item,
  ) {
    final amountController = TextEditingController(
      text: item.amount.toString(),
    );
    final noteController = TextEditingController(text: item.note ?? '');
    String type = item.type;
    List<String> categories = type == 'income'
        ? ['Lương', 'Phụ cấp']
        : ['Tiết kiệm', 'Phát sinh'];
    String category = categories.contains(item.category)
        ? item.category
        : categories.first;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: const Text('Chỉnh sửa khoản tiền'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  items: const [
                    DropdownMenuItem(value: 'income', child: Text('Tiền vào')),
                    DropdownMenuItem(value: 'expense', child: Text('Tiền ra')),
                  ],
                  onChanged: (val) {
                    setStateModal(() {
                      type = val ?? 'income';
                      categories = type == 'income'
                          ? ['Lương', 'Phụ cấp']
                          : ['Tiết kiệm', 'Phát sinh'];
                      category = categories.first;
                    });
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: categories.contains(category)
                      ? category
                      : categories.first,
                  items: categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) =>
                      setStateModal(() => category = val ?? categories.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyInputFormatter()],
                  decoration: const InputDecoration(labelText: 'Số tiền (đ)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú (tùy chọn)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final repo = ref.read(budgetRepositoryProvider);
                await repo.deleteOtherMoneyEntry(item.id);
                ref.invalidate(otherMoneyEntriesProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text(
                'Xóa',
                style: TextStyle(color: AppColors.negative),
              ),
            ),
            TextButton(
              onPressed: () async {
                final amount = CurrencyInputFormatter.parse(
                  amountController.text,
                );
                if (amount <= 0) return;
                final repo = ref.read(budgetRepositoryProvider);
                await repo.editOtherMoneyEntry(
                  id: item.id,
                  type: type,
                  category: category,
                  amount: amount,
                  note: noteController.text.trim().isEmpty
                      ? null
                      : noteController.text.trim(),
                );
                ref.invalidate(otherMoneyEntriesProvider(cycleId));
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showPurchasedSheet(BuildContext context, WidgetRef ref, int cycleId) {
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final purchasedAsync = ref.watch(
            purchasedShoppingTodosProvider(cycleId),
          );
          return Container(
            padding: const EdgeInsets.all(16),
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Danh sách đã mua',
                      style: AppTextStyles.titleLarge,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: purchasedAsync.when(
                    data: (items) {
                      if (items.isEmpty) {
                        return const Center(child: Text('Chưa có đồ đã mua.'));
                      }
                      return ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            title: Text(
                              item.title,
                              style: AppTextStyles.bodyLarge,
                            ),
                            subtitle: item.purchasedAt != null
                                ? Text(
                                    dateFormat.format(
                                      item.purchasedAt!.toLocal(),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textHint,
                                    ),
                                  )
                                : null,
                            trailing: const Icon(
                              Icons.check_circle,
                              color: AppColors.positive,
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showCompletedTasksSheet(
    BuildContext context,
    WidgetRef ref,
    int cycleId,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final completedAsync = ref.watch(completedTaskTodosProvider(cycleId));
          return Container(
            padding: const EdgeInsets.all(16),
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Công việc đã hoàn thành',
                      style: AppTextStyles.titleLarge,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: completedAsync.when(
                    data: (items) {
                      if (items.isEmpty) {
                        return const Center(
                          child: Text('Chưa có việc hoàn thành.'),
                        );
                      }
                      return ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          return ListTile(
                            title: Text(
                              item.title,
                              style: AppTextStyles.bodyLarge,
                            ),
                            subtitle: item.completedAt != null
                                ? Text(
                                    dateFormat.format(
                                      item.completedAt!.toLocal(),
                                    ),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textHint,
                                    ),
                                  )
                                : null,
                            trailing: const Icon(
                              Icons.check_circle,
                              color: AppColors.positive,
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
