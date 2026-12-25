import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/data/repositories/measurement_analytics_repository.dart';
import 'package:expense_manager/features/notebook/domain/measurement_period.dart';

void main() {
  test('week starts Monday and ends before next Monday', () {
    final now = DateTime(2026, 12, 24, 12);
    final period = MeasurementPeriod.week;
    expect(
      period.containsEpoch(DateTime(2026, 12, 21).millisecondsSinceEpoch, now),
      isTrue,
    );
    expect(
      period.containsEpoch(
        DateTime(2026, 12, 20, 23, 59, 59, 999).millisecondsSinceEpoch,
        now,
      ),
      isFalse,
    );
    expect(
      period.containsEpoch(
        DateTime(2026, 12, 27, 23, 59, 59, 999).millisecondsSinceEpoch,
        now,
      ),
      isTrue,
    );
    expect(
      period.containsEpoch(DateTime(2026, 12, 28).millisecondsSinceEpoch, now),
      isFalse,
    );
  });

  test('month and year use exclusive next-period boundary', () {
    final now = DateTime(2026, 12, 24);
    expect(
      MeasurementPeriod.month.containsEpoch(
        DateTime(2026, 12, 1).millisecondsSinceEpoch,
        now,
      ),
      isTrue,
    );
    expect(
      MeasurementPeriod.month.containsEpoch(
        DateTime(2027, 1, 1).millisecondsSinceEpoch,
        now,
      ),
      isFalse,
    );
    expect(
      MeasurementPeriod.year.containsEpoch(
        DateTime(2026, 1, 1).millisecondsSinceEpoch,
        now,
      ),
      isTrue,
    );
    expect(
      MeasurementPeriod.year.containsEpoch(
        DateTime(2027, 1, 1).millisecondsSinceEpoch,
        now,
      ),
      isFalse,
    );
    expect(
      MeasurementPeriod.all.containsEpoch(
        DateTime(1900).millisecondsSinceEpoch,
        now,
      ),
      isTrue,
    );
  });

  test('statistics query uses the same exclusive boundary', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    final now = DateTime(2026, 12, 24);
    final bounds = MeasurementPeriod.week.bounds(now);
    final start = bounds.start!.millisecondsSinceEpoch;
    final end = bounds.endExclusive!.millisecondsSinceEpoch;
    for (final (id, time) in [
      ('before', start - 1),
      ('inside', start),
      ('end', end),
    ]) {
      await db.customStatement(
        'INSERT INTO measurement_sessions(id,measured_at,created_at,updated_at) VALUES(?,?,1,1)',
        [id, time],
      );
      await db.customStatement(
        'INSERT INTO measurement_values(id,session_id,metric_id,value,created_at,updated_at) VALUES(?,?,?,1,1,1)',
        [id, id, 'metric-height'],
      );
    }
    final result = await MeasurementAnalyticsRepository(db).metricStats(
      'metric-height',
      MeasurementRange(bounds.start, bounds.endExclusive, endExclusive: true),
    );
    expect(result['count'], 1);
    expect((result['points'] as List).single['id'], 'inside');
  });
}
