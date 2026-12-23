class EventParticipant {
  final int id;
  final int eventId;
  final String name;
  final int personalBudget;
  final DateTime createdAt;

  EventParticipant({
    required this.id,
    required this.eventId,
    required this.name,
    required this.personalBudget,
    required this.createdAt,
  });

  factory EventParticipant.fromRow(Map<String, dynamic> row) {
    return EventParticipant(
      id: row['id'] as int,
      eventId: row['event_id'] as int,
      name: row['name'] as String,
      personalBudget: row['personal_budget'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }

  static const List<String> animalEmojis = [
    '🐱',
    '🐹',
    '🐻',
    '🐰',
    '🐼',
    '🐨',
    '🐯',
    '🦁',
    '🐵',
    '🐧',
    '🐣',
    '🐳',
    '🐬',
  ];

  String get emojiAvatar {
    if (animalEmojis.isEmpty) return '🐱';
    return animalEmojis[id.abs() % animalEmojis.length];
  }
}
