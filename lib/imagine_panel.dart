part of 'editor.dart';

extension _ImaginePanel on _EditorState {
  Widget labPanel() {
    final t = context.tr;
    final illustrated = edit.value('comic') != 0;
    return Column(
      children: [
        strip([
          action(
            Icons.dark_mode_outlined,
            t('Cứu ảnh tối', 'Low light'),
            () => apply(
              edit
                  .set('shadows', 54)
                  .set('noise', 28)
                  .set('exposure', 18)
                  .set('highlights', -18),
            ),
          ),
          action(
            Icons.high_quality_outlined,
            t('Phục hồi nét', 'Restore detail'),
            () => apply(
              edit.set('clarity', 34).set('noise', 20).set('sharp', 38),
            ),
          ),
          option(
            t('Truyện tranh', 'Comic'),
            illustrated,
            () => apply(
              edit.retouch('comic', illustrated ? 0 : 100, [
                const Stroke(Brush.cartoon, 1, 1, [
                  Offset(0, 0),
                  Offset(1, 0),
                  Offset(1, 1),
                  Offset(0, 1),
                ], filled: true),
              ]),
            ),
          ),
          action(Icons.badge_outlined, t('Ảnh thẻ 3×4', 'ID 3×4'), () async {
            await background(Backdrop.paper, automatic: true);
            if (mounted && edit.background == Backdrop.paper) {
              apply(edit.change(frame: Frame.classic));
            }
          }),
        ]),
        const Divider(height: 8, color: Colors.white12),
        hint(
          t(
            'Tạo ảnh trực tuyến · cần dịch vụ AI tương thích',
            'Online generation · requires a compatible AI service',
          ),
        ),
        strip([
          for (final item in Concept.values)
            option(
              t(item.vi, item.en),
              concept == item,
              () => update(() => concept = item),
            ),
        ]),
        if (concept == Concept.expand) ...[
          strip([
            for (final percent in [125, 150, 175, 200])
              option(
                '$percent%',
                expandX == percent && expandY == percent,
                () => update(() {
                  expandX = percent;
                  expandY = percent;
                }),
              ),
            option(
              t('Tự do', 'Custom'),
              freeExpand,
              () => update(() => freeExpand = !freeExpand),
            ),
          ]),
          if (freeExpand) ...[
            level(
              t('Ngang', 'Width'),
              expandX - 100,
              (n) => expandX = 100 + n,
              min: 0,
            ),
            level(
              t('Dọc', 'Height'),
              expandY - 100,
              (n) => expandY = 100 + n,
              min: 0,
            ),
          ],
        ],
        FilledButton.icon(
          icon: const Icon(Icons.auto_awesome_outlined),
          label: Text(t('Thiết lập & xem yêu cầu', 'Configure & review')),
          onPressed: generateCopy,
        ),
      ],
    );
  }

  Future<void> generateCopy() async {
    final t = context.tr;
    String address = const String.fromEnvironment(
      'VNEDIT_IMAGE_URL',
      defaultValue: 'https://api.openai.com/v1/images/edits',
    );
    String model = const String.fromEnvironment(
      'VNEDIT_IMAGE_MODEL',
      defaultValue: 'gpt-image-1',
    );
    String prompt = concept.prompt;
    String token = '';
    bool consent = false;
    final request = await showDialog<ImageRequest>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, rebuild) {
          final job = ImageRequest(
            endpoint: Uri.tryParse(address.trim()) ?? Uri(),
            token: token.trim(),
            model: model.trim(),
            prompt: prompt.trim(),
          );
          return AlertDialog(
            title: Text(t(concept.vi, concept.en)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: prompt,
                    decoration: InputDecoration(
                      labelText: t('Yêu cầu', 'Prompt'),
                    ),
                    maxLines: 4,
                    onChanged: (s) => rebuild(() => prompt = s),
                  ),
                  TextFormField(
                    initialValue: address,
                    decoration: InputDecoration(
                      labelText: t('Địa chỉ HTTPS', 'HTTPS endpoint'),
                    ),
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    onChanged: (s) => rebuild(() {
                      address = s;
                      consent = false;
                    }),
                  ),
                  TextFormField(
                    initialValue: model,
                    decoration: InputDecoration(
                      labelText: t('Mô hình', 'Model'),
                    ),
                    autocorrect: false,
                    onChanged: (s) => rebuild(() => model = s),
                  ),
                  TextField(
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: t(
                        'Khóa API dùng một lần',
                        'API key for this request',
                      ),
                    ),
                    onChanged: (s) => rebuild(() => token = s),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t(
                      'Dịch vụ có thể tính phí và lưu ảnh. VNEdit gửi bản xem trước đã chỉnh và yêu cầu, không lưu khóa. Kết quả mở thành bản nháp mới.',
                      'The provider may charge you and retain images. VNEdit sends the edited preview and prompt, discards the key and opens a separate draft.',
                    ),
                  ),
                  if (concept == Concept.family)
                    Text(
                      t(
                        'Chỉ là hình minh họa, không dự đoán di truyền.',
                        'An illustration only. No genetic prediction.',
                      ),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: consent,
                    onChanged: (n) => rebuild(() => consent = n ?? false),
                    title: Text(
                      t(
                        'Tôi đồng ý gửi tới ${job.endpoint.host}',
                        'I agree to send to ${job.endpoint.host}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(t('Hủy', 'Cancel')),
              ),
              FilledButton(
                onPressed:
                    consent &&
                        job.valid &&
                        (job.endpoint.host != 'api.openai.com' ||
                            job.token.isNotEmpty)
                    ? () => Navigator.pop(ctx, job)
                    : null,
                child: Text(t('Gửi ảnh', 'Send photo')),
              ),
            ],
          );
        },
      ),
    );
    if (request == null || !mounted) return;
    update(() => busy = true);
    final client = http.Client();
    try {
      var input = await renderPhoto(
        photo!,
        edit,
        mask,
        files: assets,
        limit: concept == Concept.expand ? 1024 : 1536,
      );
      if (concept == Concept.expand) {
        input = await expandCanvas(input, expandX, expandY);
      }
      if (!mounted) return;
      final result = await request.submit(client, input);
      if (!mounted) return;
      final dir = await (await getTemporaryDirectory()).createTemp(
        'generated-',
      );
      try {
        final file = await File('${dir.path}/result.png').writeAsBytes(result);
        final draft = await Project.create(file.path);
        if (mounted) {
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => Editor(project: draft)));
        }
      } finally {
        await dir.delete(recursive: true);
      }
    } catch (error) {
      if (mounted) {
        final code = error is ImageResponseError ? ' (${error.code})' : '';
        context.notify(
          t(
            'Không nhận được ảnh$code. Kiểm tra dịch vụ, khóa và hạn mức.',
            'No image returned$code. Check service, key and quota.',
          ),
        );
      }
    } finally {
      client.close();
      if (mounted) update(() => busy = false);
    }
  }
}
