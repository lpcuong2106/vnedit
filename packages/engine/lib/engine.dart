import 'dart:ffi';
import 'dart:typed_data';

@Native<Void Function(Pointer<Uint8>, Int32, Pointer<Int32>)>(
  symbol: 'vn_auto',
  isLeaf: true,
)
external void _analyze(Pointer<Uint8> rgba, int count, Pointer<Int32> result);

({int light, int contrast}) autoTone(Uint8List thumbnail) {
  if (thumbnail.lengthInBytes % 4 != 0 ||
      thumbnail.lengthInBytes > 512 * 512 * 4) {
    throw ArgumentError('Expected an RGBA thumbnail of at most 512² pixels');
  }
  final result = Int32List(2);
  _analyze(thumbnail.address, thumbnail.lengthInBytes ~/ 4, result.address);
  return (light: result[0], contrast: result[1]);
}
