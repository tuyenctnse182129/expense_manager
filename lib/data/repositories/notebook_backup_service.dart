import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';
import '../../core/database/ingredient_catalog.dart';
import '../../core/database/legacy_catalog_cleanup_v21.dart';
import '../../core/database/remove_dry_food_v22.dart';
import '../../core/database/body_metric_catalog_v23.dart';
import '../../core/database/body_metric_guides_v24.dart';

class NotebookBackupPreview {
  const NotebookBackupPreview(
    this.createdAt,
    this.schemaVersion,
    this.rows,
    this.files,
  );
  final DateTime createdAt;
  final int schemaVersion;
  final int rows;
  final int files;
}

class NotebookBackupService {
  NotebookBackupService(this.db, {Directory? supportDirectory})
    : _supportDirectory = supportDirectory;
  final AppDatabase db;
  final Directory? _supportDirectory;
  Future<Directory> get _root async =>
      _supportDirectory ?? getApplicationSupportDirectory();
  static const formatVersion = 1;
  static const tables = <String>[
    'recipe_categories',
    'ingredient_groups',
    'ingredient_categories',
    'ingredients',
    'measurement_units',
    'measurement_unit_groups',
    'recipe_tags',
    'media_assets',
    'body_metric_groups',
    'body_metric_subgroups',
    'body_metrics',
    'measurement_presets',
    'recipes',
    'ingredient_groups_by_recipe',
    'recipe_ingredients',
    'recipe_steps',
    'recipe_recipe_tags',
    'recipe_media',
    'recipe_step_media',
    'body_metric_guides',
    'measurement_sessions',
    'measurement_values',
    'measurement_preset_items',
  ];
  static const deleteOrder = <String>[
    'recipe_recipe_tags',
    'recipe_step_media',
    'recipe_media',
    'recipe_ingredients',
    'recipe_steps',
    'ingredient_groups_by_recipe',
    'body_metric_guides',
    'measurement_values',
    'measurement_preset_items',
    'recipes',
    'recipe_tags',
    'media_assets',
    'measurement_sessions',
    'measurement_presets',
    'body_metrics',
    'body_metric_subgroups',
    'body_metric_groups',
    'ingredients',
    'ingredient_categories',
    'ingredient_groups',
    'measurement_units',
    'measurement_unit_groups',
    'recipe_categories',
  ];
  static const references = <String, List<(String, String)>>{
    'recipe_categories': [('parent_id', 'recipe_categories')],
    'ingredients': [('group_id', 'ingredient_groups')],
    'ingredient_categories': [('parent_id', 'ingredient_categories')],
    'body_metric_subgroups': [('group_id', 'body_metric_groups')],
    'body_metrics': [
      ('group_id', 'body_metric_groups'),
      ('subgroup_id', 'body_metric_subgroups'),
    ],
    'recipes': [
      ('category_id', 'recipe_categories'),
      ('cover_media_id', 'media_assets'),
    ],
    'ingredient_groups_by_recipe': [('recipe_id', 'recipes')],
    'recipe_ingredients': [
      ('recipe_id', 'recipes'),
      ('group_id', 'ingredient_groups_by_recipe'),
      ('ingredient_id', 'ingredients'),
      ('dm1_id', 'ingredient_categories'),
      ('dm2_id', 'ingredient_categories'),
      ('dm3_id', 'ingredient_categories'),
      ('unit_id', 'measurement_units'),
    ],
    'recipe_steps': [('recipe_id', 'recipes')],
    'recipe_recipe_tags': [('recipe_id', 'recipes'), ('tag_id', 'recipe_tags')],
    'recipe_media': [('recipe_id', 'recipes'), ('media_id', 'media_assets')],
    'recipe_step_media': [
      ('step_id', 'recipe_steps'),
      ('media_id', 'media_assets'),
    ],
    'body_metric_guides': [('metric_id', 'body_metrics')],
    'measurement_values': [
      ('session_id', 'measurement_sessions'),
      ('metric_id', 'body_metrics'),
    ],
    'measurement_preset_items': [
      ('preset_id', 'measurement_presets'),
      ('metric_id', 'body_metrics'),
    ],
  };

  String _hash(List<int> bytes) => sha256.convert(bytes).toString();
  bool _safePath(String value) {
    final normalized = value.replaceAll('\\', '/');
    if (p.isAbsolute(value) ||
        normalized.startsWith('/') ||
        normalized.split('/').contains('..'))
      return false;
    final parts = normalized.split('/');
    if (parts.isEmpty || parts.removeAt(0) != 'momoji') return false;
    while (parts.isNotEmpty &&
        RegExp(r'^restored_[0-9]+$').hasMatch(parts.first)) {
      parts.removeAt(0);
      if (parts.isEmpty || parts.removeAt(0) != 'momoji') return false;
    }
    return parts.length >= 2 &&
        {'notebook_media', 'body_guides'}.contains(parts.first) &&
        parts.last.isNotEmpty;
  }

  Future<Uint8List> createBackup() async {
    final data = <String, List<Map<String, dynamic>>>{};
    await db.transaction(() async {
      for (final table in tables) {
        final rows = await db.customSelect('SELECT * FROM $table').get();
        data[table] = rows
            .map((r) => Map<String, dynamic>.from(r.data))
            .toList();
      }
    });
    final paths = <String>{};
    for (final row in data['media_assets']!) {
      if (row['source'] == 'local' && row['local_path'] != null)
        paths.add(row['local_path'] as String);
    }
    for (final row in data['body_metric_guides']!) {
      if (row['image_source'] == 'local' && row['image_path'] != null)
        paths.add(row['image_path'] as String);
    }
    final root = await _root,
        archive = Archive(),
        manifestFiles = <Map<String, dynamic>>[];
    for (final relative in paths) {
      if (!_safePath(relative))
        throw FormatException('Đường dẫn media không an toàn: $relative');
      final file = File(p.join(root.path, relative));
      if (!await file.exists())
        throw FileSystemException(
          'Thiếu file media, không thể tạo backup đầy đủ',
          relative,
        );
      final bytes = await file.readAsBytes();
      final zipName = 'files/${relative.replaceAll('\\', '/')}';
      archive.addFile(ArchiveFile.bytes(zipName, bytes));
      manifestFiles.add({
        'path': relative.replaceAll('\\', '/'),
        'size': bytes.length,
        'sha256': _hash(bytes),
      });
    }
    final dataBytes = utf8.encode(jsonEncode(data));
    archive.addFile(ArchiveFile.bytes('data.json', dataBytes));
    final manifest = {
      'format': 'momoji-notebook',
      'formatVersion': formatVersion,
      'schemaVersion': db.schemaVersion,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
      'dataSha256': _hash(dataBytes),
      'files': manifestFiles,
    };
    archive.addFile(
      ArchiveFile.bytes('manifest.json', utf8.encode(jsonEncode(manifest))),
    );
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Future<NotebookBackupPreview> inspect(Uint8List bytes) async {
    final backup = await _decode(bytes);
    return NotebookBackupPreview(
      DateTime.parse(backup.manifest['createdAt'] as String),
      backup.manifest['schemaVersion'] as int,
      backup.data.values.fold<int>(0, (n, rows) => n + rows.length),
      backup.files.length,
    );
  }

  Future<_ValidatedBackup> _decode(Uint8List bytes) async {
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4b)
      throw const FormatException('File không phải ZIP backup Sổ tay');
    final archive = ZipDecoder().decodeBytes(bytes, verify: true);
    final files = <String, Uint8List>{};
    for (final entry in archive) {
      if (!entry.isFile || entry.isSymbolicLink)
        throw const FormatException('Backup chứa mục không hợp lệ');
      if (files.containsKey(entry.name))
        throw const FormatException('Tên file trùng trong backup');
      files[entry.name] = entry.content;
    }
    final manifestBytes = files['manifest.json'],
        dataBytes = files['data.json'];
    if (manifestBytes == null || dataBytes == null)
      throw const FormatException('Thiếu manifest hoặc dữ liệu');
    final manifest = Map<String, dynamic>.from(
      jsonDecode(utf8.decode(manifestBytes)) as Map,
    );
    if (manifest['format'] != 'momoji-notebook' ||
        manifest['formatVersion'] != formatVersion)
      throw const FormatException('Phiên bản backup không được hỗ trợ');
    if (manifest['schemaVersion'] != db.schemaVersion &&
        manifest['schemaVersion'] != 25 &&
        manifest['schemaVersion'] != 24 &&
        manifest['schemaVersion'] != 23 &&
        manifest['schemaVersion'] != 21 &&
        manifest['schemaVersion'] != 22 &&
        manifest['schemaVersion'] != 20 &&
        manifest['schemaVersion'] != 19 &&
        manifest['schemaVersion'] != 18)
      throw FormatException(
        'Schema backup ${manifest['schemaVersion']} không tương thích với schema ${db.schemaVersion}',
      );
    DateTime.parse(manifest['createdAt'] as String);
    if (manifest['dataSha256'] != _hash(dataBytes))
      throw const FormatException('Dữ liệu backup bị thay đổi');
    final raw = Map<String, dynamic>.from(
      jsonDecode(utf8.decode(dataBytes)) as Map,
    );
    if (manifest['schemaVersion'] == 18) raw['ingredient_categories'] = [];
    if ((manifest['schemaVersion'] as int) < 23)
      raw['body_metric_subgroups'] = [];
    if (manifest['schemaVersion'] == 18 || manifest['schemaVersion'] == 19) {
      raw['measurement_unit_groups'] = [];
    }
    if (raw.length != tables.length ||
        raw.keys.any((key) => !tables.contains(key)))
      throw const FormatException('Danh sách bảng không hợp lệ');
    final data = <String, List<Map<String, dynamic>>>{};
    for (final table in tables) {
      final rows = raw[table];
      if (rows is! List) throw FormatException('Thiếu bảng $table');
      data[table] = rows
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();
      final schema = await db.customSelect('PRAGMA table_info($table)').get();
      final columns = schema.map((r) => r.read<String>('name')).toSet();
      for (final row in data[table]!) {
        if ((manifest['schemaVersion'] as int) < 23 && table == 'body_metrics')
          row['subgroup_id'] = null;
        if ((manifest['schemaVersion'] as int) <= 20 && table == 'recipes') {
          row.remove('notes');
        }
        if (manifest['schemaVersion'] == 18 && table == 'recipe_ingredients') {
          row.addAll({'dm1_id': null, 'dm2_id': null, 'dm3_id': null});
        }
        if (row.keys.toSet().difference(columns).isNotEmpty ||
            columns.difference(row.keys.toSet()).isNotEmpty)
          throw FormatException('Cột không tương thích trong $table');
        for (final field in schema) {
          if (field.read<int>('notnull') == 1 &&
              row[field.read<String>('name')] == null)
            throw FormatException('Thiếu giá trị bắt buộc trong $table');
        }
      }
    }
    final ids = <String, Set<Object?>>{};
    for (final table in tables) {
      final found = <Object?>{};
      for (final row in data[table]!) {
        if (row.containsKey('id')) {
          if (row['id'] == null) throw FormatException('ID trống trong $table');
          if (!found.add(row['id']))
            throw FormatException('ID trùng trong $table');
        }
      }
      ids[table] = found;
    }
    const compositeKeys = <String, List<String>>{
      'recipe_recipe_tags': ['recipe_id', 'tag_id'],
      'recipe_media': ['recipe_id', 'media_id'],
      'recipe_step_media': ['step_id', 'media_id'],
      'measurement_preset_items': ['preset_id', 'metric_id'],
    };
    for (final entry in compositeKeys.entries) {
      final seen = <String>{};
      for (final row in data[entry.key]!) {
        final key = entry.value.map((column) => row[column]).join('\u0000');
        if (!seen.add(key))
          throw FormatException('Quan hệ trùng trong ${entry.key}');
      }
    }
    final parents = {
      for (final row in data['recipe_categories']!)
        row['id'] as String: row['parent_id'] as String?,
    };
    for (final id in parents.keys) {
      final visited = <String>{};
      String? current = id;
      while (current != null) {
        if (!visited.add(current))
          throw const FormatException('Danh mục công thức có quan hệ vòng');
        current = parents[current];
      }
    }
    for (final entry in references.entries) {
      for (final row in data[entry.key]!) {
        for (final ref in entry.value) {
          final value = row[ref.$1];
          if (value != null && !ids[ref.$2]!.contains(value))
            throw FormatException(
              'Quan hệ ${entry.key}.${ref.$1} không hợp lệ',
            );
        }
      }
    }
    final declared = manifest['files'];
    if (declared is! List)
      throw const FormatException('Manifest file không hợp lệ');
    final mediaFiles = <String, Uint8List>{};
    for (final item in declared) {
      final f = Map<String, dynamic>.from(item as Map),
          path = f['path'] as String;
      if (!_safePath(path) || mediaFiles.containsKey(path))
        throw const FormatException('Đường dẫn media không an toàn hoặc trùng');
      final content = files['files/$path'];
      if (content == null ||
          content.length != f['size'] ||
          _hash(content) != f['sha256'])
        throw FormatException('File media lỗi: $path');
      mediaFiles[path] = content;
    }
    if (files.keys.any(
      (name) =>
          name != 'manifest.json' &&
          name != 'data.json' &&
          !mediaFiles.keys.any((path) => name == 'files/$path'),
    ))
      throw const FormatException('Backup chứa file ngoài manifest');
    for (final row in data['media_assets']!) {
      if (row['source'] == 'local' &&
          !mediaFiles.containsKey(
            (row['local_path'] as String?)?.replaceAll('\\', '/'),
          ))
        throw const FormatException('Thiếu media local của công thức');
    }
    for (final row in data['body_metric_guides']!) {
      if (row['image_source'] == 'local' &&
          !mediaFiles.containsKey(
            (row['image_path'] as String?)?.replaceAll('\\', '/'),
          ))
        throw const FormatException('Thiếu ảnh hướng dẫn local');
    }
    return _ValidatedBackup(manifest, data, mediaFiles);
  }

  Future<void> restore(Uint8List bytes) async {
    final backup = await _decode(bytes);
    final root = await _root;
    final folder = Directory(
      p.join(
        root.path,
        'momoji',
        'restored_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    final paths = <String, String>{};
    try {
      for (final entry in backup.files.entries) {
        final newRelative = p.join(
          'momoji',
          p.basename(folder.path),
          entry.key.replaceAll('/', p.separator),
        );
        final target = File(p.join(root.path, newRelative));
        await target.parent.create(recursive: true);
        await target.writeAsBytes(entry.value, flush: true);
        paths[entry.key] = newRelative;
      }
      for (final row in backup.data['media_assets']!) {
        if (row['source'] == 'local') {
          final old = (row['local_path'] as String).replaceAll('\\', '/');
          row['local_path'] = paths[old];
          row['uri'] = paths[old];
        }
      }
      for (final row in backup.data['body_metric_guides']!) {
        if (row['image_source'] == 'local') {
          final old = (row['image_path'] as String).replaceAll('\\', '/');
          row['image_path'] = paths[old];
        }
      }
      await db.transaction(() async {
        await db.customStatement('PRAGMA defer_foreign_keys=ON');
        for (final table in deleteOrder) {
          if (table == 'recipe_categories') {
            while (true) {
              final before =
                  (await db
                          .customSelect(
                            'SELECT COUNT(*) AS n FROM recipe_categories',
                          )
                          .getSingle())
                      .read<int>('n');
              if (before == 0) break;
              await db.customStatement(
                'DELETE FROM recipe_categories WHERE id NOT IN (SELECT parent_id FROM recipe_categories WHERE parent_id IS NOT NULL)',
              );
              final after =
                  (await db
                          .customSelect(
                            'SELECT COUNT(*) AS n FROM recipe_categories',
                          )
                          .getSingle())
                      .read<int>('n');
              if (after >= before)
                throw const FormatException(
                  'Danh mục công thức có quan hệ vòng',
                );
            }
          } else {
            await db.customStatement('DELETE FROM $table');
          }
        }
        for (final table in tables) {
          for (final row in backup.data[table]!) {
            if (row.isEmpty) continue;
            final columns = row.keys.toList();
            final sql =
                'INSERT INTO $table (${columns.join(',')}) VALUES (${List.filled(columns.length, '?').join(',')})';
            await db.customStatement(sql, columns.map((c) => row[c]).toList());
          }
        }
        if (backup.manifest['schemaVersion'] == 18) {
          await seedIngredientCatalog(db);
        }
        if (backup.manifest['schemaVersion'] == 18 ||
            backup.manifest['schemaVersion'] == 19) {
          final now = DateTime.now().millisecondsSinceEpoch;
          for (final group in [
            ('count', 'Đơn vị đếm'),
            ('weight', 'Đơn vị khối lượng'),
            ('volume', 'Đơn vị thể tích'),
            ('other', 'Khác'),
          ]) {
            await db.customStatement(
              'INSERT OR IGNORE INTO measurement_unit_groups(id,name,created_at,updated_at) VALUES(?,?,?,?)',
              [group.$1, group.$2, now, now],
            );
          }
        }
        await cleanupLegacyCatalogV21(db);
        await removeDryFoodBranchV22(db);
        await upgradeBodyMetricCatalogV23(db);
        await seedBodyMetricGuides(db);
        final violations = await db
            .customSelect('PRAGMA foreign_key_check')
            .get();
        if (violations.isNotEmpty)
          throw const FormatException('Backup vi phạm khóa ngoại');
      });
    } catch (_) {
      if (await folder.exists()) await folder.delete(recursive: true);
      rethrow;
    }
  }
}

class _ValidatedBackup {
  _ValidatedBackup(this.manifest, this.data, this.files);
  final Map<String, dynamic> manifest;
  final Map<String, List<Map<String, dynamic>>> data;
  final Map<String, Uint8List> files;
}
