class EventTodo {
  final int id;
  final int eventId;
  final String title;
  final String type; // 'shopping', 'task'
  final bool isCompleted;
  final String priority; // 'high', 'medium', 'low'
  final DateTime? completedAt;
  final DateTime createdAt;

  EventTodo({
    required this.id,
    required this.eventId,
    required this.title,
    required this.type,
    required this.isCompleted,
    required this.priority,
    this.completedAt,
    required this.createdAt,
  });

  factory EventTodo.fromRow(Map<String, dynamic> row) {
    return EventTodo(
      id: row['id'] as int,
      eventId: row['event_id'] as int,
      title: row['title'] as String,
      type: row['type'] as String,
      isCompleted: (row['is_completed'] as int) == 1,
      priority: (row['priority'] as String?) ?? 'medium',
      completedAt: row['completed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['completed_at'] as int)
          : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }
}
