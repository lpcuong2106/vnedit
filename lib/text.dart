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
const ink = Color(0xff121315);
const surface = Color(0xff212225);
const canvasBlack = Color(0xff090a0b);
const muted = Color(0xffbabdc3);
const heading = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w700,
  letterSpacing: -0.6,
);
