import 'dart:ui' as ui;
import 'dart:io';
import 'dart:convert';
import 'dart:math' as math;

import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams;

import 'package:engine/engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';

import 'collection_tabs.dart';
import 'composition.dart';
import 'curve.dart';
import 'portrait.dart';
import 'body.dart';
import 'imagine.dart';

import 'package:http/http.dart' as http;

import 'stage.dart';
import 'edit.dart';
import 'projects.dart';
import 'render.dart';
import 'text.dart';
import 'transfer.dart';

part 'studio_controls.dart';
part 'studio_io.dart';
part 'imagine_panel.dart';

enum Tool {
  adjust('Điều chỉnh', 'Adjust', Icons.tune_rounded),
  looks('Bộ lọc', 'Filters', Icons.filter_vintage_outlined),
  crop('Cắt ảnh', 'Crop', Icons.crop_rounded),
  brush('Cọ sửa', 'Retouch', Icons.brush_outlined),
  face('Khuôn mặt', 'Face', Icons.face_retouching_natural),
  body('Vóc dáng', 'Body', Icons.accessibility_new_rounded),
  cutout('Tách nền AI', 'AI cutout', Icons.auto_awesome_outlined),
  lab('Studio AI', 'AI Studio', Icons.auto_fix_high_outlined),
  hsl('Màu HSL', 'HSL', Icons.palette_outlined),
  curves('Đường cong', 'Curves', Icons.show_chart_rounded),
  effects('Hiệu ứng', 'Effects', Icons.tonality_rounded),
  layers('Lớp ảnh', 'Layers', Icons.layers_outlined),
  border('Viền', 'Border', Icons.crop_square_rounded),
  recipe('Công thức', 'Recipes', Icons.bookmarks_outlined);

  const Tool(this.vi, this.en, this.icon);
  final String vi, en;
  final IconData icon;
  String label(BuildContext context) => context.tr(vi, en);
}

class Editor extends StatefulWidget {
  const Editor({
    super.key,
    required this.project,
    this.cutout = false,
    this.start,
    this.brush = Brush.push,
    this.preset,
    this.enhance = false,
  });
  final Project project;
  final bool cutout, enhance;
  final Tool? start;
  final Brush brush;
  final Look? preset;
  @override
  State<Editor> createState() => _EditorState();
}

class _EditorState extends State<Editor> {
  late Tool tool =
      widget.start ??
      (widget.cutout
          ? Tool.cutout
          : widget.preset != null
          ? Tool.looks
          : Tool.adjust);
  int curveIndex = 1;
  int adjustment = 0, band = 0, channel = 0, selectedLayer = 0;
  int diameter = 20, opacity = 70, pigment = 0xffde4762;
  Concept concept = Concept.custom;
  bool freeExpand = false;
  int expandX = 150, expandY = 150;
  Body? body;
  Figure figure = Figure.slim;
  int faceIndex = 0;
  FaceSide faceSide = FaceSide.both;
  String get faceKey => beauty.key(faceIndex, faceSide);
  int get faceColor => edit.settings['$faceKey.color'] ?? beauty.pigment;
  Edit portraitEdit(int power, {int? tint}) {
    final color = tint ?? faceColor;
    return history.current.retouch(
      faceKey,
      power,
      faces[faceIndex].enhance(beauty, power / 100, color, side: faceSide),
      pigment: beauty.colored ? color : null,
    );
  }

  late Brush brush = widget.brush;
  List<Portrait> faces = [];
  Beauty beauty = Beauty.natural;
  String effect = 'grain', cropKey = 'zoom', layerKey = 'size';
  bool navigate = false, maskBrush = false, lasso = false;
  bool get canFill => painting && !brush.warp;
  bool get filling => canFill && lasso;
  int? pointer;
  Offset? cloneSource, dragStart;
  List<Offset> path = [];
  final assets = <String, ui.Image>{};
  final rail = ScrollController();
  final zoomController = TransformationController();
  void update(VoidCallback change) => setState(change);
  double get radius => diameter / 200;
  bool get painting =>
      tool == Tool.brush ||
      (tool == Tool.cutout && maskBrush && edit.needsMask);
  bool get interacting =>
      !comparing &&
      !navigate &&
      (painting ||
          tool == Tool.crop ||
          tool == Tool.layers && edit.layers.isNotEmpty);
  PhotoViewport get viewport => PhotoViewport(
    edit,
    Size(photo!.width.toDouble(), photo!.height.toDouble()),
  );
  PhotoLayer? get activeLayer => edit.layers.isEmpty
      ? null
      : edit.layers[selectedLayer.clamp(0, edit.layers.length - 1)];
  Edit layerChange(PhotoLayer layer) {
    final list = [...edit.layers];
    list[selectedLayer.clamp(0, list.length - 1)] = layer;
    return edit.change(layers: list);
  }

  void selectTool(Tool next) {
    setState(() {
      tool = next;
      comparing = false;
      navigate = false;
      maskBrush = false;
      lasso = false;
      if (brush.matte) brush = Brush.push;
      cloneSource = null;
      path = [];
      pointer = null;
      pending = null;
      zoomController.value = Matrix4.identity();
    });
    centerTool();
  }

  void centerTool() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !rail.hasClients) return;
      final visible = (rail.position.viewportDimension / tabWidth).round();
      final target = ((tool.index - visible ~/ 2) * tabWidth).clamp(
        0.0,
        rail.position.maxScrollExtent,
      );
      if (MediaQuery.disableAnimationsOf(context)) {
        rail.jumpTo(target);
      } else {
        rail.animateTo(
          target,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  double tabWidth = 84;
  double widthFor(double width) {
    final min = 78 * MediaQuery.textScalerOf(context).scale(12) / 12;
    return width / math.max(1, (width / min).floor());
  }

  void track(Offset at, Size size, {int? id, bool end = false}) {
    final unit = Offset(
      (at.dx / size.width).clamp(0, 1),
      (at.dy / size.height).clamp(0, 1),
    );
    if (id != null) {
      if (pointer != null) return;
      pointer = id;
      dragStart = unit;
      path = [];
    }
    final view = viewport;
    if (painting) {
      final point = view.source(unit);
      if (brush == Brush.clone && cloneSource == null) {
        if (end) {
          setState(() {
            cloneSource = point;
            pointer = null;
          });
        }
        return;
      }
      final last = path.lastOrNull;
      final distance = last == null ? 1.0 : (last - point).distance;
      if (distance > .002 || last == null || (end && distance > 0)) {
        if (path.length >= 1200) {
          path = [for (int i = 0; i < path.length; i += 2) path[i], path.last];
        }
        path.add(point);
      }
      if (end) {
        final points = path;
        path = [];
        pointer = null;
        if (points.isNotEmpty &&
            (!filling || points.length >= 3) &&
            (brush != Brush.push || points.length > 1)) {
          final mark = Stroke(
            brush,
            radius,
            opacity / 100,
            points,
            color: pigment,
            filled: filling,
            delta: brush == Brush.clone
                ? cloneSource! - points.first
                : Offset.zero,
          );
          apply(edit.change(strokes: [...edit.strokes, mark]));
          return;
        }
      }
      setState(() {});
      return;
    }
    final delta = unit - dragStart!;
    final base = history.current;
    if (tool == Tool.layers && activeLayer != null) {
      final center = base.layers[selectedLayer].center + delta;
      pending = layerChange(
        activeLayer!.change(
          center: Offset(center.dx.clamp(0, 1), center.dy.clamp(0, 1)),
        ),
      );
    } else if (tool == Tool.crop) {
      final shift = view.rawDelta(delta);
      int pan(String key, double d, double slack) => slack < .01
          ? 0
          : (base.value(key) - d / slack * 100).round().clamp(-100, 100);
      pending = base
          .set('panX', pan('panX', shift.dx, view.slack.dx))
          .set('panY', pan('panY', shift.dy, view.slack.dy));
    }
    if (end) {
      pointer = null;
      apply(edit);
    } else {
      setState(() {});
    }
  }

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
    if (widget.brush == Brush.heal) {
      opacity = 100;
      diameter = 10;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  @override
  void dispose() {
    rail.dispose();
    zoomController.dispose();
    for (final a in assets.values) {
      a.dispose();
    }
    photo?.dispose();
    mask?.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final saved = await project.read();
      history = Timeline(saved);
      collection = saved.look.collection ?? Collection.essentials;
      for (final id in saved.images.toSet()) {
        final asset = await decodePhoto(project.asset(id), limit: 1280);
        if (!mounted) {
          asset.dispose();
          return;
        }
        assets[id] = asset;
      }
      final preview = await decodePhoto(project.source, limit: 2048);
      if (!mounted) {
        preview.dispose();
        return;
      }
      setState(() => photo = preview);
      centerTool();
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
      if (saved.needsPortrait || widget.cutout) {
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
      path = [];
      pointer = null;
      selectedLayer = selectedLayer.clamp(
        0,
        math.max(0, history.current.layers.length - 1),
      );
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

  Future<void> background(
    Backdrop value, {
    String? wallpaper,
    bool automatic = false,
  }) async {
    final base = edit.set(
      'manualMask',
      value == Backdrop.original || automatic ? 0 : edit.value('manualMask'),
    );
    if (value == Backdrop.original || mask != null || base.manualMask) {
      apply(base.change(background: value, wallpaper: wallpaper));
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
      apply(base.change(background: value, wallpaper: wallpaper));
    } catch (_) {
      if (mounted) {
        if (edit.needsPortrait) {
          history = Timeline(edit.change(background: Backdrop.original));
        }
        context.notify(
          context.tr(
            'Không tách được người. Bạn có thể chọn Tách thủ công.',
            'Unable to separate the person. Try Manual cutout.',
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
              transformationController: zoomController,
              scaleEnabled: !interacting,
              panEnabled: !interacting,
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
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final size = box.biggest;
                      return Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (e) {
                          if (interacting) {
                            track(e.localPosition, size, id: e.pointer);
                          }
                        },
                        onPointerMove: (e) {
                          if (e.pointer == pointer && interacting) {
                            track(e.localPosition, size);
                          }
                        },
                        onPointerUp: (e) {
                          if (e.pointer == pointer && interacting) {
                            track(e.localPosition, size, end: true);
                          }
                        },
                        onPointerCancel: (e) {
                          if (pointer == e.pointer) {
                            setState(() {
                              pointer = null;
                              path = [];
                              pending = null;
                            });
                          }
                        },
                        child: ClipRect(
                          child: CustomPaint(
                            painter: shown.background == Backdrop.transparent
                                ? const _Checker()
                                : null,
                            foregroundPainter: comparing
                                ? null
                                : GuidePainter(
                                    viewport,
                                    path,
                                    radius,
                                    tool == Tool.face && faces.length > 1
                                        ? faces[faceIndex].normalized(
                                            faces[faceIndex].box.topLeft,
                                          )
                                        : painting && brush == Brush.clone
                                        ? cloneSource
                                        : null,
                                    tool == Tool.crop && !navigate,
                                    filling,
                                    brush == Brush.paint || brush == Brush.tint
                                        ? Color(pigment)
                                        : lime,
                                  ),
                            child: PhotoStage(
                              image: image,
                              edit: edit,
                              mask: mask,
                              comparing: comparing,
                              files: assets,
                            ),
                          ),
                        ),
                      );
                    },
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
              if (canFill)
                Flexible(
                  child: Tooltip(
                    message: filling
                        ? t('Dùng cọ', 'Use brush')
                        : t('Khoanh vùng', 'Lasso'),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: TextButton.icon(
                        onPressed: () => setState(() {
                          lasso = !lasso;
                          navigate = false;
                        }),
                        icon: Icon(
                          filling
                              ? Icons.brush_outlined
                              : Icons.gesture_rounded,
                          size: 18,
                        ),
                        label: Text(
                          filling
                              ? t('Dùng cọ', 'Brush')
                              : t('Khoanh vùng', 'Lasso'),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: filling ? lime : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: painting || tool == Tool.crop || tool == Tool.layers
                      ? TextButton.icon(
                          onPressed: () => setState(() => navigate = !navigate),
                          icon: Icon(
                            navigate
                                ? Icons.edit_outlined
                                : Icons.zoom_in_rounded,
                            size: 19,
                          ),
                          label: Text(
                            navigate
                                ? t('Chỉnh tiếp', 'Edit')
                                : t('Thu phóng', 'Zoom'),
                          ),
                        )
                      : Text(
                          '${t("Xem", "Preview")} · ${shown.outputSize(image.width, image.height).width.toInt()} × ${shown.outputSize(image.width, image.height).height.toInt()}',
                          style: const TextStyle(fontSize: 12, color: muted),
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
          Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (ctx, box) {
                    tabWidth = widthFor(box.maxWidth);
                    return SingleChildScrollView(
                      controller: rail,
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final item in Tool.values)
                            SizedBox(
                              width: tabWidth,
                              child: Semantics(
                                selected: item == tool,
                                button: true,
                                child: InkWell(
                                  onTap: () => selectTool(item),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 9,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedContainer(
                                          duration: Duration(
                                            milliseconds:
                                                MediaQuery.disableAnimationsOf(
                                                  context,
                                                )
                                                ? 0
                                                : 160,
                                          ),
                                          width: 52,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: item == tool
                                                ? lime
                                                : Colors.transparent,
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                          ),
                                          child: Icon(
                                            item.icon,
                                            size: 22,
                                            color: item == tool ? ink : muted,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          item.label(context),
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
                      ),
                    );
                  },
                ),
              ),
              IconButton(
                tooltip: t('Tất cả công cụ', 'All tools'),
                icon: const Icon(Icons.grid_view_rounded),
                onPressed: allTools,
              ),
            ],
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
    showCheckmark: avatar == null,
    checkmarkColor: ink,
    selected: selected,
    onSelected: (_) => pick(),
    selectedColor: lime,
    labelStyle: TextStyle(
      fontFamily: 'BeVietnamPro',
      color: selected ? ink : Colors.white,
    ),
  );

  Widget slider(
    int value,
    Edit Function(int) update, {
    double min = -100,
    double max = 100,
    String? caption,
  }) {
    final t = context.tr;
    final label =
        caption ??
        (tool == Tool.looks
            ? edit.look.title
            : [
                t('Độ sáng', 'Light'),
                t('Tương phản', 'Contrast'),
                t('Bão hòa', 'Saturation'),
                t('Độ ấm', 'Warmth'),
              ][adjustment]);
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
                    max: max,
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
                onPressed: value < max ? () => apply(update(value + 1)) : null,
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
        final namesAll = [
          ...names,
          ...toneOptions.map((item) => t(item.$2, item.$3)),
        ];
        return Column(
          children: [
            if (adjustment >= 4)
              settingSlider(
                toneOptions[adjustment - 4],
                min: toneOptions[adjustment - 4].$1 == "noise" ? 0 : -100,
              )
            else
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
              for (int i = 0; i < namesAll.length; i++)
                option(
                  namesAll[i],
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
        return cropPanel();
      case Tool.cutout:
        return mattePanel();
      case Tool.brush:
        return brushPanel();
      case Tool.lab:
        return labPanel();
      case Tool.body:
        return bodyPanel();
      case Tool.face:
        return portraitPanel();
      case Tool.layers:
        return layerPanel();
      case Tool.curves:
        final curveControls = toneOptions.sublist(8, 11);
        return Column(
          children: [
            ToneCurve(
              edit: edit,
              preview: (v) => setState(() => pending = v),
              commit: (e) => apply(pending ?? e),
            ),
            settingSlider(curveControls[curveIndex]),
            strip([
              for (final (i, item) in curveControls.indexed)
                option(
                  t(item.$2, item.$3),
                  i == curveIndex,
                  () => setState(() => curveIndex = i),
                ),
              action(
                Icons.restore_rounded,
                t('Đặt lại', 'Reset'),
                () => apply(edit.set('black', 0).set('mid', 0).set('white', 0)),
              ),
            ]),
          ],
        );
      case Tool.effects:
        return fxPanel();
      case Tool.hsl:
        return hslPanel();
      case Tool.border:
        return borderPanel();
      case Tool.recipe:
        return recipePanel();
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
