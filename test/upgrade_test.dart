import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as ve;
import 'package:vnedit/body.dart';
import 'package:vnedit/edit.dart';
import 'package:vnedit/imagine.dart';
import 'package:vnedit/movie.dart';
import 'package:vnedit/portrait.dart';
import 'package:vnedit/projects.dart';
import 'package:vnedit/render.dart';
import 'package:vnedit/transfer.dart';

import 'studio_test.dart' show gradient, solid;

class _Paths extends PathProviderPlatform {
  _Paths(this.root);
  final String root;
  @override
  Future<String?> getTemporaryPath() async => root;
  @override
  Future<String?> getApplicationSupportPath() async => root;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const face = Portrait(
    ui.Rect.fromLTWH(25, 10, 150, 180),
    ui.Size(200, 200),
    {},
  );
  test('Every eye control works independently on the left, right or both', () {
    final raw = gradient(200);
    expect(Zone.eyes.tools.length, 22);
    for (final item in Zone.eyes.tools) {
      Uint8List render(FaceSide side, int power) => processRgba(
        Uint8List.fromList(raw),
        200,
        200,
        Edit(strokes: face.enhance(item, power / 100, item.pigment, side: side))
            .commands(),
      );
      final left = render(FaceSide.left, 80),
          right = render(FaceSide.right, 80),
          both = render(FaceSide.both, 80);
      expect(left, isNot(raw), reason: item.name);
      expect(right, isNot(raw), reason: item.name);
      if (item.signed) {
        expect(render(FaceSide.left, -80), isNot(left), reason: item.name);
      }
      for (int i = 0; i < both.length; i++) {
        final l = (i ~/ 4) % 200 < 100;
        if ((l ? right : left)[i] != raw[i] ||
            both[i] != (l ? left : right)[i]) {
          fail('${item.name} crossed the midline at $i');
        }
      }
    }
  });
  test(
    'Revisiting an adjustment replaces its old commands across a draft reload',
    () {
      final key = Beauty.contacts.key(0, FaceSide.right);
      final other = Beauty.eyes.key(1, FaceSide.left);
      final before = const Edit()
          .retouch(
            key,
            55,
            face.enhance(
              Beauty.contacts,
              .55,
              0xff337799,
              side: FaceSide.right,
            ),
            pigment: 0xff337799,
          )
          .retouch(
            other,
            -20,
            face.enhance(Beauty.eyes, -.2, 0, side: FaceSide.left),
          );
      final loaded = Edit.fromJson(jsonDecode(jsonEncode(before.toJson())));
      final timeline = Timeline(loaded)
        ..commit(
          loaded.retouch(
            key,
            72,
            face.enhance(
              Beauty.contacts,
              .72,
              0xffcc5000,
              side: FaceSide.right,
            ),
            pigment: 0xffcc5000,
          ),
        );
      expect(timeline.current.strokes.map((s) => s.owner), [key, other]);
      expect(timeline.current.colorsOnly.settings, isEmpty);
      expect(timeline.current.value('$key.color'), 0xffcc5000);
      timeline.undo();
      expect(timeline.current.value(key), 55);
      timeline.redo();
      final reset = timeline.current.retouch(key, 0, []);
      expect(reset.strokes.single.owner, other);
      expect(reset.value('$key.color'), 0);
    },
  );
  test('Pose-aware warps stay active only for visible limbs', () {
    const body = Body(ui.Size(180, 240), {
      Joint.leftShoulder: ui.Offset(62, 54),
      Joint.rightShoulder: ui.Offset(108, 54),
      Joint.leftHip: ui.Offset(69, 112),
      Joint.rightHip: ui.Offset(102, 112),
      Joint.leftKnee: ui.Offset(74, 170),
      Joint.leftAnkle: ui.Offset(78, 223),
      Joint.leftElbow: ui.Offset(55, 82),
      Joint.leftWrist: ui.Offset(52, 115),
    });
    final raw = gradient(180);
    for (final tool in Figure.values) {
      final edit = Edit(strokes: body.shape(tool, .85));
      final out = processRgba(
        Uint8List.fromList(raw),
        180,
        180,
        edit.commands(),
      );
      expect(out, isNot(raw), reason: tool.name);
    }
    final torso = Body(
      body.size,
      {...body.points}
        ..remove(Joint.leftElbow)
        ..remove(Joint.leftKnee),
    );
    expect(torso.supports(Figure.arms), false);
    expect(torso.supports(Figure.legs), false);
    expect(torso.shape(Figure.waist, .5), isNotEmpty);
  });
  test(
    'Perspective and rotation preserve brush coordinates and free crop ratio',
    () {
      for (int i = 0; i < 4; i++) {
        final edit = Edit(
          turns: i,
          mirror: i.isOdd,
          frame: Frame.free,
          settings: const {
            'angle': 12,
            'perspectiveX': 65,
            'perspectiveY': -40,
            'aspect': 120,
            'zoom': 30,
          },
        );
        final view = PhotoViewport(edit, const ui.Size(800, 1200));
        expect(view.out.aspectRatio, closeTo(1.2, .002));
        for (final at in [
          ui.Offset.zero,
          const ui.Offset(.3, .62),
          const ui.Offset(1, 1),
        ]) {
          expect(
            (at - view.display(view.source(at))).distance,
            lessThan(.000001),
          );
        }
      }
    },
  );
  test(
    'Procedural effects and filled comic brush render to deterministic PNGs',
    () async {
      final source = await solid(84, 100, 0xff685049);
      final original = await renderPng(source, const Edit(), null);
      for (final effect in [
        'stars',
        'bokeh',
        'leak',
        'sun',
        'sculpt',
        'dark',
        'bright',
        'flash',
        'rainbow',
      ]) {
        final edit = const Edit().set('fx.$effect', 88);
        final first = await renderPng(source, edit, null);
        expect(first, isNot(original), reason: effect);
        expect(await renderPng(source, edit.colorsOnly, null), first);
      }
      for (final brush in [Brush.cartoon, Brush.dye, Brush.matteSkin]) {
        final edit = Edit(
          strokes: [
            Stroke(brush, .2, 1, const [
              ui.Offset.zero,
              ui.Offset(1, 0),
              ui.Offset(1, 1),
              ui.Offset(0, 1),
            ], filled: true),
          ],
        );
        expect(await renderPng(source, edit, null), isNotEmpty);
      }
    },
  );
  test(
    'Movie plan handles trim, speed, transitions and short-clip cap',
    () async {
      final m = Movie();
      final first =
          Clip(
              File('one.mp4'),
              const ui.Size(1920, 1080),
              const Duration(seconds: 20),
            )
            ..start = const Duration(seconds: 2)
            ..end = const Duration(seconds: 18)
            ..speed = 2
            ..volume = .25;
      m.clips.addAll([
        first,
        Clip(File('two.mp4'), first.size, const Duration(seconds: 5)),
      ]);
      m.transition = ve.ClipTransitionType.dissolve;
      final segments = m.segments();
      expect(segments.first.transition?.type, m.transition);
      expect(segments.last.transition, isNull);
      expect(segments.first.volume, .25);
      expect(m.length.inSeconds, 13);
      expect(m.detailed, isFalse);
      expect(Movie.evenSize(first.size, 720), const ui.Size(720, 406));
      m.beauty[Beauty.peach] = 50;
      expect(m.detailed, isTrue);
      await expectLater(
        m.render(Directory.systemTemp, (_) {}, () => false),
        throwsStateError,
      );
      m.beauty.clear();
      m.restore = 65;
      expect((await m.retouch(first.file)).value('sharp'), 32);
    },
  );
  test(
    'AI request uses one PNG, refuses HTTP and returns only image bytes',
    () async {
      final original = await png(await solid(20, 10, 0xff114466));
      final expanded = await expandCanvas(original, 150, 200);
      final codec = await ui.instantiateImageCodec(expanded);
      final frame = await codec.getNextFrame();
      expect((frame.image.width, frame.image.height), (30, 20));
      frame.image.dispose();
      codec.dispose();
      int calls = 0;
      final client = MockClient((r) async {
        calls++;
        expect(r.followRedirects, isFalse);
        expect(r.headers['authorization'], 'Bearer ephemeral');
        expect(r.headers['content-type'], contains('multipart/form-data'));
        return http.Response(
          jsonEncode({
            'data': [
              {'b64_json': base64Encode(original)},
            ],
          }),
          200,
        );
      });
      ImageRequest job(String scheme) => ImageRequest(
        endpoint: Uri.parse('$scheme://test.invalid/edits'),
        token: 'ephemeral',
        model: 'local-model',
        prompt: 'Restore',
      );
      await expectLater(
        job('http').submit(client, original),
        throwsFormatException,
      );
      expect(await job('https').submit(client, expanded), original);
      expect(calls, 1);
      client.close();
    },
  );
  test('Shared draft ZIP round trip preserves active layers and omits unused images', () async {
    final dir = await Directory.systemTemp.createTemp('vn-transfer-test-');
    final original = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _Paths(dir.path);
    addTearDown(() async {
      PathProviderPlatform.instance = original;
      await dir.delete(recursive: true);
    });
    final p = await Project.create('assets/portrait.jpg');
    final id = await p.addAsset('assets/beach.jpg');
    final unused = await p.addAsset('assets/forest.jpg');
    final edit = Edit(
      layers: [
        PhotoLayer(ElementKind.photo, id),
        const PhotoLayer(
          ElementKind.text,
          'Đà Lạt',
          shadow: true,
          font: Lettering.italic,
          background: 0xff335577,
        ),
      ],
    );
    p.save(edit);
    final out = File('${dir.path}/draft.zip');
    await writeArchive(out, [p]);
    final copy = await readArchive(out);
    expect(copy.folder.path, isNot(p.folder.path));
    expect(await copy.asset(id).length(), await p.asset(id).length());
    expect(await copy.asset(unused).exists(), isFalse);
    expect((await copy.read()).toJson(), edit.toJson());
    expect(
      () => validateEdit(edit.set('perspectiveX', 555)),
      throwsFormatException,
    );
  });
}
