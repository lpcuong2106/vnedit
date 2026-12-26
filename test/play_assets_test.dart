import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:vnedit/composition.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/editor.dart';
import 'package:vnedit/main.dart';
import 'package:vnedit/projects.dart';
import 'package:vnedit/render.dart';
import 'package:vnedit/stage.dart';
import 'package:vnedit/text.dart';

class _StorePaths extends PathProviderPlatform {
  _StorePaths(this.path);
  final String path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

Future<void> storeGraphics(Directory dir) async {
  final logo = await decodePhoto(
    File(
      'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
    ),
    limit: 512,
  );
  final portrait = await decodePhoto(File('assets/portrait.jpg'));
  final lake = await decodePhoto(File('assets/lake.jpg'));
  final dunes = await decodePhoto(File('assets/dunes.jpg'));
  try {
    await File('${dir.path}/icon.png').writeAsBytes(await png(logo));
    final recorder = ui.PictureRecorder();
    final c = Canvas(recorder);
    const bounds = Rect.fromLTWH(0, 0, 1024, 500);
    c.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, bounds.bottomRight, [
          const Color(0xff111416),
          const Color(0xff202726),
        ]),
    );
    void printText(String text, Offset position, double size, Color color) {
      final p = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w700,
            color: color,
            fontSize: size,
            letterSpacing: -size * .045,
            height: 1.25,
          ),
        ),
      )..layout();
      p.paint(c, position);
      p.dispose();
    }

    void card(ui.Image image, Offset pos, double angle, Size size) {
      c.save();
      c.translate(pos.dx, pos.dy);
      c.rotate(angle);
      final r = Rect.fromCenter(
        center: Offset.zero,
        width: size.width,
        height: size.height,
      );
      final clip = RRect.fromRectAndRadius(r, const Radius.circular(25));
      c.drawShadow(Path()..addRRect(clip), Colors.black, 18, true);
      c.drawRRect(clip.inflate(2.5), Paint()..color = const Color(0xffe8ebdf));
      c.clipRRect(clip);
      drawCover(c, image, r);
      c.restore();
    }

    card(lake, const Offset(620, 246), -.23, const Size(221, 312));
    card(dunes, const Offset(878, 261), .20, const Size(191, 294));
    card(portrait, const Offset(750, 248), .052, const Size(253, 366));
    c.save();
    c.translate(59, 103);
    c.scale(.231);
    c.drawPath(
      Path()
        ..moveTo(1, 78)
        ..quadraticBezierTo(69, 57, 104, 108)
        ..lineTo(162, 204)
        ..lineTo(241, 74)
        ..lineTo(330, 74)
        ..lineTo(196, 299)
        ..quadraticBezierTo(162, 342, 130, 296)
        ..close(),
      Paint()..color = lime,
    );
    c.drawCircle(const Offset(165, 75), 35, Paint()..color = Colors.white);
    c.restore();
    printText('VNEdit', const Offset(54, 183), 96, Colors.white);
    printText('Chỉnh ảnh và video', const Offset(60, 321), 36, lime);
    final picture = recorder.endRecording();
    try {
      final banner = await picture.toImage(1024, 500);
      try {
        await File('${dir.path}/featureGraphic.png')
            .writeAsBytes(await png(banner));
      } finally {
        banner.dispose();
      }
    } finally {
      picture.dispose();
    }
  } finally {
    for (final image in [portrait, lake, dunes, logo]) {
      image.dispose();
    }
  }
}

void main() {
  const dest = String.fromEnvironment('VNEDIT_PLAY_ASSETS');
  if (dest.isEmpty) return;
  testWidgets('Export Google Play graphics and unmodified phone screens', (
    tester,
  ) async {
    final folder = Directory(dest)..createSync(recursive: true);
    final screens = Directory('$dest/phoneScreenshots')
      ..createSync(recursive: true);
    final local = Directory.systemTemp.createTempSync('vnedit-play-');
    final old = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _StorePaths(local.path);
    addTearDown(() async {
      PathProviderPlatform.instance = old;
      await local.delete(recursive: true);
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(405, 720);
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      for (final entry in {
        'BeVietnamPro': [
          'assets/fonts/BeVietnamPro-Regular.ttf',
          'assets/fonts/BeVietnamPro-SemiBold.ttf',
          'assets/fonts/BeVietnamPro-Bold.ttf',
        ],
        'MaterialIcons': ['fonts/MaterialIcons-Regular.otf'],
      }.entries) {
        final loader = FontLoader(entry.key);
        for (final path in entry.value) {
          loader.addFont(rootBundle.load(path));
        }
        await loader.load();
      }
      await storeGraphics(folder);
    });
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const Vnedit(language: 'vi'),
      ),
    );
    Future<void> waitFor(bool Function() ready) async {
      for (int i = 0; i < 350 && !ready(); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(ready(), true);
      // Animated progress bars can keep scheduling frames during decoding.
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
    }

    Future<void> snap(String name) async {
      await tester.pump(const Duration(milliseconds: 120));
      await waitFor(
        () =>
            PaintingBinding.instance.imageCache.pendingImageCount == 0 &&
            find.byType(LinearProgressIndicator).evaluate().isEmpty,
      );
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 8 / 3);
        try {
          await File('${screens.path}/$name.png')
              .writeAsBytes(await png(image));
        } finally {
          image.dispose();
        }
      });
    }

    await tester.pumpAndSettle();
    await waitFor(
      () =>
          tester
              .widgetList<RawImage>(find.byType(RawImage))
              .where((i) => i.image != null)
              .length >=
          3,
    );
    await snap('01-home');
    final nav = Navigator.of(tester.element(find.byType(Home)));
    Future<void> editor(Tool tool, String asset, Edit edit) async {
      final draft = Project(
        Directory('${local.path}/${tool.name}')..createSync(),
      );
      File('assets/$asset.jpg').copySync(draft.source.path);
      draft.source.copySync(draft.thumb.path);
      draft.save(edit);
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => Editor(project: draft, start: tool),
        ),
      );
      await waitFor(() => find.byType(PhotoStage).evaluate().isNotEmpty);
      await waitFor(
        () => find.byType(LinearProgressIndicator).evaluate().isEmpty,
      );
    }

    Future<void> back() async {
      nav.pop();
      await tester.pumpAndSettle();
    }

    await editor(Tool.face, 'portrait', const Edit());
    await tester.tap(find.text('Mắt'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tất cả tùy chọn'));
    await tester.pumpAndSettle();
    await snap('02-eyes');
    await back();
    await back();
    await editor(
      Tool.looks,
      'dunes',
      const Edit(look: Look.amber, strength: 60),
    );
    await snap('03-looks');
    await back();
    await editor(Tool.hsl, 'forest', const Edit(settings: {'hsl0': 24}));
    await snap('04-hsl');
    await back();
    await editor(
      Tool.curves,
      'city',
      const Edit(
        look: Look.neon,
        strength: 48,
        settings: {'black': -9, 'mid': 20, 'white': 5},
      ),
    );
    await snap('05-curves');
    await back();
    await editor(
      Tool.layers,
      'lake',
      const Edit(
        layers: [
          PhotoLayer(
            ElementKind.text,
            'Một ngày bình yên',
            size: .17,
            center: Offset(.5, .72),
            shadow: true,
          ),
        ],
      ),
    );
    await snap('06-text');
  }, timeout: const Timeout(Duration(minutes: 3)));
}
