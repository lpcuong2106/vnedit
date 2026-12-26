import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vnedit/privacy.dart';
import 'package:vnedit/transfer.dart';

void main() {
  for (final code in ['vi', 'en']) {
    testWidgets('Local data opens the offline privacy notice in $code', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(code),
          supportedLocales: const [Locale('vi'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => localData(context, []),
                child: const Text('Menu'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(code == 'vi' ? 'Quyền riêng tư' : 'Privacy policy'),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPage), findsOneWidget);
      for (final term in ['ML Kit', 'OpenAI', 'lpcuong2106@gmail.com']) {
        expect(find.textContaining(term), findsOneWidget);
      }
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Menu'), findsOneWidget);
      expect(find.byType(PrivacyPage), findsNothing);
    });
  }
}
