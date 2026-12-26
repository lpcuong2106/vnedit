import 'package:flutter/foundation.dart' show mapEquals, listEquals;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'looks.dart';
import 'operations.dart';
export 'operations.dart';
export 'looks.dart';

enum Frame {
  original,
  square,
  portrait,
  wide,
  story,
  classic,
  landscape,
  print,
  banner,
  free,
}

enum Backdrop {
  original,
  transparent,
  paper,
  sky,
  rose,
  mint,
  ink,
  blur,
  photo,
  red,
  blue,
  cream,
  locked,
}

extension Shade on Backdrop {
  ui.Color get color => ui.Color(
    const [
      0,
      0,
      0xfffffbf2,
      0xff94cafa,
      0xfff6bac0,
      0xffa2dfbe,
      0xff18191d,
      0,
      0,
      0xffcd2936,
      0xff2874c6,
      0xfff8e1be,
      0,
    ][index],
  );
}

typedef Tone = ({int light, int contrast, int saturation, int warmth});
const neutral = (light: 0, contrast: 0, saturation: 0, warmth: 0);

class Edit {
  const Edit({
    this.tone = neutral,
    this.look = Look.original,
    this.strength = 100,
    this.turns = 0,
    this.mirror = false,
    this.frame = Frame.original,
    this.background = Backdrop.original,
    this.settings = const {},
    this.strokes = const [],
    this.layers = const [],
    this.wallpaper = '',
    this.border = 0xfffffbf2,
  });

  final Tone tone;
  final Look look;
  final int strength, turns;
  final bool mirror;
  final Frame frame;
  final Backdrop background;
  final Map<String, int> settings;
  final List<Stroke> strokes;
  final List<PhotoLayer> layers;
  final String wallpaper;
  final int border;

  bool get needsMask => background != Backdrop.original;
  bool get manualMask => value('manualMask') == 1;
  bool get needsPortrait => needsMask && !manualMask;
  int value(String key) => settings[key] ?? 0;
  Edit set(String key, int n) {
    final next = {...settings, key: n};
    if (n == 0) next.remove(key);
    return change(settings: next);
  }

  // Keep edits independently reversible, including across draft reloads.
  Edit retouch(
    String key,
    int strength,
    Iterable<Stroke> strokes, {
    int? pigment,
  }) {
    final first = this.strokes.indexWhere((s) => s.owner == key);
    final next = this.strokes.where((s) => s.owner != key).toList();
    if (strength != 0) {
      next.insertAll(
        first < 0 ? next.length : first,
        strokes.map((s) => s.tagged(key)),
      );
    }
    return change(strokes: next)
        .set(key, strength)
        .set('$key.color', strength == 0 ? 0 : pigment ?? 0);
  }

  Edit get colorsOnly => Edit(
    tone: tone,
    look: look,
    strength: strength,
    settings: Map.fromEntries(
      settings.entries.where(
        (e) =>
            adjustments.contains(e.key) ||
            e.key.startsWith('hsl') ||
            e.key.startsWith('fx.'),
      ),
    ),
  );

  List<double> commands({bool matte = false}) {
    final values = <double>[
      for (final name in adjustments) matte ? 0 : value(name) / 100,
      for (int i = 0; i < 24; i++) matte ? 0 : value('hsl$i') / 100,
    ];
    for (final s in strokes) {
      if (s.brush.matte || (matte && !s.brush.warp)) continue;
      values.addAll(s.native());
    }
    return values.any((n) => n != 0) ? values : const [];
  }

  Iterable<String> get images sync* {
    if (background == Backdrop.photo) yield wallpaper;
    for (final layer in layers) {
      if (layer.kind == ElementKind.photo) yield layer.content;
    }
  }

  Edit change({
    Tone? tone,
    Look? look,
    int? strength,
    int? turns,
    bool? mirror,
    Frame? frame,
    Backdrop? background,
    Map<String, int>? settings,
    List<Stroke>? strokes,
    List<PhotoLayer>? layers,
    String? wallpaper,
    int? border,
  }) => Edit(
    tone: tone ?? this.tone,
    look: look ?? this.look,
    strength: strength ?? this.strength,
    turns: (turns ?? this.turns) % 4,
    mirror: mirror ?? this.mirror,
    frame: frame ?? this.frame,
    background: background ?? this.background,
    settings: settings ?? this.settings,
    strokes: strokes ?? this.strokes,
    layers: layers ?? this.layers,
    wallpaper: wallpaper ?? this.wallpaper,
    border: border ?? this.border,
  );

  Map<String, dynamic> toJson() => {
    'light': tone.light,
    'contrast': tone.contrast,
    'saturation': tone.saturation,
    'warmth': tone.warmth,
    'look': look.name,
    'strength': strength,
    'turns': turns,
    'mirror': mirror,
    'frame': frame.name,
    'background': background.name,
    'settings': settings,
    'border': border,
    'wallpaper': wallpaper,
    'strokes': [for (final mark in strokes) mark.toJson()],
    'layers': [for (final layer in layers) layer.toJson()],
  };

  factory Edit.fromJson(Map<String, dynamic> data) => Edit(
    tone: (
      light: data['light'],
      contrast: data['contrast'],
      saturation: data['saturation'],
      warmth: data['warmth'],
    ),
    look: Look.values.byName(data['look']),
    strength: data['strength'],
    turns: data['turns'],
    mirror: data['mirror'],
    frame: Frame.values.byName(data['frame']),
    background: Backdrop.values.byName(data['background']),
    settings: Map<String, int>.from(data['settings'] ?? {}),
    strokes: [for (final s in data['strokes'] ?? []) Stroke.fromJson(s)],
    layers: [for (final s in data['layers'] ?? []) PhotoLayer.fromJson(s)],
    wallpaper: data['wallpaper'] ?? '',
    border: data['border'] ?? 0xfffffbf2,
  );

  // Compose the preset and user adjustments into one GPU color pass.
  List<double> get matrix {
    final (lift, curve, chroma, heat) = switch (look) {
      Look.amber => (9, 9, 14, 42),
      Look.jade => (4, 16, 21, -24),
      Look.dusk => (-8, 28, -15, -38),
      Look.mono => (0, 24, -100, 0),
      Look.faded => (12, -23, -28, 18),
      _ => (0, 0, 0, 0),
    };
    final mix = strength / 100;
    final c = 1 + (tone.contrast + curve * mix) / 130;
    final s = math.max(0.0, 1 + (tone.saturation + chroma * mix) / 100);
    final w = (tone.warmth + heat * mix) * 0.55;
    final b = (tone.light + lift * mix) * 1.32 + 127.5 * (1 - c);
    final r = c * (1 - s) * 0.2126,
        g = c * (1 - s) * 0.7152,
        blue = c * (1 - s) * 0.0722;
    final base = <double>[
      r + c * s,
      g,
      blue,
      0,
      b + w,
      r,
      g + c * s,
      blue,
      0,
      b,
      r,
      g,
      blue + c * s,
      0,
      b - w,
      0,
      0,
      0,
      1,
      0,
    ];
    return look.grade?.apply(base, mix) ?? base;
  }

  ui.Size outputSize(int width, int height) {
    final (w, h) = turns.isEven ? (width, height) : (height, width);
    final ratio = switch (frame) {
      Frame.original => w / h,
      Frame.square => 1.0,
      Frame.portrait => 4 / 5,
      Frame.wide => 16 / 9,
      Frame.story => 9 / 16,
      Frame.classic => 3 / 4,
      Frame.landscape => 4 / 3,
      Frame.print => 2 / 3,
      Frame.banner => 3 / 2,
      Frame.free => (settings['aspect'] ?? 100) / 100,
    };
    return ui.Size(
      math.min(w, math.max(1, (h * ratio).round())).toDouble(),
      math.min(h, math.max(1, (w / ratio).round())).toDouble(),
    );
  }
}

// The exact inverse of PhotoPainter’s translate / flip / rotate / scale.
// Horizontal and vertical crop offsets are fractions of the unused source.
class PhotoViewport {
  PhotoViewport(this.edit, this.image)
    : out = edit.outputSize(image.width.toInt(), image.height.toInt());
  final Edit edit;
  final ui.Size image, out;
  late final angle =
      edit.turns * math.pi / 2 + edit.value('angle') * math.pi / 180;
  late final c = math.cos(angle), s = math.sin(angle);
  late final area = ui.Size(
    c.abs() * out.width + s.abs() * out.height,
    s.abs() * out.width + c.abs() * out.height,
  );
  late final horizontal = edit.value('perspectiveX') / 300;
  late final vertical = edit.value('perspectiveY') / 300;
  late final zoom =
      math.max(
        1.0,
        math.max(area.width / image.width, area.height / image.height),
      ) *
      (1 + edit.value('zoom') / 50) /
      (1 - (horizontal.abs() + vertical.abs()) / 2);
  late final slack = ui.Offset(
    math.max(0, (image.width - area.width / zoom) / 2),
    math.max(0, (image.height - area.height / zoom) / 2),
  );
  late final center = ui.Offset(
    image.width / 2 + slack.dx * edit.value('panX') / 100,
    image.height / 2 + slack.dy * edit.value('panY') / 100,
  );
  ui.Offset rawDelta(ui.Offset delta) {
    delta = delta / (1 - horizontal * delta.dx - vertical * delta.dy);
    final x = delta.dx * out.width * (edit.mirror ? -1 : 1),
        y = delta.dy * out.height;
    return ui.Offset((x * c + y * s) / zoom, (y * c - x * s) / zoom);
  }

  ui.Offset source(ui.Offset unit) {
    final p = center + rawDelta(unit - const ui.Offset(.5, .5));
    return ui.Offset(
      (p.dx / image.width).clamp(0, 1),
      (p.dy / image.height).clamp(0, 1),
    );
  }

  ui.Offset display(ui.Offset source) {
    final d =
        ui.Offset(source.dx * image.width, source.dy * image.height) - center;
    final p = ui.Offset(
      (d.dx * c - d.dy * s) * zoom / out.width * (edit.mirror ? -1 : 1),
      (d.dy * c + d.dx * s) * zoom / out.height,
    );
    return const ui.Offset(.5, .5) +
        p / (1 + p.dx * horizontal + p.dy * vertical);
  }
}

class Timeline {
  Timeline([Edit start = const Edit()]) : _items = [start];
  final List<Edit> _items;
  int _index = 0;
  Edit get current => _items[_index];
  bool get canUndo => _index > 0;
  bool get canRedo => _index + 1 < _items.length;
  void undo() {
    if (canUndo) _index--;
  }

  void redo() {
    if (canRedo) _index++;
  }

  void commit(Edit edit) {
    final last = current;
    if (last.tone == edit.tone &&
        last.look == edit.look &&
        last.strength == edit.strength &&
        last.turns == edit.turns &&
        last.mirror == edit.mirror &&
        last.frame == edit.frame &&
        last.background == edit.background &&
        last.wallpaper == edit.wallpaper &&
        last.border == edit.border &&
        mapEquals(last.settings, edit.settings) &&
        listEquals(last.layers, edit.layers) &&
        listEquals(last.strokes, edit.strokes)) {
      return;
    }
    _items.removeRange(_index + 1, _items.length);
    _items.add(edit);
    if (_items.length > 100) {
      _items.removeAt(0);
    } else {
      _index++;
    }
  }
}
