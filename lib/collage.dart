import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'composition.dart';
import 'projects.dart';
import 'render.dart';
import 'text.dart';

enum Layout { grid, feature, rows, columns }

List<Rect> tiles(int count, Size size, Layout style) {
  final result = <Rect>[];
  double top = 0;
  if (style == Layout.feature && count > 1) {
    top = size.height * (count < 5 ? .60 : .42);
    result.add(Rect.fromLTWH(0, 0, size.width, top));
  }
  final left = count - result.length;
  final columns = switch (style) {
    Layout.rows => 1,
    Layout.columns => left,
    _ => math.sqrt(left).ceil(),
  };
  final rows = (left / columns).ceil();
  final h = (size.height - top) / rows;
  for (int y = 0; y < rows; y++) {
    final n = math.min(columns, count - result.length);
    final w = size.width / n;
    for (int x = 0; x < n; x++) {
      result.add(Rect.fromLTWH(w * x, top + h * y, w, h));
    }
  }
  return result;
}

class GridPainter extends CustomPainter {
  GridPainter(
    this.pictures,
    this.style,
    this.gap,
    this.paper,
    this.selected, {
    this.round = 0,
    this.gradient = false,
  });
  final double round;
  final bool gradient;
  final List<ui.Image> pictures;
  final Layout style;
  final double gap;
  final Color paper;
  final int? selected;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = paper;
    if (gradient) {
      paint.shader = ui.Gradient.linear(
        Offset.zero,
        size.bottomRight(Offset.zero),
        [paper, surface],
      );
    }
    canvas.drawRect(Offset.zero & size, paint);
    final cells = tiles(pictures.length, size, style);
    for (final (i, cell) in cells.indexed) {
      final rect = cell.deflate(
        math.min(cell.shortestSide * .2, size.shortestSide * gap / 200),
      );
      canvas.save();
      if (round > 0) {
        canvas.clipRRect(
          RRect.fromRectAndRadius(
            rect,
            Radius.circular(rect.shortestSide * round / 200),
          ),
        );
      }
      drawCover(canvas, pictures[i], rect);
      canvas.restore();
      if (selected == i) {
        canvas.drawRect(
          rect.deflate(2),
          Paint()
            ..color = lime
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(GridPainter old) => true;
}

class Collage extends StatefulWidget {
  const Collage(this.files, {super.key});
  final List<File> files;
  @override
  State<Collage> createState() => _CollageState();
}

class _CollageState extends State<Collage> {
  final pictures = <ui.Image>[];
  Layout style = Layout.grid;
  int? selected;
  double gap = 1.2, round = 0;
  bool gradient = false;
  void fitPictures() {
    double best = double.infinity;
    for (final mode in Layout.values) {
      for (int i = 0; i < 6; i++) {
        final cells = tiles(pictures.length, Size(ratiosNumeric[i], 1), mode);
        double loss = 0;
        for (final (j, image) in pictures.indexed) {
          loss += math
              .log(
                (image.width / image.height) /
                    (cells[j].width / cells[j].height),
              )
              .abs();
        }
        if (loss < best) {
          best = loss;
          style = mode;
          shape = i;
        }
      }
    }
  }

  int shape = 0;
  Color paper = Colors.white;
  bool loading = true;
  static const ratiosNumeric = [1.0, .8, .75, 9 / 16, 4 / 3, 16 / 9];
  double get ratio => ratiosNumeric[shape];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      for (final file in widget.files) {
        final image = await decodePhoto(
          file,
          limit: widget.files.length <= 4 ? 2048 : 1365,
        );
        if (!mounted) {
          image.dispose();
          return;
        }
        pictures.add(image);
      }
      if (mounted) setState(() => loading = false);
    } catch (_) {
      if (!mounted) return;
      context.notify(
        context.tr('Không đọc được ảnh ghép.', 'Could not read the photos.'),
      );
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    for (final p in pictures) {
      p.dispose();
    }
    super.dispose();
  }

  GridPainter painter([int? index]) => GridPainter(
    pictures,
    style,
    gap,
    paper,
    index,
    round: round,
    gradient: gradient,
  );
  Future<void> create() async {
    setState(() => loading = true);
    try {
      final recorder = ui.PictureRecorder();
      final size = Size(
        math.min(3072.0, 3072 * ratio).roundToDouble(),
        math.min(3072.0, 3072 / ratio).roundToDouble(),
      );
      painter().paint(Canvas(recorder), size);
      final picture = recorder.endRecording();
      try {
        final result = await picture.toImage(
          size.width.toInt(),
          size.height.toInt(),
        );
        try {
          final dir = await (await getTemporaryDirectory()).createTemp('grid-');
          try {
            final file = await File('${dir.path}/grid.png')
                .writeAsBytes(await png(result));
            if (!mounted) return;
            final draft = await Project.create(file.path);
            if (mounted) Navigator.pop(context, draft);
          } finally {
            await dir.delete(recursive: true);
          }
        } finally {
          result.dispose();
        }
      } finally {
        picture.dispose();
      }
    } catch (_) {
      if (!mounted) return;
      context.notify(
        context.tr('Không tạo được ảnh ghép.', 'Could not combine photos.'),
      );
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final names = [
      t('Lưới', 'Grid'),
      t('Nổi bật', 'Featured'),
      t('Dọc', 'Vertical'),
      t('Ngang', 'Horizontal'),
    ];
    const ratios = ['1:1', '4:5', '3:4', '9:16', '4:3', '16:9'];
    return Scaffold(
      backgroundColor: canvasBlack,
      appBar: AppBar(
        backgroundColor: ink,
        title: Text(t('Ghép ảnh', 'Collage'), style: heading),
        actions: [
          TextButton(
            onPressed: loading ? null : create,
            child: Text(t('Tiếp tục', 'Continue')),
          ),
        ],
      ),
      body: SafeArea(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (ctx, box) => Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: ratio,
                            child: LayoutBuilder(
                              builder: (ctx, area) => GestureDetector(
                                onTapUp: (event) {
                                  final i =
                                      tiles(
                                        pictures.length,
                                        area.biggest,
                                        style,
                                      ).indexWhere(
                                        (r) => r.contains(event.localPosition),
                                      );
                                  if (i < 0) return;
                                  setState(() {
                                    if (selected == null) {
                                      selected = i;
                                    } else {
                                      final a = pictures[i];
                                      pictures[i] = pictures[selected!];
                                      pictures[selected!] = a;
                                      selected = null;
                                    }
                                  });
                                },
                                child: CustomPaint(painter: painter(selected)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.maxHeight * .50,
                      ),
                      child: Material(
                        color: ink,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              Text(
                                t(
                                  'Chạm hai ảnh để đổi chỗ',
                                  'Tap two photos to swap them',
                                ),
                                style: const TextStyle(color: muted),
                              ),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    ActionChip(
                                      label: Text(t('Tự xếp', 'Smart fit')),
                                      onPressed: () => setState(fitPictures),
                                    ),
                                    const SizedBox(width: 8),
                                    ActionChip(
                                      label: Text(t('Liền mạch', 'Seamless')),
                                      onPressed: () => setState(() {
                                        gap = 0;
                                        round = 0;
                                      }),
                                    ),
                                    const SizedBox(width: 8),
                                    for (final option in Layout.values)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: ChoiceChip(
                                          label: Text(names[option.index]),
                                          selected: option == style,
                                          onSelected: (_) =>
                                              setState(() => style = option),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final (i, label) in ratios.indexed)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          right: 8,
                                        ),
                                        child: ChoiceChip(
                                          label: Text(label),
                                          selected: i == shape,
                                          onSelected: (_) =>
                                              setState(() => shape = i),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Row(
                                children: [
                                  Text(t('Bo góc', 'Corners')),
                                  Expanded(
                                    child: Slider(
                                      value: round,
                                      max: 100,
                                      onChanged: (n) =>
                                          setState(() => round = n),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: t('Nền chuyển màu', 'Gradient'),
                                    icon: Icon(
                                      Icons.gradient,
                                      color: gradient ? lime : muted,
                                    ),
                                    onPressed: () =>
                                        setState(() => gradient = !gradient),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(t('Khoảng cách', 'Spacing')),
                                  Expanded(
                                    child: Slider(
                                      value: gap,
                                      max: 8,
                                      onChanged: (n) => setState(() => gap = n),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: t(
                                      'Đổi màu nền',
                                      'Cycle background',
                                    ),
                                    onPressed: () => setState(() {
                                      const paperColors = [
                                        Colors.white,
                                        ink,
                                        lime,
                                        Color(0xffffcccd),
                                        Color(0xffacdcec),
                                      ];
                                      paper =
                                          paperColors[(paperColors.indexOf(
                                                    paper,
                                                  ) +
                                                  1) %
                                              paperColors.length];
                                    }),
                                    icon: Icon(
                                      Icons.palette_outlined,
                                      color: paper == ink ? muted : paper,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
