import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../data/repositories/notebook_backup_service.dart';

class NotebookBackupPage extends ConsumerStatefulWidget {
  const NotebookBackupPage({super.key});
  @override
  ConsumerState<NotebookBackupPage> createState() => _NotebookBackupPageState();
}

class _NotebookBackupPageState extends ConsumerState<NotebookBackupPage> {
  bool busy = false;
  String? status;
  Future<void> create() async {
    if (busy) return;
    setState(() {
      busy = true;
      status = null;
    });
    try {
      final bytes = await NotebookBackupService(ref.read(databaseProvider))
          .createBackup();
      final name =
          'momoji_notebook_${DateTime.now().millisecondsSinceEpoch}.zip';
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Lưu backup Sổ tay',
        fileName: name,
        bytes: bytes,
      );
      if (path == null) {
        if (mounted) setState(() => status = 'Đã hủy lưu backup.');
        return;
      }
      final file = File(path);
      if (!await file.exists() || await file.length() == 0)
        await file.writeAsBytes(bytes, flush: true);
      if (mounted) setState(() => status = 'Đã lưu backup: $path');
    } catch (e) {
      if (mounted) setState(() => status = 'Sao lưu thất bại: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> restore() async {
    if (busy) return;
    setState(() {
      busy = true;
      status = null;
    });
    try {
      final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;
      final file = picked.files.single;
      final bytes =
          file.bytes ??
          (file.path == null ? null : await File(file.path!).readAsBytes());
      if (bytes == null)
        throw const FormatException('Không đọc được file backup');
      final service = NotebookBackupService(ref.read(databaseProvider));
      final preview = await service.inspect(Uint8List.fromList(bytes));
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Khôi phục Sổ tay?'),
          content: Text(
            'Backup ngày ${preview.createdAt.toLocal()}\nSchema ${preview.schemaVersion} · ${preview.rows} bản ghi · ${preview.files} file.\nDữ liệu Sổ tay hiện tại sẽ được thay thế. Dữ liệu Momoji khác được giữ nguyên.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Khôi phục'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await service.restore(Uint8List.fromList(bytes));
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted)
        setState(
          () => status =
              'Khôi phục thất bại. Dữ liệu hiện tại được giữ nguyên. $e',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sao lưu và khôi phục')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Backup thủ công chỉ gồm dữ liệu Sổ tay và media local. Media URL được lưu dưới dạng liên kết.',
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.archive_outlined,
                color: Color(0xFF8C63DA),
              ),
              title: const Text('Tạo backup'),
              subtitle: const Text(
                'Xuất một file ZIP có manifest, dữ liệu và media',
              ),
              onTap: busy ? null : create,
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restore, color: Color(0xFF8C63DA)),
              title: const Text('Khôi phục backup'),
              subtitle: const Text(
                'Kiểm tra file trước khi thay thế dữ liệu Sổ tay',
              ),
              onTap: busy ? null : restore,
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.all(16),
              child: LinearProgressIndicator(),
            ),
          if (status != null)
            Padding(padding: const EdgeInsets.all(12), child: Text(status!)),
        ],
      ),
    ),
  );
}
