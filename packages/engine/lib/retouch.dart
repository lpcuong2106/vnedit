import 'dart:ffi';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

// The numbers are the ABI of engine.cpp. Drafts store the names instead.
enum Brush {
  push(0),
  pinch(1),
  grow(2),
  slim(3),
  stretch(4),
  smooth(5),
  heal(6),
  clone(7),
  light(8),
  shade(9),
  whiten(10),
  blur(11),
  mosaic(12),
  detail(13),
  paint(14),
  tint(15),
  preserve(16),
  remove(17),
  axis(18),
  shift(19),
  matteSkin(20),
  dye(21),
  cartoon(22);

  const Brush(this.code);
  final int code;
  bool get warp => code <= stretch.code || this == axis || this == shift;
  bool get matte => this == preserve || this == remove;
}

const adjustments = [
  'exposure',
  'highlights',
  'shadows',
  'tint',
  'vibrance',
  'sharp',
  'fade',
  'grain',
  'vignette',
  'noise',
  'blur',
  'black',
  'mid',
  'white',
  'clarity',
  'hue',
];

@Native<Int32 Function(Pointer<Uint8>, Int32, Int32, Pointer<Float>, Int32)>(
  symbol: 'vn_process',
  assetId: 'package:engine/engine.dart',
)
external int _process(
  Pointer<Uint8> data,
  int width,
  int height,
  Pointer<Float> parameters,
  int length,
);

/// Called on a worker isolate. Native storage stays valid across GC safepoints.
Uint8List processRgba(
  Uint8List pixels,
  int width,
  int height,
  List<double> commands,
) {
  if (width < 1 ||
      height < 1 ||
      width * height * 4 != pixels.length ||
      width > 4096 ||
      height > 4096 ||
      commands.any((v) => !v.isFinite)) {
    throw ArgumentError('Invalid raster or command');
  }
  if (commands.isEmpty) return pixels;
  final data = malloc<Uint8>(pixels.length);
  try {
    final params = malloc<Float>(commands.length);
    try {
      final buffer = data.asTypedList(pixels.length)..setAll(0, pixels);
      params.asTypedList(commands.length).setAll(0, commands);
      if (_process(data, width, height, params, commands.length) != 0) {
        throw StateError('Unable to render edit');
      }
      pixels.setAll(0, buffer);
      return pixels;
    } finally {
      malloc.free(params);
    }
  } finally {
    malloc.free(data);
  }
}
