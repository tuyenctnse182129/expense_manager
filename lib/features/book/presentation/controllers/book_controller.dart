import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:expense_manager/data/repositories/book_repository.dart';
import 'package:expense_manager/features/book/domain/models/book.dart';
import 'package:expense_manager/features/book/domain/models/book_category_item.dart';
import 'package:expense_manager/features/book/domain/models/book_series.dart';
import 'package:expense_manager/features/book/domain/models/country_data.dart';

// --- FILTER & SEARCH STATES ---

final bookSearchQueryProvider = StateProvider<String>((ref) => '');

class BookFilterSelection {
  final Set<int> genreIds;
  final Set<int> typeIds;
  final Set<int> seriesIds;

  const BookFilterSelection({
    this.genreIds = const {},
    this.typeIds = const {},
    this.seriesIds = const {},
  });

  bool get isEmpty => genreIds.isEmpty && typeIds.isEmpty && seriesIds.isEmpty;

  BookFilterSelection toggle(int group, int id) {
    final genres = {...genreIds};
    final types = {...typeIds};
    final series = {...seriesIds};
    final selected = switch (group) {
      0 => genres,
      1 => types,
      _ => series,
    };
    if (!selected.add(id)) selected.remove(id);
    return BookFilterSelection(
      genreIds: Set.unmodifiable(genres),
      typeIds: Set.unmodifiable(types),
      seriesIds: Set.unmodifiable(series),
    );
  }
}

final bookAppliedFiltersProvider = StateProvider<BookFilterSelection>(
  (ref) => const BookFilterSelection(),
);
final bookDraftFiltersProvider = StateProvider<BookFilterSelection>(
  (ref) => const BookFilterSelection(),
);

// --- CHART TIME FILTER STATES ---

final chartTimeFilterTypeProvider = StateProvider<String>(
  (ref) => 'all',
); // 'all', 'this_month', 'this_year', 'last_year', 'custom'
final chartCustomDateRangeProvider = StateProvider<DateTimeRange?>(
  (ref) => null,
);

// --- BOOK LIST PROVIDERS (WITH SEARCH & FILTER) ---

final readingBooksProvider = FutureProvider<List<Book>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  final searchQuery = ref.watch(bookSearchQueryProvider);
  final filters = ref.watch(bookAppliedFiltersProvider);

  return repo.searchAndFilterBooks(
    status: 'reading',
    searchQuery: searchQuery,
    genreIds: filters.genreIds,
    bookTypeIds: filters.typeIds,
    seriesIds: filters.seriesIds,
  );
});

final toReadBooksProvider = FutureProvider<List<Book>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  final searchQuery = ref.watch(bookSearchQueryProvider);
  final filters = ref.watch(bookAppliedFiltersProvider);

  return repo.searchAndFilterBooks(
    status: 'to_read',
    searchQuery: searchQuery,
    genreIds: filters.genreIds,
    bookTypeIds: filters.typeIds,
    seriesIds: filters.seriesIds,
  );
});

final completedBooksProvider = FutureProvider<List<Book>>((ref) async {
  final repo = ref.watch(bookRepositoryProvider);
  final searchQuery = ref.watch(bookSearchQueryProvider);
  final filters = ref.watch(bookAppliedFiltersProvider);

  return repo.searchAndFilterBooks(
    status: 'completed',
    searchQuery: searchQuery,
    genreIds: filters.genreIds,
    bookTypeIds: filters.typeIds,
    seriesIds: filters.seriesIds,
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

final bookCountriesProvider = FutureProvider<List<CountryItem>>(
  (ref) => ref.watch(bookRepositoryProvider).getCountries(),
);
final bookSeriesProvider = FutureProvider<List<BookSeries>>(
  (ref) => ref.watch(bookRepositoryProvider).getSeries(),
);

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

  if (filterType == 'this_month') {
    startDate = DateTime(now.year, now.month, 1);
    endDate = DateTime(now.year, now.month + 1, 0);
  } else if (filterType == 'this_year') {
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
  ref.invalidate(bookDetailProvider);
  ref.invalidate(readingBooksProvider);
  ref.invalidate(toReadBooksProvider);
  ref.invalidate(completedBooksProvider);
  ref.invalidate(bookGenresProvider);
  ref.invalidate(bookTypesProvider);
  ref.invalidate(readingFormatsProvider);
  ref.invalidate(bookSourcesProvider);
  ref.invalidate(bookCountriesProvider);
  ref.invalidate(bookSeriesProvider);
  ref.invalidate(bookStatsProvider);
  ref.invalidate(bookChartFullStatsProvider);
  ref.invalidate(categoryManagementListProvider('genres'));
  ref.invalidate(categoryManagementListProvider('book_types'));
  ref.invalidate(categoryManagementListProvider('reading_formats'));
  ref.invalidate(categoryManagementListProvider('book_sources'));
}

void resetBookFilters(WidgetRef ref) {
  ref.read(bookDraftFiltersProvider.notifier).state =
      const BookFilterSelection();
  ref.read(bookAppliedFiltersProvider.notifier).state =
      const BookFilterSelection();
}
