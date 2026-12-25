import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../data/repositories/book_repository.dart';
import '../../../domain/models/country_data.dart';
import '../../controllers/book_controller.dart';

class BookLookupManagementPage extends ConsumerWidget {
  final bool countries;
  const BookLookupManagementPage({super.key, required this.countries});

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref, {
    int? id,
    String? name,
    String? flag,
  }) async {
    final result = await showDialog<(String, String)?>(
      context: context,
      builder: (_) => _EditLookupDialog(
        countries: countries,
        id: id,
        name: name,
        flag: flag,
      ),
    );
    if (result == null || !context.mounted) return;
    try {
      final repo = ref.read(bookRepositoryProvider);
      if (countries) {
        if (id == null) {
          await repo.addCountry(result.$1, result.$2);
        } else {
          await repo.updateCountry(id, result.$1, result.$2);
        }
      } else {
        if (id == null) {
          await repo.addSeries(result.$1);
        } else {
          await repo.updateSeries(id, result.$1);
        }
      }
      refreshAllBookProviders(ref);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Không thể lưu: $error')));
      }
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa vĩnh viễn?'),
        content: const Text(
          'Danh mục sẽ bị xóa khỏi database nếu chưa có sách sử dụng.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final repo = ref.read(bookRepositoryProvider);
      final deleted = countries
          ? await repo.deleteCountry(id)
          : await repo.deleteSeries(id);
      refreshAllBookProviders(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              deleted
                  ? 'Đã xóa danh mục.'
                  : 'Không thể xóa vì đang có sách sử dụng.',
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Không thể xóa: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loadError = countries
        ? ref.watch(bookCountriesProvider).error
        : ref.watch(bookSeriesProvider).error;
    final items = countries
        ? ref
              .watch(bookCountriesProvider)
              .when(
                data: (list) => list
                    .map((c) => (id: c.id!, name: c.name, flag: c.flag))
                    .toList(),
                loading: () => null,
                error: (_, _) => null,
              )
        : ref
              .watch(bookSeriesProvider)
              .when(
                data: (list) => list
                    .map((s) => (id: s.id, name: s.name, flag: ''))
                    .toList(),
                loading: () => null,
                error: (_, _) => null,
              );
    return Scaffold(
      appBar: AppBar(
        title: Text(countries ? 'Quản lý quốc gia' : 'Quản lý bộ sách'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(context, ref),
        child: const Icon(Icons.add),
      ),
      body: loadError != null
          ? Center(child: Text('Không thể tải danh mục: $loadError'))
          : items == null
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
          ? const Center(child: Text('Chưa có dữ liệu'))
          : ListView.builder(
              itemCount: items.length,
              itemBuilder: (ctx, index) {
                final item = items[index];
                return ListTile(
                  leading: countries
                      ? Text(item.flag, style: const TextStyle(fontSize: 24))
                      : const Icon(Icons.library_books_outlined),
                  title: Text(item.name),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _edit(
                          context,
                          ref,
                          id: item.id,
                          name: item.name,
                          flag: item.flag,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(context, ref, item.id),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _EditLookupDialog extends StatefulWidget {
  final bool countries;
  final int? id;
  final String? name;
  final String? flag;
  const _EditLookupDialog({
    required this.countries,
    this.id,
    this.name,
    this.flag,
  });

  @override
  State<_EditLookupDialog> createState() => _EditLookupDialogState();
}

class _EditLookupDialogState extends State<_EditLookupDialog> {
  late final TextEditingController nameController;
  late final TextEditingController flagController;
  String flagQuery = '';

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.name ?? '');
    flagController = TextEditingController(text: widget.flag ?? '');
  }

  @override
  void dispose() {
    nameController.dispose();
    flagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.id == null
          ? 'Thêm ${widget.countries ? 'quốc gia' : 'bộ sách'}'
          : 'Sửa ${widget.countries ? 'quốc gia' : 'bộ sách'}',
    ),
    content: SizedBox(
      width: 360,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: widget.countries ? 'Tên quốc gia' : 'Tên bộ sách',
              ),
            ),
            if (widget.countries) ...[
              const SizedBox(height: 12),
              TextField(
                controller: flagController,
                decoration: const InputDecoration(labelText: 'Emoji quốc kỳ'),
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Tìm quốc kỳ',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) => setState(() => flagQuery = value),
              ),
              SizedBox(
                height: 130,
                child: ListView(
                  children: CountryData.countries
                      .where(
                        (c) =>
                            c.name.toLowerCase().contains(
                              flagQuery.toLowerCase(),
                            ) ||
                            c.code.toLowerCase().contains(
                              flagQuery.toLowerCase(),
                            ),
                      )
                      .map(
                        (c) => ListTile(
                          leading: Text(c.flag),
                          title: Text(c.name),
                          onTap: () =>
                              setState(() => flagController.text = c.flag),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      ElevatedButton(
        onPressed: () {
          if (nameController.text.trim().isEmpty ||
              (widget.countries && flagController.text.trim().isEmpty))
            return;
          Navigator.pop(context, (
            nameController.text.trim(),
            flagController.text.trim(),
          ));
        },
        child: const Text('Lưu'),
      ),
    ],
  );
}
