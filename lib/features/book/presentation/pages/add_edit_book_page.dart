import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:expense_manager/core/utils/book_utils.dart';
import 'package:expense_manager/data/repositories/book_repository.dart';
import 'package:expense_manager/features/book/domain/models/book.dart';
import 'package:expense_manager/features/book/domain/models/book_category_item.dart';
import 'package:expense_manager/features/book/domain/models/country_data.dart';
import 'package:expense_manager/features/book/presentation/controllers/book_controller.dart';
import 'package:expense_manager/features/book/presentation/theme/book_colors.dart';
import 'package:expense_manager/features/book/presentation/widgets/country_picker_dialog.dart';

class AddEditBookPage extends ConsumerStatefulWidget {
  final Book? book;
  final String? initialStatus;

  const AddEditBookPage({super.key, this.book, this.initialStatus});

  @override
  ConsumerState<AddEditBookPage> createState() => _AddEditBookPageState();
}

class _AddEditBookPageState extends ConsumerState<AddEditBookPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _authorInputController;
  late TextEditingController _pageCountController;

  String? _coverImagePath;
  String? _selectedCountryCode;
  int? _selectedCountryId;
  int? _selectedSeriesId;
  late String _status;
  DateTime? _startDate;
  DateTime? _endDate;

  List<String> _authorNames = [];
  List<int> _selectedGenreIds = [];
  int? _selectedBookTypeId;
  int? _selectedReadingFormatId;
  int? _selectedSourceId;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final b = widget.book;

    _titleController = TextEditingController(text: b?.title ?? '');
    _authorInputController = TextEditingController();
    _pageCountController = TextEditingController(
      text: b?.pageCount != null ? b!.pageCount.toString() : '',
    );

    _coverImagePath = b?.coverImagePath;
    _selectedCountryCode = b?.countryCode;
    _selectedCountryId = b?.countryId;
    _selectedSeriesId = b?.seriesId;
    _status = b?.status ?? widget.initialStatus ?? 'to_read';
    _startDate = b?.startDate;
    _endDate = b?.endDate;

    if (b != null) {
      _authorNames = b.authors.map((a) => a.name).toList();
      _selectedGenreIds = b.genres.map((g) => g.id).toList();
      _selectedBookTypeId = b.bookTypeId;
      _selectedReadingFormatId = b.readingFormatId;
      _selectedSourceId = b.sourceId;
    }

    // Auto-fill dates for new books based on initial status
    if (b == null) {
      if (_status == 'reading' && _startDate == null) {
        _startDate = DateTime.now();
      } else if (_status == 'completed') {
        _startDate ??= DateTime.now();
        _endDate ??= DateTime.now();
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorInputController.dispose();
    _pageCountController.dispose();
    super.dispose();
  }

  void _addAuthor() {
    final text = _authorInputController.text.trim();
    if (text.isNotEmpty && !_authorNames.contains(text)) {
      setState(() {
        _authorNames.add(text);
        _authorInputController.clear();
      });
    }
  }

  void _removeAuthor(String name) {
    setState(() {
      _authorNames.remove(name);
    });
  }

  Future<void> _pickCoverImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);

      if (result != null &&
          result.files.isNotEmpty &&
          result.files.first.path != null) {
        final repo = ref.read(bookRepositoryProvider);
        final permPath = await repo.saveCoverImagePermanently(
          result.files.first.path!,
        );
        setState(() {
          _coverImagePath = permPath;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Không thể chọn ảnh: $e')));
      }
    }
  }

  Future<void> _selectCountry() async {
    final country = await showDialog<CountryItem?>(
      context: context,
      builder: (_) => CountryPickerDialog(selectedCode: _selectedCountryCode),
    );

    if (country != null) {
      setState(() {
        _selectedCountryCode = country.code.isEmpty ? null : country.code;
        _selectedCountryId = country.id;
      });
    }
  }

  Future<void> _selectDate(bool isStart) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      if (BookUtils.isFutureDate(picked)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Không thể chọn ngày trong tương lai'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null &&
              BookUtils.isEndDateBeforeStartDate(picked, _endDate!)) {
            _endDate = picked;
          }
        } else {
          if (_startDate != null &&
              BookUtils.isEndDateBeforeStartDate(_startDate!, picked)) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ngày kết thúc không được trước ngày bắt đầu'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
          _endDate = picked;
        }
      });
    }
  }

  void _onStatusChanged(String newStatus) async {
    if (_status == newStatus) return;

    if (widget.book != null) {
      bool needsWarning = false;
      String message = '';

      if (_status == 'reading' &&
          newStatus == 'to_read' &&
          _startDate != null) {
        needsWarning = true;
        message = 'Chuyển sang "Nên đọc" sẽ giữ nguyên ngày bắt đầu đã chọn. Bạn có chắc chắn?';
      } else if (_status == 'completed' &&
          newStatus != 'completed' &&
          _endDate != null) {
        needsWarning = true;
        message = 'Chuyển sang trạng thái khác sẽ giữ nguyên ngày kết thúc đã ghi nhận. Bạn có chắc chắn?';
      }

      if (needsWarning) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Xác nhận đổi trạng thái'),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Đồng ý'),
              ),
            ],
          ),
        );

        if (confirmed != true) return;
      }
    }

    setState(() {
      _status = newStatus;
      if (_status == 'reading' && _startDate == null) {
        _startDate = DateTime.now();
      } else if (_status == 'completed') {
        _startDate ??= DateTime.now();
        _endDate ??= DateTime.now();
      }
    });
  }

  Future<void> _showAddCustomCategoryDialog(
    String title,
    Future<BookCategoryItem> Function(String name) onAdd,
    VoidCallback onRefresh,
  ) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Thêm $title mới'),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Nhập tên $title',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: BookColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );

    if (name != null && name.isNotEmpty) {
      final newItem = await onAdd(name);
      onRefresh();
      setState(() {
        if (title == 'thể loại') {
          if (!_selectedGenreIds.contains(newItem.id)) {
            _selectedGenreIds.add(newItem.id);
          }
        } else if (title == 'dạng sách') {
          _selectedBookTypeId = newItem.id;
        } else if (title == 'hình thức đọc') {
          _selectedReadingFormatId = newItem.id;
        } else if (title == 'nguồn đọc') {
          _selectedSourceId = newItem.id;
        }
      });
    }
  }

  Future<void> _saveBook() async {
    if (!_formKey.currentState!.validate()) return;

    if (_startDate != null && _endDate != null) {
      if (BookUtils.isEndDateBeforeStartDate(_startDate!, _endDate!)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ngày kết thúc không được trước ngày bắt đầu'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    if (_authorInputController.text.trim().isNotEmpty) {
      _addAuthor();
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final repo = ref.read(bookRepositoryProvider);
      final title = _titleController.text.trim();
      final pageCountText = _pageCountController.text.trim();
      final pageCount = pageCountText.isNotEmpty
          ? int.tryParse(pageCountText)
          : null;

      if (widget.book == null) {
        await repo.addBook(
          title: title,
          coverImagePath: _coverImagePath,
          countryCode: _selectedCountryCode,
          countryId: _selectedCountryId,
          seriesId: _selectedSeriesId,
          pageCount: pageCount,
          bookTypeId: _selectedBookTypeId,
          readingFormatId: _selectedReadingFormatId,
          sourceId: _selectedSourceId,
          status: _status,
          startDate: _startDate,
          endDate: _endDate,
          authorNames: _authorNames,
          genreIds: _selectedGenreIds,
        );
      } else {
        await repo.updateBook(
          bookId: widget.book!.id,
          title: title,
          coverImagePath: _coverImagePath,
          countryCode: _selectedCountryCode,
          countryId: _selectedCountryId,
          seriesId: _selectedSeriesId,
          pageCount: pageCount,
          bookTypeId: _selectedBookTypeId,
          readingFormatId: _selectedReadingFormatId,
          sourceId: _selectedSourceId,
          status: _status,
          startDate: _startDate,
          endDate: _endDate,
          authorNames: _authorNames,
          genreIds: _selectedGenreIds,
        );
      }

      refreshAllBookProviders(ref);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.book == null
                  ? 'Đã thêm sách thành công!'
                  : 'Đã cập nhật thông tin sách!',
            ),
            backgroundColor: BookColors.primary,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi khi lưu sách: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final genresAsync = ref.watch(bookGenresProvider);
    final bookTypesAsync = ref.watch(bookTypesProvider);
    final readingFormatsAsync = ref.watch(readingFormatsProvider);
    final bookSourcesAsync = ref.watch(bookSourcesProvider);
    final seriesAsync = ref.watch(bookSeriesProvider);
    final countriesAsync = ref.watch(bookCountriesProvider);

    final dateFormat = DateFormat('dd/MM/yyyy');
    CountryItem? selectedCountry;
    for (final country in countriesAsync.valueOrNull ?? <CountryItem>[]) {
      if (country.id == _selectedCountryId) selectedCountry = country;
    }

    return Scaffold(
      backgroundColor: BookColors.background,
      appBar: AppBar(
        title: Text(widget.book == null ? 'Thêm sách mới' : 'Chỉnh sửa sách'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: BookColors.primary),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // --- nhóm 1: thông tIN CƠ BẢN ---
                  _buildGroupHeader('1. Thông tin cơ bản'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cover Image Picker
                        Center(
                          child: Stack(
                            children: [
                              Container(
                                width: 110,
                                height: 160,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: BookColors.primary.withValues(
                                      alpha: 0.3,
                                    ),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.06,
                                      ),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child:
                                    _coverImagePath != null &&
                                        _coverImagePath!.isNotEmpty &&
                                        File(_coverImagePath!).existsSync()
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.file(
                                          File(_coverImagePath!),
                                          fit: BoxFit.cover,
                                        ),
                                      )
                                    : Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: const [
                                          Icon(
                                            Icons.add_a_photo_outlined,
                                            size: 36,
                                            color: BookColors.primary,
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            'Chọn ảnh bìa',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: BookColors.primaryDark,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                              Positioned.fill(
                                child: Material(
                                  color: Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: _pickCoverImage,
                                  ),
                                ),
                              ),
                              if (_coverImagePath != null &&
                                  _coverImagePath!.isNotEmpty)
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _coverImagePath = null;
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Title Field
                        _buildSectionTitle('Tên sách *'),
                        TextFormField(
                          controller: _titleController,
                          decoration: _inputDecoration('Nhập tên cuốn sách'),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Vui lòng nhập tên sách';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Authors Section
                        _buildSectionTitle('Tác giả'),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _authorInputController,
                                decoration: _inputDecoration(
                                  'Nhập tên tác giả',
                                ),
                                onSubmitted: (_) => _addAuthor(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: _addAuthor,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BookColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Thêm'),
                            ),
                          ],
                        ),
                        if (_authorNames.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _authorNames
                                .map(
                                  (name) => Chip(
                                    label: Text(name),
                                    backgroundColor: BookColors.primaryLight
                                        .withValues(alpha: 0.2),
                                    deleteIcon: const Icon(
                                      Icons.close,
                                      size: 16,
                                    ),
                                    onDeleted: () => _removeAuthor(name),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- NHÓM 2: PHÂN LOẠI ---
                  _buildGroupHeader('2. Phân loại'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Country Selector
                        _buildSectionTitle('Quốc gia'),
                        InkWell(
                          onTap: _selectCountry,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    selectedCountry != null
                                        ? '${selectedCountry.flag} ${selectedCountry.name}'
                                        : 'Chọn quốc gia (Không bắt buộc)',
                                    style: TextStyle(
                                      color: selectedCountry != null
                                          ? Colors.black
                                          : Colors.grey.shade600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_drop_down,
                                  color: Colors.grey,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        _buildSectionTitle('Bộ sách'),
                        seriesAsync.when(
                          data: (series) => DropdownButtonFormField<int?>(
                            initialValue:
                                series.any((s) => s.id == _selectedSeriesId)
                                ? _selectedSeriesId
                                : null,
                            decoration: _inputDecoration(
                              'Không thuộc bộ sách nào',
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('Không thuộc bộ sách nào'),
                              ),
                              ...series.map(
                                (s) => DropdownMenuItem<int?>(
                                  value: s.id,
                                  child: Text(
                                    s.name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _selectedSeriesId = value),
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (error, _) => Text('Lỗi tải bộ sách: $error'),
                        ),
                        const SizedBox(height: 16),

                        // Book Type Selector
                        _buildCategorySelectorHeader(
                          'Dạng sách',
                          () => _showAddCustomCategoryDialog(
                            'dạng sách',
                            (name) => ref
                                .read(bookRepositoryProvider)
                                .addCustomBookType(name),
                            () => ref.invalidate(bookTypesProvider),
                          ),
                        ),
                        bookTypesAsync.when(
                          data: (types) => Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: types
                                .map(
                                  (type) => ChoiceChip(
                                    label: Text(type.name),
                                    selected: _selectedBookTypeId == type.id,
                                    selectedColor: BookColors.primaryLight
                                        .withValues(alpha: 0.3),
                                    onSelected: (selected) {
                                      setState(() {
                                        _selectedBookTypeId = selected
                                            ? type.id
                                            : null;
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (err, _) => Text('Lỗi: $err'),
                        ),
                        const SizedBox(height: 16),

                        // Reading Format Selector
                        _buildCategorySelectorHeader(
                          'Hình thức đọc',
                          () => _showAddCustomCategoryDialog(
                            'hình thức đọc',
                            (name) => ref
                                .read(bookRepositoryProvider)
                                .addCustomReadingFormat(name),
                            () => ref.invalidate(readingFormatsProvider),
                          ),
                        ),
                        readingFormatsAsync.when(
                          data: (formats) => Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: formats
                                .map(
                                  (format) => ChoiceChip(
                                    label: Text(format.name),
                                    selected:
                                        _selectedReadingFormatId == format.id,
                                    selectedColor: BookColors.primaryLight
                                        .withValues(alpha: 0.3),
                                    onSelected: (selected) {
                                      setState(() {
                                        _selectedReadingFormatId = selected
                                            ? format.id
                                            : null;
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (err, _) => Text('Lỗi: $err'),
                        ),
                        const SizedBox(height: 16),

                        // Genres Selector
                        _buildCategorySelectorHeader(
                          'Thể loại (chọn nhiều)',
                          () => _showAddCustomCategoryDialog(
                            'thể loại',
                            (name) => ref
                                .read(bookRepositoryProvider)
                                .addCustomGenre(name),
                            () => ref.invalidate(bookGenresProvider),
                          ),
                        ),
                        genresAsync.when(
                          data: (genres) => Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: genres
                                .map(
                                  (genre) => FilterChip(
                                    label: Text(genre.name),
                                    selected: _selectedGenreIds.contains(
                                      genre.id,
                                    ),
                                    selectedColor: BookColors.primaryLight
                                        .withValues(alpha: 0.3),
                                    onSelected: (selected) {
                                      setState(() {
                                        if (selected) {
                                          _selectedGenreIds.add(genre.id);
                                        } else {
                                          _selectedGenreIds.remove(genre.id);
                                        }
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (err, _) => Text('Lỗi: $err'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- NHÓM 3: THÔNG TIN ĐỌC ---
                  _buildGroupHeader('3. Thông tin đọc'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Status Selector
                        _buildSectionTitle('Trạng thái sách'),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'to_read',
                              label: Text('Nên đọc'),
                              icon: Icon(Icons.bookmark_outline, size: 18),
                            ),
                            ButtonSegment(
                              value: 'reading',
                              label: Text('Đang đọc'),
                              icon: Icon(Icons.menu_book, size: 18),
                            ),
                            ButtonSegment(
                              value: 'completed',
                              label: Text('Đã đọc'),
                              icon: Icon(Icons.check_circle_outline, size: 18),
                            ),
                          ],
                          selected: {_status},
                          onSelectionChanged: (set) {
                            _onStatusChanged(set.first);
                          },
                          style: SegmentedButton.styleFrom(
                            selectedBackgroundColor: BookColors.primary,
                            selectedForegroundColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Page Count
                        _buildSectionTitle('Số trang'),
                        TextFormField(
                          controller: _pageCountController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('Ví dụ: 320'),
                          validator: (val) {
                            if (val != null && val.trim().isNotEmpty) {
                              final num = int.tryParse(val.trim());
                              if (num == null || num <= 0) {
                                return 'Số trang phải là số nguyên dương';
                              }
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Book Source Selector
                        _buildCategorySelectorHeader(
                          'Nguồn đọc',
                          () => _showAddCustomCategoryDialog(
                            'nguồn đọc',
                            (name) => ref
                                .read(bookRepositoryProvider)
                                .addCustomBookSource(name),
                            () => ref.invalidate(bookSourcesProvider),
                          ),
                        ),
                        bookSourcesAsync.when(
                          data: (sources) => Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: sources
                                .map(
                                  (source) => ChoiceChip(
                                    label: Text(source.name),
                                    selected: _selectedSourceId == source.id,
                                    selectedColor: BookColors.primaryLight
                                        .withValues(alpha: 0.3),
                                    onSelected: (selected) {
                                      setState(() {
                                        _selectedSourceId = selected
                                            ? source.id
                                            : null;
                                      });
                                    },
                                  ),
                                )
                                .toList(),
                          ),
                          loading: () => const CircularProgressIndicator(),
                          error: (err, _) => Text('Lỗi: $err'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // --- NHÓM 4: THỜI GIAN ---
                  _buildGroupHeader('4. Thời gian'),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: _cardDecoration(),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Ngày bắt đầu'),
                              InkWell(
                                onTap: () => _selectDate(true),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _startDate != null
                                              ? dateFormat.format(_startDate!)
                                              : 'Chưa chọn',
                                          style: TextStyle(
                                            color: _startDate != null
                                                ? Colors.black
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.calendar_month,
                                        size: 18,
                                        color: BookColors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionTitle('Ngày kết thúc'),
                              InkWell(
                                onTap: () => _selectDate(false),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.grey.shade300,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _endDate != null
                                              ? dateFormat.format(_endDate!)
                                              : 'Chưa chọn',
                                          style: TextStyle(
                                            color: _endDate != null
                                                ? Colors.black
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.calendar_month,
                                        size: 18,
                                        color: BookColors.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Action Buttons
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _saveBook,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BookColors.accent,
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        widget.book == null
                            ? 'Thêm vào tủ sách'
                            : 'Lưu thay đổi',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _buildGroupHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: BookColors.primaryDark,
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.03),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Color(0xFF333333),
        ),
      ),
    );
  }

  Widget _buildCategorySelectorHeader(String title, VoidCallback onAddCustom) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSectionTitle(title),
        TextButton.icon(
          onPressed: onAddCustom,
          icon: const Icon(Icons.add, size: 16, color: BookColors.primary),
          label: const Text(
            'Thêm mới',
            style: TextStyle(fontSize: 12, color: BookColors.primary),
          ),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: BookColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BookColors.primary, width: 1.5),
      ),
    );
  }
}
