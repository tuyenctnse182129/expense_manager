import 'package:flutter/material.dart';

class MeasurementHistory extends StatefulWidget {
  const MeasurementHistory({
    super.key,
    required this.rows,
    required this.limit,
    required this.title,
    required this.itemBuilder,
    this.selectedId,
    this.trailing,
  });

  final List<Map<String, dynamic>> rows; // newest first
  final int limit;
  final String title;
  final String? selectedId;
  final Widget? trailing;
  final Widget Function(BuildContext, Map<String, dynamic>) itemBuilder;

  @override
  State<MeasurementHistory> createState() => _MeasurementHistoryState();
}

class _MeasurementHistoryState extends State<MeasurementHistory> {
  bool expanded = false;
  final selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    expanded = _selectedIndex() >= widget.limit;
    if (widget.selectedId != null) _scrollToSelected();
  }

  int _selectedIndex() =>
      widget.rows.indexWhere((r) => r['id'] == widget.selectedId);

  void _scrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || selectedKey.currentContext == null) return;
      Scrollable.ensureVisible(
        selectedKey.currentContext!,
        duration: const Duration(milliseconds: 300),
        alignment: .25,
      );
    });
  }

  @override
  void didUpdateWidget(covariant MeasurementHistory oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedId != null &&
        widget.selectedId != oldWidget.selectedId) {
      final index = _selectedIndex();
      if (index >= widget.limit) expanded = true;
      _scrollToSelected();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = expanded ? widget.rows : widget.rows.take(widget.limit);
    return TapRegion(
      onTapOutside: (_) {
        if (expanded) setState(() => expanded = false);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: const Color(0xFF8C63DA)),
                ),
              ),
              if (widget.trailing != null) widget.trailing!,
            ],
          ),
          for (final row in visible)
            KeyedSubtree(
              key: row['id'] == widget.selectedId
                  ? selectedKey
                  : ValueKey(row['id']),
              child: ColoredBox(
                color: row['id'] == widget.selectedId
                    ? const Color(0x228C63DA)
                    : Colors.transparent,
                child: widget.itemBuilder(context, row),
              ),
            ),
          if (widget.rows.length > widget.limit && !expanded)
            Center(
              child: TextButton(
                onPressed: () => setState(() => expanded = true),
                child: const Text('<<Xem thêm>>'),
              ),
            ),
        ],
      ),
    );
  }
}
