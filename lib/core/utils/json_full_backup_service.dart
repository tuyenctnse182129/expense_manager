import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

import '../database/app_database.dart';
import 'full_backup_service.dart';

/// A readable JSON envelope around the existing validated whole-app backup.
class JsonFullBackupService {
  JsonFullBackupService(this.db, {this.supportDirectory});
  final AppDatabase db;
  final Directory? supportDirectory;

  Future<String> create() async {
    final archive = ZipDecoder().decodeBytes(
      await FullBackupService(db, supportDirectory: supportDirectory).create(),
      verify: true,
    );
    final entries = {
      for (final file in archive) file.name: file.content as List<int>,
    };
    final notebook = ZipDecoder().decodeBytes(
      entries['notebook.zip']!,
      verify: true,
    );
    final notebookEntries = {
      for (final file in notebook) file.name: file.content as List<int>,
    };
    final files = <String, Map<String, Object>>{};
    for (final entry in notebookEntries.entries) {
      if (!entry.key.startsWith('files/')) continue;
      files[entry.key.substring(6)] = {
        'size': entry.value.length,
        'sha256': sha256.convert(entry.value).toString(),
        'base64': base64Encode(entry.value),
      };
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': 'momoji-full-json',
      'formatVersion': 1,
      'schemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'main': jsonDecode(utf8.decode(entries['main.json']!)),
      'notebook': jsonDecode(utf8.decode(notebookEntries['data.json']!)),
      'files': files,
    });
  }

  Future<Uint8List> inspect(String source) async {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'momoji-full-json' ||
        decoded['formatVersion'] != 1 ||
        (decoded['schemaVersion'] != db.schemaVersion &&
            decoded['schemaVersion'] != 25 &&
            decoded['schemaVersion'] != 24) ||
        decoded['main'] is! Map ||
        decoded['notebook'] is! Map ||
        decoded['files'] is! Map) {
      throw const FormatException(
        'Định dạng hoặc phiên bản backup JSON không tương thích',
      );
    }
    DateTime.parse(decoded['exportedAt'] as String);
    final rawFiles = Map<String, dynamic>.from(decoded['files'] as Map);
    final files = <String, List<int>>{};
    final manifestFiles = <Map<String, Object>>[];
    for (final entry in rawFiles.entries) {
      final path = entry.key.replaceAll('\\', '/');
      if (path.startsWith('/') ||
          path.split('/').contains('..') ||
          !path.startsWith('momoji/') ||
          files.containsKey(path)) {
        throw const FormatException('Đường dẫn media không an toàn hoặc trùng');
      }
      final info = Map<String, dynamic>.from(entry.value as Map);
      final bytes = base64Decode(info['base64'] as String);
      if (info['size'] != bytes.length ||
          info['sha256'] != sha256.convert(bytes).toString()) {
        throw FormatException('Media bị lỗi: $path');
      }
      files[path] = bytes;
      manifestFiles.add({
        'path': path,
        'size': bytes.length,
        'sha256': info['sha256'] as String,
      });
    }
    final notebookData = utf8.encode(jsonEncode(decoded['notebook']));
    final notebookManifest = utf8.encode(
      jsonEncode({
        'format': 'momoji-notebook',
        'formatVersion': 1,
        'schemaVersion': decoded['schemaVersion'],
        'createdAt': decoded['exportedAt'],
        'dataSha256': sha256.convert(notebookData).toString(),
        'files': manifestFiles,
      }),
    );
    final notebookArchive = Archive()
      ..addFile(ArchiveFile.bytes('data.json', notebookData))
      ..addFile(ArchiveFile.bytes('manifest.json', notebookManifest));
    for (final entry in files.entries) {
      notebookArchive.addFile(
        ArchiveFile.bytes('files/${entry.key}', entry.value),
      );
    }
    final notebookBytes = ZipEncoder().encode(notebookArchive);
    final mainBytes = utf8.encode(jsonEncode(decoded['main']));
    final fullManifest = utf8.encode(
      jsonEncode({
        'format': 'momoji-full',
        'version': 1,
        'schemaVersion': decoded['schemaVersion'],
        'createdAt': decoded['exportedAt'],
        'mainSha256': sha256.convert(mainBytes).toString(),
        'notebookSha256': sha256.convert(notebookBytes).toString(),
      }),
    );
    final fullArchive = Archive()
      ..addFile(ArchiveFile.bytes('manifest.json', fullManifest))
      ..addFile(ArchiveFile.bytes('main.json', mainBytes))
      ..addFile(ArchiveFile.bytes('notebook.zip', notebookBytes));
    final result = Uint8List.fromList(ZipEncoder().encode(fullArchive));
    await FullBackupService(
      db,
      supportDirectory: supportDirectory,
    ).inspect(result);
    return result;
  }

  Future<void> restore(String source) async {
    final bytes = await inspect(source);
    await FullBackupService(
      db,
      supportDirectory: supportDirectory,
    ).restore(bytes);
  }
}
