import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../controllers/book_controller.dart';
import '../theme/book_colors.dart';

class BookSearchFilterBar extends ConsumerStatefulWidget {
  const BookSearchFilterBar({super.key});

  @override
  ConsumerState<BookSearchFilterBar> createState() =>
      _BookSearchFilterBarState();
}

class _BookSearchFilterBarState extends ConsumerState<BookSearchFilterBar> {
  late final TextEditingController _searchController;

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

  @override
  Widget build(BuildContext context) {
    final active = !ref.watch(bookAppliedFiltersProvider).isEmpty;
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
                prefixIcon: const Icon(Icons.search, color: BookColors.primary),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(bookSearchQueryProvider.notifier).state = '';
                          setState(() {});
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: BookColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                ref.read(bookSearchQueryProvider.notifier).state = value;
                setState(() {});
              },
            ),
          ),
          IconButton(
            tooltip: 'Bộ lọc',
            icon: Icon(
              Icons.filter_list,
              color: active ? BookColors.primary : Colors.grey.shade700,
            ),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const _BookFilterSheet(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookFilterSheet extends ConsumerStatefulWidget {
  const _BookFilterSheet();

  @override
  ConsumerState<_BookFilterSheet> createState() => _BookFilterSheetState();
}

class _BookFilterSheetState extends ConsumerState<_BookFilterSheet> {
  int? tab;

  void _toggle(int group, int id) {
    final current = ref.read(bookDraftFiltersProvider);
    ref.read(bookDraftFiltersProvider.notifier).state = current.toggle(
      group,
      id,
    );
  }

  Widget _choices(
    List<({int id, String name})> items,
    Set<int> selected,
    int group,
  ) {
    if (items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Text('Chưa có dữ liệu'),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: items
          .map(
            (item) => FilterChip(
              label: Text(item.name),
              selected: selected.contains(item.id),
              selectedColor: BookColors.primaryLight.withValues(alpha: 0.3),
              onSelected: (_) => _toggle(group, item.id),
            ),
          )
          .toList(),
    );
  }

  Widget _activeChoices(BookFilterSelection draft) {
    switch (tab) {
      case 0:
        return ref
            .watch(bookGenresProvider)
            .when(
              data: (items) => _choices(
                items.map((e) => (id: e.id, name: e.name)).toList(),
                draft.genreIds,
                0,
              ),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Lỗi: $e'),
            );
      case 1:
        return ref
            .watch(bookTypesProvider)
            .when(
              data: (items) => _choices(
                items.map((e) => (id: e.id, name: e.name)).toList(),
                draft.typeIds,
                1,
              ),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Lỗi: $e'),
            );
      case 2:
        return ref
            .watch(bookSeriesProvider)
            .when(
              data: (items) => _choices(
                items.map((e) => (id: e.id, name: e.name)).toList(),
                draft.seriesIds,
                2,
              ),
              loading: () => const CircularProgressIndicator(),
              error: (e, _) => Text('Lỗi: $e'),
            );
      default:
        return const SizedBox.shrink();
    }
  }

  List<({int group, int id, String label})> _selectedLabels(
    BookFilterSelection draft,
  ) {
    final genres = {
      for (final item in ref.watch(bookGenresProvider).valueOrNull ?? [])
        item.id: item.name,
    };
    final types = {
      for (final item in ref.watch(bookTypesProvider).valueOrNull ?? [])
        item.id: item.name,
    };
    final series = {
      for (final item in ref.watch(bookSeriesProvider).valueOrNull ?? [])
        item.id: item.name,
    };
    return [
      for (final id in draft.genreIds)
        (group: 0, id: id, label: 'Thể loại: ${genres[id] ?? '#$id'}'),
      for (final id in draft.typeIds)
        (group: 1, id: id, label: 'Dạng sách: ${types[id] ?? '#$id'}'),
      for (final id in draft.seriesIds)
        (group: 2, id: id, label: 'Bộ sách: ${series[id] ?? '#$id'}'),
    ];
  }

  void _apply() {
    ref.read(bookAppliedFiltersProvider.notifier).state = ref.read(
      bookDraftFiltersProvider,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookDraftFiltersProvider);
    const labels = ['Thể loại', 'Dạng sách', 'Bộ sách'];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.7,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Bộ lọc sách',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      resetBookFilters(ref);
                      setState(() => tab = null);
                    },
                    child: const Text('Đặt lại'),
                  ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(
                    labels.length,
                    (i) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(labels[i]),
                        selected: tab == i,
                        onSelected: (_) => setState(() => tab = i),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(child: _activeChoices(draft)),
              ),
              if (!draft.isEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Lọc theo',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 140),
                  child: SingleChildScrollView(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: _selectedLabels(draft)
                          .map(
                            (item) => InputChip(
                              label: Text(item.label),
                              onPressed: () => _toggle(item.group, item.id),
                              onDeleted: () => _toggle(item.group, item.id),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _apply,
                  child: const Text('Áp dụng bộ lọc'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
