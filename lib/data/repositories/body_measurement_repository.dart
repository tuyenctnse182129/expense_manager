import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Variable;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';

class BodyMeasurementRepository {
  BodyMeasurementRepository(this.db);
  final AppDatabase db;
  String _id() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32).toRadixString(16)}';
  int get _now => DateTime.now().millisecondsSinceEpoch;
  List<Variable> _args(List<Object?> values) => values
      .map(
        (v) =>
            v is int ? Variable.withInt(v) : Variable.withString(v.toString()),
      )
      .toList();

  Future<List<Map<String, dynamic>>> groups({
    bool includeHidden = false,
  }) async =>
      (await db
              .customSelect(
                'SELECT * FROM body_metric_groups ${includeHidden ? '' : 'WHERE is_active=1'} ORDER BY sort_order,name',
              )
              .get())
          .map((r) => r.data)
          .toList();
  Future<List<Map<String, dynamic>>> subgroups({String? groupId}) async {
    final rows = await db
        .customSelect(
          'SELECT * FROM body_metric_subgroups ${groupId == null ? '' : 'WHERE group_id=?'} ORDER BY sort_order,name',
          variables: groupId == null ? [] : [Variable.withString(groupId)],
        )
        .get();
    return rows.map((r) => r.data).toList();
  }

  Future<List<Map<String, dynamic>>> metrics({
    String query = '',
    String? groupId,
    String? subgroupId,
    bool includeHidden = false,
    String sort = 'name',
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (!includeHidden) where.add('m.is_active=1 AND g.is_active=1');
    if (query.trim().isNotEmpty) {
      where.add('m.name LIKE ?');
      args.add('%${query.trim()}%');
    }
    if (groupId != null) {
      where.add('m.group_id=?');
      args.add(groupId);
    }
    if (subgroupId != null) {
      where.add('m.subgroup_id=?');
      args.add(subgroupId);
    }
    final order = sort == 'updated'
        ? 'COALESCE((SELECT MAX(s.measured_at) FROM measurement_values v JOIN measurement_sessions s ON s.id=v.session_id WHERE v.metric_id=m.id),0) DESC,m.name'
        : 'g.sort_order,m.sort_order,m.name';
    final rows = await db
        .customSelect(
          'SELECT m.*,g.name AS group_name,g.icon AS group_icon,sg.name AS subgroup_name,sg.icon AS subgroup_icon,(SELECT v.value FROM measurement_values v JOIN measurement_sessions s ON s.id=v.session_id WHERE v.metric_id=m.id ORDER BY s.measured_at DESC,s.created_at DESC LIMIT 1) AS latest_value,(SELECT COALESCE(v.unit,m.unit) FROM measurement_values v JOIN measurement_sessions s ON s.id=v.session_id WHERE v.metric_id=m.id ORDER BY s.measured_at DESC,s.created_at DESC LIMIT 1) AS latest_unit,(SELECT s.measured_at FROM measurement_values v JOIN measurement_sessions s ON s.id=v.session_id WHERE v.metric_id=m.id ORDER BY s.measured_at DESC,s.created_at DESC LIMIT 1) AS latest_at FROM body_metrics m LEFT JOIN body_metric_groups g ON g.id=m.group_id LEFT JOIN body_metric_subgroups sg ON sg.id=m.subgroup_id ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} ORDER BY $order',
          variables: _args(args),
        )
        .get();
    return rows.map((r) => r.data).toList();
  }

  Future<Map<String, dynamic>?> metric(String id) async =>
      (await metrics(includeHidden: true))
          .where((m) => m['id'] == id)
          .firstOrNull;

  Future<void> saveGroup({
    String? id,
    required String name,
    required String icon,
    String? description,
    int sortOrder = 0,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Tên nhóm không được trống');
    final key = id ?? _id(), now = _now;
    await db.customStatement(
      'INSERT INTO body_metric_groups(id,name,icon,is_active,created_at,updated_at,description,sort_order) VALUES(?,?,?,1,?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,icon=excluded.icon,description=excluded.description,sort_order=excluded.sort_order,updated_at=excluded.updated_at',
      [key, name.trim(), icon.trim(), now, now, description, sortOrder],
    );
  }

  Future<void> saveMetric({
    String? id,
    required String groupId,
    String? subgroupId,
    required String name,
    required String icon,
    required String unit,
    String? description,
    int precision = 1,
    int sortOrder = 0,
  }) async {
    if (name.trim().isEmpty ||
        unit.trim().isEmpty ||
        precision < 0 ||
        precision > 6)
      throw ArgumentError('Tên, đơn vị hoặc độ chính xác không hợp lệ');
    final old = id == null ? null : await metric(id);
    if ((groupId == 'body-clothes') != (subgroupId != null)) {
      throw ArgumentError(
        'Trang phục cần nhóm con; nhóm khác không dùng nhóm con',
      );
    }
    if (subgroupId != null &&
        !(await subgroups(groupId: groupId))
            .any((s) => s['id'] == subgroupId)) {
      throw ArgumentError('Nhóm con không hợp lệ');
    }
    if (old != null && old['unit'] != unit.trim()) {
      final used = await db
          .customSelect(
            'SELECT 1 FROM measurement_values WHERE metric_id=? LIMIT 1',
            variables: [Variable.withString(id!)],
          )
          .get();
      if (used.isNotEmpty)
        throw StateError(
          'Chỉ số đã có lịch sử. Hãy tạo chỉ số mới để dùng đơn vị khác.',
        );
    }
    final key = id ?? _id(), now = _now;
    await db.customStatement(
      'INSERT INTO body_metrics(id,group_id,name,icon,unit,is_active,created_at,updated_at,description,sort_order,precision,subgroup_id) VALUES(?,?,?,?,?,1,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET group_id=excluded.group_id,subgroup_id=excluded.subgroup_id,name=excluded.name,icon=excluded.icon,unit=excluded.unit,description=excluded.description,sort_order=excluded.sort_order,precision=excluded.precision,updated_at=excluded.updated_at',
      [
        key,
        groupId,
        name.trim(),
        icon.trim(),
        unit.trim(),
        now,
        now,
        description,
        sortOrder,
        precision,
        subgroupId,
      ],
    );
  }

  Future<void> saveSubgroup({
    String? id,
    required String name,
    required String icon,
    int sortOrder = 0,
  }) async {
    if (name.trim().isEmpty)
      throw ArgumentError('Tên nhóm con không được trống');
    final now = _now;
    await db.customStatement(
      'INSERT INTO body_metric_subgroups(id,group_id,name,icon,is_active,sort_order,created_at,updated_at) VALUES(?,?,?,?,1,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,icon=excluded.icon,sort_order=excluded.sort_order,updated_at=excluded.updated_at',
      [
        id ?? _id(),
        'body-clothes',
        name.trim(),
        icon.trim(),
        sortOrder,
        now,
        now,
      ],
    );
  }

  Future<void> deleteCatalogItem(String table, String id) async {
    if (!{
      'body_metric_groups',
      'body_metric_subgroups',
      'body_metrics',
    }.contains(table))
      throw ArgumentError(table);
    await db.transaction(() async {
      final metricIds = table == 'body_metrics'
          ? [id]
          : (await db
                    .customSelect(
                      table == 'body_metric_groups'
                          ? 'SELECT id FROM body_metrics WHERE group_id=?'
                          : 'SELECT id FROM body_metrics WHERE subgroup_id=?',
                      variables: [Variable.withString(id)],
                    )
                    .get())
                .map((r) => r.read<String>('id'))
                .toList();
      for (final metricId in metricIds) {
        await db.customStatement(
          'DELETE FROM measurement_values WHERE metric_id=?',
          [metricId],
        );
        await db.customStatement(
          'DELETE FROM measurement_preset_items WHERE metric_id=?',
          [metricId],
        );
        await db.customStatement(
          'DELETE FROM body_metric_guides WHERE metric_id=?',
          [metricId],
        );
        await db.customStatement('DELETE FROM body_metrics WHERE id=?', [
          metricId,
        ]);
      }
      await db.customStatement(
        'DELETE FROM measurement_sessions WHERE id NOT IN (SELECT session_id FROM measurement_values)',
      );
      if (table == 'body_metric_groups')
        await db.customStatement(
          'DELETE FROM body_metric_subgroups WHERE group_id=?',
          [id],
        );
      if (table != 'body_metrics')
        await db.customStatement('DELETE FROM $table WHERE id=?', [id]);
    });
  }

  Future<void> setActive(String table, String id, bool active) async {
    if (!{
      'body_metric_groups',
      'body_metrics',
      'measurement_presets',
    }.contains(table))
      throw ArgumentError(table);
    await db.customStatement(
      'UPDATE $table SET is_active=?,updated_at=? WHERE id=?',
      [active ? 1 : 0, _now, id],
    );
  }

  Future<List<Map<String, dynamic>>> history(String metricId) async =>
      (await db
              .customSelect(
                'SELECT v.*,s.measured_at,s.note AS session_note,COALESCE(v.unit,m.unit) AS display_unit FROM measurement_values v JOIN measurement_sessions s ON s.id=v.session_id JOIN body_metrics m ON m.id=v.metric_id WHERE v.metric_id=? ORDER BY s.measured_at DESC,s.created_at DESC',
                variables: [Variable.withString(metricId)],
              )
              .get())
          .map((r) => r.data)
          .toList();
  Future<String> saveSession({
    String? id,
    required DateTime measuredAt,
    String? note,
    required Map<String, double?> values,
  }) async {
    final entries = values.entries.where((e) => e.value != null).toList();
    if (entries.isEmpty) throw ArgumentError('Nhập ít nhất một giá trị');
    for (final e in entries) {
      if (!e.value!.isFinite || e.value! <= 0)
        throw ArgumentError('Giá trị phải là số dương hợp lệ');
    }
    final key = id ?? _id(), now = _now;
    await db.transaction(() async {
      await db.customStatement(
        'INSERT INTO measurement_sessions(id,measured_at,note,created_at,updated_at) VALUES(?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET measured_at=excluded.measured_at,note=excluded.note,updated_at=excluded.updated_at',
        [key, measuredAt.millisecondsSinceEpoch, note, now, now],
      );
      for (final e in entries) {
        final m = await metric(e.key);
        if (m == null) throw ArgumentError('Chỉ số không tồn tại');
        await db.customStatement(
          'INSERT INTO measurement_values(id,session_id,metric_id,value,created_at,updated_at,unit) VALUES(?,?,?,?,?,?,?) ON CONFLICT(session_id,metric_id) DO UPDATE SET value=excluded.value,unit=excluded.unit,updated_at=excluded.updated_at',
          [_id(), key, e.key, e.value, now, now, m['unit']],
        );
      }
    });
    return key;
  }

  Future<void> updateValue({
    required String valueId,
    required double value,
    required DateTime measuredAt,
    String? note,
  }) async {
    if (!value.isFinite || value <= 0)
      throw ArgumentError('Giá trị không hợp lệ');
    await db.transaction(() async {
      final row = await db
          .customSelect(
            'SELECT session_id FROM measurement_values WHERE id=?',
            variables: [Variable.withString(valueId)],
          )
          .getSingle();
      final session = row.read<String>('session_id');
      final count = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM measurement_values WHERE session_id=?',
            variables: [Variable.withString(session)],
          )
          .getSingle();
      if (count.read<int>('n') > 1) {
        final newSession = _id(), now = _now;
        await db.customStatement(
          'INSERT INTO measurement_sessions(id,measured_at,note,created_at,updated_at) VALUES(?,?,?,?,?)',
          [newSession, measuredAt.millisecondsSinceEpoch, note, now, now],
        );
        await db.customStatement(
          'UPDATE measurement_values SET session_id=?,value=?,updated_at=? WHERE id=?',
          [newSession, value, now, valueId],
        );
      } else {
        await db.customStatement(
          'UPDATE measurement_values SET value=?,updated_at=? WHERE id=?',
          [value, _now, valueId],
        );
        await db.customStatement(
          'UPDATE measurement_sessions SET measured_at=?,note=?,updated_at=? WHERE id=?',
          [measuredAt.millisecondsSinceEpoch, note, _now, session],
        );
      }
    });
  }

  Future<void> deleteValue(String id) async {
    await db.transaction(() async {
      final row = await db
          .customSelect(
            'SELECT session_id FROM measurement_values WHERE id=?',
            variables: [Variable.withString(id)],
          )
          .getSingleOrNull();
      if (row == null) return;
      final session = row.read<String>('session_id');
      await db.customStatement('DELETE FROM measurement_values WHERE id=?', [
        id,
      ]);
      final remaining = await db
          .customSelect(
            'SELECT 1 FROM measurement_values WHERE session_id=? LIMIT 1',
            variables: [Variable.withString(session)],
          )
          .get();
      if (remaining.isEmpty)
        await db.customStatement(
          'DELETE FROM measurement_sessions WHERE id=?',
          [session],
        );
    });
  }

  Future<void> deleteSession(String id) async =>
      db.customStatement('DELETE FROM measurement_sessions WHERE id=?', [id]);

  Future<List<Map<String, dynamic>>> presets({
    bool includeHidden = false,
  }) async =>
      (await db
              .customSelect(
                'SELECT * FROM measurement_presets ${includeHidden ? '' : 'WHERE is_active=1'} ORDER BY sort_order,name',
              )
              .get())
          .map((r) => r.data)
          .toList();
  Future<List<String>> presetMetricIds(String id) async =>
      (await db
              .customSelect(
                'SELECT metric_id FROM measurement_preset_items WHERE preset_id=? ORDER BY sort_order',
                variables: [Variable.withString(id)],
              )
              .get())
          .map((r) => r.read<String>('metric_id'))
          .toList();
  Future<void> savePreset({
    String? id,
    required String name,
    required String icon,
    required List<String> metricIds,
    int sortOrder = 0,
  }) async {
    if (name.trim().isEmpty) throw ArgumentError('Tên preset không được trống');
    final key = id ?? _id(), now = _now;
    await db.transaction(() async {
      await db.customStatement(
        'INSERT INTO measurement_presets(id,name,icon,is_active,created_at,updated_at,sort_order) VALUES(?,?,?,1,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name,icon=excluded.icon,sort_order=excluded.sort_order,updated_at=excluded.updated_at',
        [key, name.trim(), icon.trim(), now, now, sortOrder],
      );
      await db.customStatement(
        'DELETE FROM measurement_preset_items WHERE preset_id=?',
        [key],
      );
      for (var i = 0; i < metricIds.length; i++)
        await db.customStatement(
          'INSERT INTO measurement_preset_items(preset_id,metric_id,sort_order) VALUES(?,?,?)',
          [key, metricIds[i], i],
        );
    });
  }

  Future<Map<String, dynamic>?> guide(String metricId) async =>
      (await db
              .customSelect(
                'SELECT * FROM body_metric_guides WHERE metric_id=? LIMIT 1',
                variables: [Variable.withString(metricId)],
              )
              .getSingleOrNull())
          ?.data;
  Future<void> updateGuideText({
    required String metricId,
    required String steps,
    required String tips,
  }) async {
    await db.customStatement(
      'UPDATE body_metric_guides SET steps=?,tips=?,updated_at=? WHERE metric_id=?',
      [steps, tips, _now, metricId],
    );
  }

  Future<void> saveGuide({
    required String metricId,
    required String title,
    required String content,
    String? tools,
    String? posture,
    String? placement,
    String? steps,
    String? tips,
    String? imageSource,
    String? imagePath,
    String? imageUrl,
  }) async {
    final now = _now;
    await db.customStatement(
      'INSERT INTO body_metric_guides(id,metric_id,title,content,created_at,updated_at,tools,posture,placement,steps,tips,image_source,image_path,image_url) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(metric_id) DO UPDATE SET title=excluded.title,content=excluded.content,updated_at=excluded.updated_at,tools=excluded.tools,posture=excluded.posture,placement=excluded.placement,steps=excluded.steps,tips=excluded.tips,image_source=excluded.image_source,image_path=excluded.image_path,image_url=excluded.image_url',
      [
        'guide-$metricId',
        metricId,
        title,
        content,
        now,
        now,
        tools,
        posture,
        placement,
        steps,
        tips,
        imageSource,
        imagePath,
        imageUrl,
      ],
    );
  }

  Future<String?> pickGuideImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null) return null;
    final source = result.files.single.path;
    if (source == null || !await File(source).exists())
      throw StateError('Không truy cập được ảnh đã chọn');
    final ext = p.extension(source).toLowerCase();
    if (!{'.jpg', '.jpeg', '.png', '.webp', '.gif', '.heic'}.contains(ext))
      throw FormatException('Định dạng ảnh không được hỗ trợ');
    final root = await getApplicationSupportDirectory();
    final folder = Directory(p.join(root.path, 'momoji', 'body_guides'));
    await folder.create(recursive: true);
    final relative = p.join('momoji', 'body_guides', '${_id()}$ext');
    await File(source).copy(p.join(root.path, relative));
    return relative;
  }

  Future<File?> guideImage(String? relative) async {
    if (relative == null) return null;
    try {
      final root = await getApplicationSupportDirectory();
      final file = File(p.join(root.path, relative));
      return await file.exists() ? file : null;
    } catch (_) {
      return null;
    }
  }
}

final bodyMeasurementRepositoryProvider = Provider<BodyMeasurementRepository>(
  (ref) => BodyMeasurementRepository(ref.watch(databaseProvider)),
);
