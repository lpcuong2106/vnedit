import 'dart:ui' as ui;
import 'dart:io';

import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import 'collection_tabs.dart';
import 'edit.dart';
import 'projects.dart';
import 'render.dart';
import 'text.dart';

enum Tool { adjust, looks, crop, cutout }

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.project,
    this.cutout = false,
    this.preset,
    this.enhance = false,
  });
  final Project project;
  final bool cutout, enhance;
  final Look? preset;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late Tool tool = widget.cutout
      ? Tool.cutout
      : widget.preset != null
      ? Tool.looks
      : Tool.adjust;
  int adjustment = 0;
  Collection collection = Collection.essentials;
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
      collection = saved.look.collection ?? Collection.essentials;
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
      if (widget.preset != null) apply(edit.change(look: widget.preset));
      if (widget.enhance) await auto();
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
    setState(() {
      if (history.current.look.collection != null) {
        collection = history.current.look.collection!;
      }
      pending = null;
      comparing = false;
    });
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
    final p = photo;
    return Scaffold(
      backgroundColor: canvasBlack,
      body: SafeArea(
        child: Stack(
          children: [
            AbsorbPointer(
              absorbing: busy,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
                    child: Row(
                      children: [
                        const BackButton(),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: t('Hoàn tác', 'Undo'),
                          icon: const Icon(Icons.undo_rounded),
                          onPressed: history.canUndo
                              ? () {
                                  history.undo();
                                  changed();
                                }
                              : null,
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: t('Làm lại', 'Redo'),
                          icon: const Icon(Icons.redo_rounded),
                          onPressed: history.canRedo
                              ? () {
                                  history.redo();
                                  changed();
                                }
                              : null,
                        ),
                        const Spacer(),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(76, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          onPressed: p == null ? null : export,
                          child: Text(
                            t('Lưu', 'Save'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: p == null
                        ? Center(
                            child: busy
                                ? const SizedBox()
                                : Text(
                                    t('Không mở được ảnh', 'Cannot open photo'),
                                  ),
                          )
                        : LayoutBuilder(
                            builder: (context, size) {
                              final side =
                                  size.maxWidth > size.maxHeight * 1.3 &&
                                  size.maxWidth >= 550;
                              final controls = toolbar();
                              return side
                                  ? Row(
                                      children: [
                                        Expanded(child: stage(p)),
                                        SizedBox(
                                          width: (size.maxWidth * .44).clamp(
                                            278,
                                            420,
                                          ),
                                          child: controls,
                                        ),
                                      ],
                                    )
                                  : Column(
                                      children: [
                                        Expanded(child: stage(p)),
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxHeight: size.maxHeight * .55,
                                          ),
                                          child: controls,
                                        ),
                                      ],
                                    );
                            },
                          ),
                  ),
                ],
              ),
            ),
            if (busy)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black54,
                  child: Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: t('Đang xử lý', 'Processing'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget stage(ui.Image image) {
    final t = context.tr;
    final shown = comparing ? const Edit() : edit;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: InteractiveViewer(
              maxScale: 6,
              child: AspectRatio(
                aspectRatio: shown
                    .outputSize(image.width, image.height)
                    .aspectRatio,
                child: Semantics(
                  image: true,
                  label: comparing
                      ? t('Ảnh gốc', 'Original photo')
                      : t('Ảnh đang chỉnh', 'Edited photo'),
                  child: CustomPaint(
                    painter: shown.background == Backdrop.transparent
                        ? const _Checker()
                        : null,
                    foregroundPainter: PhotoPainter(image, shown, mask),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            children: [
              IconButton(
                tooltip: t('Đặt lại tất cả', 'Reset all'),
                icon: const Icon(Icons.restart_alt_rounded),
                onPressed: () => apply(const Edit()),
              ),
              const Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'PNG  ·  ≤ 4096 px',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Semantics(
                  button: true,
                  toggled: comparing,
                  onTap: () => setState(() => comparing = !comparing),
                  child: GestureDetector(
                    onTap: () => setState(() => comparing = !comparing),
                    onLongPressStart: (_) => setState(() => comparing = true),
                    onLongPressEnd: (_) => setState(() => comparing = false),

                    child: Container(
                      alignment: Alignment.center,
                      constraints: const BoxConstraints(minHeight: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: comparing ? lime : surface,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.compare_rounded,
                              size: 18,
                              color: comparing ? ink : Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              comparing
                                  ? t('Đã chỉnh', 'Edited')
                                  : t('Ảnh gốc', 'Original'),
                              style: TextStyle(
                                color: comparing ? ink : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget toolbar() {
    final t = context.tr;
    final labels = [
      t('Điều chỉnh', 'Adjust'),
      t('Bộ lọc', 'Filters'),
      t('Cắt ảnh', 'Crop'),
      t('Tách nền AI', 'AI cutout'),
    ];
    return Material(
      color: ink,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: panel(),
            ),
          ),
          const Divider(height: 1, color: Colors.white12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in Tool.values) ...[
                  if (item.index != 0) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: item == tool,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => setState(() {
                          tool = item;
                          comparing = false;
                        }),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            children: [
                              Container(
                                width: 54,
                                height: 32,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  color: item == tool
                                      ? lime
                                      : Colors.transparent,
                                ),
                                child: Icon(
                                  [
                                    Icons.tune_rounded,
                                    Icons.filter_vintage_outlined,
                                    Icons.crop_rounded,
                                    Icons.auto_awesome_outlined,
                                  ][item.index],
                                  size: 22,
                                  color: item == tool ? ink : muted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                labels[item.index],
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: item == tool ? lime : muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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
    showCheckmark: true,
    checkmarkColor: ink,
    selected: selected,
    onSelected: (_) => pick(),
    selectedColor: lime,
    labelStyle: TextStyle(color: selected ? ink : Colors.white),
  );

  Widget slider(int value, Edit Function(int) update, {double min = -100}) {
    final t = context.tr;
    final label = tool == Tool.looks
        ? edit.look.title
        : [
            t('Độ sáng', 'Light'),
            t('Tương phản', 'Contrast'),
            t('Bão hòa', 'Saturation'),
            t('Độ ấm', 'Warmth'),
          ][adjustment];
    return Column(
      children: [
        Semantics(
          liveRegion: false,
          child: Text(
            '$label   $value',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: lime,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              IconButton(
                tooltip: t('Giảm', 'Decrease'),
                icon: const Icon(Icons.remove_circle_outline_rounded),
                onPressed: value > min ? () => apply(update(value - 1)) : null,
              ),
              Expanded(
                child: Semantics(
                  label: label,
                  child: Slider(
                    min: min,
                    max: 100,
                    value: value.toDouble(),
                    onChanged: (v) => setState(() {
                      comparing = false;
                      pending = update(v.round());
                    }),
                    onChangeEnd: (v) => apply(update(v.round())),
                  ),
                ),
              ),
              IconButton(
                tooltip: t('Tăng', 'Increase'),
                icon: const Icon(Icons.add_circle_outline_rounded),
                onPressed: value < 100 ? () => apply(update(value + 1)) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget previewFilter(Look look) {
    final active = look == edit.look;
    return Semantics(
      selected: active,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: active
            ? null
            : () => apply(edit.change(look: look, strength: 100)),
        child: SizedBox(
          width: 76,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    width: 2,
                    color: active ? lime : Colors.transparent,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    children: [
                      ColorFiltered(
                        colorFilter: ColorFilter.matrix(
                          edit.change(look: look, strength: 100).matrix,
                        ),
                        child: RawImage(
                          image: photo,
                          fit: BoxFit.cover,
                          width: 68,
                          height: 58,
                          filterQuality: FilterQuality.low,
                        ),
                      ),
                      if (active)
                        const Positioned(
                          bottom: 4,
                          right: 4,
                          child: CircleAvatar(
                            radius: 10,
                            backgroundColor: lime,
                            child: Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                look == Look.original
                    ? context.tr('Gốc', 'Original')
                    : look.title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: active ? lime : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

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
                height: 68,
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
            CollectionTabs(
              selected: collection,
              onChanged: (value) => setState(() => collection = value),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              key: ValueKey(collection),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final look in [Look.original, ...collection.looks])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: previewFilter(look),
                    ),
                ],
              ),
            ),
          ],
        );
      case Tool.crop:
        return Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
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

class _Checker extends CustomPainter {
  const _Checker();
  @override
  void paint(Canvas c, Size size) {
    final paint = Paint()..color = const Color(0xff383a3d);
    c.drawRect(Offset.zero & size, Paint()..color = surface);
    final path = Path();
    for (int row = 0; row * 14 < size.height; row++) {
      for (int col = row % 2; col * 14 < size.width; col += 2) {
        path.addRect(Rect.fromLTWH(col * 14.0, row * 14.0, 14, 14));
      }
    }
    c.save();
    c.clipRect(Offset.zero & size);
    c.drawPath(path, paint);
    c.restore();
  }

  @override
  bool shouldRepaint(_Checker old) => false;
}
