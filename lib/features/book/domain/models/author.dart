class Author {
  final int id;
  final String name;
  final DateTime createdAt;

  Author({required this.id, required this.name, required this.createdAt});

  factory Author.fromRow(Map<String, dynamic> row) {
    return Author(
      id: row['id'] as int,
      name: row['name'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
}
