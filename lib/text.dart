import 'package:material_ui/material_ui.dart';

extension Translate on BuildContext {
  String tr(String vi, String en) =>
      Localizations.localeOf(this).languageCode == 'vi' ? vi : en;
  void notify(String text) {
    ScaffoldMessenger.of(this)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );
  }
}

const lime = Color(0xffd2fc70);
const ink = Color(0xff171b1a);
