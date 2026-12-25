import "package:code_assets/code_assets.dart";
import 'package:native_toolchain_c/native_toolchain_c.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    final packageName = input.packageName;
    final cbuilder = CBuilder.library(
      name: packageName,
      assetName: '$packageName.dart',
      sources: ['src/$packageName.cpp'],
      language: Language.cpp,
      std: 'c++20',
      cppLinkStdLib: input.config.code.targetOS == OS.android
          ? "c++_static"
          : null,
    );
    await cbuilder.run(input: input, output: output);
  });
}
