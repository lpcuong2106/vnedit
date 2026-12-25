import "package:flutter/foundation.dart" show mapEquals;

import 'dart:math' as math;
import 'dart:ui' as ui;

enum Look { original, amber, jade, dusk, mono, faded }

enum Frame { original, square, portrait, wide, story }

enum Backdrop { original, transparent, paper, sky, rose, mint, ink }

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
  });

  final Tone tone;
  final Look look;
  final int strength, turns;
  final bool mirror;
  final Frame frame;
  final Backdrop background;

  Edit change({
    Tone? tone,
    Look? look,
    int? strength,
    int? turns,
    bool? mirror,
    Frame? frame,
    Backdrop? background,
  }) => Edit(
    tone: tone ?? this.tone,
    look: look ?? this.look,
    strength: strength ?? this.strength,
    turns: (turns ?? this.turns) % 4,
    mirror: mirror ?? this.mirror,
    frame: frame ?? this.frame,
    background: background ?? this.background,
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
  );

  // Compose the preset and user adjustments into one GPU color pass.
  List<double> get matrix {
    final (lift, curve, chroma, heat) = switch (look) {
      Look.original => (0, 0, 0, 0),
      Look.amber => (9, 9, 14, 42),
      Look.jade => (4, 16, 21, -24),
      Look.dusk => (-8, 28, -15, -38),
      Look.mono => (0, 24, -100, 0),
      Look.faded => (12, -23, -28, 18),
    };
    final mix = strength / 100;
    final c = 1 + (tone.contrast + curve * mix) / 130;
    final s = math.max(0.0, 1 + (tone.saturation + chroma * mix) / 100);
    final w = (tone.warmth + heat * mix) * 0.55;
    final b = (tone.light + lift * mix) * 1.32 + 127.5 * (1 - c);
    final r = c * (1 - s) * 0.2126,
        g = c * (1 - s) * 0.7152,
        blue = c * (1 - s) * 0.0722;
    return [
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
  }

  ui.Size outputSize(int width, int height) {
    final (w, h) = turns.isEven ? (width, height) : (height, width);
    final ratio = switch (frame) {
      Frame.original => w / h,
      Frame.square => 1.0,
      Frame.portrait => 4 / 5,
      Frame.wide => 16 / 9,
      Frame.story => 9 / 16,
    };
    return ui.Size(
      math.min(w, math.max(1, (h * ratio).round())).toDouble(),
      math.min(h, math.max(1, (w / ratio).round())).toDouble(),
    );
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
    if (mapEquals(current.toJson(), edit.toJson())) return;
    _items.removeRange(_index + 1, _items.length);
    _items.add(edit);
    if (_items.length > 100) {
      _items.removeAt(0);
    } else {
      _index++;
    }
  }
}

extension Preset on Look {
  String get title =>
      const ['Original', 'Amber', 'Jade', 'Dusk', 'Mono', 'Fade'][index];
  String get asset =>
      'assets/${const ['lake', 'dunes', 'forest', 'city', 'lake', 'beach'][index]}.jpg';
}
