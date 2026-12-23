class BookCategoryItem {
  final int id;
  final String name;
  final bool isDefault;
  final bool isHidden;
  final DateTime createdAt;

  BookCategoryItem({
    required this.id,
    required this.name,
    this.isDefault = false,
    this.isHidden = false,
    required this.createdAt,
  });

  factory BookCategoryItem.fromRow(Map<String, dynamic> row) {
    return BookCategoryItem(
      id: row['id'] as int,
      name: row['name'] as String,
      isDefault: (row['is_default'] as int? ?? 0) == 1,
      isHidden: (row['is_hidden'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'is_default': isDefault ? 1 : 0,
      'is_hidden': isHidden ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }
}
