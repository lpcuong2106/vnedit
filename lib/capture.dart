import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:io';

import 'edit.dart';
import 'live.dart';
import 'portrait.dart';
import 'text.dart';

typedef CaptureResult = ({XFile? file, Look look, LiveStyle? style});

class Capture extends StatefulWidget {
  const Capture({super.key});
  @override
  State<Capture> createState() => _CaptureState();
}

class _CaptureState extends State<Capture> with WidgetsBindingObserver {
  CameraController? controller;
  List<CameraDescription> devices = [];
  int index = 0, revision = 0, delay = 0, remaining = 0;
  bool failed = false, taking = false, grid = false;
  Look look = Look.original;
  final style = LiveStyle();
  final stream = FaceStream();
  List<Rect> boxes = [];
  bool changing = false, unavailable = false;
  Future<void> track() async {
    final cam = controller;
    if (cam == null || changing || taking) return;
    setState(() => changing = true);
    try {
      if (!style.tracking) {
        if (cam.value.isStreamingImages) await cam.stopImageStream();
        boxes = [];
      } else if (!cam.value.isStreamingImages) {
        unavailable = false;
        await cam.startImageStream((frame) async {
          if (!mounted ||
              taking ||
              controller != cam ||
              unavailable ||
              !style.tracking) {
            return;
          }
          try {
            final result = await stream.read(cam, frame);
            if (mounted && cam == controller && result != null) {
              setState(() => boxes = result);
            }
          } catch (_) {
            if (mounted && controller == cam) {
              setState(() => unavailable = true);
            }
          }
        });
      }
    } catch (_) {
      unavailable = true;
    } finally {
      if (mounted) setState(() => changing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      release();
      if (mounted) {
        setState(() {
          taking = false;
          remaining = 0;
        });
      }
    } else if (state == AppLifecycleState.resumed &&
        controller == null &&
        !failed) {
      start();
    }
  }

  Future<void>? closing;
  void release() {
    revision++;
    boxes = [];
    if (controller != null) closing = controller!.dispose();
    controller = null;
  }

  Future<void> start() async {
    release();
    final token = revision;
    CameraController? camera;
    try {
      await closing;
      if (!mounted || token != revision) return;
      if (devices.isEmpty) {
        devices = await availableCameras();
      }
      if (!mounted || token != revision) return;
      if (devices.isEmpty) throw StateError('No camera');
      camera = CameraController(
        devices[index],
        ResolutionPreset.max,
        enableAudio: false,
        imageFormatGroup: Platform.isIOS
            ? ImageFormatGroup.bgra8888
            : ImageFormatGroup.nv21,
      );
      await camera.initialize();
      try {
        await camera.setFlashMode(FlashMode.off);
      } on CameraException {
        /* No flash. */
      }
      if (!mounted || token != revision) {
        await camera.dispose();
        return;
      }
      controller = camera;
      setState(() => failed = false);
      if (style.tracking) await track();
    } catch (_) {
      await camera?.dispose();
      if (mounted && token == revision) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    release();
    stream.dispose();
    super.dispose();
  }

  Future<void> shoot() async {
    final cam = controller;
    if (cam == null || taking || changing) return;
    setState(() => taking = true);
    try {
      for (int n = delay; n > 0; n--) {
        setState(() => remaining = n);
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!mounted || controller != cam) return;
      }
      if (cam.value.isStreamingImages) await cam.stopImageStream();
      final file = await cam.takePicture();
      style.mirror = cam.description.lensDirection == CameraLensDirection.front;
      if (mounted && controller == cam) {
        Navigator.pop(context, (file: file, look: look, style: style));
      }
    } catch (_) {
      if (mounted && controller == cam) {
        context.notify(
          context.tr(
            'Không chụp được. Vui lòng thử lại.',
            'Unable to capture. Try again.',
          ),
        );
        setState(() {
          taking = false;
          remaining = 0;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final cam = controller;
    return Scaffold(
      backgroundColor: canvasBlack,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                const BackButton(),
                const Spacer(),
                IconButton(
                  tooltip: t('Lưới', 'Grid'),
                  onPressed: () => setState(() => grid = !grid),
                  isSelected: grid,
                  icon: Icon(
                    Icons.grid_3x3_rounded,
                    color: grid ? lime : muted,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.timer_outlined),
                  onPressed: taking
                      ? null
                      : () => setState(
                          () => delay = switch (delay) {
                            0 => 3,
                            3 => 10,
                            _ => 0,
                          },
                        ),
                  label: Text(delay == 0 ? t('Tắt', 'Off') : '${delay}s'),
                ),
                IconButton(
                  tooltip: t('Máy ảnh hệ thống', 'System camera'),
                  icon: const Icon(Icons.open_in_new_rounded),
                  onPressed: taking
                      ? null
                      : () => Navigator.pop<CaptureResult>(context, (
                          file: null,
                          style: null,
                          look: look,
                        )),
                ),
              ],
            ),
            Expanded(
              child: cam == null
                  ? Center(
                      child: failed
                          ? TextButton.icon(
                              onPressed: () => Navigator.pop<CaptureResult>(
                                context,
                                (file: null, look: look, style: null),
                              ),
                              icon: const Icon(Icons.camera_alt_outlined),
                              label: Text(
                                t('Mở máy ảnh hệ thống', 'Use system camera'),
                              ),
                            )
                          : const CircularProgressIndicator(),
                    )
                  : Center(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          ColorFiltered(
                            colorFilter: ColorFilter.matrix(
                              Edit(look: look).matrix,
                            ),
                            child: CameraPreview(cam),
                          ),
                          if (style.enabled || style.drawing)
                            Positioned.fill(
                              child: LiveOverlay(
                                style,
                                boxes,
                                () => setState(() {}),
                              ),
                            ),
                          if (grid)
                            const Positioned.fill(
                              child: CustomPaint(painter: _GridLines()),
                            ),
                          if (remaining > 0)
                            Text(
                              '$remaining',
                              style: const TextStyle(
                                fontSize: 56,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            if (style.tracking)
              Text(
                unavailable
                    ? t('Áp dụng sau khi chụp', 'Applied after capture')
                    : boxes.isEmpty
                    ? t('Đang tìm khuôn mặt…', 'Looking for a face…')
                    : t(
                        'Xem thử · tinh chỉnh sau khi chụp',
                        'Approximate preview · refine after capture',
                      ),
                style: const TextStyle(fontSize: 12, color: muted),
              ),
            if (cam != null)
              SizedBox(
                height: 50,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final item in [
                      Beauty.natural,
                      Beauty.peach,
                      Beauty.glam,
                    ])
                      TextButton(
                        onPressed: taking || changing
                            ? null
                            : () {
                                style.beauty = item == style.beauty
                                    ? null
                                    : item;
                                track();
                              },
                        child: Text(
                          t(item.vi, item.en),
                          style: TextStyle(
                            color: item == style.beauty ? lime : muted,
                          ),
                        ),
                      ),
                    IconButton(
                      tooltip: t('Sao AR', 'AR stars'),
                      onPressed: taking || changing
                          ? null
                          : () {
                              style.stars = !style.stars;
                              track();
                            },
                      icon: Icon(
                        Icons.auto_awesome_rounded,
                        color: style.stars ? lime : muted,
                      ),
                    ),
                    IconButton(
                      tooltip: t('Vẽ tay', 'Doodle'),
                      onPressed: taking
                          ? null
                          : () =>
                                setState(() => style.drawing = !style.drawing),
                      icon: Icon(
                        Icons.draw_outlined,
                        color: style.drawing ? lime : muted,
                      ),
                    ),
                    if (style.paths.isNotEmpty)
                      IconButton(
                        tooltip: t('Bỏ nét', 'Undo stroke'),
                        onPressed: () =>
                            setState(() => style.paths.removeLast()),
                        icon: const Icon(Icons.undo_rounded),
                      ),
                  ],
                ),
              ),
            SizedBox(
              height: 62,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemCount: Look.values.length,
                itemBuilder: (ctx, i) {
                  final item = Look.values[i];
                  return Center(
                    child: ChoiceChip(
                      label: Text(i == 0 ? t('Gốc', 'Original') : item.title),
                      selected: item == look,
                      checkmarkColor: ink,
                      selectedColor: lime,
                      labelStyle: TextStyle(
                        color: item == look ? ink : Colors.white,
                      ),
                      onSelected: taking
                          ? null
                          : (_) => setState(() => look = item),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: t('Đèn flash', 'Flash'),
                    icon: Icon(
                      cam?.value.flashMode == FlashMode.torch
                          ? Icons.flash_on
                          : Icons.flash_off,
                    ),
                    onPressed: cam == null || taking
                        ? null
                        : () async {
                            try {
                              await cam.setFlashMode(
                                cam.value.flashMode == FlashMode.torch
                                    ? FlashMode.off
                                    : FlashMode.torch,
                              );
                              if (mounted) setState(() {});
                            } catch (_) {
                              if (context.mounted) {
                                context.notify(
                                  t(
                                    'Máy ảnh không có đèn flash.',
                                    'Flash unavailable.',
                                  ),
                                );
                              }
                            }
                          },
                  ),
                  IconButton(
                    tooltip: t('Chụp ảnh', 'Capture'),
                    onPressed: cam == null || taking ? null : shoot,
                    color: lime,
                    iconSize: 60,
                    icon: const Icon(Icons.radio_button_checked_rounded),
                  ),
                  IconButton(
                    tooltip: t('Đổi camera', 'Switch camera'),
                    icon: const Icon(Icons.cameraswitch_outlined),
                    onPressed: cam == null || taking || devices.length < 2
                        ? null
                        : () {
                            final opposite = devices.indexWhere(
                              (c) =>
                                  c.lensDirection !=
                                  cam.description.lensDirection,
                            );
                            setState(
                              () => index = opposite < 0
                                  ? (index + 1) % devices.length
                                  : opposite,
                            );
                            start();
                          },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridLines extends CustomPainter {
  const _GridLines();
  @override
  void paint(Canvas canvas, Size size) {
    for (final n in [1 / 3, 2 / 3]) {
      final p = Paint()..color = Colors.white54;
      canvas.drawLine(
        Offset(n * size.width, 0),
        Offset(n * size.width, size.height),
        p,
      );
      canvas.drawLine(
        Offset(0, n * size.height),
        Offset(size.width, n * size.height),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_GridLines old) => false;
}
