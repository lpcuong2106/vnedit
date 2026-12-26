import 'dart:ui';

import 'package:engine/retouch.dart';
export 'package:engine/retouch.dart';

class Stroke {
  final Brush brush;
  final double radius, opacity;
  final List<Offset> path;
  final int color;
  final bool filled;
  final Offset delta;
  const Stroke(
    this.brush,
    this.radius,
    this.opacity,
    this.path, {
    this.color = 0xffffff,
    this.filled = false,
    this.delta = Offset.zero,
    this.owner,
  });

  final String? owner;
  Stroke tagged(String key) => Stroke(
    brush,
    radius,
    opacity,
    path,
    color: color,
    filled: filled,
    delta: delta,
    owner: key,
  );

  Map<String, dynamic> toJson() => {
    if (owner != null) 'owner': owner,
    'brush': brush.name,
    'radius': radius,
    'opacity': opacity,
    'color': color,
    if (filled) 'filled': true,
    'path': [
      for (final p in path) ...[p.dx, p.dy],
    ],
    'dx': delta.dx,
    'dy': delta.dy,
  };
  factory Stroke.fromJson(Map<String, dynamic> json) {
    final a = json['path'] as List;
    return Stroke(
      Brush.values.byName(json['brush']),
      json['radius'],
      json['opacity'],
      [for (int i = 0; i < a.length; i += 2) Offset(a[i], a[i + 1])],
      delta: Offset(json['dx'], json['dy']),
      color: json['color'],
      owner: json['owner'],
      filled: json['filled'] ?? false,
    );
  }
  Iterable<double> native() => [
    (brush.code + (filled ? 32 : 0)).toDouble(),
    opacity,
    radius,
    (color & 0xffffff).toDouble(),
    delta.dx,
    delta.dy,
    path.length.toDouble(),
    for (final p in path) ...[p.dx, p.dy],
  ];
}

enum ElementKind { text, icon, photo }

enum Lettering { bold, plain, italic, serif, mono }

class PhotoLayer {
  final int background;
  final bool shadow;
  final Lettering font;
  final ElementKind kind;
  final String content;
  final int color;
  final Offset center;
  final double size, turn, opacity;
  final bool outline;
  final BlendMode blend;
  const PhotoLayer(
    this.kind,
    this.content, {
    this.color = 0xffffffff,
    this.center = const Offset(.5, .5),
    this.size = .22,
    this.turn = 0,
    this.opacity = 1,
    this.outline = false,
    this.background = 0,
    this.shadow = false,
    this.font = Lettering.bold,
    this.blend = BlendMode.srcOver,
  });
  PhotoLayer change({
    String? content,
    int? color,
    Offset? center,
    double? size,
    double? turn,
    double? opacity,
    bool? outline,
    int? background,
    bool? shadow,
    Lettering? font,
    BlendMode? blend,
  }) => PhotoLayer(
    kind,
    content ?? this.content,
    color: color ?? this.color,
    center: center ?? this.center,
    size: size ?? this.size,
    turn: turn ?? this.turn,
    opacity: opacity ?? this.opacity,
    outline: outline ?? this.outline,
    background: background ?? this.background,
    shadow: shadow ?? this.shadow,
    font: font ?? this.font,
    blend: blend ?? this.blend,
  );
  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'content': content,
    'color': color,
    'x': center.dx,
    'y': center.dy,
    'size': size,
    'turn': turn,
    'opacity': opacity,
    'outline': outline,
    'background': background,
    'shadow': shadow,
    'font': font.name,
    'blend': blend.name,
  };
  factory PhotoLayer.fromJson(Map<String, dynamic> data) => PhotoLayer(
    ElementKind.values.byName(data['kind']),
    data['content'],
    color: data['color'],
    center: Offset(data['x'], data['y']),
    size: data['size'],
    turn: data['turn'],
    opacity: data['opacity'],
    outline: data['outline'],
    shadow: data['shadow'] ?? false,
    background: data['background'] ?? 0,
    font: Lettering.values.byName(data['font'] ?? 'bold'),
    blend: BlendMode.values.byName(data['blend']),
  );
}
