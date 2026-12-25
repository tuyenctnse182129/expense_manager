import 'package:drift/drift.dart' show Variable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';

class MeasurementRange {
  MeasurementRange(this.start, this.end, {this.endExclusive = false})
    : assert(start == null || end == null || !start.isAfter(end));
  final DateTime? start;
  final DateTime? end;
  final bool endExclusive;
  List<Variable> get variables => [
    if (start != null) Variable.withInt(start!.millisecondsSinceEpoch),
    if (end != null) Variable.withInt(end!.millisecondsSinceEpoch),
  ];
  String where(String column) => [
    if (start != null) '$column>=?',
    if (end != null) '$column${endExclusive ? '<' : '<='}?',
  ].join(' AND ');
}

class MeasurementAnalyticsRepository {
  MeasurementAnalyticsRepository(this.db);
  final AppDatabase db;
  static const _active = 'm.is_active=1 AND g.is_active=1';
  Future<Map<String, dynamic>> overview() async {
    final counts = await db
        .customSelect(
          'SELECT (SELECT COUNT(DISTINCT s.id) FROM measurement_sessions s JOIN measurement_values v ON v.session_id=s.id JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id WHERE $_active) AS sessions,(SELECT COUNT(*) FROM body_metrics m JOIN body_metric_groups g ON g.id=m.group_id WHERE $_active) AS metrics,(SELECT MAX(s.measured_at) FROM measurement_sessions s JOIN measurement_values v ON v.session_id=s.id JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id WHERE $_active) AS latest_at',
        )
        .getSingle();
    final rows = await db
        .customSelect(
          'WITH ranked AS (SELECT m.id,m.name,m.icon,m.unit,m.precision,g.name AS group_name,sg.name AS subgroup_name,v.value,COALESCE(v.unit,m.unit) AS measured_unit,s.measured_at,ROW_NUMBER() OVER(PARTITION BY m.id ORDER BY s.measured_at DESC,s.created_at DESC,v.id DESC) AS rn FROM body_metrics m JOIN body_metric_groups g ON g.id=m.group_id LEFT JOIN body_metric_subgroups sg ON sg.id=m.subgroup_id JOIN measurement_values v ON v.metric_id=m.id JOIN measurement_sessions s ON s.id=v.session_id WHERE $_active) SELECT id,name,icon,unit,precision,group_name,subgroup_name,MAX(CASE WHEN rn=1 THEN value END) AS latest_value,MAX(CASE WHEN rn=1 THEN measured_unit END) AS latest_unit,MAX(CASE WHEN rn=1 THEN measured_at END) AS latest_at,MAX(CASE WHEN rn=2 THEN value END) AS previous_value FROM ranked WHERE rn<=2 GROUP BY id,name,icon,unit,precision,group_name,subgroup_name ORDER BY group_name,subgroup_name,name',
        )
        .get();
    return {...counts.data, 'latest': rows.map((r) => r.data).toList()};
  }

  Future<List<Map<String, dynamic>>> trackedMetrics() async =>
      (await db
              .customSelect(
                'SELECT m.id,m.name,m.icon,m.unit,m.precision,g.id AS group_id,g.name AS group_name,g.icon AS group_icon,sg.id AS subgroup_id,sg.name AS subgroup_name,sg.icon AS subgroup_icon FROM body_metrics m JOIN body_metric_groups g ON g.id=m.group_id LEFT JOIN body_metric_subgroups sg ON sg.id=m.subgroup_id WHERE $_active ORDER BY g.sort_order,sg.sort_order,m.sort_order,m.name',
              )
              .get())
          .map((r) => r.data)
          .toList();
  Future<List<Map<String, dynamic>>> series(
    String metricId,
    MeasurementRange range,
  ) async {
    final rows = await db
        .customSelect(
          'SELECT v.id,v.session_id,v.value,COALESCE(v.unit,m.unit) AS unit,s.measured_at,s.note FROM measurement_values v JOIN measurement_sessions s ON s.id=v.session_id JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id WHERE $_active AND v.metric_id=? ${range.where('s.measured_at').isEmpty ? '' : 'AND ${range.where('s.measured_at')}'} ORDER BY s.measured_at,s.created_at,v.id',
          variables: [Variable.withString(metricId), ...range.variables],
        )
        .get();
    return rows.map((r) => r.data).toList();
  }

  Future<Map<String, dynamic>> metricStats(
    String metricId,
    MeasurementRange range,
  ) async {
    final points = await series(metricId, range);
    if (points.isEmpty) return {'count': 0, 'points': points};
    final values = points.map((p) => (p['value'] as num).toDouble()).toList();
    final sum = values.fold<double>(0, (a, b) => a + b);
    return {
      'count': values.length,
      'latest': points.last,
      'previous': points.length > 1 ? points[points.length - 2] : null,
      'min': values.reduce((a, b) => a < b ? a : b),
      'max': values.reduce((a, b) => a > b ? a : b),
      'average': sum / values.length,
      'points': points,
    };
  }

  Future<List<Map<String, dynamic>>> sessions({int limit = 100}) async =>
      (await db
              .customSelect(
                'SELECT DISTINCT s.id,s.measured_at,s.note FROM measurement_sessions s JOIN measurement_values v ON v.session_id=s.id JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id WHERE $_active ORDER BY s.measured_at DESC,s.created_at DESC LIMIT ?',
                variables: [Variable.withInt(limit)],
              )
              .get())
          .map((r) => r.data)
          .toList();
  Future<List<Map<String, dynamic>>> compareSessions(
    String first,
    String second,
    List<String> metricIds,
  ) async {
    if (metricIds.isEmpty) return [];
    final rows = await db
        .customSelect(
          'SELECT m.id,m.name,m.icon,m.unit,s.id AS session_id,s.measured_at,v.value,COALESCE(v.unit,m.unit) AS measured_unit FROM measurement_values v JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id JOIN measurement_sessions s ON s.id=v.session_id WHERE $_active AND s.id IN (?,?) ORDER BY m.name',
          variables: [Variable.withString(first), Variable.withString(second)],
        )
        .get();
    return _compare(rows.map((r) => r.data).toList(), first, second, metricIds);
  }

  Future<List<Map<String, dynamic>>> compareTimes(
    DateTime first,
    DateTime second,
    List<String> metricIds,
  ) async {
    if (metricIds.isEmpty) return [];
    final rows = await db
        .customSelect(
          'SELECT m.id,m.name,m.icon,m.unit,s.measured_at,v.value,COALESCE(v.unit,m.unit) AS measured_unit FROM measurement_values v JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id JOIN measurement_sessions s ON s.id=v.session_id WHERE $_active AND s.measured_at<=? AND m.id IN (${List.filled(metricIds.length, '?').join(',')}) ORDER BY s.measured_at DESC,s.created_at DESC',
          variables: [
            Variable.withInt(
              first.isAfter(second)
                  ? first.millisecondsSinceEpoch
                  : second.millisecondsSinceEpoch,
            ),
            ...metricIds.map(Variable.withString),
          ],
        )
        .get();
    final a = <String, Map<String, dynamic>>{},
        b = <String, Map<String, dynamic>>{};
    for (final row in rows.map((r) => r.data)) {
      final id = row['id'] as String;
      if (!metricIds.contains(id)) continue;
      final at = row['measured_at'] as int;
      if (at <= first.millisecondsSinceEpoch) a.putIfAbsent(id, () => row);
      if (at <= second.millisecondsSinceEpoch) b.putIfAbsent(id, () => row);
    }
    return _pairs(a, b, metricIds);
  }

  Future<List<Map<String, dynamic>>> compareRanges(
    MeasurementRange first,
    MeasurementRange second,
    List<String> metricIds,
  ) async {
    if (metricIds.isEmpty) return [];
    final a = first.where('s.measured_at').isEmpty
        ? '1=1'
        : first.where('s.measured_at');
    final b = second.where('s.measured_at').isEmpty
        ? '1=1'
        : second.where('s.measured_at');
    final rows = await db
        .customSelect(
          'SELECT m.id,m.name,m.icon,m.unit,AVG(CASE WHEN $a THEN v.value END) AS first_value,AVG(CASE WHEN $b THEN v.value END) AS second_value,MAX(CASE WHEN $a THEN s.measured_at END) AS first_at,MAX(CASE WHEN $b THEN s.measured_at END) AS second_at FROM measurement_values v JOIN body_metrics m ON m.id=v.metric_id JOIN body_metric_groups g ON g.id=m.group_id JOIN measurement_sessions s ON s.id=v.session_id WHERE $_active AND m.id IN (${List.filled(metricIds.length, '?').join(',')}) GROUP BY m.id,m.name,m.icon,m.unit',
          variables: [
            ...first.variables,
            ...second.variables,
            ...first.variables,
            ...second.variables,
            ...metricIds.map(Variable.withString),
          ],
        )
        .get();
    return [
      for (final row in rows)
        if (row.data['first_value'] != null && row.data['second_value'] != null)
          {
            ...row.data,
            'difference':
                (row.data['second_value'] as num).toDouble() -
                (row.data['first_value'] as num).toDouble(),
            'comparison': 'average',
          },
    ];
  }

  List<Map<String, dynamic>> _compare(
    List<Map<String, dynamic>> rows,
    String first,
    String second,
    List<String> ids,
  ) {
    final a = <String, Map<String, dynamic>>{},
        b = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      final id = row['id'] as String;
      if (!ids.contains(id)) continue;
      if (row['session_id'] == first) a[id] = row;
      if (row['session_id'] == second) b[id] = row;
    }
    return _pairs(a, b, ids);
  }

  List<Map<String, dynamic>> _pairs(
    Map<String, Map<String, dynamic>> a,
    Map<String, Map<String, dynamic>> b,
    List<String> ids,
  ) => [
    for (final id in ids)
      if (a[id] != null &&
          b[id] != null &&
          a[id]!['measured_unit'] == b[id]!['measured_unit'])
        {
          ...a[id]!,
          'first_value': a[id]!['value'],
          'second_value': b[id]!['value'],
          'difference':
              (b[id]!['value'] as num).toDouble() -
              (a[id]!['value'] as num).toDouble(),
          'first_at': a[id]!['measured_at'],
          'second_at': b[id]!['measured_at'],
        },
  ];
}

final measurementAnalyticsRepositoryProvider =
    Provider<MeasurementAnalyticsRepository>(
      (ref) => MeasurementAnalyticsRepository(ref.watch(databaseProvider)),
    );
