import 'dart:io';
import 'dart:math';

import 'package:iching_core/iching_core.dart';
import 'package:test/test.dart';

/// The Dart code that ships: the app and every package, without comments.
Map<String, String> _productionCode() {
  final folders = [
    Directory('../../app/lib'),
    for (final package in Directory('..').listSync().whereType<Directory>())
      Directory('${package.path}/lib'),
  ];
  return {
    for (final folder in folders.where((folder) => folder.existsSync()))
      for (final file in folder.listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart'))
          file.path: file.readAsStringSync().replaceAll(RegExp('//.*'), ''),
  };
}

// CI also runs this file compiled ahead of time, as the release build is.
void main() {
  test('the casting the app uses draws from the secure source', () {
    final source = VirtualCasting().source;
    expect(source.runtimeType, Random.secure().runtimeType);
    expect(source.runtimeType, isNot(Random(1).runtimeType));
    expect(source.runtimeType, isNot(Random().runtimeType));
  });

  test('no other source of chance exists in the code that ships', () {
    final code = _productionCode();
    final casting = code.keys.singleWhere(
      (path) => path.endsWith('casting.dart'),
    );
    expect(code.keys, contains(endsWith('app/lib/main.dart')));

    final uses = RegExp(r'\bRandom\b[.(]\w*').allMatches(code[casting]!);
    expect([for (final use in uses) use.group(0)], ['Random.secure']);
    code.remove(casting);

    // If a drawing ever needs chance, for the grain of the ink for example,
    // allow that one file here, so that the exception is seen in review.
    for (final MapEntry(key: path, value: text) in code.entries) {
      expect(text, isNot(matches(RegExp(r'\bRandom\b'))), reason: path);
      expect(text, isNot(contains('withSource')), reason: path);
    }
  });
}
