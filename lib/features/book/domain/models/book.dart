import 'author.dart';
import 'book_category_item.dart';

class Book {
  final int id;
  final String title;
  final String? coverImagePath;
  final String? countryCode;
  final int? pageCount;
  final int? bookTypeId;
  final int? readingFormatId;
  final int? sourceId;
  final String status; // 'to_read', 'reading', 'completed'
  final DateTime? startDate;
  final DateTime? endDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Resolved relationship fields
  final List<Author> authors;
  final List<BookCategoryItem> genres;
  final BookCategoryItem? bookType;
  final BookCategoryItem? readingFormat;
  final BookCategoryItem? source;

  Book({
    required this.id,
    required this.title,
    this.coverImagePath,
    this.countryCode,
    this.pageCount,
    this.bookTypeId,
    this.readingFormatId,
    this.sourceId,
    required this.status,
    this.startDate,
    this.endDate,
    required this.createdAt,
    required this.updatedAt,
    this.authors = const [],
    this.genres = const [],
    this.bookType,
    this.readingFormat,
    this.source,
  });

  factory Book.fromRow(
    Map<String, dynamic> row, {
    List<Author> authors = const [],
    List<BookCategoryItem> genres = const [],
    BookCategoryItem? bookType,
    BookCategoryItem? readingFormat,
    BookCategoryItem? source,
  }) {
    return Book(
      id: row['id'] as int,
      title: row['title'] as String,
      coverImagePath: row['cover_image_path'] as String?,
      countryCode: row['country_code'] as String?,
      pageCount: row['page_count'] as int?,
      bookTypeId: row['book_type_id'] as int?,
      readingFormatId: row['reading_format_id'] as int?,
      sourceId: row['source_id'] as int?,
      status: row['status'] as String? ?? 'to_read',
      startDate: row['start_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['start_date'] as int)
          : null,
      endDate: row['end_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(row['end_date'] as int)
          : null,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row['updated_at'] as int),
      authors: authors,
      genres: genres,
      bookType: bookType,
      readingFormat: readingFormat,
      source: source,
    );
  }

  String get authorsText {
    if (authors.isEmpty) return 'Chưa có tác giả';
    return authors.map((a) => a.name).join(', ');
  }

  String get genresText {
    if (genres.isEmpty) return 'Chưa phân thể loại';
    return genres.map((g) => g.name).join(', ');
  }

  Book copyWith({
    int? id,
    String? title,
    String? coverImagePath,
    String? countryCode,
    int? pageCount,
    int? bookTypeId,
    int? readingFormatId,
    int? sourceId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<Author>? authors,
    List<BookCategoryItem>? genres,
    BookCategoryItem? bookType,
    BookCategoryItem? readingFormat,
    BookCategoryItem? source,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      coverImagePath: coverImagePath ?? this.coverImagePath,
      countryCode: countryCode ?? this.countryCode,
      pageCount: pageCount ?? this.pageCount,
      bookTypeId: bookTypeId ?? this.bookTypeId,
      readingFormatId: readingFormatId ?? this.readingFormatId,
      sourceId: sourceId ?? this.sourceId,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      authors: authors ?? this.authors,
      genres: genres ?? this.genres,
      bookType: bookType ?? this.bookType,
      readingFormat: readingFormat ?? this.readingFormat,
      source: source ?? this.source,
    );
  }
}
