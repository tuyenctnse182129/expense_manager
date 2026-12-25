import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/country_data.dart';
import '../controllers/book_controller.dart';
import '../theme/book_colors.dart';

class CountryPickerDialog extends ConsumerStatefulWidget {
  final String? selectedCode;

  const CountryPickerDialog({super.key, this.selectedCode});

  @override
  ConsumerState<CountryPickerDialog> createState() =>
      _CountryPickerDialogState();
}

class _CountryPickerDialogState extends ConsumerState<CountryPickerDialog> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  void _onSearchChanged(String query) {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final countriesAsync = ref.watch(bookCountriesProvider);
    final query = _searchController.text.trim().toLowerCase();
    final filteredCountries = (countriesAsync.valueOrNull ?? <CountryItem>[])
        .where(
          (c) =>
              c.name.toLowerCase().contains(query) ||
              c.code.toLowerCase().contains(query),
        )
        .toList();
    return AlertDialog(
      title: const Text('Chọn quốc gia / Xuất xứ'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm quốc gia...',
                prefixIcon: const Icon(Icons.search, color: BookColors.primary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: BookColors.primary),
                ),
              ),
              onChanged: _onSearchChanged,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: countriesAsync.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filteredCountries.isEmpty
                  ? const Center(child: Text('Không tìm thấy quốc gia phù hợp'))
                  : ListView.builder(
                      itemCount: filteredCountries.length,
                      itemBuilder: (context, index) {
                        final country = filteredCountries[index];
                        final isSelected =
                            widget.selectedCode?.toUpperCase() ==
                            country.code.toUpperCase();

                        return ListTile(
                          leading: Text(
                            country.flag,
                            style: const TextStyle(fontSize: 24),
                          ),
                          title: Text(country.name),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle,
                                  color: BookColors.primary,
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(context, country);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            const CountryItem(code: '', name: '', flag: ''),
          ),
          child: const Text('Bỏ chọn'),
        ),
      ],
    );
  }
}
