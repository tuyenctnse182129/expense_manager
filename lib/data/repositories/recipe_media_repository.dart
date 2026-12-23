import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Variable;
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/database/app_database.dart';

class PickedMedia {
  const PickedMedia({
    required this.id,
    required this.mediaType,
    required this.name,
    required this.source,
    this.localPath,
    this.remoteUrl,
    this.mimeType,
    this.sizeBytes,
  });
  final String id;
  final String mediaType;
  final String name;
  final String source;
  final String? localPath;
  final String? remoteUrl;
  final String? mimeType;
  final int? sizeBytes;

  bool get isRecipeVideo {
    if (mediaType == 'video') return true;
    if (mediaType != 'link' || source != 'url') return false;
    final uri = Uri.tryParse(remoteUrl ?? '');
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) return false;
    final host = uri.host.toLowerCase();
    return host == 'youtu.be' ||
        host == 'youtube.com' ||
        host.endsWith('.youtube.com') ||
        host == 'vimeo.com' ||
        host.endsWith('.vimeo.com') ||
        host == 'dailymotion.com' ||
        host.endsWith('.dailymotion.com') ||
        {
          'mp4',
          'mov',
          'm4v',
          'webm',
          'mkv',
          'avi',
          '3gp',
        }.contains(p.extension(uri.path).replaceFirst('.', '').toLowerCase());
  }

  bool get isDirectVideoUrl {
    if (source != 'url') return false;
    final uri = Uri.tryParse(remoteUrl ?? '');
    if (uri == null || !{'http', 'https'}.contains(uri.scheme)) return false;
    return {
      'mp4',
      'mov',
      'm4v',
      'webm',
      '3gp',
    }.contains(p.extension(uri.path).replaceFirst('.', '').toLowerCase());
  }

  factory PickedMedia.fromRow(Map<String, dynamic> row) => PickedMedia(
    id: row['id'] as String,
    mediaType: row['media_type'] as String? ?? 'image',
    name:
        row['display_name'] as String? ??
        row['file_name'] as String? ??
        row['remote_url'] as String? ??
        row['uri'] as String,
    source: row['source'] as String? ?? 'url',
    localPath: row['local_path'] as String?,
    remoteUrl:
        row['remote_url'] as String? ??
        (row['source'] == 'url' ? row['uri'] as String? : null),
    mimeType: row['mime_type'] as String?,
    sizeBytes: row['size_bytes'] as int?,
  );
}

class RecipeMediaRepository {
  RecipeMediaRepository(this.db, {Directory? supportDirectory})
    : _supportDirectory = supportDirectory;
  final AppDatabase db;
  final Directory? _supportDirectory;
  Future<Directory> get _root async =>
      _supportDirectory ?? getApplicationSupportDirectory();
  static const _subdirectory = 'momoji/notebook_media';
  static const _imageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
    'heic',
    'heif',
  };
  static const _videoExtensions = {
    'mp4',
    'mov',
    'm4v',
    'webm',
    'mkv',
    'avi',
    '3gp',
  };

  String _id() =>
      '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32).toRadixString(16)}';
  String _mime(String ext, String type) => switch (ext) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'bmp' => 'image/bmp',
    'heic' => 'image/heic',
    'heif' => 'image/heif',
    'mp4' || 'm4v' => 'video/mp4',
    'mov' => 'video/quicktime',
    'webm' => 'video/webm',
    'mkv' => 'video/x-matroska',
    'avi' => 'video/x-msvideo',
    '3gp' => 'video/3gpp',
    _ => '$type/*',
  };

  Future<List<PickedMedia>> pickLocalImages() => _pickLocal(
    mediaType: 'image',
    pickerType: FileType.image,
    extensions: _imageExtensions,
  );

  Future<PickedMedia> cropCover(
    PickedMedia media, {
    required double horizontal,
    required double vertical,
  }) async {
    final original = await localFile(media);
    if (original == null || media.mediaType != 'image')
      throw StateError('Không đọc được ảnh bìa');
    final codec = await ui.instantiateImageCodec(await original.readAsBytes());
    final frame = await codec.getNextFrame();
    final image = frame.image;
    const ratio = 4 / 3;
    final sourceWidth = image.width.toDouble();
    final sourceHeight = image.height.toDouble();
    final cropWidth = sourceWidth / sourceHeight > ratio
        ? sourceHeight * ratio
        : sourceWidth;
    final cropHeight = cropWidth / ratio;
    final left = (sourceWidth - cropWidth) * ((horizontal + 1) / 2);
    final top = (sourceHeight - cropHeight) * ((vertical + 1) / 2);
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(left, top, cropWidth, cropHeight),
      const ui.Rect.fromLTWH(0, 0, 1200, 900),
      ui.Paint(),
    );
    final result = await recorder.endRecording().toImage(1200, 900);
    final png = await result.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    codec.dispose();
    result.dispose();
    if (png == null) throw StateError('Không cắt được ảnh bìa');
    final root = await _root;
    final relative = p.join(
      _subdirectory,
      '${media.id.replaceAll('-', '')}.png',
    );
    final target = File(p.join(root.path, relative));
    await target.writeAsBytes(png.buffer.asUint8List(), flush: true);
    await db.customStatement(
      'UPDATE media_assets SET uri=?,local_path=?,mime_type=?,file_name=?,size_bytes=?,updated_at=? WHERE id=?',
      [
        relative,
        relative,
        'image/png',
        p.basename(relative),
        await target.length(),
        DateTime.now().millisecondsSinceEpoch,
        media.id,
      ],
    );
    if (original.path != target.path && await original.exists())
      await original.delete();
    return PickedMedia(
      id: media.id,
      mediaType: 'image',
      name: media.name,
      source: 'local',
      localPath: relative,
      mimeType: 'image/png',
      sizeBytes: await target.length(),
    );
  }

  Future<List<PickedMedia>> pickLocalVideos() => _pickLocal(
    mediaType: 'video',
    pickerType: FileType.video,
    extensions: _videoExtensions,
  );

  Future<List<PickedMedia>> _pickLocal({
    required String mediaType,
    required FileType pickerType,
    required Set<String> extensions,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: pickerType,
      allowMultiple: mediaType == 'image',
      withData: false,
    );
    if (result == null) return const [];
    final appDirectory = await _root;
    final destination = Directory(p.join(appDirectory.path, _subdirectory));
    await destination.create(recursive: true);
    final saved = <PickedMedia>[];
    for (final picked in result.files) {
      final sourcePath = picked.path;
      if (sourcePath == null || sourcePath.isEmpty) continue;
      final source = File(sourcePath);
      if (!await source.exists()) continue;
      final ext = p.extension(picked.name).replaceFirst('.', '').toLowerCase();
      if (!extensions.contains(ext)) continue;
      final id = _id();
      final name = '${id.replaceAll('-', '')}.$ext';
      final relative = p.join(_subdirectory, name);
      final stored = File(p.join(appDirectory.path, relative));
      await source.copy(stored.path);
      final size = await stored.length();
      final mime = _mime(ext, mediaType);
      final now = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement(
        'INSERT INTO media_assets(id,uri,mime_type,created_at,updated_at,is_cover,media_type,source,local_path,remote_url,file_name,display_name,size_bytes) VALUES(?,?,?, ?,?,0,?,\'local\',?,NULL,?,?,?)',
        [
          id,
          relative,
          mime,
          now,
          now,
          mediaType,
          relative,
          p.basename(picked.name),
          p.basename(picked.name),
          size,
        ],
      );
      saved.add(
        PickedMedia(
          id: id,
          mediaType: mediaType,
          name: p.basename(picked.name),
          source: 'local',
          localPath: relative,
          mimeType: mime,
          sizeBytes: size,
        ),
      );
    }
    return saved;
  }

  Future<PickedMedia> addUrl({
    required String url,
    required String mediaType,
    String? displayName,
  }) async {
    if (mediaType != 'image' && mediaType != 'video' && mediaType != 'link')
      throw ArgumentError('Unsupported media type');
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasAuthority ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase()))
      throw const FormatException(
        'Nhập URL bắt đầu bằng http:// hoặc https://',
      );
    final ext = p.extension(uri.path).replaceFirst('.', '').toLowerCase();
    if (mediaType != 'link' &&
        ext.isNotEmpty &&
        !(mediaType == 'image' ? _imageExtensions : _videoExtensions).contains(
          ext,
        ))
      throw const FormatException(
        'Định dạng URL không khớp với loại media đã chọn',
      );
    final id = _id();
    final now = DateTime.now().millisecondsSinceEpoch;
    final name = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : p.basename(uri.path).isEmpty
        ? uri.host
        : p.basename(uri.path);
    await db.customStatement(
      'INSERT INTO media_assets(id,uri,mime_type,created_at,updated_at,is_cover,media_type,source,local_path,remote_url,file_name,display_name,size_bytes) VALUES(?,?,?,?,?,0,?,\'url\',NULL,?,?,?,NULL)',
      [
        id,
        uri.toString(),
        ext.isEmpty || mediaType == 'link' ? null : _mime(ext, mediaType),
        now,
        now,
        mediaType,
        uri.toString(),
        name,
        name,
      ],
    );
    return PickedMedia(
      id: id,
      mediaType: mediaType,
      name: name,
      source: 'url',
      remoteUrl: uri.toString(),
      mimeType: ext.isEmpty || mediaType == 'link'
          ? null
          : _mime(ext, mediaType),
    );
  }

  Future<File?> localFile(PickedMedia media) async {
    if (media.source != 'local' || media.localPath == null) return null;
    try {
      final root = await _root;
      final file = File(p.join(root.path, media.localPath!));
      return await file.exists() ? file : null;
    } catch (_) {
      return null;
    }
  }

  Future<List<PickedMedia>> recipeMedia(String recipeId) async {
    final rows = await db
        .customSelect(
          'SELECT m.*,rm.sort_order,rm.created_at AS attached_at FROM recipe_media rm JOIN media_assets m ON m.id=rm.media_id WHERE rm.recipe_id=? ORDER BY rm.sort_order,rm.created_at',
          variables: [Variable.withString(recipeId)],
        )
        .get();
    return rows.map((r) => PickedMedia.fromRow(r.data)).toList();
  }

  Future<List<PickedMedia>> stepMedia(String stepId) async {
    final rows = await db
        .customSelect(
          'SELECT m.*,sm.sort_order,sm.created_at AS attached_at FROM recipe_step_media sm JOIN media_assets m ON m.id=sm.media_id WHERE sm.step_id=? ORDER BY sm.sort_order,sm.created_at',
          variables: [Variable.withString(stepId)],
        )
        .get();
    return rows.map((r) => PickedMedia.fromRow(r.data)).toList();
  }

  Future<void> attachToRecipe(
    String recipeId,
    String mediaId, {
    int? order,
    bool cover = false,
  }) async {
    await db.transaction(() async {
      final count = await db
          .customSelect(
            'SELECT COUNT(*) AS n FROM recipe_media WHERE recipe_id=?',
            variables: [Variable.withString(recipeId)],
          )
          .getSingle();
      final sort = order ?? count.read<int>('n');
      await db.customStatement(
        'INSERT INTO recipe_media(recipe_id,media_id,sort_order,created_at) VALUES(?,?,?,?) ON CONFLICT(recipe_id,media_id) DO UPDATE SET sort_order=excluded.sort_order',
        [recipeId, mediaId, sort, DateTime.now().millisecondsSinceEpoch],
      );
      if (cover) await _setCover(recipeId, mediaId);
    });
  }

  Future<void> attachToStep(String stepId, String mediaId, {int? order}) async {
    final count = await db
        .customSelect(
          'SELECT COUNT(*) AS n FROM recipe_step_media WHERE step_id=?',
          variables: [Variable.withString(stepId)],
        )
        .getSingle();
    await db.customStatement(
      'INSERT INTO recipe_step_media(step_id,media_id,sort_order,created_at) VALUES(?,?,?,?) ON CONFLICT(step_id,media_id) DO UPDATE SET sort_order=excluded.sort_order',
      [
        stepId,
        mediaId,
        order ?? count.read<int>('n'),
        DateTime.now().millisecondsSinceEpoch,
      ],
    );
  }

  Future<void> setCover(String recipeId, String mediaId) async {
    final rows = await db
        .customSelect(
          "SELECT 1 FROM recipe_media rm JOIN media_assets m ON m.id=rm.media_id WHERE rm.recipe_id=? AND rm.media_id=? AND m.media_type='image'",
          variables: [
            Variable.withString(recipeId),
            Variable.withString(mediaId),
          ],
        )
        .get();
    if (rows.isEmpty) throw StateError('Ảnh bìa phải được gắn vào công thức.');
    await db.transaction(() => _setCover(recipeId, mediaId));
  }

  Future<void> _setCover(String recipeId, String mediaId) async {
    await db.customStatement(
      'UPDATE recipes SET cover_media_id=?,updated_at=? WHERE id=?',
      [mediaId, DateTime.now().millisecondsSinceEpoch, recipeId],
    );
  }

  Future<void> reorderRecipeMedia(String recipeId, List<String> ids) async {
    await db.transaction(() async {
      for (var i = 0; i < ids.length; i++) {
        await db.customStatement(
          'UPDATE recipe_media SET sort_order=? WHERE recipe_id=? AND media_id=?',
          [i, recipeId, ids[i]],
        );
      }
    });
  }

  Future<void> reorderStepMedia(String stepId, List<String> ids) async {
    await db.transaction(() async {
      for (var i = 0; i < ids.length; i++) {
        await db.customStatement(
          'UPDATE recipe_step_media SET sort_order=? WHERE step_id=? AND media_id=?',
          [i, stepId, ids[i]],
        );
      }
    });
  }

  Future<void> removeFromRecipe(String recipeId, String mediaId) async {
    final isCover =
        (await db
                .customSelect(
                  'SELECT cover_media_id FROM recipes WHERE id=?',
                  variables: [Variable.withString(recipeId)],
                )
                .getSingleOrNull())
            ?.data['cover_media_id'] ==
        mediaId;
    await db.transaction(() async {
      await db.customStatement(
        'DELETE FROM recipe_media WHERE recipe_id=? AND media_id=?',
        [recipeId, mediaId],
      );
      if (isCover)
        await db.customStatement(
          'UPDATE recipes SET cover_media_id=NULL WHERE id=?',
          [recipeId],
        );
    });
    await _deleteIfUnreferenced(mediaId);
  }

  Future<void> removeFromStep(String stepId, String mediaId) async {
    await db.customStatement(
      'DELETE FROM recipe_step_media WHERE step_id=? AND media_id=?',
      [stepId, mediaId],
    );
    await _deleteIfUnreferenced(mediaId);
  }

  Future<void> discardPicked(String mediaId) => _deleteIfUnreferenced(mediaId);

  Future<void> _deleteIfUnreferenced(String id) async {
    final row = await db
        .customSelect(
          'SELECT local_path,source FROM media_assets WHERE id=? AND NOT EXISTS(SELECT 1 FROM recipe_media WHERE media_id=?) AND NOT EXISTS(SELECT 1 FROM recipe_step_media WHERE media_id=?) AND NOT EXISTS(SELECT 1 FROM recipes WHERE cover_media_id=?)',
          variables: [
            Variable.withString(id),
            Variable.withString(id),
            Variable.withString(id),
            Variable.withString(id),
          ],
        )
        .getSingleOrNull();
    if (row == null) return;
    await db.customStatement('DELETE FROM media_assets WHERE id=?', [id]);
    final local = row.data['local_path'] as String?;
    if (row.data['source'] == 'local' && local != null) {
      final otherOwner = await db
          .customSelect(
            "SELECT 1 FROM media_assets WHERE source='local' AND local_path=? LIMIT 1",
            variables: [Variable.withString(local)],
          )
          .getSingleOrNull();
      if (otherOwner != null) return;
      final guideOwner = await db
          .customSelect(
            "SELECT 1 FROM body_metric_guides WHERE image_source='local' AND image_path=? LIMIT 1",
            variables: [Variable.withString(local)],
          )
          .getSingleOrNull();
      if (guideOwner != null) return;
      try {
        final root = await _root;
        final file = File(p.join(root.path, local));
        if (!_isManagedFile(root, p.normalize(file.path))) return;
        if (await file.exists()) await file.delete();
      } catch (_) {
        /* orphan scanner reports files the OS could not remove */
      }
    }
  }

  Future<Map<String, dynamic>> storageStats() async {
    final row = await db
        .customSelect(
          "SELECT COUNT(CASE WHEN media_type='image' THEN 1 END) AS images,COUNT(CASE WHEN media_type='video' THEN 1 END) AS videos,COALESCE(SUM(CASE WHEN media_type='image' THEN size_bytes ELSE 0 END),0) AS image_bytes,COALESCE(SUM(CASE WHEN media_type='video' THEN size_bytes ELSE 0 END),0) AS video_bytes,COALESCE(SUM(size_bytes),0) AS total_bytes FROM media_assets WHERE source='local'",
        )
        .getSingle();
    final stats = Map<String, dynamic>.from(row.data);
    final guides = await db
        .customSelect(
          "SELECT image_path FROM body_metric_guides WHERE image_source='local' AND image_path IS NOT NULL",
        )
        .get();
    if (guides.isEmpty) return stats;
    final root = await _root;
    var guideBytes = 0;
    for (final guide in guides) {
      final file = File(p.join(root.path, guide.read<String>('image_path')));
      if (await file.exists()) guideBytes += await file.length();
    }
    stats['images'] = (stats['images'] as int) + guides.length;
    stats['image_bytes'] = (stats['image_bytes'] as int) + guideBytes;
    stats['total_bytes'] = (stats['total_bytes'] as int) + guideBytes;
    return stats;
  }

  Future<List<String>> findUnreferencedMediaIds() async {
    final rows = await db
        .customSelect(
          'SELECT m.id FROM media_assets m WHERE NOT EXISTS(SELECT 1 FROM recipe_media r WHERE r.media_id=m.id) AND NOT EXISTS(SELECT 1 FROM recipe_step_media s WHERE s.media_id=m.id)',
        )
        .get();
    return rows.map((r) => r.read<String>('id')).toList();
  }

  Future<List<Map<String, dynamic>>> localFiles() async {
    final rows =
        (await db
                .customSelect(
                  "SELECT m.id,m.file_name,m.local_path,m.media_type,m.size_bytes,m.created_at,(SELECT COUNT(*) FROM recipe_media r WHERE r.media_id=m.id)+(SELECT COUNT(*) FROM recipe_step_media s WHERE s.media_id=m.id) AS references_count FROM media_assets m WHERE m.source='local' ORDER BY m.created_at DESC",
                )
                .get())
            .map((r) => r.data)
            .toList();
    final guides = await db
        .customSelect(
          "SELECT id,image_path,created_at FROM body_metric_guides WHERE image_source='local' AND image_path IS NOT NULL",
        )
        .get();
    final root = await _root;
    for (final guide in guides) {
      final path = guide.read<String>('image_path'),
          file = File(p.join(root.path, path));
      rows.add({
        'id': 'guide-${guide.read<String>('id')}',
        'file_name': p.basename(path),
        'local_path': path,
        'media_type': 'image',
        'size_bytes': await file.exists() ? await file.length() : 0,
        'created_at': guide.read<int>('created_at'),
        'references_count': 1,
      });
    }
    return rows;
  }

  Future<void> deleteOrphanMedia(String id) async {
    String? relative;
    final root = await _root;
    await db.transaction(() async {
      final row = await db
          .customSelect(
            "SELECT local_path FROM media_assets WHERE id=? AND source='local' AND NOT EXISTS(SELECT 1 FROM recipe_media WHERE media_id=?) AND NOT EXISTS(SELECT 1 FROM recipe_step_media WHERE media_id=?) AND NOT EXISTS(SELECT 1 FROM recipes WHERE cover_media_id=?)",
            variables: [
              Variable.withString(id),
              Variable.withString(id),
              Variable.withString(id),
              Variable.withString(id),
            ],
          )
          .getSingleOrNull();
      if (row == null)
        throw StateError('Media đang được sử dụng hoặc không tồn tại');
      relative = row.read<String?>('local_path');
      if (relative != null &&
          !_isManagedFile(root, p.normalize(p.join(root.path, relative!))))
        throw StateError('Đường dẫn media không an toàn');
      await db.customStatement('DELETE FROM media_assets WHERE id=?', [id]);
    });
    if (relative != null) {
      final file = File(p.normalize(p.join(root.path, relative!)));
      if (await file.exists()) await file.delete();
    }
  }

  Future<void> deleteUnindexedFile(File file) async {
    final root = await _root;
    final target = p.normalize(file.absolute.path);
    if (!_isManagedFile(root, target))
      throw StateError('File nằm ngoài thư mục media');
    final paths = await db
        .customSelect(
          "SELECT local_path FROM media_assets WHERE source='local' AND local_path IS NOT NULL",
        )
        .get();
    final guides = await db
        .customSelect(
          "SELECT image_path FROM body_metric_guides WHERE image_source='local' AND image_path IS NOT NULL",
        )
        .get();
    if (paths.any(
          (r) =>
              p.normalize(p.join(root.path, r.read<String>('local_path'))) ==
              target,
        ) ||
        guides.any(
          (r) =>
              p.normalize(p.join(root.path, r.read<String>('image_path'))) ==
              target,
        ))
      throw StateError('File đang được sử dụng');
    if (await file.exists()) await file.delete();
  }

  Future<List<File>> findUnindexedLocalFiles() async {
    final root = await _root;
    final rows = await db
        .customSelect(
          "SELECT local_path FROM media_assets WHERE source='local' AND local_path IS NOT NULL",
        )
        .get();
    final known = rows
        .map(
          (r) => p.normalize(p.join(root.path, r.read<String>('local_path'))),
        )
        .toSet();
    final guides = await db
        .customSelect(
          "SELECT image_path FROM body_metric_guides WHERE image_source='local' AND image_path IS NOT NULL",
        )
        .get();
    known.addAll(
      guides.map(
        (r) => p.normalize(p.join(root.path, r.read<String>('image_path'))),
      ),
    );
    final orphans = <File>[];
    final momo = Directory(p.join(root.path, 'momoji'));
    if (!await momo.exists()) return orphans;
    await for (final folder in momo.list(followLinks: false)) {
      if (folder is! Directory) continue;
      final name = p.basename(folder.path);
      if (name != 'notebook_media' &&
          name != 'body_guides' &&
          !name.startsWith('restored_'))
        continue;
      await for (final entity in folder.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File && !known.contains(p.normalize(entity.path)))
          orphans.add(entity);
      }
    }
    return orphans;
  }

  bool _isManagedFile(Directory root, String path) {
    final momo = p.normalize(p.join(root.path, 'momoji'));
    if (!p.isWithin(momo, path)) return false;
    final relative = p.relative(path, from: momo);
    final parts = p.split(relative);
    return parts.length > 1 &&
        (parts.first == 'notebook_media' ||
            parts.first == 'body_guides' ||
            parts.first.startsWith('restored_'));
  }
}

final recipeMediaRepositoryProvider = Provider<RecipeMediaRepository>(
  (ref) => RecipeMediaRepository(ref.watch(databaseProvider)),
);
