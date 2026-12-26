import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:pro_video_editor/pro_video_editor.dart' as ve;

import 'body.dart';
import 'composition.dart';
import 'edit.dart';
import 'portrait.dart';
import 'render.dart';

class Clip {
  Clip(this.file, this.size, this.duration) : end = duration;
  final File file;
  final ui.Size size;
  final Duration duration;
  Duration start = Duration.zero, end;
  double speed = 1, volume = 1;
  Duration get length => (end - start) * (1 / speed);
  ve.VideoSegment segment(ve.ClipTransition? transition) => ve.VideoSegment(
    video: ve.EditorVideo.file(file),
    startTime: start,
    endTime: end,
    volume: volume,
    playbackSpeed: speed,
    transition: transition,
  );
}

class Movie {
  final clips = <Clip>[];
  Edit grade = const Edit();
  ve.VideoEffectType? effect;
  ve.ClipTransitionType? transition;
  double fx = .6, musicVolume = .5;
  bool animate = false;
  File? music;
  PhotoLayer? caption, sticker;
  final beauty = <Beauty, int>{};
  int slim = 0, restore = 0;
  Duration get length =>
      clips.fold(Duration.zero, (total, c) => total + c.length);
  bool get detailed =>
      slim != 0 ||
      restore != 0 ||
      beauty.values.any((n) => n != 0) ||
      grade.settings.isNotEmpty;
  static const limit = Duration(seconds: 12);
  static const fps = 12;
  static ui.Size evenSize(ui.Size size, int cap) {
    final factor = math.min(1.0, cap / size.longestSide);
    double edge(double n) =>
        math.max(2, 2 * (factor * n / 2).round()).toDouble();
    return ui.Size(edge(size.width), edge(size.height));
  }

  List<ve.VideoSegment> segments() => [
    for (final (i, c) in clips.indexed)
      c.segment(
        transition == null || i + 1 == clips.length
            ? null
            : ve.ClipTransition(
                type: transition!,
                duration: Duration(
                  microseconds: math.min(
                    420000,
                    math.min(
                          c.length.inMicroseconds,
                          clips[i + 1].length.inMicroseconds,
                        ) ~/
                        3,
                  ),
                ),
              ),
      ),
  ];

  Future<ve.ImageLayer> overlay(PhotoLayer layer, ui.Size target) async {
    final size = evenSize(target, 1920);
    final recorder = ui.PictureRecorder();
    drawContent(ui.Canvas(recorder), size, Edit(layers: [layer]), {});
    final picture = recorder.endRecording();
    try {
      final image = await picture.toImage(
        size.width.toInt(),
        size.height.toInt(),
      );
      try {
        return ve.ImageLayer(
          image: ve.EditorLayerImage.memory(await png(image)),
          offset: ui.Offset.zero,
          size: target,
          animations: animate
              ? [
                  if (layer.kind == ElementKind.text)
                    const ve.LayerAnimation(
                      type: ve.LayerAnimationType.fade,
                      phase: ve.AnimationPhase.animateIn,
                      duration: Duration(milliseconds: 580),
                    )
                  else
                    const ve.LayerAnimation(
                      type: ve.LayerAnimationType.wiggle,
                      phase: ve.AnimationPhase.loop,
                      duration: Duration(milliseconds: 1500),
                      wiggleAngle: .084,
                    ),
                ]
              : const [],
        );
      } finally {
        image.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  Future<Edit> retouch(File file) async {
    final marks = <Stroke>[];
    if (beauty.values.any((n) => n != 0)) {
      for (final face in await detectPortraits(file, contours: false)) {
        for (final b in beauty.entries) {
          marks.addAll(face.enhance(b.key, b.value / 100, b.key.pigment));
        }
      }
    }
    if (slim != 0) {
      final body = await detectBody(file);
      if (body != null) marks.addAll(body.shape(Figure.slim, slim / 100));
    }
    return Edit(
      strokes: marks,
      settings: {
        ...grade.settings,
        if (restore > 0) ...{
          'noise': restore ~/ 3,
          'sharp': restore ~/ 2,
          'clarity': restore ~/ 3,
          'shadows': restore ~/ 3,
        },
      },
    );
  }

  // Encode once to establish the actual timeline (speed, cuts, transitions and
  // mixed audio). Extract small batches, keeping at most six decoded frames.
  Future<String> render(
    Directory dir,
    void Function(double?) progress,
    bool Function() cancelled,
  ) async {
    if (clips.isEmpty || detailed && length > limit) {
      throw StateError('Invalid movie length');
    }
    final encoder = ve.ProVideoEditor.instance;
    String path(String name) => '${dir.path}/$name';
    void check() {
      if (cancelled()) throw StateError('Cancelled');
    }

    Future<List<ve.ImageLayer>> layers(ui.Size size) async => [
      if (caption != null) await overlay(caption!, size),
      if (sticker != null) await overlay(sticker!, size),
    ];
    final filters = [ve.ColorFilter(matrix: grade.matrix)];
    final effects = [
      if (effect != null) ve.VideoEffect(type: effect!, intensity: fx),
    ];
    final main = ve.VideoRenderData(
      videoSegments: segments(),
      maxFrameRate: 30,
      colorFilters: detailed ? [] : filters,
      effects: detailed ? [] : effects,
      imageLayers: detailed ? [] : await layers(clips.first.size),
      audioTracks: [
        if (music != null)
          ve.VideoAudioTrack(
            path: music!.path,
            volume: musicVolume,
            loop: true,
          ),
      ],
    );
    final base = await encoder.renderVideoToFile(path('edit.mp4'), main);
    check();
    if (!detailed) return base;
    final movie = ve.EditorVideo.file(File(base));
    final info = await encoder.getMetadata(movie);
    final size = evenSize(info.resolution, 720);
    final count = math.max(
      1,
      (info.duration.inMicroseconds * fps / 1000000).ceil(),
    );
    final frames = <ve.StopMotionFrame>[];
    final input = File(path('frame.png'));
    bool found = false;
    for (int i = 0; i < count; i += 6) {
      check();
      final times = [
        for (int j = i; j < math.min(i + 6, count); j++)
          Duration(microseconds: j * 1000000 ~/ fps),
      ];
      final batch = await encoder.getThumbnails(
        ve.ThumbnailConfigs(
          video: movie,
          timestamps: times,
          outputSize: size,
          outputFormat: ve.ThumbnailFormat.png,
          maxParallelDecoders: 1,
        ),
      );
      if (batch.length != times.length) throw StateError('Missing video frame');
      for (final bytes in batch) {
        check();
        await input.writeAsBytes(bytes);
        final frame = await decodePhoto(input, limit: 720);
        try {
          final edit = await retouch(input);
          found |= edit.strokes.isNotEmpty;
          final output = await File(path('frame-${frames.length}.png'))
              .writeAsBytes(await renderPhoto(frame, edit, null));
          frames.add(
            ve.StopMotionFrame(image: ve.EditorLayerImage.file(output)),
          );
          progress(frames.length / count);
        } finally {
          frame.dispose();
        }
      }
    }
    if (!found && (slim != 0 || beauty.values.any((n) => n != 0))) {
      throw const NoSubject();
    }
    check();
    progress(null);
    final silent = await encoder.renderStopMotionToFile(
      path('motion.mp4'),
      ve.StopMotionRenderData(
        frames: frames,
        frameRate: fps.toDouble(),
        resolution: size,
      ),
    );
    check();
    final hasAudio = (info.audioDuration ?? Duration.zero) > Duration.zero;
    final audio = hasAudio
        ? await encoder.extractAudioToFile(
            path('sound.m4a'),
            ve.AudioExtractConfigs(video: movie, format: ve.AudioFormat.m4a),
          )
        : null;
    return encoder.renderVideoToFile(
      path('complete.mp4'),
      ve.VideoRenderData(
        videoSegments: [
          ve.VideoSegment(video: ve.EditorVideo.file(File(silent))),
        ],
        audioTracks: [if (audio != null) ve.VideoAudioTrack(path: audio)],
        colorFilters: filters,
        effects: effects,
        imageLayers: await layers(size),
      ),
    );
  }
}

class NoSubject implements Exception {
  const NoSubject();
}
