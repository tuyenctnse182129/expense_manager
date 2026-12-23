import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../../app/theme/app_colors.dart';
import '../../../../../app/theme/app_text_styles.dart';
import '../../../../../data/repositories/event_repository.dart';
import '../../controllers/event_controller.dart';
import '../../../domain/models/event.dart';
import '../../../domain/models/event_todo.dart';

class EventTodosTab extends ConsumerStatefulWidget {
  final Event event;

  const EventTodosTab({super.key, required this.event});

  @override
  ConsumerState<EventTodosTab> createState() => _EventTodosTabState();
}

class _EventTodosTabState extends ConsumerState<EventTodosTab> {
  String _currentType = 'shopping'; // 'shopping' or 'task'
  bool _isExpanded = false;
  final Set<int> _dismissedIds = {};

  int _priorityWeight(String p) {
    switch (p) {
      case 'high':
        return 3;
      case 'medium':
        return 2;
      case 'low':
        return 1;
      default:
        return 2;
    }
  }

  void _showAddEditDialog({EventTodo? todo}) {
    final titleController = TextEditingController(text: todo?.title ?? '');
    String priority = todo?.priority ?? 'medium';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateModal) => AlertDialog(
          title: Text(
            todo == null
                ? (_currentType == 'shopping'
                      ? 'Thêm đồ cần mua'
                      : 'Thêm việc cần làm')
                : 'Chỉnh sửa',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: titleController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: _currentType == 'shopping'
                      ? 'Tên đồ cần mua'
                      : 'Tên việc cần làm',
                  hintText: _currentType == 'shopping'
                      ? 'Ví dụ: Kem chống nắng, Lều bạt...'
                      : 'Ví dụ: Đặt xe khách, Thuê loa kéo...',
                ),
              ),
              const SizedBox(height: 16),
              const Text('Mức độ ưu tiên:', style: AppTextStyles.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: _buildPriorityChip(
                        'high',
                        'Cao',
                        Colors.red,
                        priority,
                        (val) => setStateModal(() => priority = val),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: _buildPriorityChip(
                        'medium',
                        'Trung bình',
                        Colors.orange,
                        priority,
                        (val) => setStateModal(() => priority = val),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Center(
                      child: _buildPriorityChip(
                        'low',
                        'Thấp',
                        Colors.green,
                        priority,
                        (val) => setStateModal(() => priority = val),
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
                final text = titleController.text.trim();
                if (text.isEmpty) return;

                final repo = ref.read(eventRepositoryProvider);
                if (todo == null) {
                  await repo.addEventTodo(
                    eventId: widget.event.id,
                    title: text,
                    type: _currentType,
                    priority: priority,
                  );
                } else {
                  await repo.updateEventTodo(
                    todoId: todo.id,
                    title: text,
                    priority: priority,
                  );
                }

                ref.invalidate(
                  eventTodosProvider(
                    EventTodoFamilyKey(widget.event.id, _currentType),
                  ),
                );

                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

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

  void _showCompletedSheet(BuildContext context, bool isShopping) {
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');
    final key = EventTodoFamilyKey(widget.event.id, _currentType);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final todosAsync = ref.watch(eventTodosProvider(key));
          return Container(
            padding: const EdgeInsets.all(16),
            height: MediaQuery.of(context).size.height * 0.6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isShopping
                          ? 'Danh sách đồ đã mua'
                          : 'Công việc đã hoàn thành',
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
                  child: todosAsync.when(
                    data: (todos) {
                      final completed = todos
                          .where((t) => t.isCompleted)
                          .toList();
                      if (completed.isEmpty) {
                        return Center(
                          child: Text(
                            isShopping
                                ? 'Chưa có đồ đã mua.'
                                : 'Chưa có việc hoàn thành.',
                          ),
                        );
                      }
                      return ListView.builder(
                        itemCount: completed.length,
                        itemBuilder: (context, index) {
                          final item = completed[index];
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

  Widget _buildPriorityChip(
    String key,
    String label,
    Color color,
    String selectedKey,
    ValueChanged<String> onSelect,
  ) {
    final isSelected = key == selectedKey;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: isSelected ? Colors.white : color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      selected: isSelected,
      selectedColor: color,
      backgroundColor: color.withValues(alpha: 0.15),
      onSelected: (_) => onSelect(key),
    );
  }

  @override
  Widget build(BuildContext context) {
    final key = EventTodoFamilyKey(widget.event.id, _currentType);
    final todosAsync = ref.watch(eventTodosProvider(key));

    final isShopping = _currentType == 'shopping';

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Type Switcher Tabs (Đồ cần mua vs Việc cần làm)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _currentType = 'shopping';
                          _isExpanded = false;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isShopping
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '🛍️ Đồ cần mua',
                          style: TextStyle(
                            color: isShopping
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _currentType = 'task';
                          _isExpanded = false;
                        });
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !isShopping
                              ? AppColors.primary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '📝 Việc cần làm',
                          style: TextStyle(
                            color: !isShopping
                                ? Colors.white
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Header with "Đã mua" / "Đã làm" button
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isShopping
                      ? 'Danh sách đồ cần mua'
                      : 'Danh sách việc cần làm',
                  style: AppTextStyles.titleMedium,
                ),
                OutlinedButton(
                  onPressed: () => _showCompletedSheet(context, isShopping),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isShopping ? 'Đã mua' : 'Đã làm',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            todosAsync.when(
              data: (todos) {
                final pendingTodos = todos
                    .where(
                      (t) => !t.isCompleted && !_dismissedIds.contains(t.id),
                    )
                    .toList();

                pendingTodos.sort((a, b) {
                  final pA = _priorityWeight(a.priority);
                  final pB = _priorityWeight(b.priority);
                  if (pA != pB) return pB.compareTo(pA);
                  return b.createdAt.compareTo(a.createdAt);
                });

                final visibleTodos = _isExpanded
                    ? pendingTodos
                    : pendingTodos.take(7).toList();

                if (todos.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            isShopping
                                ? Icons.shopping_bag_outlined
                                : Icons.checklist_outlined,
                            size: 64,
                            color: AppColors.primary.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            isShopping
                                ? 'Chưa có món đồ nào cần mua'
                                : 'Chưa có công việc nào cần làm',
                            style: AppTextStyles.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            isShopping
                                ? 'Tạo danh sách vật dụng, thức ăn, quà tặng cần mua cho sự kiện.'
                                : 'Ghi chú các công việc cần chuẩn bị trước và trong sự kiện.',
                            style: AppTextStyles.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (pendingTodos.isNotEmpty) ...[
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: visibleTodos.length,
                        itemBuilder: (context, index) {
                          final todo = visibleTodos[index];
                          return _buildTodoCard(todo);
                        },
                      ),
                      if (pendingTodos.length > 7) ...[
                        const SizedBox(height: 8),
                        Center(
                          child: TextButton(
                            onPressed: () {
                              setState(() {
                                _isExpanded = !_isExpanded;
                              });
                            },
                            child: Text(
                              _isExpanded
                                  ? 'Thu gọn'
                                  : 'Xem thêm (${pendingTodos.length - 7})',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                    if (pendingTodos.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Center(
                          child: Text(
                            isShopping
                                ? 'Đã sắm đủ tất cả đồ cần mua! 🎉'
                                : 'Đã hoàn thành tất cả công việc! 🎉',
                            style: AppTextStyles.bodyLarge.copyWith(
                              color: AppColors.positive,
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
              error: (err, _) => Center(child: Text('Lỗi: $err')),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: widget.event.isEnded
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showAddEditDialog(),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text(isShopping ? 'Thêm đồ sắm' : 'Thêm công việc'),
            ),
    );
  }

  Widget _buildTodoCard(EventTodo todo) {
    final isEnded = widget.event.isEnded;
    final dateTimeFormat = DateFormat('dd/MM/yyyy • HH:mm');

    Color priorityColor;
    String priorityText;
    switch (todo.priority) {
      case 'high':
        priorityColor = Colors.red;
        priorityText = 'Cao';
        break;
      case 'low':
        priorityColor = Colors.green;
        priorityText = 'Thấp';
        break;
      default:
        priorityColor = Colors.orange;
        priorityText = 'Trung bình';
        break;
    }

    return Dismissible(
      key: Key('dismissible_todo_${todo.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final confirmed = await _showDeleteConfirmDialog(context, todo.title);
        if (confirmed == true) {
          setState(() {
            _dismissedIds.add(todo.id);
          });
          return true;
        }
        return false;
      },
      onDismissed: (_) async {
        final repo = ref.read(eventRepositoryProvider);
        await repo.deleteEventTodo(todo.id);
        ref.invalidate(
          eventTodosProvider(EventTodoFamilyKey(widget.event.id, _currentType)),
        );
      },
      child: Card(
        elevation: 0,
        color: Colors.white,
        margin: const EdgeInsets.only(bottom: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: isEnded ? null : () => _showAddEditDialog(todo: todo),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        todo.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          decoration: todo.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: todo.isCompleted
                              ? AppColors.textHint
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateTimeFormat.format(todo.createdAt.toLocal()),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    priorityText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: priorityColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: isEnded
                      ? null
                      : () async {
                          final repo = ref.read(eventRepositoryProvider);
                          await repo.toggleEventTodoStatus(
                            todo.id,
                            !todo.isCompleted,
                          );
                          ref.invalidate(
                            eventTodosProvider(
                              EventTodoFamilyKey(widget.event.id, _currentType),
                            ),
                          );
                          if (!todo.isCompleted && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Đã đánh dấu hoàn thành'),
                              ),
                            );
                          }
                        },
                  child: Icon(
                    todo.isCompleted
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                    color: todo.isCompleted
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
