part of 'editor.dart';

extension _StudioIO on _EditorState {
  Future<void> locate() async {
    update(() => busy = true);
    try {
      final found = await detectPortraits(project.source);
      if (!mounted) return;
      if (found.isEmpty) {
        context.notify(
          context.tr(
            'Không thấy mặt. Hãy dùng cọ để chỉnh tay.',
            'No face found. Try manual retouch.',
          ),
        );
      }
      update(() {
        faces = found;
        faceIndex = 0;
      });
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr(
            'Không thể nhận diện. Bạn vẫn có thể dùng cọ.',
            'Detection failed. Manual retouch is available.',
          ),
        );
      }
    } finally {
      if (mounted) update(() => busy = false);
    }
  }

  void appendLayer(PhotoLayer layer) {
    selectedLayer = edit.layers.length;
    layerKey = 'size';
    navigate = false;
    apply(edit.change(layers: [...edit.layers, layer]));
  }

  Future<String?> inputText(
    String title,
    String initial, {
    int lines = 1,
  }) async {
    String value = initial;
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextFormField(
          autofocus: true,
          initialValue: value,
          maxLength: lines * 40,
          maxLines: lines,
          onChanged: (s) => value = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.tr('Hủy', 'Cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (value.trim().isNotEmpty) Navigator.pop(ctx, value.trim());
            },
            child: Text(ctx.tr('Xong', 'Done')),
          ),
        ],
      ),
    );
  }

  Future<void> writeText([PhotoLayer? item]) async {
    final value = await inputText(
      context.tr('Nội dung', 'Text'),
      item?.content ?? '',
      lines: 3,
    );
    if (value == null || !mounted) return;
    if (item == null) {
      appendLayer(
        PhotoLayer(ElementKind.text, value, size: .18, outline: true),
      );
    } else {
      apply(layerChange(item.change(content: value)));
    }
  }

  Future<void> addSticker() async {
    final index = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: surface,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (int i = 0; i < stickers.length; i++)
                IconButton(
                  tooltip: '${ctx.tr('Nhãn', 'Sticker')} ${i + 1}',
                  onPressed: () => Navigator.pop(ctx, i),
                  icon: Icon(
                    stickers[i],
                    color: Color(palette[i % palette.length]),
                    size: 36,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || index == null) return;
    appendLayer(
      PhotoLayer(
        ElementKind.icon,
        '$index',
        color: palette[index % palette.length],
      ),
    );
  }

  Future<void> addImage(bool behind) async {
    update(() => busy = true);
    try {
      final input = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (input == null || !mounted) return;
      final id = await project.addAsset(input.path);
      final photo = await decodePhoto(project.asset(id), limit: 1280);
      if (!mounted) {
        photo.dispose();
        return;
      }
      assets[id] = photo;
      if (behind) {
        maskBrush = false;
        await background(Backdrop.photo, wallpaper: id);
      } else {
        appendLayer(PhotoLayer(ElementKind.photo, id, size: .55));
      }
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không thêm được ảnh.', 'Could not add image.'),
        );
      }
    } finally {
      if (mounted) update(() => busy = false);
    }
  }

  Future<File> get recipeFile async =>
      File('${(await getApplicationSupportDirectory()).path}/recipes.json');
  Future<Map<String, dynamic>> readRecipes() async {
    final file = await recipeFile;
    return (await file.exists())
        ? jsonDecode(await file.readAsString())
        : <String, dynamic>{};
  }

  Future<void> storeRecipes(Map<String, dynamic> recipes) async {
    final file = await recipeFile;
    final tmp = await File('${file.path}.tmp')
        .writeAsString(jsonEncode(recipes));
    await tmp.rename(file.path);
  }

  Future<void> saveRecipe() async {
    final name = await inputText(
      context.tr('Tên công thức', 'Recipe name'),
      '',
    );
    if (name == null || !mounted) return;
    try {
      final recipes = await readRecipes();
      if (!mounted) return;
      if (recipes.containsKey(name)) {
        context.notify(
          context.tr(
            'Tên này đã có, hãy dùng tên khác.',
            'Name taken. Use a different name.',
          ),
        );
        return;
      }
      recipes[name] = edit.colorsOnly.toJson();
      await storeRecipes(recipes);
      if (mounted) {
        context.notify(
          context.tr('Đã lưu công thức màu.', 'Color recipe saved.'),
        );
      }
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không lưu được công thức.', 'Could not save recipe.'),
        );
      }
    }
  }

  Future<void> chooseRecipe() async {
    try {
      final data = await readRecipes();
      if (!mounted) return;
      if (data.isEmpty) {
        context.notify(
          context.tr('Hãy lưu một công thức trước.', 'Save a recipe first.'),
        );
        return;
      }
      final selected = await showModalBottomSheet<(String, bool)>(
        context: context,
        backgroundColor: surface,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final name in data.keys)
                ListTile(
                  leading: const Icon(Icons.palette_outlined, color: lime),
                  title: Text(name),
                  onTap: () => Navigator.pop(ctx, (name, false)),
                  trailing: IconButton(
                    tooltip: ctx.tr('Xóa', 'Delete'),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => Navigator.pop(ctx, (name, true)),
                  ),
                ),
            ],
          ),
        ),
      );
      if (selected == null || !mounted) return;
      if (selected.$2) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(ctx.tr('Xóa công thức này?', 'Delete this recipe?')),
            content: Text(selected.$1),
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
        if (confirmed == true) {
          data.remove(selected.$1);
          await storeRecipes(data);
        }
        return;
      }
      final recipe = Edit.fromJson(data[selected.$1]).colorsOnly;
      final keep = {...edit.settings}
        ..removeWhere((k, v) => adjustments.contains(k) || k.startsWith('hsl'));
      apply(
        edit.change(
          look: recipe.look,
          tone: recipe.tone,
          strength: recipe.strength,
          settings: {...keep, ...recipe.settings},
        ),
      );
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr('Không mở được công thức.', 'Could not read recipes.'),
        );
      }
    }
  }

  Future<void> export({bool batch = false}) async {
    final t = context.tr;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    bool jpeg = false;
    int quality = 92, limit = 4096;
    final share = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: surface,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, change) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  batch
                      ? t('Xuất nhiều ảnh', 'Batch export')
                      : t('Xuất ảnh', 'Export photo'),
                  style: heading,
                ),
                const SizedBox(height: 8),
                Text(
                  batch
                      ? t(
                          'Chỉ áp dụng màu và hiệu ứng cho các ảnh bạn chọn.',
                          'Only colors and effects are copied to the selected photos.',
                        )
                      : t(
                          'Lưu bản sao, giữ nguyên ảnh gốc.',
                          'Save a copy and keep the original.',
                        ),
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  children: [
                    option('PNG', !jpeg, () => change(() => jpeg = false)),
                    option('JPEG', jpeg, () => change(() => jpeg = true)),
                  ],
                ),
                if (jpeg) ...[
                  Row(
                    children: [
                      Text('${t('Chất lượng', 'Quality')} $quality%'),
                      Expanded(
                        child: Slider(
                          min: 50,
                          max: 100,
                          value: quality.toDouble(),
                          onChanged: (n) => change(() => quality = n.round()),
                        ),
                      ),
                    ],
                  ),
                  if (!batch)
                    Text(
                      t(
                        'Vùng trong suốt sẽ thành màu trắng.',
                        'Transparent areas become white.',
                      ),
                    ),
                ],
                const SizedBox(height: 12),
                Text(t('Cạnh dài tối đa (px)', 'Maximum long edge (px)')),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final n in [1080, 2048, 4096])
                      option('$n', limit == n, () => change(() => limit = n)),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(ctx, false),
                    icon: Icon(
                      batch
                          ? Icons.collections_outlined
                          : Icons.download_rounded,
                    ),
                    label: Text(
                      batch
                          ? t('Chọn ảnh để lưu', 'Choose photos to save')
                          : t('Lưu vào thư viện', 'Save to library'),
                    ),
                  ),
                ),
                if (!batch)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => Navigator.pop(ctx, true),
                      icon: const Icon(Icons.ios_share_rounded),
                      label: Text(t('Chia sẻ', 'Share')),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (!mounted || share == null) return;
    update(() => busy = true);
    final current = batch ? edit.colorsOnly : edit;
    int count = 0;
    try {
      final inputs = batch
          ? [
              for (final p in await ImagePicker().pickMultiImage(
                requestFullMetadata: false,
              ))
                File(p.path),
            ]
          : [project.source];
      if (inputs.isEmpty || !mounted) return;
      final dir = await (await getTemporaryDirectory()).createTemp('export-');
      final files = <String, ui.Image>{};
      try {
        for (final key in current.images.toSet()) {
          // Bound the combined cost of many layers on mobile.
          final cap = (5200 / math.sqrt(current.images.toSet().length)).floor();
          files[key] = await decodePhoto(
            project.asset(key),
            limit: math.min(limit, cap),
          );
        }
        final m = (!batch && current.needsPortrait) ? mask?.clone() : null;
        try {
          for (final input in inputs) {
            if (!mounted) return;
            final extension = jpeg ? 'jpg' : 'png';
            final file = File(
              '${dir.path}/Vnedit-${DateTime.now().microsecondsSinceEpoch}.$extension',
            );
            final full = await decodePhoto(input, limit: 4096);
            try {
              final data = await renderPhoto(
                full,
                current,
                m,
                files: files,
                jpegQuality: jpeg ? quality : null,
                limit: limit,
              );
              await file.writeAsBytes(data);
            } finally {
              full.dispose();
            }
            if (!mounted) return;
            if (share) {
              await SharePlus.instance.share(
                ShareParams(
                  files: [XFile(file.path)],
                  sharePositionOrigin: origin,
                ),
              );
            } else {
              await Gal.putImage(file.path);
              count++;
              await file.delete();
            }
          }
        } finally {
          m?.dispose();
        }
      } finally {
        for (final image in files.values) {
          image.dispose();
        }
        await dir.delete(recursive: true);
      }
      if (!share && mounted) {
        context.notify(
          t('Đã lưu $count ảnh vào thư viện.', 'Saved $count to your library.'),
        );
      }
    } catch (e) {
      if (mounted) {
        final denied =
            e is GalException && e.type == GalExceptionType.permissionDenied;
        context.notify(
          denied
              ? t(
                  'Cho phép thêm ảnh trong Cài đặt.',
                  'Allow photo access in Settings.',
                )
              : t(
                  'Không thể xuất tiếp. Đã lưu $count ảnh.',
                  'Export stopped. Saved $count photos.',
                ),
        );
      }
    } finally {
      if (mounted) update(() => busy = false);
    }
  }
}
