import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:expense_manager/features/book/presentation/controllers/book_controller.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';

class BookSearchFilterBar extends ConsumerStatefulWidget {
  const BookSearchFilterBar({super.key});

  @override
  ConsumerState<BookSearchFilterBar> createState() =>
      _BookSearchFilterBarState();
}

class _BookSearchFilterBarState extends ConsumerState<BookSearchFilterBar> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(bookSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _hasActiveFilters(WidgetRef ref) {
    return ref.watch(bookSelectedGenreFilterProvider) != null ||
        ref.watch(bookSelectedTypeFilterProvider) != null ||
        ref.watch(bookSelectedFormatFilterProvider) != null;
  }

  void _showFilterBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (context, ref, _) {
            final genresAsync = ref.watch(bookGenresProvider);
            final typesAsync = ref.watch(bookTypesProvider);
            final formatsAsync = ref.watch(readingFormatsProvider);

            final selectedGenre = ref.watch(bookSelectedGenreFilterProvider);
            final selectedType = ref.watch(bookSelectedTypeFilterProvider);
            final selectedFormat = ref.watch(bookSelectedFormatFilterProvider);

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              minChildSize: 0.4,
              maxChildSize: 0.9,
              builder: (_, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Bộ lọc sách',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              resetBookFilters(ref);
                              _searchController.clear();
                              Navigator.pop(ctx);
                            },
                            child: const Text(
                              'Đặt lại',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                      const Divider(),
                      const SizedBox(height: 8),

                      // Genre Filter
                      const Text(
                        'Thể loại',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                      ),
                      const SizedBox(height: 6),
                      genresAsync.when(
                        data: (genres) => Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: genres.map((g) {
                            final isSelected = selectedGenre == g.id;
                            return ChoiceChip(
                              label: Text(g.name),
                              selected: isSelected,
                              selectedColor: BookColors.primaryLight.withValues(
                                alpha: 0.3,
                              ),
                              onSelected: (val) {
                                ref
                                    .read(
                                      bookSelectedGenreFilterProvider.notifier,
                                    )
                                    .state = val
                                    ? g.id
                                    : null;
                              },
                            );
                          }).toList(),
                        ),
                        loading: () => const CircularProgressIndicator(),
                        error: (err, _) => Text('Lỗi: $err'),
                      ),
                      const SizedBox(height: 16),

                      // Type Filter
                      const Text(
                        'Dạng sách',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                      ),
                      const SizedBox(height: 6),
                      typesAsync.when(
                        data: (types) => Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: types.map((t) {
                            final isSelected = selectedType == t.id;
                            return ChoiceChip(
                              label: Text(t.name),
                              selected: isSelected,
                              selectedColor: BookColors.primaryLight.withValues(
                                alpha: 0.3,
                              ),
                              onSelected: (val) {
                                ref
                                    .read(
                                      bookSelectedTypeFilterProvider.notifier,
                                    )
                                    .state = val
                                    ? t.id
                                    : null;
                              },
                            );
                          }).toList(),
                        ),
                        loading: () => const CircularProgressIndicator(),
                        error: (err, _) => Text('Lỗi: $err'),
                      ),
                      const SizedBox(height: 16),

                      // Format Filter
                      const Text(
                        'Hình thức đọc',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF333333),
                        ),
                      ),
                      const SizedBox(height: 6),
                      formatsAsync.when(
                        data: (formats) => Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: formats.map((f) {
                            final isSelected = selectedFormat == f.id;
                            return ChoiceChip(
                              label: Text(f.name),
                              selected: isSelected,
                              selectedColor: BookColors.primaryLight.withValues(
                                alpha: 0.3,
                              ),
                              onSelected: (val) {
                                ref
                                    .read(
                                      bookSelectedFormatFilterProvider.notifier,
                                    )
                                    .state = val
                                    ? f.id
                                    : null;
                              },
                            );
                          }).toList(),
                        ),
                        loading: () => const CircularProgressIndicator(),
                        error: (err, _) => Text('Lỗi: $err'),
                      ),
                      const SizedBox(height: 24),

                      // Apply Button
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: () => Navigator.pop(ctx),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: BookColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Áp dụng bộ lọc',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasFilters = _hasActiveFilters(ref);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm theo tên sách hoặc tác giả...',
                hintStyle: TextStyle(fontSize: 13, color: Colors.grey.shade400),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 20,
                  color: BookColors.primary,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(bookSearchQueryProvider.notifier).state = '';
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                isDense: true,
                fillColor: BookColors.background,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (val) {
                setState(() {});
                ref.read(bookSearchQueryProvider.notifier).state = val;
              },
            ),
          ),
          const SizedBox(width: 8),
          Stack(
            children: [
              IconButton(
                icon: Icon(
                  Icons.filter_list,
                  color: hasFilters ? BookColors.primary : Colors.grey.shade700,
                ),
                tooltip: 'Bộ lọc',
                onPressed: () => _showFilterBottomSheet(context),
              ),
              if (hasFilters)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: BookColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
