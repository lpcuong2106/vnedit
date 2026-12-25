import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'editor.dart';
import 'projects.dart';
import 'text.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: lime,
        brightness: Brightness.dark,
        primary: lime,
        onPrimary: ink,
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
        await open(recovered: result.files!.first);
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

  Future<void> open({
    Project? draft,
    XFile? recovered,
    ImageSource source = ImageSource.gallery,
    bool cutout = false,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (draft == null) {
        final image =
            recovered ??
            await picker.pickImage(source: source, requestFullMetadata: false);
        if (image == null) return;
        draft = await Project.create(image.path);
      }
      if (!mounted) return;
      final project = draft;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => Editor(project: project, cutout: cutout),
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

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    return Scaffold(
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
            children: [
              Row(
                children: [
                  const Icon(Icons.filter_vintage, size: 31, color: lime),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Vnedit',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.6,
                        ),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => widget.onLanguage(t('en', 'vi')),
                    icon: const Icon(Icons.translate, size: 18),
                    label: Text(t('VI', 'EN')),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Material(
                color: lime,
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(28),
                child: InkWell(
                  onTap: () => open(),
                  child: CustomPaint(
                    painter: _Vista(),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Chỉnh ảnh', 'Edit photo'),
                            style: const TextStyle(
                              color: ink,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.5,
                            ),
                          ),
                          const SizedBox(height: 84),
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              color: ink,
                              shape: BoxShape.circle,
                            ),
                            child: const Padding(
                              padding: EdgeInsets.all(14),
                              child: Icon(Icons.add, size: 28, color: lime),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  quick(
                    Icons.camera_alt_outlined,
                    t('Chụp ảnh', 'Camera'),
                    () => open(source: ImageSource.camera),
                  ),
                  const SizedBox(width: 12),
                  quick(
                    Icons.auto_awesome_outlined,
                    t('Tách nền AI', 'AI cutout'),
                    () => open(cutout: true),
                  ),
                ],
              ),
              const SizedBox(height: 34),
              Text(
                t('Bản nháp', 'Drafts'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -.6,
                ),
              ),
              const SizedBox(height: 16),
              if (busy)
                const LinearProgressIndicator()
              else if (projects.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 32,
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.photo_library_outlined,
                        color: Colors.white38,
                        size: 36,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        t(
                          'Ảnh đang chỉnh sẽ tự lưu trên máy.',
                          'Your edits are saved on this device.',
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white60),
                      ),
                    ],
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: projects.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 200,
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
                          GestureDetector(
                            onTap: () => open(draft: p),
                            child: Image.file(
                              p.thumb.existsSync() ? p.thumb : p.source,
                              cacheWidth: 360,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, s) =>
                                  const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                          Positioned(
                            top: 3,
                            right: 3,
                            child: IconButton.filledTonal(
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black54,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.delete_outline, size: 19),
                              tooltip: t('Xóa bản nháp', 'Delete draft'),
                              onPressed: () => remove(p),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget quick(IconData icon, String label, VoidCallback onTap) => Expanded(
    child: FilledButton.tonal(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xff282e2c),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      child: Column(
        children: [
          Icon(icon, color: lime, size: 26),
          const SizedBox(height: 9),
          Text(label, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

// A layered landscape drawn at the card's actual size, with no remote assets.
class _Vista extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawCircle(
      Offset(w * .78, h * .36),
      h * .205,
      Paint()..color = const Color(0xfffffaef),
    );
    canvas.scale(w, h);
    canvas.drawPath(
      Path()
        ..moveTo(0, .78)
        ..cubicTo(.38, .79, .62, .22, 1, .53)
        ..lineTo(1, 1)
        ..lineTo(0, 1)
        ..close(),
      Paint()..color = const Color(0xff9dce62),
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, .58)
        ..cubicTo(.38, .47, .65, 1.1, 1, .67)
        ..lineTo(1, 1)
        ..lineTo(0, 1)
        ..close(),
      Paint()..color = const Color(0xff498465),
    );
    canvas.drawPath(
      Path()
        ..moveTo(.1, 1)
        ..cubicTo(.52, .99, .72, .48, 1, .55)
        ..lineTo(1, 1)
        ..close(),
      Paint()..color = const Color(0xff255347),
    );
  }

  @override
  bool shouldRepaint(_Vista old) => false;
}
