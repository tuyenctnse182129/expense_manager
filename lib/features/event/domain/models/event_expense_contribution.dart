class EventExpenseContribution {
  final int id;
  final int expenseId;
  final int participantId;
  final int costShare;
  final int paidAmount;
  final String status; // 'partial', 'full', 'over'
  final DateTime createdAt;
  final DateTime updatedAt;

  EventExpenseContribution({
    required this.id,
    required this.expenseId,
    required this.participantId,
    required this.costShare,
    required this.paidAmount,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory EventExpenseContribution.fromRow(Map<String, dynamic> row) {
    return EventExpenseContribution(
      id: row['id'] as int,
      expenseId: row['expense_id'] as int,
      participantId: row['participant_id'] as int,
      costShare: row['cost_share'] as int,
      paidAmount: row['paid_amount'] as int,
      status: row['status'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }
}
