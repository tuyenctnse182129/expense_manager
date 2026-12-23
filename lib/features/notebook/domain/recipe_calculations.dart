class RecipeCalculations {
  RecipeCalculations._();

  static int? totalDurationSeconds(Iterable<Map<String, Object?>> steps) {
    var seconds = 0.0;
    var valid = false;
    for (final step in steps) {
      final value = (step['time_value'] as num?)?.toDouble();
      if (value == null || !value.isFinite || value <= 0) continue;
      final unit = (step['time_unit'] as String? ?? 'minute').toLowerCase();
      final factor = switch (unit) {
        'hour' || 'hours' || 'h' || 'giờ' => 3600,
        'minute' || 'minutes' || 'm' || 'phút' => 60,
        'second' || 'seconds' || 's' || 'giây' => 1,
        _ => 0,
      };
      if (factor == 0) continue;
      seconds += value * factor;
      valid = true;
    }
    return valid ? seconds.round() : null;
  }

  static String formatDuration(int? seconds) {
    if (seconds == null || seconds <= 0) return 'Chưa có thời gian';
    final hours = seconds ~/ 3600;
    final minutes = seconds % 3600 ~/ 60;
    final remainingSeconds = seconds % 60;
    return [
      if (hours > 0) '${hours}h',
      if (minutes > 0) '$minutes phút',
      if (remainingSeconds > 0) '$remainingSeconds giây',
    ].join(' ');
  }

  static double? scaleQuantity({
    required double? quantity,
    required double originalServings,
    required double newServings,
  }) {
    if (quantity == null || originalServings <= 0 || newServings <= 0)
      return quantity;
    return quantity * newServings / originalServings;
  }

  static Map<String, double> totalMinutes(
    Iterable<Map<String, Object?>> steps,
  ) {
    final totals = <String, double>{
      'work': 0,
      'wait': 0,
      'cook': 0,
      'chill': 0,
      'other': 0,
    };
    for (final step in steps) {
      final type = step['time_type'] as String?;
      final value = (step['time_value'] as num?)?.toDouble();
      if (type == null || value == null || value < 0) continue;
      final unit = (step['time_unit'] as String? ?? 'minute').toLowerCase();
      final minutes = switch (unit) {
        'hour' || 'hours' || 'h' || 'giờ' => value * 60,
        'second' || 'seconds' || 's' || 'giây' => value / 60,
        _ => value,
      };
      totals[type] = (totals[type] ?? 0) + minutes;
    }
    return totals;
  }
}
