import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/editor.dart';
import 'package:vnedit/main.dart';
import 'package:vnedit/projects.dart';
import 'package:vnedit/render.dart';
import 'package:vnedit/stage.dart';

class _Folders extends PathProviderPlatform {
  _Folders(this.dir);
  final Directory dir;
  @override
  Future<String?> getApplicationSupportPath() async => dir.path;
  @override
  Future<String?> getTemporaryPath() async => dir.path;
}

void main() {
  testWidgets(
    'Portrait flow selects one side, holds other settings and restores after undo',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final root = Directory.systemTemp.createTempSync('vn-beauty-');
      final paths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = _Folders(root);
      const channel = MethodChannel('google_mlkit_face_detector');
      final bus =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      bus.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'vision#closeFaceDetector') return null;
        if (call.arguments['options']['enableContours'] == true) return [];
        return [
          {
            'rect': {'left': 301, 'top': 280, 'right': 578, 'bottom': 655},
            'landmarks': {},
          },
        ];
      });
      addTearDown(() async {
        bus.setMockMethodCallHandler(channel, null);
        PathProviderPlatform.instance = paths;
        await root.delete(recursive: true);
      });
      final p = Project(root);
      File('assets/portrait.jpg').copySync(p.source.path);
      p.source.copySync(p.thumb.path);
      p.save(const Edit());
      const capture = bool.fromEnvironment('VNEDIT_SCREENS');
      if (capture) {
        await tester.runAsync(() async {
          for (final MapEntry(key: name, value: paths) in {
            'BeVietnamPro': [
              'assets/fonts/BeVietnamPro-Regular.ttf',
              'assets/fonts/BeVietnamPro-SemiBold.ttf',
              'assets/fonts/BeVietnamPro-Bold.ttf',
            ],
            'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
          }.entries) {
            final loader = FontLoader(name);
            for (final path in paths) {
              loader.addFont(rootBundle.load(path));
            }
            await loader.load();
          }
        });
      }
      final key = GlobalKey();
      Future<void> snap(String name) async {
        if (!capture) return;
        await tester.pumpAndSettle();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          try {
            await File('docs/images/$name.png').writeAsBytes(await png(image));
          } finally {
            image.dispose();
          }
        });
      }

      Future<void> waitUntil(bool Function() done) async {
        for (int i = 0; i < 260 && !done(); i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 35));
        }
        expect(done(), isTrue);
        await tester.pumpAndSettle();
      }

      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: const Vnedit(language: 'vi'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Video'), findsOneWidget);
      if (capture) {
        await waitUntil(
          () =>
              tester
                      .widgetList<RawImage>(find.byType(RawImage))
                      .where((i) => i.image != null)
                      .length >=
                  3 &&
              PaintingBinding.instance.imageCache.pendingImageCount == 0,
        );
      }
      await snap('home-04');
      Navigator.of(tester.element(find.byType(Home))).push(
        MaterialPageRoute<void>(
          builder: (_) => Editor(project: p, start: Tool.face),
        ),
      );
      await waitUntil(() => find.byType(PhotoStage).evaluate().isNotEmpty);
      await tester.tap(find.text('Mắt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nhận diện khuôn mặt'));
      await waitUntil(() => find.text('Trái ảnh').evaluate().isNotEmpty);
      await tester.tap(find.text('Trái ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chiều ngang'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tăng'));
      await tester.pump(const Duration(milliseconds: 80));
      await waitUntil(
        () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
      );
      expect((await tester.runAsync(p.read))!.value('face.0.eyeWidth.left'), 1);
      await snap('eyes-04');
      await tester.tap(find.byTooltip('Tất cả tùy chọn'));
      await tester.pumpAndSettle();
      expect(find.text('Mắt · 22'), findsOneWidget);
      await snap('eye-options-04');
      await tester.tap(find.text('Chiều ngang').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Phải ảnh'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Giảm'));
      await tester.pump(const Duration(milliseconds: 80));
      await waitUntil(
        () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
      );
      final result = (await tester.runAsync(p.read))!;
      expect(result.value('face.0.eyeWidth.left'), 1);
      expect(result.value('face.0.eyeWidth.right'), -1);
      await tester.tap(find.byTooltip('Hoàn tác'));
      await tester.pump(const Duration(milliseconds: 80));
      await waitUntil(
        () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
      );
      expect(
        (await tester.runAsync(p.read))!.value('face.0.eyeWidth.right'),
        0,
      );
    },
  );
}
