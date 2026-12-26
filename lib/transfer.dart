import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_selector/file_selector.dart' show openFile, XTypeGroup;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus, XFile;

import 'composition.dart';
import 'edit.dart';
import 'privacy.dart';
import 'projects.dart';
import 'render.dart';
import 'text.dart';

Future<File> get recipeStore async =>
    File('${(await getApplicationSupportDirectory()).path}/recipes.json');

/// Store media without recompression. An edit archive contains only assets
/// still in use, never discarded layers, API secrets or absolute paths.
Future<void> writeArchive(
  File out,
  List<Project> projects, {
  File? recipes,
  bool backup = false,
}) async {
  final encoder = ZipFileEncoder()
    ..create(out.path, level: ZipFileEncoder.store);
  try {
    for (final (i, p) in projects.indexed) {
      final edit = await p.read();
      final root = backup ? 'draft-${i + 1}/' : '';
      await encoder.addFile(p.source, '${root}original');
      await encoder.addFile(p.recipe, '${root}edit.json');
      for (final id in edit.images.toSet()) {
        await encoder.addFile(p.asset(id), '$root$id');
      }
    }
    if (recipes != null && await recipes.exists()) {
      await encoder.addFile(recipes, 'recipes.json');
    }
  } finally {
    await encoder.close();
  }
}

void validateEdit(Edit edit) {
  void check(bool ok) {
    if (!ok) throw const FormatException('Invalid edit');
  }

  check(
    edit.layers.length <= 100 &&
        edit.strokes.length <= 3000 &&
        edit.images.toSet().length <= 32,
  );
  check(
    edit.strength >= 0 &&
        edit.strength <= 100 &&
        edit.turns >= 0 &&
        edit.turns <= 3,
  );
  for (final n in [
    edit.tone.light,
    edit.tone.contrast,
    edit.tone.saturation,
    edit.tone.warmth,
  ]) {
    check(n.abs() <= 100);
  }
  for (final item in edit.settings.entries) {
    final k = item.key, n = item.value;
    if (k.endsWith('.color')) {
      check(n >= 0 && n <= 0xffffffff);
      continue;
    }
    if (k == 'aspect') {
      check(n >= 30 && n <= 300);
      continue;
    }
    if (k == 'angle') {
      check(n.abs() <= 45);
      continue;
    }
    if (k == 'bgBlur') {
      check(n >= 1 && n <= 100);
      continue;
    }
    if (k.startsWith('fx.') ||
        ['zoom', 'noise', 'grain', 'fade', 'blur', 'border'].contains(k)) {
      check(n >= 0);
    }
    check(n.abs() <= 100);
  }
  for (final layer in edit.layers) {
    check(
      layer.content.length <= 512 &&
          layer.opacity >= 0 &&
          layer.opacity <= 1 &&
          layer.turn.abs() <= 180 &&
          layer.size >= .04 &&
          layer.size <= 1.8,
    );
    if (layer.kind == ElementKind.icon) {
      final i = int.parse(layer.content);
      check(i >= 0 && i < stickers.length);
    }
  }
  for (final s in edit.strokes) {
    check(
      s.radius > 0 &&
          s.radius <= 4 &&
          s.opacity >= 0 &&
          s.opacity <= 1 &&
          s.delta.distance <= 4,
    );
    check(
      s.path.isNotEmpty &&
          s.path.length <= 50000 &&
          s.path.every((p) => p.dx.abs() <= 4 && p.dy.abs() <= 4),
    );
    if (s.filled) check(!s.brush.warp && s.path.length >= 3);
  }
}

Future<Project> readArchive(File file) async {
  const limit = 128 * 1024 * 1024;
  if (await file.length() > limit) throw const FormatException();
  final input = InputFileStream(file.path);
  final dir = await (await getTemporaryDirectory()).createTemp('import-');
  try {
    final archive = ZipDecoder().decodeStream(input);
    if (archive.length > 34) throw const FormatException();
    final files = <String, File>{};
    int total = 0;
    for (final entry in archive) {
      final name = entry.name;
      total += entry.size;
      if (total > limit ||
          entry.size < 1 ||
          entry.compression != CompressionType.none ||
          !entry.isFile ||
          entry.isSymbolicLink ||
          files.containsKey(name) ||
          !RegExp(r'^(original|edit\.json|asset-\d+)$').hasMatch(name)) {
        throw const FormatException();
      }
      final target = File('${dir.path}/$name');
      final stream = OutputFileStream(target.path);
      try {
        entry.writeContent(stream);
      } finally {
        await stream.close();
      }
      if (await target.length() != entry.size) throw const FormatException();
      files[name] = target;
    }
    final p = Project(dir);
    if (await p.recipe.length() > 8 * 1024 * 1024) {
      throw const FormatException();
    }
    final edit = await p.read();
    validateEdit(edit);
    for (final source in [
      p.source,
      for (final id in edit.images.toSet()) p.asset(id),
    ]) {
      (await decodePhoto(source, limit: 64)).dispose();
    }
    final copy = await Project.create(p.source.path);
    try {
      for (final id in edit.images.toSet()) {
        await p.asset(id).copy(copy.asset(id).path);
      }
      copy.save(edit);
      return copy;
    } catch (_) {
      await copy.folder.delete(recursive: true);
      rethrow;
    }
  } finally {
    await input.close();
    await dir.delete(recursive: true);
  }
}

Future<void> shareLocal(
  BuildContext context, {
  Project? draft,
  Edit? colors,
  List<Project>? backup,
}) async {
  final t = context.tr;
  final box = context.findRenderObject()! as RenderBox;
  final origin = box.localToGlobal(Offset.zero) & box.size;
  if (colors == null) {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Chia sẻ cả ảnh gốc?', 'Include original photos?')),
        content: Text(
          t(
            'Tệp ZIP chứa ảnh gốc có thể kèm vị trí, lớp ảnh và thông số chỉnh. Chỉ gửi cho người bạn tin tưởng.',
            'This ZIP includes originals that may contain location metadata, layers and edits. Share only with trusted recipients.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Hủy', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Tạo bản sao', 'Create copy')),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
  }
  final dir = await (await getTemporaryDirectory()).createTemp('share-');
  try {
    final file = File(
      '${dir.path}/VNEdit-${colors != null
          ? 'recipe.json'
          : draft != null
          ? 'draft.zip'
          : 'backup.zip'}',
    );
    if (colors != null) {
      await file.writeAsString(
        jsonEncode({'vnedit': 1, 'colors': colors.colorsOnly.toJson()}),
      );
    } else {
      await writeArchive(
        file,
        draft != null ? [draft] : backup!,
        backup: backup != null,
        recipes: backup == null ? null : await recipeStore,
      );
    }
    if (context.mounted) {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], sharePositionOrigin: origin),
      );
    }
  } finally {
    await dir.delete(recursive: true);
  }
}

Future<Edit?> pickColors() async {
  final selected = await openFile(
    acceptedTypeGroups: [
      const XTypeGroup(
        label: 'VNEdit JSON',
        extensions: ['json'],
        uniformTypeIdentifiers: ['public.json'],
      ),
    ],
  );
  if (selected == null) return null;
  if (await selected.length() > 32768) throw const FormatException();
  final data = jsonDecode(await selected.readAsString());
  if (data['vnedit'] != 1) throw const FormatException();
  final colors = Edit.fromJson(data['colors']).colorsOnly;
  validateEdit(colors);
  return colors;
}

Future<Project?> localData(BuildContext context, List<Project> drafts) async {
  final t = context.tr;
  final choice = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    backgroundColor: surface,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(t('Dữ liệu trên máy', 'Local data'), style: heading),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              t(
                'Nháp và công thức được lưu trên máy. Studio AI chỉ gửi ảnh khi bạn chọn gửi.',
                'Drafts and recipes stay on this device. AI Studio sends photos only when you choose to send them.',
              ),
              style: const TextStyle(color: muted),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.folder_open_outlined, color: lime),
            title: Text(
              t('Mở bản nháp ZIP được chia sẻ', 'Open a shared ZIP draft'),
            ),
            onTap: () => Navigator.pop(ctx, 0),
          ),
          ListTile(
            leading: const Icon(Icons.ios_share_rounded),
            title: Text(t('Xuất bản sao dữ liệu', 'Export my data')),
            onTap: () => Navigator.pop(ctx, 1),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(t('Quyền riêng tư', 'Privacy policy')),
            onTap: () => Navigator.pop(ctx, 3),
          ),
          ListTile(
            leading: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.redAccent,
            ),
            title: Text(
              t(
                'Xóa tất cả nháp và công thức',
                'Delete all drafts and recipes',
              ),
            ),
            onTap: () => Navigator.pop(ctx, 2),
          ),
        ],
      ),
    ),
  );
  if (!context.mounted || choice == null) return null;
  if (choice == 3) {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const PrivacyPage()));
    return null;
  }
  if (choice == 0) {
    final file = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(
          label: 'VNEdit ZIP',
          extensions: ['zip'],
          uniformTypeIdentifiers: ['public.zip-archive'],
        ),
      ],
    );
    if (file == null) return null;
    return readArchive(File(file.path));
  }
  if (choice == 1) {
    await shareLocal(context, backup: drafts);
  } else {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          t(
            'Xóa vĩnh viễn ${drafts.length} nháp và mọi công thức?',
            'Permanently delete ${drafts.length} drafts and all recipes?',
          ),
        ),
        content: Text(
          t(
            'Ảnh và video trong thư viện vẫn được giữ. Thao tác này không thể hoàn tác.',
            'Gallery files are safe. This cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('Hủy', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t('Xóa vĩnh viễn', 'Delete forever')),
          ),
        ],
      ),
    );
    if (confirm == true) {
      for (final draft in drafts) {
        await draft.folder.delete(recursive: true);
      }
      final file = await recipeStore;
      if (await file.exists()) await file.delete();
    }
  }
  return null;
}
