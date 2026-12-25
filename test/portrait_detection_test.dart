import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:vnedit/portrait.dart';

class _TestPaths extends PathProviderPlatform {
  final Directory dir;
  _TestPaths(this.dir);
  @override
  Future<String?> getTemporaryPath() async => dir.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('google_mlkit_face_detector');
  for (final fallback in [false, true]) {
    test(
      'Mock detector preserves a group and matches only the correct contour, fallback=$fallback',
      () async {
        final dir = await Directory.systemTemp.createTemp('vn-detection-');
        final original = PathProviderPlatform.instance;
        PathProviderPlatform.instance = _TestPaths(dir);
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        addTearDown(() async {
          PathProviderPlatform.instance = original;
          messenger.setMockMethodCallHandler(channel, null);
          await dir.delete(recursive: true);
        });
        var closed = 0;
        final first = {
          'rect': {'left': 16, 'right': 65, 'top': 50, 'bottom': 117},
          'landmarks': {
            'leftEye': [50, 78],
          },
        };
        final second = {
          'rect': {'left': 100, 'right': 155, 'top': 42, 'bottom': 111},
          'landmarks': {
            'leftEye': [137, 70],
          },
        };
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'vision#closeFaceDetector') {
            closed++;
            return null;
          }
          if (call.arguments['options']['enableContours'] != true) {
            return [second, first];
          }
          if (fallback) throw PlatformException(code: 'contours_unavailable');
          return [
            {
              ...second,
              'contours': {
                'upperLipTop': [
                  [114, 88],
                  [140, 88],
                ],
                'upperLipBottom': [
                  [114, 91],
                  [140, 91],
                ],
                'lowerLipTop': [
                  [114, 95],
                  [140, 95],
                ],
                'lowerLipBottom': [
                  [114, 98],
                  [140, 98],
                ],
              },
            },
          ];
        });
        final result = await detectPortraits(
          File('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png'),
        );
        expect(result.map((p) => p.box.left), [16, 100]);
        expect(result.first.lines, isEmpty);
        expect(result.last.lines.length, fallback ? 0 : 4);
        expect(
          result.last
              .enhance(Beauty.lips, .8, 0xffdd3399)
              .every((s) => s.filled),
          !fallback,
        );
        expect(closed, 2);
        expect(dir.listSync(), isEmpty);
      },
    );
  }
}
