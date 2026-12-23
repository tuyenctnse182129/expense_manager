class BookUtils {
  BookUtils._();

  /// Calculates reading days count inclusive of start and end days.
  /// Formula: (endDate - startDate).inDays + 1
  /// - For 'reading': uses DateTime.now() if endDate is null.
  /// - For 'completed': uses endDate (or DateTime.now() if missing).
  /// - For 'to_read': returns null.
  /// Returns null if [startDate] is missing or if status is 'to_read'.
  static int? calculateReadingDays({
    required DateTime? startDate,
    required DateTime? endDate,
    required String status,
  }) {
    if (status == 'to_read' || startDate == null) return null;

    final startOfDay = DateTime(startDate.year, startDate.month, startDate.day);

    DateTime targetEnd;
    if (status == 'reading') {
      targetEnd = DateTime.now();
    } else if (status == 'completed') {
      targetEnd = endDate ?? DateTime.now();
    } else {
      return null;
    }

    final endOfDay = DateTime(targetEnd.year, targetEnd.month, targetEnd.day);

    if (endOfDay.isBefore(startOfDay)) {
      return 1;
    }

    return endOfDay.difference(startOfDay).inDays + 1;
  }

  /// Formats reading days count into readable Vietnamese string.
  static String formatReadingDays(int? days) {
    if (days == null) return 'Chưa có dữ liệu';
    if (days <= 0) return '1 ngày';
    return '$days ngày';
  }

  /// Checks if [date] is in the future (after today).
  static bool isFutureDate(DateTime date) {
    final now = DateTime.now();
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    return date.isAfter(todayEnd);
  }

  /// Checks if [endDate] is strictly before [startDate] (ignoring time).
  static bool isEndDateBeforeStartDate(DateTime startDate, DateTime endDate) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.isBefore(start);
  }
}
