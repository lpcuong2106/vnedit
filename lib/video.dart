import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart' show openFile, XTypeGroup;
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart' hide Clip;
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as ve;
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams;
import 'package:video_player/video_player.dart';

import 'composition.dart';
import 'edit.dart';
import 'movie.dart';
import 'portrait.dart';
import 'render.dart';
import 'text.dart';

class VideoStudio extends StatefulWidget {
  const VideoStudio(this.file, {super.key});
  final File file;
  @override
  State<VideoStudio> createState() => _VideoStudioState();
}

class _VideoStudioState extends State<VideoStudio> {
  final movie = Movie();
  final title = TextEditingController();
  VideoPlayerController? player;
  Directory? cache;
  bool loading = true, failed = false, cancelled = false;
  double? progress;
  int index = 0, tab = 0;
  Beauty? target = Beauty.natural;
  String? recipeName;
  Clip get clip => movie.clips[index];
  String time(Duration d) => '${(d.inMilliseconds / 1000).toStringAsFixed(1)}s';
  @override
  void initState() {
    super.initState();
    add(widget.file);
  }

  @override
  void dispose() {
    cancelled = true;
    player?.dispose();
    title.dispose();
    cache?.delete(recursive: true);
    super.dispose();
  }

  void checkEnd() {
    final p = player;
    if (p != null && p.value.isPlaying && p.value.position >= clip.end) {
      p.pause();
    }
  }

  Future<void> run(Future<void> Function() job) async {
    setState(() {
      loading = true;
      progress = null;
      cancelled = false;
    });
    try {
      await player?.pause();
      await job();
    } catch (error) {
      if (mounted && !cancelled) {
        failed = player == null;
        context.notify(
          error is NoSubject
              ? context.tr(
                  'Không tìm thấy khuôn mặt hoặc vóc dáng trong đoạn này.',
                  'No subject detected in this clip.',
                )
              : context.tr(
                  'Không thể xử lý tệp. Kiểm tra định dạng, quyền truy cập và dung lượng.',
                  'Could not process media. Check format, access and free space.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> load(File file, {int? existing}) async {
    final next = VideoPlayerController.file(file);
    try {
      await next.initialize();
      if (next.value.duration.inMilliseconds <= 0) {
        throw const FormatException();
      }
      if (!mounted) {
        await next.dispose();
        return;
      }
      if (existing == null) {
        movie.clips.add(Clip(file, next.value.size, next.value.duration));
      }
      index = existing ?? movie.clips.length - 1;
      final old = player;
      player = next;
      old?.removeListener(checkEnd);
      await old?.dispose();
      if (!mounted) return;
      next.addListener(checkEnd);
      await next.seekTo(clip.start);
      await next.setPlaybackSpeed(clip.speed);
      await next.setVolume(clip.volume);
    } catch (_) {
      if (player != next) await next.dispose();
      rethrow;
    }
  }

  Future<void> add(File file) => run(() => load(file));
  Future<void> pick(bool photo) => run(() async {
    if (!photo) {
      final video = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (video != null) await load(File(video.path));
      return;
    }
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (image == null || !mounted) return;
    cache ??= await (await getTemporaryDirectory()).createTemp('slides-');
    final path = '${cache!.path}/${DateTime.now().microsecondsSinceEpoch}.mp4';
    final still = await decodePhoto(File(image.path), limit: 1920);
    try {
      await ve.ProVideoEditor.instance.renderStopMotionToFile(
        path,
        ve.StopMotionRenderData(
          resolution: Movie.evenSize(movie.clips.first.size, 1920),
          frames: [
            ve.StopMotionFrame(
              image: ve.EditorLayerImage.memory(await png(still)),
              duration: const Duration(seconds: 3),
            ),
          ],
        ),
      );
    } finally {
      still.dispose();
    }
    await load(File(path));
  });

  Future<void> audio() => run(() async {
    final result = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(
          label: 'Audio',
          extensions: ['m4a', 'mp3', 'aac', 'wav'],
          uniformTypeIdentifiers: ['public.audio'],
        ),
      ],
    );
    if (result != null) movie.music = File(result.path);
  });

  Future<void> recipes() => run(() async {
    final file = File(
      '${(await getApplicationSupportDirectory()).path}/recipes.json',
    );
    final data = await file.exists()
        ? jsonDecode(await file.readAsString()) as Map<String, dynamic>
        : <String, dynamic>{};
    if (!mounted) return;
    if (data.isEmpty) {
      context.notify(
        context.tr(
          'Hãy lưu công thức màu trong Chỉnh ảnh.',
          'Save a color recipe in Edit photo first.',
        ),
      );
      return;
    }
    final key = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final name in data.keys)
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(name),
                onTap: () => Navigator.pop(ctx, name),
              ),
          ],
        ),
      ),
    );
    if (key != null) {
      movie.grade = Edit.fromJson(data[key]).colorsOnly;
      recipeName = key;
    }
  });

  Future<void> export() async {
    if (movie.detailed && movie.length > Movie.limit) {
      context.notify(
        context.tr(
          'Cắt tổng thời lượng còn tối đa 12 giây hoặc tắt xử lý từng khung hình.',
          'Trim to 12 seconds total or turn off frame processing.',
        ),
      );
      return;
    }
    final t = context.tr;
    await run(() async {
      final dir = await (await getTemporaryDirectory()).createTemp('movie-');
      try {
        final output = await movie.render(dir, (p) {
          if (mounted) setState(() => progress = p);
        }, () => cancelled);
        if (!mounted || cancelled) return;
        final preview = VideoPlayerController.file(File(output));
        try {
          await preview.initialize();
          await preview.setLooping(true);
          if (!mounted) return;
          await preview.play();
          if (!mounted) return;
          final choice = await Navigator.of(context).push<int>(
            MaterialPageRoute(
              builder: (ctx) => Scaffold(
                backgroundColor: canvasBlack,
                appBar: AppBar(title: Text(t('Xem trước', 'Preview'))),
                body: SafeArea(
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: preview.value.aspectRatio,
                            child: VideoPlayer(preview),
                          ),
                        ),
                      ),
                      VideoProgressIndicator(
                        preview,
                        allowScrubbing: true,
                        padding: const EdgeInsets.all(14),
                      ),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          ValueListenableBuilder(
                            valueListenable: preview,
                            builder: (_, v, child) => IconButton(
                              tooltip: v.isPlaying
                                  ? t('Tạm dừng', 'Pause')
                                  : t('Phát', 'Play'),
                              onPressed: v.isPlaying
                                  ? preview.pause
                                  : preview.play,
                              icon: Icon(
                                v.isPlaying ? Icons.pause : Icons.play_arrow,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: t('Chia sẻ', 'Share'),
                            onPressed: () => Navigator.pop(ctx, 2),
                            icon: const Icon(Icons.ios_share_rounded),
                          ),
                          FilledButton.icon(
                            onPressed: () => Navigator.pop(ctx, 1),
                            icon: const Icon(Icons.download_rounded),
                            label: Text(t('Lưu video', 'Save video')),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          );
          if (choice == 1) {
            await Gal.putVideo(output);
            if (mounted) {
              context.notify(
                t('Đã lưu video vào thư viện.', 'Video saved to gallery.'),
              );
            }
          } else if (choice == 2 && mounted) {
            final box = context.findRenderObject()! as RenderBox;
            await SharePlus.instance.share(
              ShareParams(
                files: [XFile(output)],
                sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
              ),
            );
          }
        } finally {
          await preview.dispose();
        }
      } finally {
        await dir.delete(recursive: true);
      }
    });
  }

  Widget rail(List<Widget> items) => SizedBox(
    height: 54,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(child: item),
          ),
      ],
    ),
  );
  Widget chip(String name, bool selected, VoidCallback tap) => ChoiceChip(
    selected: selected,
    label: Text(name, style: TextStyle(color: selected ? ink : Colors.white)),
    onSelected: (_) => setState(tap),
  );
  Widget slider(String label, double value, ValueChanged<double> change) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            Expanded(
              flex: 2,
              child: Slider(
                value: value,
                onChanged: (n) => setState(() => change(n)),
              ),
            ),
            Text(
              '${(value * 100).round()}%',
              style: const TextStyle(color: lime),
            ),
          ],
        ),
      );
  Widget panel() {
    final t = context.tr;
    final m = movie, c = clip;
    final grade = m.grade;
    final caption =
        m.caption ??
        const PhotoLayer(
          ElementKind.text,
          '',
          size: .16,
          outline: true,
          center: Offset(.5, .79),
        );
    final speed = c.speed;
    switch (tab) {
      case 0:
        return Column(
          children: [
            rail([
              ActionChip(
                avatar: const Icon(Icons.add),
                label: const Text('Video'),
                onPressed: () => pick(false),
              ),
              ActionChip(
                avatar: const Icon(Icons.add),
                label: Text(t('Ảnh 3s', 'Photo 3s')),
                onPressed: () => pick(true),
              ),
              for (final (i, part) in m.clips.indexed)
                ChoiceChip(
                  label: Text(
                    '${i + 1} · ${time(part.length)}',
                    style: TextStyle(color: index == i ? ink : Colors.white),
                  ),
                  selected: index == i,
                  onSelected: (_) => run(() => load(part.file, existing: i)),
                ),
              if (m.clips.length > 1) ...[
                if (index > 0)
                  IconButton(
                    tooltip: t('Đưa về trước', 'Move earlier'),
                    onPressed: () => setState(() {
                      final old = m.clips.removeAt(index);
                      m.clips.insert(--index, old);
                    }),
                    icon: const Icon(Icons.arrow_back),
                  ),
                IconButton(
                  tooltip: t('Bỏ đoạn', 'Remove clip'),
                  onPressed: () => run(() async {
                    final old = index;
                    final next = index == 0 ? 1 : 0;
                    await load(m.clips[next].file, existing: next);
                    m.clips.removeAt(old);
                    index = 0;
                  }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ]),
            Text(
              '${time(c.start)}     —     ${time(c.end)}     ·     $speed×',
              style: const TextStyle(color: lime),
            ),
            RangeSlider(
              values: RangeValues(
                c.start.inMilliseconds.toDouble(),
                c.end.inMilliseconds.toDouble(),
              ),
              max: c.duration.inMilliseconds.toDouble(),
              onChanged: (r) {
                if (r.end - r.start <
                    math.min(200, c.duration.inMilliseconds)) {
                  return;
                }
                setState(() {
                  c.start = Duration(milliseconds: r.start.round());
                  c.end = Duration(milliseconds: r.end.round());
                });
              },
              onChangeStart: (_) => player?.pause(),
              onChangeEnd: (_) => player?.seekTo(c.start),
            ),
            rail([
              for (final v in [.5, .75, 1.0, 1.25, 1.5, 2.0])
                chip('$v×', speed == v, () {
                  c.speed = v;
                  player?.setPlaybackSpeed(v);
                }),
            ]),
            if (m.clips.length > 1)
              rail([
                chip(
                  t('Cắt thẳng', 'Cut'),
                  m.transition == null,
                  () => m.transition = null,
                ),
                for (final tr in [
                  ve.ClipTransitionType.dissolve,
                  ve.ClipTransitionType.fadeToBlack,
                  ve.ClipTransitionType.wipe,
                  ve.ClipTransitionType.zoomIn,
                  ve.ClipTransitionType.lightLeak,
                ])
                  chip(tr.name, m.transition == tr, () => m.transition = tr),
              ]),
          ],
        );
      case 1:
        return Column(
          children: [
            rail([
              ActionChip(
                avatar: const Icon(Icons.bookmarks_outlined),
                label: Text(recipeName ?? t('Công thức', 'Recipes')),
                onPressed: recipes,
              ),
              for (final look in Look.values)
                chip(look.title, recipeName == null && look == grade.look, () {
                  m.grade = Edit(look: look);
                  recipeName = null;
                }),
            ]),
            slider(
              t('Mức lọc', 'Strength'),
              grade.strength / 100,
              (n) => m.grade = grade.change(strength: (n * 100).round()),
            ),
          ],
        );
      case 2:
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: title,
                maxLength: 120,
                decoration: InputDecoration(
                  hintText: t('Nhập chữ trên video', 'Add a caption'),
                  counterText: '',
                ),
                onChanged: (s) => setState(
                  () => m.caption = s.trim().isEmpty
                      ? null
                      : caption.change(content: s),
                ),
              ),
            ),
            rail([
              for (final f in Lettering.values)
                chip(
                  f.name,
                  caption.font == f,
                  () => m.caption = caption.change(font: f),
                ),
              chip(
                t('Chuyển động', 'Animate'),
                m.animate,
                () => m.animate = !m.animate,
              ),
            ]),
            rail([
              if (m.sticker != null)
                IconButton(
                  tooltip: t('Xóa nhãn', 'Clear sticker'),
                  onPressed: () => setState(() => m.sticker = null),
                  icon: const Icon(Icons.close),
                ),
              for (final (i, s) in stickers.indexed)
                IconButton(
                  tooltip: '${t('Nhãn', 'Sticker')} ${i + 1}',
                  icon: Icon(
                    s,
                    color: m.sticker?.content == '$i' ? lime : muted,
                  ),
                  onPressed: () => setState(
                    () => m.sticker = PhotoLayer(
                      ElementKind.icon,
                      '$i',
                      size: .14,
                      center: const Offset(.8, .18),
                      shadow: true,
                    ),
                  ),
                ),
            ]),
            if (m.caption != null)
              slider(
                t('Vị trí chữ', 'Text height'),
                caption.center.dy,
                (v) => m.caption = caption.change(center: Offset(.5, v)),
              ),
          ],
        );
      case 3:
        return Column(
          children: [
            rail([
              chip(t('Tắt', 'Off'), m.effect == null, () => m.effect = null),
              for (final f in ve.VideoEffectType.values)
                chip(f.name, m.effect == f, () => m.effect = f),
            ]),
            slider(t('Hiệu ứng', 'Effect'), m.fx, (n) => m.fx = n),
          ],
        );
      case 4:
        return Column(
          children: [
            slider(t('Tiếng gốc', 'Clip audio'), c.volume, (n) {
              c.volume = n;
              player?.setVolume(n);
            }),
            rail([
              ActionChip(
                label: Text(
                  m.music?.uri.pathSegments.last ??
                      t('Nhạc từ máy', 'Local audio'),
                ),
                avatar: const Icon(Icons.audiotrack),
                onPressed: audio,
              ),
              if (m.music != null)
                IconButton(
                  tooltip: t('Bỏ nhạc', 'Remove audio'),
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => m.music = null),
                ),
            ]),
            if (m.music != null)
              slider(
                t('Nhạc nền', 'Music'),
                m.musicVolume,
                (n) => m.musicVolume = n,
              ),
          ],
        );
      default:
        return Column(
          children: [
            rail([
              chip(t('Tắt hết', 'Clear'), !m.detailed, () {
                m.beauty.clear();
                m.restore = 0;
                m.slim = 0;
                m.grade = grade.change(settings: {});
                recipeName = null;
              }),
              for (final b in [
                Beauty.natural,
                Beauty.firm,
                Beauty.light,
                Beauty.skin,
                Beauty.wrinkles,
                Beauty.circles,
                Beauty.peach,
                Beauty.glam,
                Beauty.lips,
                Beauty.blush,
                Beauty.eyes,
                Beauty.teeth,
              ])
                chip(t(b.vi, b.en), target == b, () => target = b),
            ]),
            slider(
              t(target!.vi, target!.en),
              (m.beauty[target] ?? 0) / 100,
              (v) => m.beauty[target!] = (v * 100).round(),
            ),
            slider(
              t('Thon dáng', 'Slim body'),
              m.slim / 100,
              (v) => m.slim = (v * 100).round(),
            ),
            slider(
              t('Nét và sáng', 'Enhance'),
              m.restore / 100,
              (v) => m.restore = (v * 100).round(),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final p = player;
    final tabs = [
      (Icons.content_cut, t('Cắt ghép', 'Trim')),
      (Icons.filter_vintage_outlined, t('Bộ lọc', 'Filters')),
      (Icons.title, t('Chữ & nhãn', 'Layers')),
      (Icons.auto_awesome_outlined, t('Hiệu ứng', 'Effects')),
      (Icons.music_note_outlined, t('Âm thanh', 'Audio')),
      (Icons.face_retouching_natural, t('Làm đẹp', 'Beauty')),
    ];
    return Scaffold(
      backgroundColor: canvasBlack,
      appBar: AppBar(
        title: Text(
          'Video · ${time(movie.length)}',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: loading || p == null ? null : export,
            child: Text(t('Xem & lưu', 'Preview & save')),
          ),
        ],
      ),
      body: SafeArea(
        child: loading
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(value: progress),
                    const SizedBox(height: 12),
                    Text(
                      progress == null
                          ? t('Đang xử lý…', 'Processing…')
                          : '${(progress! * 100).round()}%',
                    ),
                  ],
                ),
              )
            : failed || p == null
            ? Center(child: Text(t('Không mở được video', 'Cannot open video')))
            : Column(
                children: [
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: p.value.aspectRatio,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColorFiltered(
                              colorFilter: ColorFilter.matrix(
                                movie.grade.matrix,
                              ),
                              child: VideoPlayer(p),
                            ),
                            CustomPaint(
                              painter: _Titles([
                                ?movie.caption,
                                ?movie.sticker,
                              ]),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      ValueListenableBuilder(
                        valueListenable: p,
                        builder: (_, v, child) => IconButton(
                          tooltip: v.isPlaying
                              ? t('Dừng', 'Pause')
                              : t('Phát', 'Play'),
                          onPressed: () async {
                            if (v.isPlaying) {
                              await p.pause();
                              return;
                            }
                            if (v.position >= clip.end ||
                                v.position < clip.start) {
                              await p.seekTo(clip.start);
                            }
                            if (mounted) await p.play();
                          },
                          icon: Icon(
                            v.isPlaying
                                ? Icons.pause
                                : Icons.play_arrow_rounded,
                            color: lime,
                          ),
                        ),
                      ),
                      Expanded(
                        child: VideoProgressIndicator(
                          p,
                          allowScrubbing: true,
                          padding: const EdgeInsets.symmetric(
                            vertical: 20,
                            horizontal: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Flexible(
                    fit: FlexFit.loose,
                    child: Material(
                      color: ink,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              child: Text(
                                tab == 5 || movie.detailed
                                    ? t(
                                        'Xử lý từng khung khi xuất · tối đa 12s, 720 px, 12 fps',
                                        'Per-frame export · up to 12s, 720 px, 12 fps',
                                      )
                                    : t(
                                        'Xem & lưu để xem đủ hiệu ứng và âm thanh',
                                        'Preview & save to review all effects and audio',
                                      ),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: muted,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            KeyedSubtree(key: ValueKey(tab), child: panel()),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: ink,
                    child: rail([
                      for (final (i, item) in tabs.indexed)
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            foregroundColor: tab == i ? lime : muted,
                          ),
                          icon: Icon(item.$1),
                          label: Text(item.$2),
                          onPressed: () => setState(() => tab = i),
                        ),
                    ]),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Titles extends CustomPainter {
  _Titles(this.layers);
  final List<PhotoLayer> layers;
  @override
  void paint(Canvas canvas, Size size) =>
      drawContent(canvas, size, Edit(layers: layers), {});
  @override
  bool shouldRepaint(_Titles old) => true;
}
