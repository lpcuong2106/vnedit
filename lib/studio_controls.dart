part of 'editor.dart';

typedef _Option = (String, String, String);
const toneOptions = <_Option>[
  ('exposure', 'Phơi sáng', 'Exposure'),
  ('highlights', 'Vùng sáng', 'Highlights'),
  ('shadows', 'Vùng tối', 'Shadows'),
  ('tint', 'Sắc độ', 'Tint'),
  ('vibrance', 'Độ rực', 'Vibrance'),
  ('sharp', 'Độ nét', 'Sharpen'),
  ('clarity', 'Độ trong', 'Clarity'),
  ('noise', 'Giảm nhiễu', 'Denoise'),
  ('black', 'Điểm đen', 'Blacks'),
  ('mid', 'Trung độ', 'Midtones'),
  ('white', 'Điểm trắng', 'Whites'),
  ('hue', 'Tông màu', 'Hue'),
];
const effects = <_Option>[
  ('grain', 'Hạt phim', 'Grain'),
  ('vignette', 'Tối góc', 'Vignette'),
  ('fade', 'Phai màu', 'Fade'),
  ('blur', 'Làm mờ', 'Blur'),
];
const palette = [
  0xffde4762,
  0xffb03445,
  0xff9b5442,
  0xfff29783,
  0xffe79abb,
  0xfff5bc48,
  0xffd2fc70,
  0xff6cd9bc,
  0xff74a8ff,
  0xffaa86eb,
  0xffffffff,
  0xfffffbf2,
  0xff111112,
];
const _brushes = <Brush, (String, String, IconData)>{
  Brush.push: ('Đẩy nét', 'Push', Icons.pan_tool_alt_outlined),
  Brush.pinch: ('Bóp nhỏ', 'Pinch', Icons.compress_rounded),
  Brush.grow: ('Phóng to', 'Enlarge', Icons.expand_rounded),
  Brush.slim: ('Thu gọn', 'Slim', Icons.unfold_less_rounded),
  Brush.stretch: ('Kéo dài', 'Stretch', Icons.height_rounded),
  Brush.smooth: ('Mịn da', 'Smooth skin', Icons.face_retouching_natural),
  Brush.heal: ('Xóa vật thể', 'Remove object', Icons.auto_fix_high_rounded),
  Brush.clone: ('Chép vùng', 'Clone', Icons.copy_rounded),
  Brush.light: ('Làm sáng', 'Dodge', Icons.wb_sunny_outlined),
  Brush.shade: ('Tạo khối', 'Burn', Icons.brightness_3_outlined),
  Brush.whiten: ('Trắng răng', 'Whiten', Icons.auto_awesome_outlined),
  Brush.tint: ('Tô màu', 'Tint brush', Icons.colorize_outlined),
  Brush.detail: ('Tăng nét', 'Details', Icons.details_rounded),
  Brush.blur: ('Làm mờ', 'Blur brush', Icons.blur_on_rounded),
  Brush.mosaic: ('Khảm ô', 'Mosaic', Icons.grid_on_rounded),
  Brush.paint: ('Vẽ', 'Draw', Icons.draw_outlined),
  Brush.preserve: ('Giữ lại', 'Restore', Icons.add_circle_outline),
  Brush.remove: ('Xóa nền', 'Erase', Icons.remove_circle_outline),
};
const _beauty = [
  ('Tự nhiên', 'Natural'),
  ('Thon mặt', 'Slim face'),
  ('Mặt nhỏ', 'Small face'),
  ('Gọn cằm', 'Chin'),
  ('Mắt to', 'Eyes'),
  ('Gọn mũi', 'Nose'),
  ('Son môi', 'Lip tint'),
  ('Mịn da', 'Skin'),
  ('Sáng da', 'Brighten'),
  ('Quầng mắt', 'Eye bags'),
  ('Má hồng', 'Blush'),
  ('Tạo khối', 'Contour'),
  ('Trắng răng', 'Teeth'),
  ('Chân mày', 'Brows'),
  ('Kẻ mắt', 'Eyeliner'),
  ('Phấn mắt', 'Eye shadow'),
  ('Mắt sáng', 'Bright eyes'),
  ('Nụ cười', 'Smile'),
  ('Môi đầy', 'Lip volume'),
  ('Hạ trán', 'Forehead'),
];

extension _Controls on _EditorState {
  Widget settingSlider(_Option opt, {double min = -100, double max = 100}) =>
      slider(
        edit.value(opt.$1),
        (v) => edit.set(opt.$1, v),
        min: min,
        max: max,
        caption: context.tr(opt.$2, opt.$3),
      );
  Widget hint(String label) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 12,
        color: muted,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
  Widget action(IconData icon, String label, VoidCallback tap) => ActionChip(
    label: Text(label),
    avatar: Icon(icon, size: 18, color: lime),
    onPressed: tap,
  );
  Widget level(
    String name,
    int value,
    ValueChanged<int> change, {
    int min = 1,
    int max = 100,
  }) => Row(
    children: [
      const SizedBox(width: 16),
      Text(name, style: const TextStyle(fontSize: 12, color: muted)),
      Expanded(
        child: Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          label: '$name $value',
          onChanged: (v) => update(() => change(v.round())),
        ),
      ),
      SizedBox(
        width: 46,
        child: Text(
          '$value',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
  Widget swatches(int chosen, ValueChanged<int> select) => strip([
    for (final c in palette)
      Semantics(
        selected: c == chosen,
        child: IconButton(
          tooltip: '#${c.toRadixString(16).substring(2).toUpperCase()}',
          onPressed: () => select(c),
          icon: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color(c),
              border: Border.all(color: Colors.white30),
            ),
            child: chosen == c
                ? Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: Color(c).computeLuminance() > .35
                        ? ink
                        : Colors.white,
                  )
                : null,
          ),
        ),
      ),
  ]);

  Future<void> allTools() async {
    final next = await showModalBottomSheet<Tool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: surface,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
          child: Column(
            children: [
              Text(ctx.tr('Công cụ chỉnh ảnh', 'Photo tools'), style: heading),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final item in Tool.values)
                    SizedBox(
                      width: math.min(
                        122,
                        (MediaQuery.sizeOf(ctx).width - 42) / 3,
                      ),
                      child: Material(
                        color: item == tool ? lime : ink,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => Navigator.pop(ctx, item),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 15,
                              horizontal: 2,
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  item.icon,
                                  color: item == tool ? ink : lime,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item.label(ctx),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: item == tool ? ink : Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && next != null) selectTool(next);
  }

  Widget cropPanel() {
    final t = context.tr;
    final ratios = [
      t('Gốc', 'Original'),
      '1:1',
      '4:5',
      '16:9',
      '9:16',
      '3:4',
      '4:3',
      '2:3',
      '3:2',
    ];
    return Column(
      children: [
        strip([
          action(
            Icons.rotate_right,
            t('Xoay', 'Rotate'),
            () => apply(edit.change(turns: edit.turns + 1)),
          ),
          action(
            Icons.flip,
            t('Lật', 'Flip'),
            () => apply(edit.change(mirror: !edit.mirror)),
          ),
          option(
            t('Phóng', 'Scale'),
            cropKey == 'zoom',
            () => update(() => cropKey = 'zoom'),
          ),
          option(
            t('Căn thẳng', 'Straighten'),
            cropKey == 'angle',
            () => update(() => cropKey = 'angle'),
          ),
        ]),
        settingSlider(
          cropKey == 'zoom'
              ? ('zoom', 'Phóng và kéo để cắt', 'Zoom and drag to crop')
              : ('angle', 'Góc nghiêng', 'Straighten'),
          min: cropKey == 'zoom' ? 0 : -45,
          max: cropKey == 'zoom' ? 100 : 45,
        ),
        strip([
          for (final ratio in Frame.values)
            option(
              ratios[ratio.index],
              ratio == edit.frame,
              () => apply(edit.change(frame: ratio)),
            ),
        ]),
      ],
    );
  }

  Widget fxPanel() {
    final t = context.tr;
    return Column(
      children: [
        settingSlider(
          effects.firstWhere((e) => e.$1 == effect),
          min: effect == 'vignette' ? -100 : 0,
        ),
        strip([
          for (final v in effects)
            option(
              t(v.$2, v.$3),
              v.$1 == effect,
              () => update(() => effect = v.$1),
            ),
        ]),
      ],
    );
  }

  Widget hslPanel() {
    final t = context.tr;
    final names = [
      t('Đỏ', 'Red'),
      t('Cam', 'Orange'),
      t('Vàng', 'Yellow'),
      t('Lục', 'Green'),
      t('Ngọc', 'Aqua'),
      t('Lam', 'Blue'),
      t('Tím', 'Purple'),
      t('Hồng', 'Pink'),
    ];
    final keys = [
      t('Sắc màu', 'Hue'),
      t('Bão hòa', 'Saturation'),
      t('Độ sáng', 'Lightness'),
    ];
    const hues = [
      0xfff45550,
      0xffff983d,
      0xffffe45d,
      0xff7cdb6c,
      0xff54e4dc,
      0xff5b93ff,
      0xff9466ee,
      0xfff46abd,
    ];
    final key = 'hsl${band * 3 + channel}';
    return Column(
      children: [
        strip([
          for (int i = 0; i < 8; i++)
            option(
              names[i],
              band == i,
              () => update(() => band = i),
              avatar: CircleAvatar(backgroundColor: Color(hues[i])),
            ),
        ]),
        slider(
          edit.value(key),
          (v) => edit.set(key, v),
          caption: '${names[band]} · ${keys[channel]}',
        ),
        strip([
          for (int i = 0; i < 3; i++)
            option(keys[i], channel == i, () => update(() => channel = i)),
        ]),
      ],
    );
  }

  Widget brushOption(Brush b) {
    final item = _brushes[b]!;
    return option(
      context.tr(item.$1, item.$2),
      brush == b,
      () => update(() {
        brush = b;
        cloneSource = null;
        navigate = false;
        opacity = switch (b) {
          Brush.heal ||
          Brush.clone ||
          Brush.mosaic ||
          Brush.paint ||
          Brush.remove ||
          Brush.preserve => 100,
          Brush.tint => 35,
          _ => 70,
        };
        diameter = switch (b) {
          Brush.paint => 3,
          Brush.heal || Brush.tint || Brush.clone => 9,
          Brush.push ||
          Brush.grow ||
          Brush.stretch ||
          Brush.slim ||
          Brush.pinch => 27,
          _ => 16,
        };
      }),
      avatar: Icon(item.$3, size: 18, color: b == brush ? ink : lime),
    );
  }

  Widget brushPanel() {
    final t = context.tr;
    return Column(
      children: [
        if (brush == Brush.clone)
          TextButton.icon(
            icon: const Icon(Icons.my_location),
            onPressed: () => update(() => cloneSource = null),
            label: Text(
              cloneSource == null
                  ? t('Chạm vùng lấy mẫu', 'Tap a source area')
                  : t('Đổi vùng mẫu', 'Change source'),
            ),
          )
        else
          hint(
            navigate
                ? t('Phóng xong, chọn Chỉnh tiếp', 'Zoom, then tap Edit')
                : filling
                ? t(
                    'Khoanh quanh vùng cần sửa rồi thả tay',
                    'Trace a selection and release',
                  )
                : brush == Brush.push
                ? t(
                    'Kéo trên ảnh để đẩy đường nét',
                    'Drag on the photo to reshape',
                  )
                : brush == Brush.heal
                ? t(
                    'Tô kín vật cần xóa trong một nét',
                    'Cover the object in one stroke',
                  )
                : t('Chạm hoặc tô trên ảnh', 'Tap or brush over the photo'),
          ),
        strip([
          for (final b in <Brush>{
            widget.brush,
            Brush.push,
            Brush.smooth,
            Brush.heal,
            Brush.clone,
            ...Brush.values,
          })
            if (!b.matte) brushOption(b),
        ]),
        if (brush == Brush.paint || brush == Brush.tint)
          swatches(pigment, (c) => update(() => pigment = c)),
        if (!filling || brush == Brush.mosaic)
          level(
            t('Cỡ cọ', 'Size'),
            diameter,
            (n) => diameter = n,
            min: 1,
            max: 80,
          ),
        level(t('Độ mạnh', 'Strength'), opacity, (n) => opacity = n),
      ],
    );
  }

  Widget portraitPanel() {
    final t = context.tr;
    if (faces.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            hint(
              t(
                'Tìm khuôn mặt ngay trên thiết bị',
                'Locate faces on this device',
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: locate,
              icon: const Icon(Icons.face_outlined),
              label: Text(t('Nhận diện khuôn mặt', 'Detect faces')),
            ),
            TextButton(
              onPressed: () => selectTool(Tool.brush),
              child: Text(t('Chỉnh bằng cọ', 'Retouch manually')),
            ),
          ],
        ),
      );
    }
    return Column(
      children: [
        strip([
          for (int i = 0; i < faces.length; i++)
            option(
              '${t('Mặt', 'Face')} ${i + 1}',
              faceIndex == i,
              () => update(() => faceIndex = i),
            ),
          FilledButton.icon(
            onPressed: () => applyPortrait(beautyStrength),
            icon: const Icon(Icons.check_rounded),
            label: Text(t('Áp dụng', 'Apply')),
          ),
        ]),
        strip([
          for (final b in Beauty.values)
            option(
              t(_beauty[b.index].$1, _beauty[b.index].$2),
              beauty == b,
              () => update(() => beauty = b),
            ),
        ]),
        if (beauty == Beauty.lips ||
            beauty == Beauty.blush ||
            beauty == Beauty.eyeShadow)
          swatches(pigment, (c) => update(() => pigment = c)),
        Row(
          children: [
            const SizedBox(width: 16),
            Text(
              t(_beauty[beauty.index].$1, _beauty[beauty.index].$2),
              style: const TextStyle(fontSize: 12, color: muted),
            ),
            Expanded(
              child: Slider(
                value: beautyStrength.toDouble(),
                min: 0,
                max: 100,
                onChanged: (n) => update(() {
                  comparing = false;
                  beautyStrength = n.round();
                  pending = portraitEdit(beautyStrength);
                }),
                onChangeEnd: (n) => applyPortrait(n.round()),
              ),
            ),
            SizedBox(width: 46, child: Text('$beautyStrength')),
          ],
        ),
      ],
    );
  }

  Widget mattePanel() {
    final t = context.tr;
    final names = [
      t('Gốc', 'Original'),
      t('Trong suốt', 'Clear'),
      t('Trắng', 'Paper'),
      t('Trời', 'Sky'),
      t('Hồng', 'Rose'),
      t('Bạc hà', 'Mint'),
      t('Đen', 'Ink'),
      t('Mờ nền', 'Blur'),
      t('Ảnh nền', 'Photo'),
      t('Đỏ', 'Red'),
      t('Xanh', 'Blue'),
      t('Kem', 'Cream'),
    ];
    return Column(
      children: [
        strip([
          for (final bg in [
            Backdrop.original,
            Backdrop.transparent,
            Backdrop.blur,
            Backdrop.photo,
            ...Backdrop.values.where(
              (v) => v.index > 1 && v != Backdrop.blur && v != Backdrop.photo,
            ),
          ])
            option(
              names[bg.index],
              edit.background == bg,
              () async {
                if (bg == Backdrop.photo) {
                  await addImage(true);
                  return;
                }
                update(() => maskBrush = false);
                await background(bg);
              },
              avatar: bg == Backdrop.photo
                  ? const Icon(Icons.photo_outlined)
                  : bg == Backdrop.blur
                  ? const Icon(Icons.blur_on)
                  : bg.index < 2
                  ? null
                  : CircleAvatar(backgroundColor: bg.color),
            ),
        ]),
        if (!edit.needsMask)
          strip([
            action(
              Icons.auto_awesome_outlined,
              t('Tách người', 'Portrait'),
              () => background(Backdrop.transparent),
            ),
            action(
              Icons.brush_outlined,
              t('Tách thủ công', 'Manual cutout'),
              () {
                maskBrush = true;
                brush = Brush.remove;
                opacity = 100;
                diameter = 14;
                navigate = false;
                apply(
                  edit
                      .change(background: Backdrop.transparent)
                      .set('manualMask', 1),
                );
              },
            ),
          ])
        else
          strip([
            if (edit.manualMask && !maskBrush)
              action(
                Icons.auto_awesome_outlined,
                t('Tách người', 'Portrait'),
                () => background(edit.background, automatic: true),
              ),
            option(
              t('Sửa viền', 'Refine edges'),
              maskBrush,
              () => update(() {
                maskBrush = !maskBrush;
                brush = edit.manualMask ? Brush.remove : Brush.preserve;
                opacity = 100;
                diameter = 8;
                navigate = false;
              }),
            ),
            if (maskBrush) ...[
              brushOption(Brush.preserve),
              brushOption(Brush.remove),
            ],
          ]),
        if (maskBrush && edit.needsMask && filling)
          hint(
            t(
              'Khoanh vùng để giữ hoặc xóa nền',
              'Trace the area to erase or restore',
            ),
          )
        else if (maskBrush && edit.needsMask)
          level(t('Cỡ cọ', 'Size'), diameter, (n) => diameter = n, max: 60),
      ],
    );
  }

  Widget borderPanel() => Column(
    children: [
      settingSlider(('border', 'Độ dày viền', 'Border width'), min: 0),
      swatches(
        edit.border,
        (color) => apply(
          edit
              .change(border: color)
              .set(
                'border',
                edit.value('border') == 0 ? 20 : edit.value('border'),
              ),
        ),
      ),
    ],
  );
  Widget layerPanel() {
    final t = context.tr;
    final layer = activeLayer;
    final attrs = {
      'size': t('Cỡ', 'Size'),
      'turn': t('Góc', 'Angle'),
      'opacity': t('Độ đậm', 'Opacity'),
    };
    return Column(
      children: [
        strip([
          action(
            Icons.text_fields_rounded,
            t('Thêm chữ', 'Add text'),
            () => writeText(),
          ),
          action(
            Icons.sentiment_satisfied_alt,
            t('Nhãn dán', 'Sticker'),
            addSticker,
          ),
          action(
            Icons.add_photo_alternate_outlined,
            t('Thêm ảnh', 'Add photo'),
            () => addImage(false),
          ),
        ]),
        if (layer == null)
          hint(
            t(
              'Thêm một lớp rồi kéo trên ảnh để đặt vị trí',
              'Add a layer, then drag it into position',
            ),
          )
        else ...[
          strip([
            for (int i = edit.layers.length - 1; i >= 0; i--)
              option(
                '${t('Lớp', 'Layer')} ${i + 1}',
                i == selectedLayer,
                () => update(() => selectedLayer = i),
              ),
            if (layer.kind == ElementKind.text)
              action(
                Icons.edit_outlined,
                t('Sửa chữ', 'Edit text'),
                () => writeText(layer),
              ),
            if (selectedLayer < edit.layers.length - 1)
              action(Icons.flip_to_front, t('Lên trên', 'To front'), () {
                final items = [...edit.layers];
                items.add(items.removeAt(selectedLayer));
                selectedLayer = items.length - 1;
                apply(edit.change(layers: items));
              }),
            action(
              Icons.content_copy,
              t('Nhân đôi', 'Duplicate'),
              () => appendLayer(layer.change(center: const Offset(.55, .55))),
            ),
            action(
              Icons.delete_outline,
              t('Xóa lớp', 'Delete layer'),
              () => apply(
                edit.change(layers: [...edit.layers]..removeAt(selectedLayer)),
              ),
            ),
          ]),
          strip([
            for (final attr in attrs.keys)
              option(
                attrs[attr]!,
                layerKey == attr,
                () => update(() => layerKey = attr),
              ),
            if (layer.kind != ElementKind.photo)
              option(
                t('Viền', 'Outline'),
                layer.outline,
                () => apply(layerChange(layer.change(outline: !layer.outline))),
              )
            else
              for (final (mode, label) in [
                (BlendMode.srcOver, t('Thường', 'Normal')),
                (BlendMode.screen, t('Sáng', 'Screen')),
                (BlendMode.multiply, t('Nhân', 'Multiply')),
                (BlendMode.overlay, t('Phủ', 'Overlay')),
              ])
                option(
                  label,
                  mode == layer.blend,
                  () => apply(layerChange(layer.change(blend: mode))),
                ),
          ]),
          switch (layerKey) {
            'size' => slider(
              (layer.size * 100).round(),
              (n) => layerChange(layer.change(size: n / 100)),
              min: 4,
              max: 180,
              caption: attrs[layerKey],
            ),
            'turn' => slider(
              layer.turn.round(),
              (n) => layerChange(layer.change(turn: n.toDouble())),
              min: -180,
              max: 180,
              caption: attrs[layerKey],
            ),
            _ => slider(
              (layer.opacity * 100).round(),
              (n) => layerChange(layer.change(opacity: n / 100)),
              min: 0,
              caption: attrs[layerKey],
            ),
          },
          if (layer.kind != ElementKind.photo)
            swatches(
              layer.color,
              (c) => apply(layerChange(layer.change(color: c))),
            ),
        ],
      ],
    );
  }

  Widget recipePanel() {
    final t = context.tr;
    return Column(
      children: [
        hint(
          t(
            'Dùng lại màu và hiệu ứng trên ảnh khác',
            'Reuse colors and effects on another photo',
          ),
        ),
        strip([
          action(
            Icons.bookmark_add_outlined,
            t('Lưu màu', 'Save recipe'),
            saveRecipe,
          ),
          action(
            Icons.bookmarks_outlined,
            t('Màu đã lưu', 'My recipes'),
            chooseRecipe,
          ),
          action(
            Icons.collections_outlined,
            t('Xuất nhiều ảnh', 'Batch export'),
            () => export(batch: true),
          ),
        ]),
      ],
    );
  }
}
