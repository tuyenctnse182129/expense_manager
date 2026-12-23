import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:expense_manager/core/database/app_database.dart';
import 'package:expense_manager/data/repositories/notebook_backup_service.dart';
import 'package:expense_manager/data/repositories/notebook_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('schema 20 backup drops removed recipe notes on restore', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final folder = await Directory.systemTemp.createTemp('notes-backup-test');
    addTearDown(() async {
      await db.close();
      await folder.delete(recursive: true);
    });
    final service = NotebookBackupService(db, supportDirectory: folder);
    await NotebookRepository(db).saveRecipe(
      {
        'id': 'old-notes',
        'title': 'Công thức cũ',
        'description': 'Mô tả còn lại',
      },
      [],
      [],
      [],
      [],
    );
    final current = ZipDecoder().decodeBytes(await service.createBackup());
    final data = jsonDecode(
      utf8.decode(current.findFile('data.json')!.content as List<int>),
    ) as Map<String, dynamic>;
    for (final row in data['recipes'] as List) {
      (row as Map)['notes'] = 'Ghi chú cần xóa';
    }
    final dataBytes = utf8.encode(jsonEncode(data));
    final manifest = jsonDecode(
      utf8.decode(current.findFile('manifest.json')!.content as List<int>),
    ) as Map<String, dynamic>;
    manifest['schemaVersion'] = 20;
    manifest['dataSha256'] = sha256.convert(dataBytes).toString();
    final legacy = Archive()
      ..addFile(ArchiveFile.bytes('data.json', dataBytes))
      ..addFile(
        ArchiveFile.bytes('manifest.json', utf8.encode(jsonEncode(manifest))),
      );
    await service.restore(Uint8List.fromList(ZipEncoder().encode(legacy)));
    final detail = await NotebookRepository(db).recipeDetail('old-notes');
    expect(detail?['description'], 'Mô tả còn lại');
    expect(detail!.containsKey('notes'), isFalse);
    final columns = await db.customSelect('PRAGMA table_info(recipes)').get();
    expect(columns.any((row) => row.read<String>('name') == 'notes'), isFalse);
  });

  test('backup and restore retain the ingredient catalog', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final folder = await Directory.systemTemp.createTemp(
      'notebook-backup-test',
    );
    addTearDown(() async {
      await db.close();
      await folder.delete(recursive: true);
    });
    final backup = NotebookBackupService(db, supportDirectory: folder);
    final original = File('${folder.path}/momoji/notebook_media/cover.png');
    await original.parent.create(recursive: true);
    await original.writeAsBytes([137, 80, 78, 71]);
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.customStatement(
      'INSERT INTO media_assets(id,uri,created_at,updated_at,source,media_type,local_path) VALUES(?,?,?,?,?,?,?)',
      [
        'backup-media',
        'momoji/notebook_media/cover.png',
        now,
        now,
        'local',
        'image',
        'momoji/notebook_media/cover.png',
      ],
    );
    final archive = await backup.createBackup();
    expect((await backup.inspect(archive)).schemaVersion, 22);
    await backup.restore(archive);
    final roots = await db
        .customSelect(
          'SELECT COUNT(*) AS n FROM ingredient_categories WHERE level=1',
        )
        .getSingle();
    expect(roots.read<int>('n'), 13);
    final media = await db
        .customSelect(
          "SELECT local_path FROM media_assets WHERE id='backup-media'",
        )
        .getSingle();
    expect(
      await File('${folder.path}/${media.read<String>('local_path')}').exists(),
      isTrue,
    );
  });

  test('schema 18 backup restores and seeds the new catalog', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final folder = await Directory.systemTemp.createTemp(
      'notebook-legacy-test',
    );
    addTearDown(() async {
      await db.close();
      await folder.delete(recursive: true);
    });
    final service = NotebookBackupService(db, supportDirectory: folder);
    await NotebookRepository(db).saveRecipe(
      {'id': 'old-recipe', 'title': 'Món cũ', 'servings': 2.0},
      [
        {'id': 'old-group', 'name': 'Nguyên liệu'},
      ],
      [
        {
          'id': 'old-ingredient',
          'group_id': 'old-group',
          'name': 'Gạo',
          'quantity': 1.25,
        },
      ],
      [],
      [],
    );
    final current = ZipDecoder().decodeBytes(await service.createBackup());
    final data = jsonDecode(
      utf8.decode(current.findFile('data.json')!.content as List<int>),
    ) as Map<String, dynamic>;
    data.remove('ingredient_categories');
    for (final row in data['recipe_ingredients'] as List) {
      (row as Map).remove('dm1_id');
      row.remove('dm2_id');
      row.remove('dm3_id');
    }
    final bytes = utf8.encode(jsonEncode(data));
    final manifest = jsonDecode(
      utf8.decode(current.findFile('manifest.json')!.content as List<int>),
    ) as Map<String, dynamic>;
    manifest['schemaVersion'] = 18;
    manifest['dataSha256'] = sha256.convert(bytes).toString();
    final legacy = Archive()
      ..addFile(ArchiveFile.bytes('data.json', bytes))
      ..addFile(
        ArchiveFile.bytes('manifest.json', utf8.encode(jsonEncode(manifest))),
      );
    final archive = Uint8List.fromList(ZipEncoder().encode(legacy));
    expect((await service.inspect(archive)).schemaVersion, 18);
    await service.restore(archive);
    final roots = await db
        .customSelect(
          'SELECT COUNT(*) AS n FROM ingredient_categories WHERE level=1',
        )
        .getSingle();
    expect(roots.read<int>('n'), 13);
    final recipe = await NotebookRepository(db).recipeDetail('old-recipe');
    expect((recipe!['ingredients'] as List).single['quantity'], 1.25);
    expect((recipe['ingredients'] as List).single['dm1_id'], isNull);
  });
}
