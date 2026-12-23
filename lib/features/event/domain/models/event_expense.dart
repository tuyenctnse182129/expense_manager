class EventExpense {
  final int id;
  final int eventId;
  final String title;
  final String categoryKey;
  final int amount;
  final DateTime date;
  final String expenseType; // 'general', 'personal', 'group'
  final int? ownerParticipantId;
  final DateTime createdAt;
  final DateTime updatedAt;

  EventExpense({
    required this.id,
    required this.eventId,
    required this.title,
    required this.categoryKey,
    required this.amount,
    required this.date,
    required this.expenseType,
    this.ownerParticipantId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isGeneral => expenseType == 'general';
  bool get isPersonal => expenseType == 'personal';
  bool get isGroup => expenseType == 'group';

  factory EventExpense.fromRow(Map<String, dynamic> row) {
    return EventExpense(
      id: row['id'] as int,
      eventId: row['event_id'] as int,
      title: row['title'] as String,
      categoryKey: row['category_key'] as String,
      amount: row['amount'] as int,
      date: DateTime.fromMillisecondsSinceEpoch(row['date'] as int),
      expenseType: row['expense_type'] as String,
      ownerParticipantId: row['owner_participant_id'] as int?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }
}
