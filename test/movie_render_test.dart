import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pro_video_editor/pro_video_editor.dart' as ve;
import 'package:vnedit/edit.dart';
import 'package:vnedit/movie.dart';
import 'package:vnedit/render.dart';

import 'studio_test.dart' show solid;

/// Exercise the real image pipeline with a recording stand-in for the phone's
/// codecs. The files returned by this adapter are intentionally not MP4s.
class _Codec extends ve.ProVideoEditor {
  _Codec(this.sample);
  final Uint8List sample;
  final calls = <ve.VideoRenderData>[];
  final batches = <int>[];
  ve.StopMotionRenderData? motion;
  bool audio = true;
  @override
  void initializeStream() {}
  @override
  Future<String> renderVideoToFile(
    String path,
    ve.VideoRenderData data, {
    ve.NativeLogLevel? nativeLogLevel,
  }) async {
    calls.add(data);
    return path;
  }

  @override
  Future<ve.VideoMetadata> getMetadata(
    ve.EditorVideo value, {
    bool checkStreamingOptimization = false,
    ve.NativeLogLevel? nativeLogLevel,
  }) async => ve.VideoMetadata(
    duration: const Duration(milliseconds: 550),
    extension: 'mp4',
    fileSize: 1200,
    resolution: const ui.Size(60, 80),
    rotation: 0,
    bitrate: 128000,
    audioDuration: audio ? const Duration(milliseconds: 550) : null,
  );
  @override
  Future<List<Uint8List>> getThumbnails(
    ve.ThumbnailConfigs value, {
    ve.NativeLogLevel? nativeLogLevel,
  }) async {
    batches.add(value.timestamps.length);
    return List.filled(value.timestamps.length, sample);
  }

  @override
  Future<String> renderStopMotionToFile(
    String path,
    ve.StopMotionRenderData data, {
    ve.NativeLogLevel? nativeLogLevel,
  }) async {
    motion = data;
    return path;
  }

  @override
  Future<String> extractAudioToFile(
    String path,
    ve.AudioExtractConfigs value, {
    ve.NativeLogLevel? nativeLogLevel,
  }) async {
    expect(audio, isTrue);
    return path;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final detailed in [false, true]) {
    test(
      'Video export keeps mix, layers and grade exactly once, per-frame = $detailed',
      () async {
        final dir = await Directory.systemTemp.createTemp('vn-codec-');
        final codec = _Codec(await png(await solid(60, 80, 0xff667755)));
        final previous = ve.ProVideoEditor.instance;
        ve.ProVideoEditor.instance = codec;
        addTearDown(() async {
          ve.ProVideoEditor.instance = previous;
          await dir.delete(recursive: true);
        });
        final movie = Movie()
          ..grade = const Edit(look: Look.milky, strength: 70)
          ..music = File('selected.m4a')
          ..restore = detailed ? 50 : 0
          ..animate = true
          ..sticker = const PhotoLayer(ElementKind.icon, '2')
          ..caption = const PhotoLayer(ElementKind.text, 'VNEdit')
          ..effect = ve.VideoEffectType.glow;
        movie.clips.add(
          Clip(
            File('input.mp4'),
            const ui.Size(60, 80),
            const Duration(milliseconds: 550),
          ),
        );
        final progress = <double?>[];
        final output = await movie.render(dir, progress.add, () => false);
        expect(output, endsWith(detailed ? 'complete.mp4' : 'edit.mp4'));
        expect(codec.calls.length, detailed ? 2 : 1);
        expect(codec.calls.first.audioTracks.single.path, 'selected.m4a');
        expect(codec.calls.last.colorFilters.single.matrix, movie.grade.matrix);
        expect(codec.calls.last.effects.single.type, movie.effect);
        expect(codec.calls.last.imageLayers, hasLength(2));
        expect(
          codec.calls.last.imageLayers!.last.animations.single.phase,
          ve.AnimationPhase.loop,
        );
        if (detailed) {
          expect(codec.calls.first.imageLayers, isEmpty);
          expect(codec.calls.first.colorFilters, isEmpty);
          expect(
            codec.calls.last.audioTracks.single.path,
            endsWith('sound.m4a'),
          );
          expect(codec.batches, [6, 1]);
          expect(codec.motion!.frames, hasLength(7));
          expect(progress.whereType<double>().last, 1);
          expect(await File('${dir.path}/frame-6.png').exists(), isTrue);
        } else {
          expect(codec.motion, isNull);
          expect(codec.batches, isEmpty);
        }
      },
    );
  }
}
