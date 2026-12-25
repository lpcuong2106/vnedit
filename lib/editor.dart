import 'dart:ui' as ui;
import 'dart:io';

import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import 'edit.dart';
import 'projects.dart';
import 'render.dart';
import 'text.dart';

enum Tool { adjust, looks, crop, cutout }

class Editor extends StatefulWidget {
  const Editor({super.key, required this.project, this.cutout = false});
  final Project project;
  final bool cutout;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late Tool tool = widget.cutout ? Tool.cutout : Tool.adjust;
  int adjustment = 0;
  Timeline history = Timeline();
  Edit? pending;
  Edit get edit => pending ?? history.current;
  ui.Image? photo, mask;
  bool busy = true, comparing = false;
  Project get project => widget.project;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      load();
    });
  }

  @override
  void dispose() {
    photo?.dispose();
    mask?.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final saved = await project.read();
      history = Timeline(saved);
      final preview = await decodePhoto(project.source, limit: 2048);
      if (!mounted) {
        preview.dispose();
        return;
      }
      setState(() => photo = preview);
      if (!project.thumb.existsSync()) {
        final small = await decodePhoto(project.source, limit: 360);
        try {
          await project.thumb.writeAsBytes(await png(small));
        } finally {
          small.dispose();
        }
      }
      if (!mounted) return;
      if (saved.background != Backdrop.original || widget.cutout) {
        await background(
          widget.cutout ? Backdrop.transparent : saved.background,
        );
      }
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr(
            'Không đọc được ảnh hoặc bản nháp.',
            'Unable to read photo or draft.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void changed() {
    setState(() => pending = null);
    try {
      project.save(history.current);
    } on FileSystemException {
      context.notify(
        context.tr(
          'Chưa lưu được nháp. Kiểm tra dung lượng.',
          'Draft not saved. Check storage.',
        ),
      );
    }
  }

  void apply(Edit value) {
    history.commit(value);
    changed();
  }

  Future<void> background(Backdrop value) async {
    if (value == Backdrop.original || mask != null) {
      apply(edit.change(background: value));
      return;
    }
    setState(() => busy = true);
    try {
      final m = await portraitMask(project.source);
      if (!mounted) {
        m.dispose();
        return;
      }
      mask = m;
      apply(edit.change(background: value));
    } catch (_) {
      if (mounted) {
        if (edit.background != Backdrop.original) {
          history = Timeline(edit.change(background: Backdrop.original));
        }
        context.notify(
          context.tr(
            'Không tách được nền. Vui lòng thử lại.',
            'Could not separate the background. Please retry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> auto() async {
    setState(() => busy = true);
    try {
      final small = await decodePhoto(project.source, limit: 256);
      try {
        final pixels = await small.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        if (!mounted) return;
        final estimate = autoTone(
          pixels!.buffer.asUint8List(
            pixels.offsetInBytes,
            pixels.lengthInBytes,
          ),
        );
        apply(
          edit.change(
            tone: (
              light: estimate.light,
              contrast: estimate.contrast,
              saturation: edit.tone.saturation,
              warmth: edit.tone.warmth,
            ),
          ),
        );
      } finally {
        small.dispose();
      }
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không phân tích được ảnh.', 'Analysis failed.'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export() async {
    setState(() => busy = true);
    try {
      // Bound single-surface rendering until a tiled exporter is available.
      final dir = await (await getTemporaryDirectory()).createTemp('export-');
      try {
        final file = File(
          '${dir.path}/Vnedit-${DateTime.now().millisecondsSinceEpoch}.png',
        );
        final full = await decodePhoto(project.source, limit: 4096);
        try {
          if (!mounted) return;
          await file.writeAsBytes(await renderPng(full, edit, mask));
        } finally {
          full.dispose();
        }
        await Gal.putImage(file.path);
        if (mounted) {
          context.notify(
            context.tr(
              'Đã lưu PNG vào thư viện.',
              'PNG saved to your library.',
            ),
          );
        }
      } finally {
        await dir.delete(recursive: true);
      }
    } catch (e) {
      if (mounted) {
        final denied =
            e is GalException && e.type == GalExceptionType.permissionDenied;
        context.notify(
          denied
              ? context.tr(
                  'Cho phép thêm ảnh trong Cài đặt.',
                  'Allow photo access in Settings.',
                )
              : context.tr(
                  'Không lưu được ảnh. Kiểm tra dung lượng.',
                  'Save failed. Check storage.',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final labels = [
      t('Điều chỉnh', 'Adjust'),
      t('Bộ lọc', 'Filters'),
      t('Cắt ảnh', 'Crop'),
      t('Tách nền AI', 'AI cutout'),
    ];
    final shown = comparing ? const Edit() : edit;
    final p = photo;
    return Scaffold(
      backgroundColor: const Color(0xff101211),
      body: SafeArea(
        child: Stack(
          children: [
            AbsorbPointer(
              absorbing: busy,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        const BackButton(),
                        IconButton(
                          tooltip: t('Hoàn tác', 'Undo'),
                          icon: const Icon(Icons.undo),
                          onPressed: history.canUndo
                              ? () {
                                  history.undo();
                                  changed();
                                }
                              : null,
                        ),
                        IconButton(
                          tooltip: t('Làm lại', 'Redo'),
                          icon: const Icon(Icons.redo),
                          onPressed: history.canRedo
                              ? () {
                                  history.redo();
                                  changed();
                                }
                              : null,
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: p == null ? null : export,
                          child: Text(t('Lưu', 'Save')),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: p == null
                          ? (busy
                                ? const SizedBox()
                                : Text(
                                    t('Không mở được ảnh', 'Cannot open photo'),
                                  ))
                          : InteractiveViewer(
                              maxScale: 6,
                              child: AspectRatio(
                                aspectRatio: shown
                                    .outputSize(p.width, p.height)
                                    .aspectRatio,
                                child: CustomPaint(
                                  painter: PhotoPainter(p, shown, mask),
                                ),
                              ),
                            ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        TextButton(
                          onPressed: () => apply(const Edit()),
                          child: Text(t('Đặt lại', 'Reset')),
                        ),
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              'PNG  ·  ≤ 4096 px',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.white60,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Listener(
                          onPointerDown: (_) =>
                              setState(() => comparing = true),
                          onPointerUp: (_) => setState(() => comparing = false),
                          onPointerCancel: (_) =>
                              setState(() => comparing = false),
                          child: Tooltip(
                            message: t(
                              'Giữ để xem ảnh gốc',
                              'Hold for original',
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(12),
                              child: Icon(Icons.compare),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (p != null)
                    ColoredBox(
                      color: ink,
                      child: SafeArea(
                        top: false,
                        bottom: false,
                        child: SizedBox(
                          height: MediaQuery.sizeOf(context).height < 530
                              ? 145
                              : 206,
                          child: SingleChildScrollView(
                            child: Column(
                              children: [
                                const SizedBox(height: 12),
                                panel(),
                                const Divider(
                                  color: Colors.white12,
                                  height: 15,
                                ),
                                Row(
                                  children: [
                                    for (final item in Tool.values)
                                      Expanded(
                                        child: InkWell(
                                          onTap: () =>
                                              setState(() => tool = item),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Column(
                                              children: [
                                                Icon(
                                                  [
                                                    Icons.tune,
                                                    Icons
                                                        .filter_vintage_outlined,
                                                    Icons.crop,
                                                    Icons.auto_awesome_outlined,
                                                  ][item.index],
                                                  color: item == tool
                                                      ? lime
                                                      : Colors.white60,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  labels[item.index],
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: item == tool
                                                        ? lime
                                                        : Colors.white70,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (busy)
              const Positioned.fill(
                child: ColoredBox(
                  color: Colors.black38,
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget strip(List<Widget> children) => SizedBox(
    height: 56,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        for (final c in children)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(child: c),
          ),
      ],
    ),
  );

  Widget option(
    String label,
    bool selected,
    VoidCallback pick, {
    Widget? avatar,
  }) => ChoiceChip(
    label: Text(label),
    avatar: avatar,
    showCheckmark: false,
    selected: selected,
    onSelected: (_) => pick(),
    selectedColor: lime,
    labelStyle: TextStyle(color: selected ? ink : Colors.white),
  );

  Widget slider(int value, Edit Function(int) update, {double min = -100}) =>
      Row(
        children: [
          Expanded(
            child: Slider(
              min: min,
              max: 100,
              value: value.toDouble(),
              onChanged: (v) => setState(() => pending = update(v.round())),
              onChangeEnd: (v) => apply(update(v.round())),
            ),
          ),
          SizedBox(
            width: 54,
            child: Text(
              '$value',
              style: const TextStyle(color: lime, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );

  Widget panel() {
    final t = context.tr;
    final tone = edit.tone;
    final names = [
      t('Độ sáng', 'Light'),
      t('Tương phản', 'Contrast'),
      t('Bão hòa', 'Saturation'),
      t('Độ ấm', 'Warmth'),
    ];
    switch (tool) {
      case Tool.adjust:
        return Column(
          children: [
            slider(
              [
                tone.light,
                tone.contrast,
                tone.saturation,
                tone.warmth,
              ][adjustment],
              (v) => edit.change(
                tone: (
                  light: adjustment == 0 ? v : tone.light,
                  contrast: adjustment == 1 ? v : tone.contrast,
                  saturation: adjustment == 2 ? v : tone.saturation,
                  warmth: adjustment == 3 ? v : tone.warmth,
                ),
              ),
            ),
            strip([
              ActionChip(
                avatar: const Icon(Icons.auto_fix_high, size: 17),
                label: Text(t('Tự động', 'Auto')),
                onPressed: auto,
              ),
              for (int i = 0; i < names.length; i++)
                option(
                  names[i],
                  adjustment == i,
                  () => setState(() => adjustment = i),
                ),
            ]),
          ],
        );
      case Tool.looks:
        return Column(
          children: [
            if (edit.look == Look.original)
              SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    t(
                      'Chọn bộ lọc để chỉnh cường độ',
                      'Choose a filter to adjust strength',
                    ),
                  ),
                ),
              )
            else
              slider(edit.strength, (v) => edit.change(strength: v), min: 0),
            strip([
              for (final look in Look.values)
                option(
                  [
                    t('Gốc', 'Original'),
                    'Amber',
                    'Jade',
                    'Dusk',
                    'Mono',
                    'Fade',
                  ][look.index],
                  edit.look == look,
                  () => apply(edit.change(look: look, strength: 100)),
                ),
            ]),
          ],
        );
      case Tool.crop:
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => apply(edit.change(turns: edit.turns + 1)),
                  icon: const Icon(Icons.rotate_right),
                  label: Text(t('Xoay', 'Rotate')),
                ),
                TextButton.icon(
                  onPressed: () => apply(edit.change(mirror: !edit.mirror)),
                  icon: const Icon(Icons.flip),
                  label: Text(t('Lật', 'Flip')),
                ),
              ],
            ),
            strip([
              for (final frame in Frame.values)
                option(
                  [
                    t('Gốc', 'Original'),
                    '1:1',
                    '4:5',
                    '16:9',
                    '9:16',
                  ][frame.index],
                  edit.frame == frame,
                  () => apply(edit.change(frame: frame)),
                ),
            ]),
          ],
        );
      case Tool.cutout:
        return Column(
          children: [
            SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  t('Tách người trên thiết bị', 'On-device portrait cutout'),
                ),
              ),
            ),
            strip([
              for (final bg in Backdrop.values)
                option(
                  [
                    t('Gốc', 'Original'),
                    t('Trong suốt', 'Clear'),
                    t('Trắng', 'Paper'),
                    t('Trời', 'Sky'),
                    t('Hồng', 'Rose'),
                    t('Bạc hà', 'Mint'),
                    t('Đen', 'Ink'),
                  ][bg.index],
                  edit.background == bg,
                  () => background(bg),
                  avatar: bg.index < 2
                      ? null
                      : CircleAvatar(backgroundColor: bg.color),
                ),
            ]),
          ],
        );
    }
  }
}
