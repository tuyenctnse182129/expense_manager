enum MeasurementPeriod { all, week, month, year }

extension MeasurementPeriodDetails on MeasurementPeriod {
  String get label => switch (this) {
    MeasurementPeriod.all => 'Tất cả',
    MeasurementPeriod.week => 'Tuần này',
    MeasurementPeriod.month => 'Tháng này',
    MeasurementPeriod.year => 'Năm này',
  };

  ({DateTime? start, DateTime? endExclusive}) bounds(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (this) {
      MeasurementPeriod.all => (start: null, endExclusive: null),
      MeasurementPeriod.week => (
        start: today.subtract(Duration(days: today.weekday - DateTime.monday)),
        endExclusive: today.add(Duration(days: 8 - today.weekday)),
      ),
      MeasurementPeriod.month => (
        start: DateTime(now.year, now.month),
        endExclusive: DateTime(now.year, now.month + 1),
      ),
      MeasurementPeriod.year => (
        start: DateTime(now.year),
        endExclusive: DateTime(now.year + 1),
      ),
    };
  }

  bool containsEpoch(int epoch, DateTime now) {
    final range = bounds(now);
    return (range.start == null ||
            epoch >= range.start!.millisecondsSinceEpoch) &&
        (range.endExclusive == null ||
            epoch < range.endExclusive!.millisecondsSinceEpoch);
  }
}
