class Event {
  final int id;
  final String name;
  final String categoryKey;
  final DateTime startDate;
  final DateTime? endDate;
  final String budgetType; // 'fixed' or 'non_fixed'
  final int totalBudget;
  final bool hasMultipleParticipants;
  final bool isSplitEqually;
  final String status; // 'ongoing' or 'ended'
  final DateTime createdAt;
  final DateTime updatedAt;

  Event({
    required this.id,
    required this.name,
    required this.categoryKey,
    required this.startDate,
    this.endDate,
    required this.budgetType,
    required this.totalBudget,
    required this.hasMultipleParticipants,
    required this.isSplitEqually,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isFixedBudget => budgetType == 'fixed';
  bool get isEnded => status == 'ended';

  factory Event.fromRow(Map<String, dynamic> row) {
    final endDateMs = row['end_date'] as int?;
    return Event(
      id: row['id'] as int,
      name: row['name'] as String,
      categoryKey: row['category_key'] as String,
      startDate: DateTime.fromMillisecondsSinceEpoch(row['start_date'] as int),
      endDate: endDateMs != null
          ? DateTime.fromMillisecondsSinceEpoch(endDateMs)
          : null,
      budgetType: row['budget_type'] as String,
      totalBudget: row['total_budget'] as int,
      hasMultipleParticipants: (row['has_multiple_participants'] as int) == 1,
      isSplitEqually: (row['is_split_equally'] as int) == 1,
      status: row['status'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
    );
  }
}
