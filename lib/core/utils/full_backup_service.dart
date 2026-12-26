import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';
import '../../data/repositories/notebook_backup_service.dart';
import 'backup_service.dart';

/// Combines the existing whole-app JSON and the notebook's media-aware archive.
class FullBackupService {
  FullBackupService(this.db, {this.supportDirectory});
  final AppDatabase db;
  final Directory? supportDirectory;

  Future<Uint8List> create() async {
    final main = Uint8List.fromList(
      utf8.encode(
        await BackupService(
          db,
          documentsDirectory: supportDirectory,
        ).exportAllToJson(),
      ),
    );
    final notebook = await NotebookBackupService(
      db,
      supportDirectory: supportDirectory,
    ).createBackup();
    final manifest = utf8.encode(
      jsonEncode({
        'format': 'momoji-full',
        'version': 1,
        'schemaVersion': db.schemaVersion,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'mainSha256': sha256.convert(main).toString(),
        'notebookSha256': sha256.convert(notebook).toString(),
      }),
    );
    final archive = Archive()
      ..addFile(ArchiveFile.bytes('manifest.json', manifest))
      ..addFile(ArchiveFile.bytes('main.json', main))
      ..addFile(ArchiveFile.bytes('notebook.zip', notebook));
    return Uint8List.fromList(ZipEncoder().encode(archive));
  }

  Future<({String main, Uint8List notebook})> inspect(Uint8List bytes) async {
    final zip = ZipDecoder().decodeBytes(bytes, verify: true);
    if (zip.length != 3 || zip.any((e) => !e.isFile || e.isSymbolicLink)) {
      throw const FormatException('File backup không hợp lệ');
    }
    final entries = {for (final e in zip) e.name: e.content as List<int>};
    if (!entries.keys.toSet().containsAll({
      'manifest.json',
      'main.json',
      'notebook.zip',
    })) {
      throw const FormatException('Backup thiếu thành phần bắt buộc');
    }
    final manifest = jsonDecode(utf8.decode(entries['manifest.json']!)) as Map;
    if (manifest['format'] != 'momoji-full' ||
        manifest['version'] != 1 ||
        manifest['schemaVersion'] != db.schemaVersion &&
            manifest['schemaVersion'] != 25 &&
            manifest['schemaVersion'] != 24 &&
            manifest['schemaVersion'] != 21 &&
            manifest['schemaVersion'] != 20) {
      throw const FormatException('Phiên bản backup không tương thích');
    }
    final main = Uint8List.fromList(entries['main.json']!);
    final notebook = Uint8List.fromList(entries['notebook.zip']!);
    if (manifest['mainSha256'] != sha256.convert(main).toString() ||
        manifest['notebookSha256'] != sha256.convert(notebook).toString()) {
      throw const FormatException('Backup bị thay đổi');
    }
    final json = utf8.decode(main);
    if (!BackupService(
      db,
      documentsDirectory: supportDirectory,
    ).validateJsonBackup(json)) {
      throw const FormatException('Dữ liệu Momoji không hợp lệ');
    }
    await NotebookBackupService(
      db,
      supportDirectory: supportDirectory,
    ).inspect(notebook);
    return (main: json, notebook: notebook);
  }

  Future<void> restore(Uint8List bytes) async {
    final checked = await inspect(bytes);
    final documents =
        supportDirectory ?? await getApplicationDocumentsDirectory();
    final covers = Directory(p.join(documents.path, 'book_covers'));
    final support = supportDirectory ?? await getApplicationSupportDirectory();
    final notebookMedia = Directory(p.join(support.path, 'momoji'));
    final previous = await covers.exists()
        ? (await covers
                  .list()
                  .where((entry) => entry is Directory)
                  .map((entry) => entry.path)
                  .toList())
              .toSet()
        : <String>{};
    final previousMedia = await notebookMedia.exists()
        ? (await notebookMedia
                  .list()
                  .where((entry) => entry is Directory)
                  .map((entry) => entry.path)
                  .toList())
              .toSet()
        : <String>{};
    try {
      await db.transaction(() async {
        if (!await BackupService(
          db,
          documentsDirectory: supportDirectory,
        ).restoreFromJson(checked.main)) {
          throw const FormatException('Không thể khôi phục dữ liệu Momoji');
        }
        await NotebookBackupService(
          db,
          supportDirectory: supportDirectory,
        ).restore(checked.notebook);
      });
    } catch (_) {
      if (await covers.exists()) {
        await for (final entry in covers.list()) {
          if (entry is Directory &&
              !previous.contains(entry.path) &&
              p.basename(entry.path).startsWith('restored_')) {
            await entry.delete(recursive: true);
          }
        }
      }
      if (await notebookMedia.exists()) {
        await for (final entry in notebookMedia.list()) {
          if (entry is Directory &&
              !previousMedia.contains(entry.path) &&
              p.basename(entry.path).startsWith('restored_')) {
            await entry.delete(recursive: true);
          }
        }
      }
      rethrow;
    }
  }
}
