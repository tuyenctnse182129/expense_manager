class BookSeries {
  final int id;
  final String name;

  const BookSeries({required this.id, required this.name});

  factory BookSeries.fromRow(Map<String, dynamic> row) =>
      BookSeries(id: row['id'] as int, name: row['name'] as String);
}
