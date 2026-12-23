import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:expense_manager/data/repositories/book_repository.dart';
import 'package:expense_manager/features/book/domain/models/book.dart';
import 'package:expense_manager/features/book/domain/models/book_category_item.dart';

// --- FILTER & SEARCH STATES ---

final bookSearchQueryProvider = StateProvider<String>((ref) => '');
final bookSelectedGenreFilterProvider = StateProvider<int?>((ref) => null);
final bookSelectedTypeFilterProvider = StateProvider<int?>((ref) => null);
final bookSelectedFormatFilterProvider = StateProvider<int?>((ref) => null);

// --- CHART TIME FILTER STATES ---

final chartTimeFilterTypeProvider = StateProvider<String>(
  (ref) => 'all',
); // 'all', 'this_year', 'last_year', 'custom'
final chartCustomDateRangeProvider = StateProvider<DateTimeRange?>(
  (ref) => null,
);

// --- BOOK LIST PROVIDERS (WITH SEARCH & FILTER) ---

final readingBooksProvider = FutureProvider<List<Book>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  final searchQuery = ref.watch(bookSearchQueryProvider);
  final genreId = ref.watch(bookSelectedGenreFilterProvider);
  final typeId = ref.watch(bookSelectedTypeFilterProvider);
  final formatId = ref.watch(bookSelectedFormatFilterProvider);

  return repo.searchAndFilterBooks(
    status: 'reading',
    searchQuery: searchQuery,
    genreId: genreId,
    bookTypeId: typeId,
    readingFormatId: formatId,
  );
});

final toReadBooksProvider = FutureProvider<List<Book>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  final searchQuery = ref.watch(bookSearchQueryProvider);
  final genreId = ref.watch(bookSelectedGenreFilterProvider);
  final typeId = ref.watch(bookSelectedTypeFilterProvider);
  final formatId = ref.watch(bookSelectedFormatFilterProvider);

  return repo.searchAndFilterBooks(
    status: 'to_read',
    searchQuery: searchQuery,
    genreId: genreId,
    bookTypeId: typeId,
    readingFormatId: formatId,
  );
});

final completedBooksProvider = FutureProvider<List<Book>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  final searchQuery = ref.watch(bookSearchQueryProvider);
  final genreId = ref.watch(bookSelectedGenreFilterProvider);
  final typeId = ref.watch(bookSelectedTypeFilterProvider);
  final formatId = ref.watch(bookSelectedFormatFilterProvider);

  return repo.searchAndFilterBooks(
    status: 'completed',
    searchQuery: searchQuery,
    genreId: genreId,
    bookTypeId: typeId,
    readingFormatId: formatId,
  );
});

final bookDetailProvider = FutureProvider.family<Book?, int>((
  ref,
  bookId,
) async {
  final repo = ref.watch(bookRepositoryProvider);
  return repo.getBookById(bookId);
});

final bookGenresProvider = FutureProvider<List<BookCategoryItem>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  return repo.getGenres();
});

final bookTypesProvider = FutureProvider<List<BookCategoryItem>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  return repo.getBookTypes();
});

final readingFormatsProvider = FutureProvider<List<BookCategoryItem>>((
  ref,
) async {
  final repo = ref.watch(bookRepositoryProvider);
  return repo.getReadingFormats();
});

final bookSourcesProvider = FutureProvider<List<BookCategoryItem>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  return repo.getBookSources();
});

final categoryManagementListProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((
      ref,
      categoryType,
    ) async {
      final repo = ref.watch(bookRepositoryProvider);
      return repo.getCategoriesWithMeta(categoryType);
    });

final bookStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  return repo.getBookStats();
});

final bookChartFullStatsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final repo = ref.watch(bookRepositoryProvider);
  final filterType = ref.watch(chartTimeFilterTypeProvider);
  final customRange = ref.watch(chartCustomDateRangeProvider);

  DateTime? startDate;
  DateTime? endDate;

  final now = DateTime.now();

  if (filterType == 'this_year') {
    startDate = DateTime(now.year, 1, 1);
    endDate = DateTime(now.year, 12, 31);
  } else if (filterType == 'last_year') {
    startDate = DateTime(now.year - 1, 1, 1);
    endDate = DateTime(now.year - 1, 12, 31);
  } else if (filterType == 'custom' && customRange != null) {
    startDate = customRange.start;
    endDate = customRange.end;
  }

  return repo.getChartFullStats(startDate: startDate, endDate: endDate);
});

void refreshAllBookProviders(WidgetRef ref) {
  ref.invalidate(readingBooksProvider);
  ref.invalidate(toReadBooksProvider);
  ref.invalidate(completedBooksProvider);
  ref.invalidate(bookGenresProvider);
  ref.invalidate(bookTypesProvider);
  ref.invalidate(readingFormatsProvider);
  ref.invalidate(bookSourcesProvider);
  ref.invalidate(bookStatsProvider);
  ref.invalidate(bookChartFullStatsProvider);
  ref.invalidate(categoryManagementListProvider('genres'));
  ref.invalidate(categoryManagementListProvider('book_types'));
  ref.invalidate(categoryManagementListProvider('reading_formats'));
  ref.invalidate(categoryManagementListProvider('book_sources'));
}

void resetBookFilters(WidgetRef ref) {
  ref.read(bookSearchQueryProvider.notifier).state = '';
  ref.read(bookSelectedGenreFilterProvider.notifier).state = null;
  ref.read(bookSelectedTypeFilterProvider.notifier).state = null;
  ref.read(bookSelectedFormatFilterProvider.notifier).state = null;
}
