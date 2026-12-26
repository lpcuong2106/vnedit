import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'collection_tabs.dart';
import 'capture.dart';
import 'collage.dart';
import 'edit.dart';
import 'editor.dart';
import 'projects.dart';
import 'text.dart';
import 'video.dart';
import 'live.dart';
import 'transfer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Be Vietnam Pro',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final settings = File(
    '${(await getApplicationSupportDirectory()).path}/language',
  );
  final language = await settings.exists()
      ? await settings.readAsString()
      : null;
  runApp(Vnedit(language: language, settings: settings));
}

class Vnedit extends StatefulWidget {
  const Vnedit({super.key, this.language, this.settings});
  final String? language;
  final File? settings;
  @override
  State<Vnedit> createState() => _VneditState();
}

class _VneditState extends State<Vnedit> {
  late String? language = widget.language;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Vnedit',
    supportedLocales: const [Locale('vi'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    locale: language == null ? null : Locale(language!),
    theme: ThemeData(
      fontFamily: 'BeVietnamPro',
      iconButtonTheme: const IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStatePropertyAll(Size.square(48)),
        ),
      ),
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: lime,
        brightness: Brightness.dark,
        primary: lime,
        onPrimary: ink,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: lime,
        checkmarkColor: ink,
        labelStyle: const TextStyle(
          fontFamily: "BeVietnamPro",
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        side: const BorderSide(color: Colors.white12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          textStyle: const TextStyle(
            fontFamily: 'BeVietnamPro',
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 3,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8),
      ),
    ),
    home: Home(
      onLanguage: (value) async {
        setState(() => language = value);
        try {
          await widget.settings?.writeAsString(value);
        } on FileSystemException {
          debugPrint('Language preference unavailable');
        }
      },
    ),
  );
}

class Home extends StatefulWidget {
  const Home({super.key, required this.onLanguage});
  final ValueChanged<String> onLanguage;
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final picker = ImagePicker();
  Collection collection = Collection.essentials;
  List<Project> projects = [];
  bool busy = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      start();
    });
  }

  Future<void> start() async {
    await refresh();
    if (!mounted || !Platform.isAndroid) return;
    try {
      final result = await picker.retrieveLostData();
      if (mounted && result.files?.isNotEmpty == true) {
        if (result.type == RetrieveType.video) {
          await video(recovered: result.files!.first);
        } else {
          await open(recovered: result.files!.first);
        }
      }
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr(
            'Không khôi phục được ảnh.',
            'Could not restore the photo.',
          ),
        );
      }
    }
  }

  Future<void> refresh() async {
    try {
      final list = await Project.recent();
      if (mounted) setState(() => projects = list);
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không đọc được bản nháp.', 'Unable to load drafts.'),
        );
      }
    }
  }

  Future<void> video({XFile? recovered}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final t = context.tr;
      if (recovered == null) {
        final choice = await showModalBottomSheet<int>(
          context: context,
          showDragHandle: true,
          backgroundColor: surface,
          builder: (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (i, item) in [
                  (
                    Icons.video_library_outlined,
                    t('Chọn video từ máy', 'Choose a video'),
                  ),
                  (Icons.videocam_outlined, t('Quay video', 'Record video')),
                  (
                    Icons.motion_photos_on_outlined,
                    t('Quay clip 3 giây', 'Record a 3-second clip'),
                  ),
                ].indexed)
                  ListTile(
                    leading: Icon(item.$1, color: lime),
                    title: Text(item.$2),
                    onTap: () => Navigator.pop(ctx, i),
                  ),
              ],
            ),
          ),
        );
        if (choice == null || !mounted) return;
        recovered = await picker.pickVideo(
          source: choice == 0 ? ImageSource.gallery : ImageSource.camera,
          maxDuration: choice == 2 ? const Duration(seconds: 3) : null,
        );
      }
      if (!mounted || recovered == null) return;
      final file = File(recovered.path);
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => VideoStudio(file)));
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không mở được video.', 'Could not open video.'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> capture() async {
    if (busy) return;
    final result = await Navigator.of(
      context,
    ).push<CaptureResult>(MaterialPageRoute(builder: (_) => const Capture()));
    if (!mounted || result == null) return;
    await open(
      recovered: result.file,
      live: result.style,
      source: ImageSource.camera,
      preset: result.look == Look.original ? null : result.look,
    );
  }

  Future<void> collage() async {
    if (busy) return;
    setState(() => busy = true);
    Project? result;
    try {
      final images = await picker.pickMultiImage(
        limit: 9,
        requestFullMetadata: false,
      );
      if (!mounted || images.isEmpty) return;
      if (images.length < 2 || images.length > 9) {
        context.notify(
          context.tr('Chọn từ 2 đến 9 ảnh.', 'Choose 2–9 photos.'),
        );
        return;
      }
      result = await Navigator.of(context).push<Project>(
        MaterialPageRoute(
          builder: (_) => Collage([for (final i in images) File(i.path)]),
        ),
      );
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không mở được ảnh.', 'Unable to load photos.'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (mounted && result != null) await open(draft: result);
  }

  Future<void> open({
    Project? draft,
    XFile? recovered,
    LiveStyle? live,
    ImageSource source = ImageSource.gallery,
    bool cutout = false,
    Tool? start,
    Brush brush = Brush.push,
    bool enhance = false,
    Look? preset,
    bool sample = false,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (sample && preset != null) {
        final data = await rootBundle.load(preset.asset);
        final dir = await (await getTemporaryDirectory()).createTemp('sample-');
        try {
          final input = await File('${dir.path}/sample.jpg').writeAsBytes(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
          draft = await Project.create(input.path);
        } finally {
          await dir.delete(recursive: true);
        }
      }
      if (draft == null) {
        final image =
            recovered ??
            await picker.pickImage(source: source, requestFullMetadata: false);
        if (image == null) return;
        draft = await Project.create(image.path);
      }
      if (!mounted) return;
      final project = draft;
      if (live != null && live.enabled) {
        try {
          final effect = await live.apply(project.source);
          project.save(effect);
          if (mounted &&
              live.tracking &&
              effect.strokes.length == live.paths.length &&
              effect.layers.isEmpty) {
            context.notify(
              context.tr('Không tìm thấy khuôn mặt.', 'No face detected.'),
            );
          }
        } catch (_) {
          if (mounted) {
            context.notify(
              context.tr(
                'Không áp dụng được hiệu ứng máy ảnh. Đã giữ bản gốc.',
                'Camera effects unavailable. Original photo retained.',
              ),
            );
          }
        }
      }
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Editor(
            project: project,
            cutout: cutout,
            start: start,
            brush: brush,
            enhance: enhance,
            preset: preset,
          ),
        ),
      );
      await refresh();
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr(
            'Không mở được ảnh. Kiểm tra quyền truy cập và dung lượng.',
            'Cannot open photo. Check permissions and storage.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> remove(Project project) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Xóa bản nháp?', 'Delete draft?')),
        content: Text(
          ctx.tr(
            'Ảnh trong thư viện vẫn được giữ lại.',
            'Photos in your library will be kept.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Hủy', 'Cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('Xóa', 'Delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await project.folder.delete(recursive: true);
        await refresh();
      } catch (_) {
        if (mounted) {
          context.notify(context.tr('Không xóa được.', 'Could not delete.'));
        }
      }
    }
  }

  Future<void> choosePreset(Look look) async {
    final sample = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: surface,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(look.title, style: heading),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: lime),
                title: Text(ctx.tr('Dùng với ảnh của tôi', 'Use my photo')),
                onTap: () => Navigator.pop(ctx, false),
              ),
              ListTile(
                leading: const Icon(Icons.landscape_outlined, color: lime),
                title: Text(ctx.tr('Thử trên ảnh mẫu', 'Try sample photo')),
                onTap: () => Navigator.pop(ctx, true),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && sample != null) await open(preset: look, sample: sample);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final looks = collection.looks;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Stack(
              children: [
                AbsorbPointer(
                  absorbing: busy,
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        sliver: SliverList.list(
                          children: [
                            Row(
                              children: [
                                const _Mark(),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: FittedBox(
                                    alignment: Alignment.centerLeft,
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      'Vnedit',
                                      style: TextStyle(
                                        fontSize: 30,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: -1.6,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: t('Dữ liệu trên máy', 'Local data'),
                                  icon: const Icon(Icons.folder_open_outlined),
                                  onPressed: () async {
                                    setState(() => busy = true);
                                    Project? draft;
                                    try {
                                      draft = await localData(
                                        context,
                                        projects,
                                      );
                                    } catch (_) {
                                      if (context.mounted) {
                                        context.notify(
                                          t(
                                            'Kiểm tra tệp nháp VNEdit ZIP và dung lượng máy.',
                                            'Check the VNEdit draft ZIP and available storage.',
                                          ),
                                        );
                                      }
                                    } finally {
                                      if (mounted) setState(() => busy = false);
                                    }
                                    if (mounted && draft != null) {
                                      await open(draft: draft);
                                    }
                                    if (mounted) await refresh();
                                  },
                                ),
                                Tooltip(
                                  message: t(
                                    'Chuyển sang tiếng Anh',
                                    'Switch to Vietnamese',
                                  ),
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(72, 48),
                                    ),
                                    onPressed: () =>
                                        widget.onLanguage(t('en', 'vi')),
                                    icon: const Icon(
                                      Icons.language_rounded,
                                      size: 19,
                                    ),
                                    label: Text(t('VI', 'EN')),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Material(
                              clipBehavior: Clip.antiAlias,
                              borderRadius: BorderRadius.circular(26),
                              child: Ink.image(
                                image: const AssetImage('assets/lake.jpg'),
                                fit: BoxFit.cover,
                                child: InkWell(
                                  onTap: () => open(),
                                  child: Container(
                                    constraints: BoxConstraints(
                                      minHeight:
                                          (MediaQuery.sizeOf(context).width *
                                                  .51)
                                              .clamp(162, 300),
                                    ),
                                    alignment: Alignment.bottomLeft,
                                    padding: const EdgeInsets.all(18),
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Color(0x8c070c0b),
                                        ],
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 6,
                                          child: FilledButton.icon(
                                            style: FilledButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 14,
                                                    horizontal: 6,
                                                  ),
                                            ),
                                            onPressed: () => open(),
                                            icon: const Icon(Icons.add_rounded),
                                            label: FittedBox(
                                              child: Text(
                                                t('Chỉnh ảnh', 'Edit photo'),
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          flex: 5,
                                          child: FilledButton.icon(
                                            style: FilledButton.styleFrom(
                                              backgroundColor: const Color(
                                                0xd9212225,
                                              ),
                                              foregroundColor: Colors.white,
                                              side: const BorderSide(
                                                color: Colors.white30,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 14,
                                                    horizontal: 6,
                                                  ),
                                            ),
                                            onPressed: video,
                                            icon: const Icon(
                                              Icons.movie_creation_outlined,
                                            ),
                                            label: const FittedBox(
                                              child: Text(
                                                'Video',
                                                style: TextStyle(fontSize: 17),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Material(
                              color: surface,
                              borderRadius: BorderRadius.circular(24),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        quick(
                                          Icons.face_retouching_natural,
                                          t('Khuôn mặt', 'Face'),
                                          () => open(start: Tool.face),
                                        ),
                                        quick(
                                          Icons.accessibility_new_rounded,
                                          t('Vóc dáng', 'Body'),
                                          () => open(start: Tool.body),
                                        ),
                                        quick(
                                          Icons.auto_fix_high_outlined,
                                          t('Studio AI', 'AI Studio'),
                                          () => open(start: Tool.lab),
                                        ),
                                        quick(
                                          Icons.auto_fix_high_rounded,
                                          t('Xóa vật thể', 'Remove'),
                                          () => open(
                                            start: Tool.brush,
                                            brush: Brush.heal,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      child: Divider(
                                        height: 9,
                                        color: Colors.white10,
                                      ),
                                    ),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        quick(
                                          Icons.camera_alt_outlined,
                                          t('Chụp ảnh', 'Camera'),
                                          capture,
                                        ),
                                        quick(
                                          Icons.auto_awesome_outlined,
                                          t('Tách nền AI', 'AI cutout'),
                                          () => open(cutout: true),
                                        ),
                                        quick(
                                          Icons.dashboard_outlined,
                                          t('Ghép ảnh', 'Collage'),
                                          collage,
                                        ),
                                        quick(
                                          Icons.tune_rounded,
                                          t('Tự chỉnh', 'Auto tone'),
                                          () => open(enhance: true),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            section(t('Bộ lọc', 'Filters')),
                            CollectionTabs(
                              selected: collection,
                              onChanged: (value) =>
                                  setState(() => collection = value),
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 164,
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            scrollDirection: Axis.horizontal,
                            key: ValueKey(collection),
                            itemCount: looks.length,
                            separatorBuilder: (_, index) =>
                                const SizedBox(width: 12),
                            itemBuilder: (_, i) {
                              final look = looks[i];
                              return SizedBox(
                                width: 120,
                                child: Material(
                                  color: surface,
                                  clipBehavior: Clip.antiAlias,
                                  borderRadius: BorderRadius.circular(18),
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      ColorFiltered(
                                        colorFilter: ColorFilter.matrix(
                                          Edit(look: look).matrix,
                                        ),
                                        child: Image.asset(
                                          look.asset,
                                          fit: BoxFit.cover,
                                          cacheWidth: 400,
                                          excludeFromSemantics: true,
                                        ),
                                      ),
                                      const DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [
                                              Colors.transparent,
                                              Color(0xe6000000),
                                            ],
                                            stops: [.46, 1],
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 12,
                                        left: 12,
                                        right: 10,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            look.title,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                      Material(
                                        type: MaterialType.transparency,
                                        child: Semantics(
                                          label: t(
                                            'Chọn bộ lọc ${look.title}',
                                            'Choose filter ${look.title}',
                                          ),
                                          button: true,
                                          child: InkWell(
                                            onTap: () => choosePreset(look),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: SliverToBoxAdapter(
                          child: section(t('Bản nháp', 'Drafts')),
                        ),
                      ),
                      if (projects.isEmpty)
                        SliverToBoxAdapter(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            decoration: BoxDecoration(
                              color: surface,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.collections_outlined,
                                  color: muted,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    t(
                                      'Ảnh đang chỉnh sẽ tự lưu trên máy.',
                                      'Your edits are saved on this device.',
                                    ),
                                    style: const TextStyle(
                                      color: muted,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: SliverGrid.builder(
                            itemCount: projects.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 210,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                ),
                            itemBuilder: (_, i) {
                              final p = projects[i];
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.file(
                                      p.thumb.existsSync() ? p.thumb : p.source,
                                      cacheWidth: 360,
                                      fit: BoxFit.cover,
                                      excludeFromSemantics: true,
                                      errorBuilder: (_, e, s) => const Icon(
                                        Icons.broken_image_outlined,
                                      ),
                                    ),
                                    Material(
                                      type: MaterialType.transparency,
                                      child: Semantics(
                                        label:
                                            "${t('Mở bản nháp', 'Open draft')} ${i + 1}",
                                        button: true,
                                        child: InkWell(
                                          onTap: () => open(draft: p),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 2,
                                      right: 2,
                                      child: IconButton(
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.black54,
                                          foregroundColor: Colors.white,
                                        ),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                        ),
                                        tooltip: t(
                                          'Xóa bản nháp',
                                          'Delete draft',
                                        ),
                                        onPressed: () => remove(p),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 36)),
                    ],
                  ),
                ),
                if (busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget section(String label) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 14),
    child: Semantics(header: true, child: Text(label, style: heading)),
  );
  Widget quick(IconData icon, String label, VoidCallback onTap) => Expanded(
    child: Material(
      color: surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
          child: Column(
            children: [
              Icon(icon, color: lime, size: 25),
              const SizedBox(height: 10),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Mark extends StatelessWidget {
  const _Mark();
  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 34,
    child: CustomPaint(painter: _Logo()),
  );
}

class _Logo extends CustomPainter {
  const _Logo();
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 330, size.height / 330);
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
  }

  @override
  bool shouldRepaint(_Logo old) => false;
}
