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
  ('fx.sun', 'Nắng chiều', 'Golden hour'),
  ('fx.leak', 'Lọt sáng', 'Light leak'),
  ('fx.stars', 'Lấp lánh', 'Sparkles'),
  ('fx.bokeh', 'Bokeh', 'Bokeh'),
  ('fx.rainbow', 'Cầu vồng', 'Rainbow'),
  ('fx.flash', 'Đèn flash', 'Flash'),
  ('fx.sculpt', 'Ánh sáng bên', 'Side light'),
  ('fx.dark', 'Màu vùng tối', 'Shadow tint'),
  ('fx.bright', 'Màu vùng sáng', 'Highlight tint'),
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
  Brush.matteSkin: ('Giảm dầu', 'Mattify', Icons.tonality_rounded),
  Brush.dye: ('Nhuộm tóc', 'Hair dye', Icons.colorize_outlined),
  Brush.cartoon: ('Truyện tranh', 'Comic', Icons.auto_fix_high_outlined),
  Brush.paint: ('Vẽ', 'Draw', Icons.draw_outlined),
  Brush.preserve: ('Giữ lại', 'Restore', Icons.add_circle_outline),
  Brush.remove: ('Xóa nền', 'Erase', Icons.remove_circle_outline),
};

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
  Widget swatches(
    int chosen,
    ValueChanged<int> select, {
    List<int> extra = const [],
  }) => strip([
    for (final c in {...extra, ...palette})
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
      t('Tự do', 'Free'),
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
          action(
            Icons.auto_fix_high_rounded,
            t('Tự cân', 'Auto level'),
            autoLevel,
          ),
          action(
            Icons.architecture_rounded,
            t('Tự sửa phối cảnh', 'Auto perspective'),
            () => autoLevel(perspective: true),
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
          for (final (key, vi, en) in [
            ('perspectiveX', 'Phối cảnh ngang', 'Horizontal'),
            ('perspectiveY', 'Phối cảnh dọc', 'Vertical'),
          ])
            option(
              t(vi, en),
              cropKey == key,
              () => update(() => cropKey = key),
            ),
        ]),
        if (cropKey == 'aspect')
          slider(
            edit.settings['aspect'] ?? 100,
            (n) => edit.change(frame: Frame.free).set('aspect', n),
            min: 30,
            max: 300,
            caption: t('Tỷ lệ ngang / dọc (%)', 'Width / height (%)'),
          )
        else if (cropKey.startsWith('perspective'))
          slider(
            edit.value(cropKey),
            (n) => edit.set(cropKey, n),
            caption: t('Phối cảnh', 'Perspective'),
          )
        else
          settingSlider(
            cropKey == 'zoom'
                ? ('zoom', 'Phóng và kéo để cắt', 'Zoom and drag to crop')
                : ('angle', 'Góc nghiêng', 'Straighten'),
            min: cropKey == 'zoom' ? 0 : -45,
            max: cropKey == 'zoom' ? 100 : 45,
          ),
        strip([
          for (final ratio in Frame.values)
            option(ratios[ratio.index], ratio == edit.frame, () {
              cropKey = ratio == Frame.free ? 'aspect' : 'zoom';
              apply(edit.change(frame: ratio));
            }),
        ]),
      ],
    );
  }

  Widget fxPanel() {
    final t = context.tr;
    return Column(
      children: [
        if (effect == 'fx.dark' || effect == 'fx.bright')
          swatches(
            edit.settings['$effect.color'] ??
                (effect == 'fx.dark' ? 0xff4362b8 : 0xffef9674),
            (c) => apply(
              edit
                  .set('$effect.color', c)
                  .set(effect, edit.settings[effect] ?? 45),
            ),
          ),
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
            if (!b.matte && _brushes.containsKey(b)) brushOption(b),
        ]),
        if (brush == Brush.paint || brush == Brush.tint || brush == Brush.dye)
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

  Future<void> findBody() async {
    update(() => busy = true);
    try {
      final found = await detectBody(project.source);
      if (!mounted) return;
      if (found == null) throw StateError('No pose');
      update(() => body = found);
    } catch (_) {
      if (mounted) {
        context.notify(
          context.tr(
            'Cần thấy rõ vai và hông. Bạn có thể dùng cọ đẩy nét.',
            'Show shoulders and hips or switch to the reshape brush.',
          ),
        );
      }
    } finally {
      if (mounted) update(() => busy = false);
    }
  }

  Widget bodyPanel() {
    final t = context.tr;
    final detected = body;
    final power = edit.value(figure.key);
    final locked = edit.background == Backdrop.locked;
    Edit adjust(int n) => history.current.retouch(
      figure.key,
      n,
      detected!.shape(figure, n / 100),
    );
    return Column(
      children: [
        strip([
          for (final item in Figure.values)
            option(
              t(item.vi, item.en),
              item == figure,
              () => update(() => figure = item),
            ),
        ]),
        if (detected == null) ...[
          hint(
            t(
              'Dùng ảnh thấy rõ vai và hông của một người',
              'Use a photo with visible shoulders and hips',
            ),
          ),
          FilledButton.icon(
            onPressed: findBody,
            icon: const Icon(Icons.accessibility_new_rounded),
            label: Text(t('Nhận diện vóc dáng', 'Detect pose')),
          ),
        ] else if (detected.supports(figure))
          slider(power, adjust, caption: t(figure.vi, figure.en))
        else
          hint(
            t(
              'Không thấy rõ khớp cần chỉnh. Hãy dùng cọ.',
              'The required joints are hidden. Use the brush.',
            ),
          ),
        strip([
          option(
            t('Khóa nền', 'Lock background'),
            locked,
            () => background(
              locked ? Backdrop.original : Backdrop.locked,
              automatic: true,
            ),
            avatar: Icon(
              locked ? Icons.lock_outline : Icons.lock_open_rounded,
              color: locked ? ink : lime,
              size: 18,
            ),
          ),
          action(
            Icons.pan_tool_alt_outlined,
            t('Đẩy đường viền', 'Reshape'),
            () {
              brush = Brush.push;
              selectTool(Tool.brush);
            },
          ),
          if (power != 0)
            action(
              Icons.restart_alt_rounded,
              t('Đặt lại', 'Reset'),
              () => apply(adjust(0)),
            ),
        ]),
      ],
    );
  }

  Future<void> pickBeauty() async {
    final zone = beauty.zone;
    final next = await showModalBottomSheet<Beauty>(
      context: context,
      backgroundColor: surface,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) {
        final t = ctx.tr;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${t(zone.vi, zone.en)} · ${zone.tools.length}',
                  style: heading,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final b in zone.tools)
                      option(
                        t(b.vi, b.en),
                        b == beauty,
                        () => Navigator.pop(ctx, b),
                        avatar: edit.value(b.key(faceIndex, faceSide)) != 0
                            ? Icon(
                                Icons.check_circle,
                                size: 17,
                                color: beauty == b ? ink : lime,
                              )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (mounted && next != null) update(() => beauty = next);
  }

  Widget portraitPanel() {
    final t = context.tr;
    final zone = beauty.zone;
    final power = edit.value(faceKey);
    return Column(
      children: [
        strip([
          for (final z in Zone.values)
            Semantics(
              selected: zone == z,
              child: TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: zone == z ? lime : muted,
                ),
                onPressed: () => update(() {
                  beauty = z.tools.first;
                  faceSide = FaceSide.both;
                }),
                child: AnimatedContainer(
                  duration: Duration(
                    milliseconds: MediaQuery.disableAnimationsOf(context)
                        ? 0
                        : 180,
                  ),
                  padding: const EdgeInsets.only(bottom: 5, top: 5),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 2,
                        color: zone == z ? lime : Colors.transparent,
                      ),
                    ),
                  ),
                  child: Text(
                    t(z.vi, z.en),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
        ]),
        Row(
          children: [
            Expanded(
              child: KeyedSubtree(
                key: ValueKey(zone),
                child: strip([
                  for (final b in zone.tools)
                    option(
                      t(b.vi, b.en),
                      beauty == b,
                      () => update(() => beauty = b),
                      avatar: edit.value(b.key(faceIndex, faceSide)) != 0
                          ? Icon(
                              Icons.check_circle,
                              size: 17,
                              color: b == beauty ? ink : lime,
                            )
                          : null,
                    ),
                ]),
              ),
            ),
            IconButton(
              tooltip: t('Tất cả tùy chọn', 'All options'),
              onPressed: pickBeauty,
              icon: const Icon(Icons.expand_more_rounded, color: lime),
            ),
          ],
        ),
        if (faces.isEmpty) ...[
          hint(
            t(
              'Nhận diện trên thiết bị để chỉnh từng người',
              'Detect faces on this device to edit each person',
            ),
          ),
          FilledButton.icon(
            onPressed: locate,
            icon: const Icon(Icons.face_outlined),
            label: Text(t('Nhận diện khuôn mặt', 'Detect faces')),
          ),
          TextButton(
            onPressed: () => selectTool(Tool.brush),
            child: Text(t('Chỉnh bằng cọ', 'Retouch manually')),
          ),
        ] else ...[
          strip([
            if (faces.length > 1)
              for (int i = 0; i < faces.length; i++)
                option(
                  '${t('Mặt', 'Face')} ${i + 1}',
                  faceIndex == i,
                  () => update(() => faceIndex = i),
                ),
            if (zone.paired)
              for (final s in FaceSide.values)
                option(
                  [
                    t('Hai bên', 'Both'),
                    t('Trái ảnh', 'Image left'),
                    t('Phải ảnh', 'Image right'),
                  ][s.index],
                  faceSide == s,
                  () => update(() => faceSide = s),
                ),
            if (zone.paired)
              IconButton(
                tooltip: power == 0
                    ? t('Thử 55%', 'Try 55%')
                    : t('Đặt lại', 'Reset'),
                onPressed: () => apply(portraitEdit(power == 0 ? 55 : 0)),
                icon: Icon(
                  power == 0 ? Icons.auto_fix_high : Icons.restart_alt_rounded,
                  color: lime,
                ),
              )
            else if (power != 0)
              action(
                Icons.restart_alt_rounded,
                t('Đặt lại', 'Reset'),
                () => apply(portraitEdit(0)),
              )
            else
              action(
                Icons.auto_fix_high,
                t('Thử 55%', 'Try 55%'),
                () => apply(portraitEdit(55)),
              ),
            if (zone == Zone.skin || zone == Zone.hair || zone == Zone.makeup)
              action(
                Icons.brush_outlined,
                t('Cọ chi tiết', 'Detail brush'),
                () {
                  brush = zone == Zone.skin
                      ? Brush.heal
                      : zone == Zone.hair
                      ? Brush.dye
                      : Brush.tint;
                  pigment = faceColor;
                  diameter = 6;
                  selectTool(Tool.brush);
                },
              ),
          ]),
          if (beauty.colored)
            swatches(
              faceColor,
              (c) => apply(portraitEdit(power == 0 ? 55 : power, tint: c)),
              extra: [
                beauty.pigment,
                0xff38241b,
                0xff774a3b,
                0xffdba782,
                0xfff2c9af,
                0xffb04158,
                0xffab6754,
                0xff53768c,
              ],
            ),
          slider(
            power,
            (v) => portraitEdit(v),
            min: beauty.signed ? -100 : 0,
            caption: t(beauty.vi, beauty.en),
          ),
        ],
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
      t('Khóa nền', 'Lock background'),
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
        if (edit.background == Backdrop.blur)
          slider(
            edit.settings['bgBlur'] ?? 38,
            (v) => edit.set('bgBlur', v),
            min: 1,
            caption: t('Độ mờ nền', 'Blur strength'),
          ),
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
          if (layer.kind == ElementKind.text)
            strip([
              for (final font in Lettering.values)
                option(
                  [
                    t('Đậm', 'Bold'),
                    t('Thường', 'Regular'),
                    t('Nghiêng', 'Italic'),
                    'Serif',
                    'Mono',
                  ][font.index],
                  layer.font == font,
                  () => apply(layerChange(layer.change(font: font))),
                ),
              option(
                t('Đổ bóng', 'Shadow'),
                layer.shadow,
                () => apply(layerChange(layer.change(shadow: !layer.shadow))),
              ),
              option(
                t('Nền chữ', 'Text backdrop'),
                layer.background != 0,
                () => apply(
                  layerChange(
                    layer.change(
                      background: layer.background == 0 ? 0xff111112 : 0,
                    ),
                  ),
                ),
              ),
            ]),
          if (layer.kind == ElementKind.text && layer.background != 0)
            swatches(
              layer.background,
              (c) => apply(layerChange(layer.change(background: c))),
            ),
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
            Icons.auto_awesome_outlined,
            t('Gợi ý theo ảnh', 'Suggest'),
            suggestColors,
          ),
          for (final template in [
            const Edit(
              look: Look.milky,
              strength: 70,
              settings: {'fx.stars': 32, 'fade': 5},
            ),
            const Edit(
              look: Look.vandyke,
              strength: 84,
              settings: {'fx.leak': 34, 'grain': 23},
            ),
            const Edit(
              look: Look.amber,
              strength: 45,
              settings: {'fx.sun': 62, 'vignette': 12},
            ),
          ])
            action(
              Icons.palette_outlined,
              template.look.title,
              () => useColors(template),
            ),
        ]),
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
        strip([
          action(
            Icons.ios_share_rounded,
            t('Gửi màu', 'Share recipe'),
            transfer,
          ),
          action(
            Icons.file_open_outlined,
            t('Nhận màu', 'Import recipe'),
            () => transfer(receive: true),
          ),
          action(
            Icons.group_outlined,
            t('Gửi nháp ZIP', 'Share ZIP draft'),
            () => transfer(draft: true),
          ),
        ]),
      ],
    );
  }
}
