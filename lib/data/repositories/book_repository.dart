import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../features/book/domain/models/author.dart';
import '../../features/book/domain/models/book.dart';
import '../../features/book/domain/models/book_category_item.dart';
import '../../features/book/domain/models/country_data.dart';

class BookRepository {
  final AppDatabase _db;

  BookRepository(this._db);

  // --- QUERY BOOKS ---

  Future<List<Book>> getBooksByStatus(String status) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM books WHERE status = ? ORDER BY updated_at DESC, id DESC',
          variables: [Variable.withString(status)],
        )
        .get();

    final books = <Book>[];
    for (final row in rows) {
      final book = await _populateBookRelationships(row.data);
      books.add(book);
    }
    return books;
  }

  Future<List<Book>> searchAndFilterBooks({
    required String status,
    String? searchQuery,
    int? genreId,
    int? bookTypeId,
    int? readingFormatId,
  }) async {
    String sql = '''
      SELECT DISTINCT b.* FROM books b
      LEFT JOIN book_authors ba ON b.id = ba.book_id
      LEFT JOIN authors a ON ba.author_id = a.id
      LEFT JOIN book_genres bg ON b.id = bg.book_id
      WHERE b.status = ?
    ''';

    final variables = <Variable>[Variable.withString(status)];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final term = '%${searchQuery.trim().toLowerCase()}%';
      sql += ' AND (LOWER(b.title) LIKE ? OR LOWER(a.name) LIKE ?)';
      variables.add(Variable.withString(term));
      variables.add(Variable.withString(term));
    }

    if (genreId != null) {
      sql += ' AND bg.genre_id = ?';
      variables.add(Variable.withInt(genreId));
    }

    if (bookTypeId != null) {
      sql += ' AND b.book_type_id = ?';
      variables.add(Variable.withInt(bookTypeId));
    }

    if (readingFormatId != null) {
      sql += ' AND b.reading_format_id = ?';
      variables.add(Variable.withInt(readingFormatId));
    }

    sql += ' ORDER BY b.updated_at DESC, b.id DESC';

    final rows = await _db.customSelect(sql, variables: variables).get();
    final books = <Book>[];
    for (final row in rows) {
      final book = await _populateBookRelationships(row.data);
      books.add(book);
    }
    return books;
  }

  Future<Book?> getBookById(int id) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM books WHERE id = ?',
          variables: [Variable.withInt(id)],
        )
        .get();

    if (rows.isEmpty) return null;
    return await _populateBookRelationships(rows.first.data);
  }

  Future<Book> _populateBookRelationships(Map<String, dynamic> row) async {
    final bookId = row['id'] as int;

    // Fetch Authors
    final authorRows = await _db
        .customSelect(
          '''
        SELECT a.* FROM authors a
        INNER JOIN book_authors ba ON a.id = ba.author_id
        WHERE ba.book_id = ?
        ORDER BY a.name ASC
      ''',
          variables: [Variable.withInt(bookId)],
        )
        .get();
    final authors = authorRows.map((r) => Author.fromRow(r.data)).toList();

    // Fetch Genres
    final genreRows = await _db
        .customSelect(
          '''
        SELECT g.* FROM genres g
        INNER JOIN book_genres bg ON g.id = bg.genre_id
        WHERE bg.book_id = ?
        ORDER BY g.name ASC
      ''',
          variables: [Variable.withInt(bookId)],
        )
        .get();
    final genres = genreRows
        .map((r) => BookCategoryItem.fromRow(r.data))
        .toList();

    // Fetch Book Type
    BookCategoryItem? bookType;
    if (row['book_type_id'] != null) {
      final typeRows = await _db
          .customSelect(
            'SELECT * FROM book_types WHERE id = ?',
            variables: [Variable.withInt(row['book_type_id'] as int)],
          )
          .get();
      if (typeRows.isNotEmpty) {
        bookType = BookCategoryItem.fromRow(typeRows.first.data);
      }
    }

    // Fetch Reading Format
    BookCategoryItem? readingFormat;
    if (row['reading_format_id'] != null) {
      final formatRows = await _db
          .customSelect(
            'SELECT * FROM reading_formats WHERE id = ?',
            variables: [Variable.withInt(row['reading_format_id'] as int)],
          )
          .get();
      if (formatRows.isNotEmpty) {
        readingFormat = BookCategoryItem.fromRow(formatRows.first.data);
      }
    }

    // Fetch Source
    BookCategoryItem? source;
    if (row['source_id'] != null) {
      final sourceRows = await _db
          .customSelect(
            'SELECT * FROM book_sources WHERE id = ?',
            variables: [Variable.withInt(row['source_id'] as int)],
          )
          .get();
      if (sourceRows.isNotEmpty) {
        source = BookCategoryItem.fromRow(sourceRows.first.data);
      }
    }

    return Book.fromRow(
      row,
      authors: authors,
      genres: genres,
      bookType: bookType,
      readingFormat: readingFormat,
      source: source,
    );
  }

  // --- SAVE PERMANENT COVER IMAGE ---

  Future<String?> saveCoverImagePermanently(String sourcePath) async {
    try {
      final file = File(sourcePath);
      if (!await file.exists()) return null;

      final appDir = await getApplicationDocumentsDirectory();
      final coversDir = Directory(p.join(appDir.path, 'book_covers'));
      if (!await coversDir.exists()) {
        await coversDir.create(recursive: true);
      }

      final fileName =
          'cover_${DateTime.now().millisecondsSinceEpoch}${p.extension(sourcePath)}';
      final permanentPath = p.join(coversDir.path, fileName);
      final savedFile = await file.copy(permanentPath);
      return savedFile.path;
    } catch (_) {
      return sourcePath;
    }
  }

  // --- AUTHORS MANAGEMENT ---

  Future<List<Author>> getAllAuthors() async {
    final rows = await _db
        .customSelect('SELECT * FROM authors ORDER BY name ASC')
        .get();
    return rows.map((r) => Author.fromRow(r.data)).toList();
  }

  Future<List<int>> getOrCreateAuthorIds(List<String> names) async {
    final ids = <int>[];
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final rawName in names) {
      final name = rawName.trim();
      if (name.isEmpty) continue;

      final existing = await _db
          .customSelect(
            'SELECT * FROM authors WHERE LOWER(name) = LOWER(?)',
            variables: [Variable.withString(name)],
          )
          .get();

      if (existing.isNotEmpty) {
        ids.add(existing.first.data['id'] as int);
      } else {
        final newId = await _db.customInsert(
          'INSERT INTO authors (name, created_at) VALUES (?, ?)',
          variables: [Variable.withString(name), Variable.withInt(now)],
        );
        ids.add(newId);
      }
    }
    return ids;
  }

  // --- CATEGORIES MANAGEMENT ---

  Future<List<BookCategoryItem>> getGenres() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM genres WHERE is_hidden = 0 ORDER BY is_default DESC, name ASC',
        )
        .get();
    return rows.map((r) => BookCategoryItem.fromRow(r.data)).toList();
  }

  Future<List<BookCategoryItem>> getBookTypes() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM book_types WHERE is_hidden = 0 ORDER BY is_default DESC, name ASC',
        )
        .get();
    return rows.map((r) => BookCategoryItem.fromRow(r.data)).toList();
  }

  Future<List<BookCategoryItem>> getReadingFormats() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM reading_formats WHERE is_hidden = 0 ORDER BY is_default DESC, name ASC',
        )
        .get();
    return rows.map((r) => BookCategoryItem.fromRow(r.data)).toList();
  }

  Future<List<BookCategoryItem>> getBookSources() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM book_sources WHERE is_hidden = 0 ORDER BY is_default DESC, name ASC',
        )
        .get();
    return rows.map((r) => BookCategoryItem.fromRow(r.data)).toList();
  }

  Future<BookCategoryItem> addCustomGenre(String name) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.customInsert(
      'INSERT INTO genres (name, is_default, is_hidden, created_at) VALUES (?, 0, 0, ?)',
      variables: [Variable.withString(name.trim()), Variable.withInt(now)],
    );
    return BookCategoryItem(
      id: id,
      name: name.trim(),
      isDefault: false,
      isHidden: false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(now),
    );
  }

  Future<BookCategoryItem> addCustomBookType(String name) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.customInsert(
      'INSERT INTO book_types (name, is_default, is_hidden, created_at) VALUES (?, 0, 0, ?)',
      variables: [Variable.withString(name.trim()), Variable.withInt(now)],
    );
    return BookCategoryItem(
      id: id,
      name: name.trim(),
      isDefault: false,
      isHidden: false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(now),
    );
  }

  Future<BookCategoryItem> addCustomReadingFormat(String name) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.customInsert(
      'INSERT INTO reading_formats (name, is_default, is_hidden, created_at) VALUES (?, 0, 0, ?)',
      variables: [Variable.withString(name.trim()), Variable.withInt(now)],
    );
    return BookCategoryItem(
      id: id,
      name: name.trim(),
      isDefault: false,
      isHidden: false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(now),
    );
  }

  Future<BookCategoryItem> addCustomBookSource(String name) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await _db.customInsert(
      'INSERT INTO book_sources (name, is_default, is_hidden, created_at) VALUES (?, 0, 0, ?)',
      variables: [Variable.withString(name.trim()), Variable.withInt(now)],
    );
    return BookCategoryItem(
      id: id,
      name: name.trim(),
      isDefault: false,
      isHidden: false,
      createdAt: DateTime.fromMillisecondsSinceEpoch(now),
    );
  }

  Future<int> getCategoryUsageCount(String categoryType, int categoryId) async {
    if (categoryType == 'genres') {
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) as cnt FROM book_genres WHERE genre_id = ?',
            variables: [Variable.withInt(categoryId)],
          )
          .getSingle();
      return row.data['cnt'] as int? ?? 0;
    } else if (categoryType == 'book_types') {
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) as cnt FROM books WHERE book_type_id = ?',
            variables: [Variable.withInt(categoryId)],
          )
          .getSingle();
      return row.data['cnt'] as int? ?? 0;
    } else if (categoryType == 'reading_formats') {
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) as cnt FROM books WHERE reading_format_id = ?',
            variables: [Variable.withInt(categoryId)],
          )
          .getSingle();
      return row.data['cnt'] as int? ?? 0;
    } else if (categoryType == 'book_sources') {
      final row = await _db
          .customSelect(
            'SELECT COUNT(*) as cnt FROM books WHERE source_id = ?',
            variables: [Variable.withInt(categoryId)],
          )
          .getSingle();
      return row.data['cnt'] as int? ?? 0;
    }
    return 0;
  }

  Future<List<Map<String, dynamic>>> getCategoriesWithMeta(
    String categoryType,
  ) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM $categoryType ORDER BY is_default DESC, is_hidden ASC, name ASC',
        )
        .get();

    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      final item = BookCategoryItem.fromRow(row.data);
      final usageCount = await getCategoryUsageCount(categoryType, item.id);
      result.add({'item': item, 'usageCount': usageCount});
    }
    return result;
  }

  Future<void> renameCategory(
    String categoryType,
    int categoryId,
    String newName,
  ) async {
    await _db.customStatement(
      'UPDATE $categoryType SET name = ? WHERE id = ?',
      [newName.trim(), categoryId],
    );
  }

  Future<void> toggleCategoryHidden(
    String categoryType,
    int categoryId,
    bool isHidden,
  ) async {
    await _db.customStatement(
      'UPDATE $categoryType SET is_hidden = ? WHERE id = ?',
      [isHidden ? 1 : 0, categoryId],
    );
  }

  Future<bool> deleteCustomCategory(String categoryType, int categoryId) async {
    final usageCount = await getCategoryUsageCount(categoryType, categoryId);
    if (usageCount > 0) return false;

    final rows = await _db
        .customSelect(
          'SELECT is_default FROM $categoryType WHERE id = ?',
          variables: [Variable.withInt(categoryId)],
        )
        .get();
    if (rows.isEmpty) return false;
    final isDefault = (rows.first.data['is_default'] as int? ?? 0) == 1;
    if (isDefault) return false;

    await _db.customStatement('DELETE FROM $categoryType WHERE id = ?', [
      categoryId,
    ]);
    return true;
  }

  // --- ADD / EDIT / DELETE BOOK ---

  Future<int> addBook({
    required String title,
    String? coverImagePath,
    String? countryCode,
    int? pageCount,
    int? bookTypeId,
    int? readingFormatId,
    int? sourceId,
    required String status,
    DateTime? startDate,
    DateTime? endDate,
    List<String> authorNames = const [],
    List<int> genreIds = const [],
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    DateTime? finalStart = startDate;
    DateTime? finalEnd = endDate;

    if (status == 'reading' && finalStart == null) {
      finalStart = DateTime.now();
    } else if (status == 'completed' && finalEnd == null) {
      finalEnd = DateTime.now();
    }

    final startMs = finalStart?.millisecondsSinceEpoch;
    final endMs = finalEnd?.millisecondsSinceEpoch;

    final bookId = await _db.customInsert(
      '''
      INSERT INTO books (title, cover_image_path, country_code, page_count, book_type_id, reading_format_id, source_id, status, start_date, end_date, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''',
      variables: [
        Variable.withString(title.trim()),
        coverImagePath != null
            ? Variable.withString(coverImagePath)
            : Variable(null),
        countryCode != null ? Variable.withString(countryCode) : Variable(null),
        pageCount != null ? Variable.withInt(pageCount) : Variable(null),
        bookTypeId != null ? Variable.withInt(bookTypeId) : Variable(null),
        readingFormatId != null
            ? Variable.withInt(readingFormatId)
            : Variable(null),
        sourceId != null ? Variable.withInt(sourceId) : Variable(null),
        Variable.withString(status),
        startMs != null ? Variable.withInt(startMs) : Variable(null),
        endMs != null ? Variable.withInt(endMs) : Variable(null),
        Variable.withInt(now),
        Variable.withInt(now),
      ],
    );

    // Link Authors
    final authorIds = await getOrCreateAuthorIds(authorNames);
    for (final authorId in authorIds) {
      await _db.customInsert(
        'INSERT INTO book_authors (book_id, author_id) VALUES (?, ?)',
        variables: [Variable.withInt(bookId), Variable.withInt(authorId)],
      );
    }

    // Link Genres
    for (final genreId in genreIds) {
      await _db.customInsert(
        'INSERT INTO book_genres (book_id, genre_id) VALUES (?, ?)',
        variables: [Variable.withInt(bookId), Variable.withInt(genreId)],
      );
    }

    return bookId;
  }

  Future<void> updateBook({
    required int bookId,
    required String title,
    String? coverImagePath,
    String? countryCode,
    int? pageCount,
    int? bookTypeId,
    int? readingFormatId,
    int? sourceId,
    required String status,
    DateTime? startDate,
    DateTime? endDate,
    List<String> authorNames = const [],
    List<int> genreIds = const [],
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    DateTime? finalStart = startDate;
    DateTime? finalEnd = endDate;

    if (status == 'reading' && finalStart == null) {
      finalStart = DateTime.now();
    } else if (status == 'completed' && finalEnd == null) {
      finalEnd = DateTime.now();
    }

    final startMs = finalStart?.millisecondsSinceEpoch;
    final endMs = finalEnd?.millisecondsSinceEpoch;

    final oldBook = await getBookById(bookId);
    final oldCoverPath = oldBook?.coverImagePath;

    await _db.customStatement(
      '''
      UPDATE books
      SET title = ?, cover_image_path = ?, country_code = ?, page_count = ?, book_type_id = ?, reading_format_id = ?, source_id = ?, status = ?, start_date = ?, end_date = ?, updated_at = ?
      WHERE id = ?
    ''',
      [
        title.trim(),
        coverImagePath,
        countryCode,
        pageCount,
        bookTypeId,
        readingFormatId,
        sourceId,
        status,
        startMs,
        endMs,
        now,
        bookId,
      ],
    );

    if (oldCoverPath != null &&
        oldCoverPath.isNotEmpty &&
        oldCoverPath != coverImagePath) {
      await cleanUpImageIfOrphan(oldCoverPath);
    }

    // Relink Authors
    await _db.customStatement('DELETE FROM book_authors WHERE book_id = ?', [
      bookId,
    ]);
    final authorIds = await getOrCreateAuthorIds(authorNames);
    for (final authorId in authorIds) {
      await _db.customInsert(
        'INSERT INTO book_authors (book_id, author_id) VALUES (?, ?)',
        variables: [Variable.withInt(bookId), Variable.withInt(authorId)],
      );
    }

    // Relink Genres
    await _db.customStatement('DELETE FROM book_genres WHERE book_id = ?', [
      bookId,
    ]);
    for (final genreId in genreIds) {
      await _db.customInsert(
        'INSERT INTO book_genres (book_id, genre_id) VALUES (?, ?)',
        variables: [Variable.withInt(bookId), Variable.withInt(genreId)],
      );
    }
  }

  Future<void> updateBookStatus(
    int bookId,
    String newStatus, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final book = await getBookById(bookId);
    if (book == null) return;

    DateTime? finalStart = startDate ?? book.startDate;
    DateTime? finalEnd = endDate ?? book.endDate;

    if (newStatus == 'reading' && finalStart == null) {
      finalStart = DateTime.now();
    } else if (newStatus == 'completed' && finalEnd == null) {
      finalEnd = DateTime.now();
    }

    final startMs = finalStart?.millisecondsSinceEpoch;
    final endMs = finalEnd?.millisecondsSinceEpoch;

    await _db.customStatement(
      'UPDATE books SET status = ?, start_date = ?, end_date = ?, updated_at = ? WHERE id = ?',
      [newStatus, startMs, endMs, now, bookId],
    );
  }

  Future<void> cleanUpImageIfOrphan(String? coverPath) async {
    if (coverPath != null && coverPath.isNotEmpty) {
      final otherRows = await _db
          .customSelect(
            'SELECT COUNT(*) as cnt FROM books WHERE cover_image_path = ?',
            variables: [Variable.withString(coverPath)],
          )
          .getSingle();

      final count = otherRows.data['cnt'] as int? ?? 0;
      if (count == 0) {
        try {
          final file = File(coverPath);
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {}
      }
    }
  }

  Future<void> deleteBook(int bookId) async {
    final book = await getBookById(bookId);
    final coverPath = book?.coverImagePath;

    await _db.customStatement('DELETE FROM books WHERE id = ?', [bookId]);

    // Clean up cover image file if not referenced by any other book
    await cleanUpImageIfOrphan(coverPath);
  }

  // --- STATS ---

  Future<Map<String, dynamic>> getBookStats() async {
    final books = await _db.customSelect('SELECT * FROM books').get();

    int toReadCount = 0;
    int readingCount = 0;
    int completedCount = 0;
    int totalPagesRead = 0;

    for (final row in books) {
      final status = row.data['status'] as String? ?? 'to_read';
      final pages = row.data['page_count'] as int? ?? 0;

      if (status == 'to_read') {
        toReadCount++;
      } else if (status == 'reading') {
        readingCount++;
      } else if (status == 'completed') {
        completedCount++;
        totalPagesRead += pages;
      }
    }

    final authorCountRow = await _db
        .customSelect('SELECT COUNT(*) as cnt FROM authors')
        .getSingle();
    final totalAuthors = authorCountRow.data['cnt'] as int? ?? 0;

    return {
      'totalBooks': books.length,
      'toReadCount': toReadCount,
      'readingCount': readingCount,
      'completedCount': completedCount,
      'totalPagesRead': totalPagesRead,
      'totalAuthors': totalAuthors,
    };
  }

  Future<Map<String, dynamic>> getChartFullStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    List<Book> books = [];
    final allRows = await _db.customSelect('SELECT * FROM books').get();
    for (final r in allRows) {
      books.add(await _populateBookRelationships(r.data));
    }

    // Filter books by date range if provided
    if (startDate != null && endDate != null) {
      final startMs = DateTime(
        startDate.year,
        startDate.month,
        startDate.day,
      ).millisecondsSinceEpoch;
      final endMs = DateTime(
        endDate.year,
        endDate.month,
        endDate.day,
        23,
        59,
        59,
        999,
      ).millisecondsSinceEpoch;

      books = books.where((b) {
        final dateMs = b.status == 'completed'
            ? (b.endDate?.millisecondsSinceEpoch ??
                  b.createdAt.millisecondsSinceEpoch)
            : b.createdAt.millisecondsSinceEpoch;
        return dateMs >= startMs && dateMs <= endMs;
      }).toList();
    }

    int toReadCount = 0;
    int readingCount = 0;
    int completedCount = 0;
    int totalPagesRead = 0;

    final genreCounts = <String, int>{};
    final typeCounts = <String, int>{};
    final formatCounts = <String, int>{};
    final countryCounts = <String, int>{};
    final sourceCounts = <String, int>{};

    final completedByMonth = <String, int>{};

    for (final book in books) {
      if (book.status == 'to_read') {
        toReadCount++;
      } else if (book.status == 'reading') {
        readingCount++;
      } else if (book.status == 'completed') {
        completedCount++;
        if (book.pageCount != null && book.pageCount! > 0) {
          totalPagesRead += book.pageCount!;
        }

        final compDate = book.endDate ?? book.updatedAt;
        final monthKey = DateFormat('MM/yyyy').format(compDate);
        completedByMonth[monthKey] = (completedByMonth[monthKey] ?? 0) + 1;
      }

      for (final g in book.genres) {
        genreCounts[g.name] = (genreCounts[g.name] ?? 0) + 1;
      }

      if (book.bookType != null) {
        typeCounts[book.bookType!.name] =
            (typeCounts[book.bookType!.name] ?? 0) + 1;
      }

      if (book.readingFormat != null) {
        formatCounts[book.readingFormat!.name] =
            (formatCounts[book.readingFormat!.name] ?? 0) + 1;
      }

      if (book.countryCode != null && book.countryCode!.isNotEmpty) {
        final countryItem = CountryData.getByCode(book.countryCode);
        final countryName = countryItem != null
            ? '${countryItem.flag} ${countryItem.name}'
            : book.countryCode!;
        countryCounts[countryName] = (countryCounts[countryName] ?? 0) + 1;
      }

      if (book.source != null) {
        sourceCounts[book.source!.name] =
            (sourceCounts[book.source!.name] ?? 0) + 1;
      }
    }

    return {
      'totalBooks': books.length,
      'toReadCount': toReadCount,
      'readingCount': readingCount,
      'completedCount': completedCount,
      'totalPagesRead': totalPagesRead,
      'genreCounts': genreCounts,
      'typeCounts': typeCounts,
      'formatCounts': formatCounts,
      'countryCounts': countryCounts,
      'sourceCounts': sourceCounts,
      'completedByMonth': completedByMonth,
    };
  }
}

final bookRepositoryProvider = Provider<BookRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return BookRepository(db);
});
