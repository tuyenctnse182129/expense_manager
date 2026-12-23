import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';

import '../../../../data/repositories/recipe_media_repository.dart';

class RecipeMediaGallery extends ConsumerStatefulWidget {
  const RecipeMediaGallery({
    super.key,
    this.recipeId,
    this.stepId,
    this.compact = false,
    this.readOnly = false,
    this.videoOnly = false,
  });
  final String? recipeId;
  final String? stepId;
  final bool compact;
  final bool readOnly;
  final bool videoOnly;

  @override
  ConsumerState<RecipeMediaGallery> createState() => _RecipeMediaGalleryState();
}

class _RecipeMediaGalleryState extends ConsumerState<RecipeMediaGallery> {
  int _revision = 0;
  Future<List<PickedMedia>> _load() async {
    final repo = ref.read(recipeMediaRepositoryProvider);
    final media = await (widget.stepId != null
        ? repo.stepMedia(widget.stepId!)
        : repo.recipeMedia(widget.recipeId!));
    return widget.videoOnly
        ? media.where((item) => item.isRecipeVideo).toList()
        : media;
  }

  void _refresh() => setState(() => _revision++);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (!widget.compact)
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 8),
          child: Text(
            widget.videoOnly
                ? 'Video công thức'
                : widget.stepId == null
                ? 'Ảnh và video công thức'
                : 'Ảnh và video công đoạn',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: widget.videoOnly ? const Color(0xFF8C63DA) : null,
            ),
          ),
        ),
      if (!widget.readOnly)
        Wrap(
          spacing: 8,
          children: [
            if (!widget.videoOnly)
              OutlinedButton.icon(
                onPressed: () => _pick(image: true),
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Thêm ảnh'),
              ),
            OutlinedButton.icon(
              onPressed: () => _pick(image: false),
              icon: const Icon(Icons.video_library_outlined),
              label: const Text('Thêm video'),
            ),
            OutlinedButton.icon(
              onPressed: _addUrl,
              icon: const Icon(Icons.link),
              label: const Text('Thêm URL'),
            ),
          ],
        ),
      FutureBuilder<List<PickedMedia>>(
        key: ValueKey(_revision),
        future: _load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Padding(
              padding: EdgeInsets.all(12),
              child: Center(child: CircularProgressIndicator()),
            );
          if (snapshot.hasError)
            return const ListTile(
              leading: Icon(Icons.error_outline),
              title: Text('Không tải được danh sách media'),
            );
          final media = snapshot.data ?? const [];
          if (media.isEmpty)
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                widget.videoOnly
                    ? 'Chưa có video công thức.'
                    : 'Chưa có hình ảnh hoặc video.',
              ),
            );
          return SizedBox(
            height: 128,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: media.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _mediaItem(media, index),
            ),
          );
        },
      ),
    ],
  );

  Widget _mediaItem(List<PickedMedia> items, int index) {
    final item = items[index];
    final repo = ref.read(recipeMediaRepositoryProvider);
    return SizedBox(
      width: 136,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: item.isRecipeVideo
                ? _VideoPreview(media: item, repository: repo)
                : item.mediaType == 'link'
                ? InkWell(
                    onTap: () async {
                      final uri = Uri.tryParse(item.remoteUrl ?? '');
                      if (uri != null)
                        await launchUrl(
                          uri,
                          mode: LaunchMode.externalApplication,
                        );
                    },
                    child: ColoredBox(
                      color: const Color(0xFFEDE5FA),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.link,
                            color: Color(0xFF8C63DA),
                            size: 36,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              item.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : _ImagePreview(
                    media: item,
                    repository: repo,
                    onTap: () => _openImage(items, index),
                  ),
          ),
          if (!widget.readOnly)
            Positioned(
              left: 4,
              bottom: 4,
              child: Row(
                children: [
                  if (widget.recipeId != null && item.mediaType == 'image')
                    IconButton.filledTonal(
                      tooltip: 'Đặt ảnh bìa',
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        await repo.setCover(widget.recipeId!, item.id);
                        _refresh();
                      },
                      icon: const Icon(Icons.star_outline, size: 18),
                    ),
                  IconButton.filledTonal(
                    tooltip: 'Thay thế bằng file local',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _replace(item),
                    icon: const Icon(Icons.swap_horiz, size: 18),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Lên thứ tự',
                    visualDensity: VisualDensity.compact,
                    onPressed: index == 0
                        ? null
                        : () => _move(items, index, index - 1),
                    icon: const Icon(Icons.arrow_back, size: 18),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Xuống thứ tự',
                    visualDensity: VisualDensity.compact,
                    onPressed: index == items.length - 1
                        ? null
                        : () => _move(items, index, index + 1),
                    icon: const Icon(Icons.arrow_forward, size: 18),
                  ),
                ],
              ),
            ),
          if (!widget.readOnly)
            Positioned(
              right: 2,
              top: 2,
              child: IconButton.filled(
                tooltip: 'Xóa media khỏi vị trí này',
                visualDensity: VisualDensity.compact,
                onPressed: () => _remove(item),
                icon: const Icon(Icons.close, size: 17),
              ),
            ),
          if (item.source == 'url')
            const Positioned(
              left: 8,
              top: 7,
              child: Icon(Icons.link, color: Colors.white, size: 18),
            ),
          if (item.source == 'url' && item.remoteUrl != null)
            Positioned(
              right: 2,
              bottom: 2,
              child: IconButton.filledTonal(
                tooltip: 'Mở liên kết',
                icon: const Icon(Icons.open_in_new, size: 18),
                onPressed: () async {
                  final uri = Uri.tryParse(item.remoteUrl!);
                  if (uri != null)
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _pick({required bool image}) async {
    try {
      final repo = ref.read(recipeMediaRepositoryProvider);
      final picked = image
          ? await repo.pickLocalImages()
          : await repo.pickLocalVideos();
      for (final item in picked) {
        await _attach(item);
      }
      if (picked.isNotEmpty) _refresh();
    } catch (e) {
      _message('Không thể thêm file: $e');
    }
  }

  Future<void> _addUrl() async {
    final url = TextEditingController();
    final name = TextEditingController();
    String type = widget.videoOnly ? 'video' : 'link';
    final added = await showDialog<PickedMedia>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(
            widget.videoOnly ? 'Thêm video từ URL' : 'Thêm media từ URL',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!widget.videoOnly)
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Loại'),
                  items: const [
                    DropdownMenuItem(value: 'link', child: Text('Liên kết')),
                    DropdownMenuItem(value: 'image', child: Text('Hình ảnh')),
                    DropdownMenuItem(value: 'video', child: Text('Video')),
                  ],
                  onChanged: (v) => update(() => type = v ?? 'image'),
                ),
              TextField(
                controller: url,
                decoration: const InputDecoration(labelText: 'URL http(s)'),
              ),
              TextField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Tên hiển thị (không bắt buộc',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final media = await ref
                      .read(recipeMediaRepositoryProvider)
                      .addUrl(
                        url: url.text,
                        mediaType: type,
                        displayName: name.text,
                      );
                  if (ctx.mounted) Navigator.pop(ctx, media);
                } catch (e) {
                  if (ctx.mounted)
                    ScaffoldMessenger.of(ctx)
                        .showSnackBar(SnackBar(content: Text('$e')));
                }
              },
              child: const Text('Thêm'),
            ),
          ],
        ),
      ),
    );
    url.dispose();
    name.dispose();
    if (added != null) {
      await _attach(added);
      _refresh();
    }
  }

  Future<void> _attach(PickedMedia media) async {
    final repo = ref.read(recipeMediaRepositoryProvider);
    if (widget.stepId != null) {
      await repo.attachToStep(widget.stepId!, media.id);
    } else {
      final rows = await repo.recipeMedia(widget.recipeId!);
      await repo.attachToRecipe(
        widget.recipeId!,
        media.id,
        order: rows.length,
        cover: rows.isEmpty && media.mediaType == 'image',
      );
    }
  }

  Future<void> _replace(PickedMedia previous) async {
    try {
      final repo = ref.read(recipeMediaRepositoryProvider);
      final replacements = previous.mediaType == 'image'
          ? await repo.pickLocalImages()
          : await repo.pickLocalVideos();
      if (replacements.isEmpty) return;
      final replacement = replacements.first;
      await _attach(replacement);
      if (widget.stepId != null) {
        await repo.removeFromStep(widget.stepId!, previous.id);
      } else {
        await repo.removeFromRecipe(widget.recipeId!, previous.id);
      }
      _refresh();
      if (replacements.length > 1) {
        _message('Đã thay thế bằng file đầu tiên được chọn.');
      }
    } catch (error) {
      _message('Không thể thay thế media: $error');
    }
  }

  Future<void> _move(List<PickedMedia> items, int from, int to) async {
    final reordered = [...items];
    final item = reordered.removeAt(from);
    reordered.insert(to, item);
    final repo = ref.read(recipeMediaRepositoryProvider);
    if (widget.stepId != null) {
      await repo.reorderStepMedia(
        widget.stepId!,
        reordered.map((e) => e.id).toList(),
      );
    } else {
      await repo.reorderRecipeMedia(
        widget.recipeId!,
        reordered.map((e) => e.id).toList(),
      );
    }
    _refresh();
  }

  Future<void> _remove(PickedMedia item) async {
    final repo = ref.read(recipeMediaRepositoryProvider);
    if (widget.stepId != null) {
      await repo.removeFromStep(widget.stepId!, item.id);
    } else {
      await repo.removeFromRecipe(widget.recipeId!, item.id);
    }
    _refresh();
  }

  void _message(String message) {
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openImage(List<PickedMedia> images, int index) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ImageViewer(
          images: images.where((e) => e.mediaType == 'image').toList(),
          initialIndex:
              images
                  .take(index + 1)
                  .where((e) => e.mediaType == 'image')
                  .length -
              1,
          repository: ref.read(recipeMediaRepositoryProvider),
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({
    required this.media,
    required this.repository,
    required this.onTap,
  });
  final PickedMedia media;
  final RecipeMediaRepository repository;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    if (media.source == 'url')
      return InkWell(
        onTap: onTap,
        child: Image.network(
          media.remoteUrl ?? '',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              const _MediaError('Không tải được ảnh URL'),
        ),
      );
    return FutureBuilder<File?>(
      future: repository.localFile(media),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final file = snapshot.data;
        if (file == null)
          return const _MediaError('File không còn trên thiết bị');
        return InkWell(
          onTap: onTap,
          child: Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const _MediaError('File ảnh bị lỗi'),
          ),
        );
      },
    );
  }
}

class _VideoPreview extends StatefulWidget {
  const _VideoPreview({required this.media, required this.repository});
  final PickedMedia media;
  final RecipeMediaRepository repository;
  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class RecipeVideoPlayer extends StatelessWidget {
  const RecipeVideoPlayer({
    super.key,
    required this.media,
    required this.repository,
  });
  final PickedMedia media;
  final RecipeMediaRepository repository;

  @override
  Widget build(BuildContext context) =>
      _VideoPreview(media: media, repository: repository);
}

class _VideoPreviewState extends State<_VideoPreview> {
  VideoPlayerController? _controller;
  Future<Uint8List?>? _thumbnail;
  String? _error;
  bool _initializing = false;
  @override
  void initState() {
    super.initState();
    _thumbnail = _loadThumbnail();
  }

  Future<Uint8List?> _loadThumbnail() async {
    try {
      final file = await widget.repository.localFile(widget.media);
      if (file == null) return null;
      return await FcNativeVideoThumbnail().saveThumbnailToBytes(
        srcFile: file.path,
        width: 360,
        height: 360,
        quality: 75,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _initialize() async {
    setState(() => _initializing = true);
    try {
      if (widget.media.source == 'url') {
        _controller = VideoPlayerController.networkUrl(
          Uri.parse(widget.media.remoteUrl!),
        );
      } else {
        final file = await widget.repository.localFile(widget.media);
        if (file == null) throw StateError('File không còn trên thiết bị');
        _controller = VideoPlayerController.file(file);
      }
      await _controller!.initialize();
    } catch (_) {
      _controller?.dispose();
      _controller = null;
      _error = widget.media.source == 'local'
          ? 'File video không còn trên thiết bị'
          : 'Không phát được video. Nhấn để mở liên kết.';
    }
    if (mounted) setState(() => _initializing = false);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.media.source == 'url' && !widget.media.isDirectVideoUrl) {
      return InkWell(
        onTap: _openExternal,
        child: ColoredBox(
          color: const Color(0xFFEDE5FA),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.play_circle_outline,
                size: 44,
                color: Color(0xFF8C63DA),
              ),
              Text(
                widget.media.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    if (!_initializing && _controller == null && _error == null) {
      return InkWell(
        onTap: _initialize,
        child: FutureBuilder<Uint8List?>(
          future: _thumbnail,
          builder: (context, snapshot) => Stack(
            fit: StackFit.expand,
            children: [
              if (snapshot.data != null)
                Image.memory(snapshot.data!, fit: BoxFit.cover)
              else
                const ColoredBox(color: Color(0xFF27222F)),
              const Center(
                child: Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_initializing) return const Center(child: CircularProgressIndicator());
    final player = _controller;
    if (_error != null || player == null || !player.value.isInitialized) {
      return InkWell(
        onTap: widget.media.source == 'url' ? _openExternal : null,
        child: _MediaError(_error ?? 'Video không hợp lệ'),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        AspectRatio(
          aspectRatio: player.value.aspectRatio,
          child: VideoPlayer(player),
        ),
        Center(
          child: IconButton.filled(
            onPressed: () => setState(
              () => player.value.isPlaying ? player.pause() : player.play(),
            ),
            icon: Icon(player.value.isPlaying ? Icons.pause : Icons.play_arrow),
          ),
        ),
        if (widget.media.source == 'local')
          Positioned(
            right: 4,
            bottom: 4,
            child: IconButton.filledTonal(
              tooltip: 'Toàn màn hình',
              icon: const Icon(Icons.fullscreen),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => _FullScreenRecipeVideo(controller: player),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _openExternal() async {
    final uri = Uri.tryParse(widget.media.remoteUrl ?? '');
    if (uri != null && {'http', 'https'}.contains(uri.scheme)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}

class _FullScreenRecipeVideo extends StatefulWidget {
  const _FullScreenRecipeVideo({required this.controller});
  final VideoPlayerController controller;

  @override
  State<_FullScreenRecipeVideo> createState() => _FullScreenRecipeVideoState();
}

class _FullScreenRecipeVideoState extends State<_FullScreenRecipeVideo> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.value.aspectRatio > 1) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    }
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: SafeArea(
      child: Stack(
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: widget.controller.value.aspectRatio,
              child: VideoPlayer(widget.controller),
            ),
          ),
          Positioned(
            top: 8,
            left: 8,
            child: IconButton.filled(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Center(
            child: IconButton.filled(
              icon: Icon(
                widget.controller.value.isPlaying
                    ? Icons.pause
                    : Icons.play_arrow,
              ),
              onPressed: () => setState(() {
                widget.controller.value.isPlaying
                    ? widget.controller.pause()
                    : widget.controller.play();
              }),
            ),
          ),
        ],
      ),
    ),
  );
}

class _MediaError extends StatelessWidget {
  const _MediaError(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    color: Colors.black12,
    alignment: Alignment.center,
    padding: const EdgeInsets.all(8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.broken_image_outlined),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11),
        ),
      ],
    ),
  );
}

class RecipeCoverThumbnail extends ConsumerWidget {
  const RecipeCoverThumbnail({
    super.key,
    required this.recipe,
    this.fit = BoxFit.cover,
  });
  final Map<String, dynamic> recipe;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = recipe['cover_source'] as String?;
    if (source == 'url') {
      return Image.network(
        recipe['cover_remote_url'] as String? ?? '',
        fit: fit,
        errorBuilder: (_, _, _) => const _CoverPlaceholder(),
      );
    }
    final path = recipe['cover_local_path'] as String?;
    if (source != 'local' || path == null) return const _CoverPlaceholder();
    final repo = ref.read(recipeMediaRepositoryProvider);
    final media = PickedMedia(
      id: '',
      mediaType: 'image',
      name: '',
      source: 'local',
      localPath: path,
    );
    return FutureBuilder<File?>(
      future: repo.localFile(media),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting)
          return const Center(child: CircularProgressIndicator());
        final file = snapshot.data;
        return file == null
            ? const _CoverPlaceholder()
            : Image.file(
                file,
                fit: fit,
                errorBuilder: (_, _, _) => const _CoverPlaceholder(),
              );
      },
    );
  }
}

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();
  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0x148C63DA),
    child: Center(
      child: Icon(Icons.restaurant, color: Color(0xFF8C63DA), size: 42),
    ),
  );
}

class _ImageViewer extends StatelessWidget {
  const _ImageViewer({
    required this.images,
    required this.initialIndex,
    required this.repository,
  });
  final List<PickedMedia> images;
  final int initialIndex;
  final RecipeMediaRepository repository;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: PageView.builder(
      controller: PageController(
        initialPage: initialIndex < 0 ? 0 : initialIndex,
      ),
      itemCount: images.length,
      itemBuilder: (context, index) {
        final media = images[index];
        if (media.source == 'url')
          return InteractiveViewer(
            child: Image.network(
              media.remoteUrl ?? '',
              errorBuilder: (_, _, _) =>
                  const _MediaError('Không tải được ảnh'),
            ),
          );
        return FutureBuilder<File?>(
          future: repository.localFile(media),
          builder: (context, snapshot) => snapshot.data == null
              ? const _MediaError('File không còn trên thiết bị')
              : InteractiveViewer(
                  child: Image.file(
                    snapshot.data!,
                    errorBuilder: (_, _, _) =>
                        const _MediaError('File ảnh bị lỗi'),
                  ),
                ),
        );
      },
    ),
  );
}
