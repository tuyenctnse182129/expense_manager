import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/repositories/recipe_media_repository.dart';

class NotebookStoragePage extends ConsumerStatefulWidget {
  const NotebookStoragePage({super.key});
  @override
  ConsumerState<NotebookStoragePage> createState() =>
      _NotebookStoragePageState();
}

class _NotebookStoragePageState extends ConsumerState<NotebookStoragePage> {
  int revision = 0;
  void reload() => setState(() => revision++);
  String size(Object? n) {
    final bytes = (n as num?)?.toInt() ?? 0;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  }

  Future<void> remove({String? id, File? file}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa file không còn sử dụng?'),
        content: const Text('Ứng dụng sẽ kiểm tra lại liên kết trước khi xóa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final repo = ref.read(recipeMediaRepositoryProvider);
      if (id != null)
        await repo.deleteOrphanMedia(id);
      else if (file != null)
        await repo.deleteUnindexedFile(file);
      reload();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã xóa file không còn sử dụng.')),
        );
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Không thể xóa: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(recipeMediaRepositoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý media'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Object>>(
        key: ValueKey(revision),
        future: Future.wait<Object>([
          repo.storageStats(),
          repo.localFiles(),
          repo.findUnindexedLocalFiles(),
        ]),
        builder: (context, s) {
          if (!s.hasData)
            return Center(
              child: s.hasError
                  ? Text('Không tải được file: ${s.error}')
                  : const CircularProgressIndicator(),
            );
          final stats = s.data![0] as Map<String, dynamic>,
              files = s.data![1] as List<Map<String, dynamic>>,
              unindexed = s.data![2] as List<File>;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tổng dung lượng local: ${size(stats['total_bytes'])}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        'Ảnh: ${stats['images']} · ${size(stats['image_bytes'])}',
                      ),
                      Text(
                        'Video: ${stats['videos']} · ${size(stats['video_bytes'])}',
                      ),
                      Text('Số file: ${files.length}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'File được quản lý',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (files.isEmpty) const Text('Chưa có media local.'),
              for (final row in files)
                ListTile(
                  leading: Icon(
                    row['media_type'] == 'video'
                        ? Icons.video_file_outlined
                        : Icons.image_outlined,
                  ),
                  title: Text('${row['file_name'] ?? row['id']}'),
                  subtitle: Text(
                    '${row['local_path']} · ${size(row['size_bytes'])} · ${row['references_count']} liên kết',
                  ),
                  trailing: (row['references_count'] as int) == 0
                      ? IconButton(
                          tooltip: 'Xóa file không còn dùng',
                          onPressed: () => remove(id: row['id'] as String),
                          icon: const Icon(Icons.delete_outline),
                        )
                      : const Icon(Icons.lock_outline, size: 18),
                ),
              const Divider(),
              Text(
                'File chưa có trong database: ${unindexed.length}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (unindexed.isEmpty) const Text('Không phát hiện file rời.'),
              for (final file in unindexed)
                ListTile(
                  title: Text(file.path.split(Platform.pathSeparator).last),
                  subtitle: Text(file.path),
                  trailing: IconButton(
                    tooltip: 'Xóa file rời',
                    onPressed: () => remove(file: file),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
