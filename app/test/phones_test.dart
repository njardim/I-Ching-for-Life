import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:iching/device.dart';
import 'package:iching/screens/pages.dart';
import 'package:iching/theme.dart';

/// What Kotlin, Swift and the build files repeat from the Dart code. Nothing
/// else would notice when one side changes.
void main() {
  String read(String path) => File(path).readAsStringSync();

  test('both phones offer the languages that are on', () {
    final languages = [
      for (final language in (jsonDecode(
        read('../content/languages.json'),
      ) as List).cast<Map<String, Object?>>())
        if (language['on']! as bool) language['code'],
    ];
    expect([
      for (final match in RegExp(
        'android:name="([^"]+)"',
      ).allMatches(read('android/app/src/main/res/xml/locales_config.xml')))
        match[1],
    ], languages);
    final plist = read('ios/Runner/Info.plist');
    final list = plist.substring(plist.indexOf('CFBundleLocalizations'));
    expect([
      for (final match in RegExp(
        '<string>([^<]+)</string>',
      ).allMatches(list.substring(0, list.indexOf('</array>'))))
        match[1],
    ], languages);
  });

  test('iOS explains itself in every language', () {
    final keys = RegExp(r'<key>(NS\w+UsageDescription)</key>')
        .allMatches(read('ios/Runner/Info.plist'))
        .map((match) => match[1]!);
    expect(keys, isNotEmpty);
    for (final language
        in jsonDecode(read('../content/languages.json')) as List) {
      final code = (language as Map<String, Object?>)['code'];
      final words = read('ios/Runner/$code.lproj/InfoPlist.strings');
      for (final key in keys) {
        expect(words, contains('"$key" = "'));
      }
      expect(
        read('ios/Runner.xcodeproj/project.pbxproj'),
        contains('$code.lproj/InfoPlist.strings'),
      );
    }
  });

  test('the app opens on its own paper', () {
    String hex(Color color) =>
        color.toARGB32().toRadixString(16).substring(2).toUpperCase();
    const res = 'android/app/src/main/res';
    expect(
      read('$res/values/colors.xml'),
      contains('<color name="paper">#${hex(Ink.day.paper)}<'),
    );
    expect(
      read('$res/values-night/colors.xml'),
      contains('<color name="paper">#${hex(Ink.night.paper)}<'),
    );
  });

  test('both bridges know every call and every sound', () {
    String all(String folder, String kind) => [
      for (final file in Directory(folder).listSync())
        if (file.path.endsWith(kind)) read(file.path),
    ].join();
    final kotlin = all(
      'android/app/src/main/kotlin/com/cristallumnis/iching',
      '.kt',
    );
    final swift = all('ios/Runner', '.swift');
    for (final word in [
      'com.cristallumnis.iching/device',
      'com.cristallumnis.iching/shakes',
      '"loadSettings"',
      '"saveSetting"',
      '"journalFolder"',
      '"shareText"',
      '"shareImage"',
      '"askForOwner"',
      '"uncover"',
      '"lock"',
      for (final owner in Owner.values) '"${owner.name}"',
      '"randomBytes"',
      '"seal"',
      '"unseal"',
      for (final part in const [
        'passphrase',
        'salt',
        'iterations',
        'nonce',
        'header',
        'content',
      ])
        '"$part"',
      '"keepFile"',
      '"name"',
      '"file"',
      '"pickFile"',
      '"large"',
      '"forgetShared"',
      '"play"',
      '"key"',
      '"value"',
    ]) {
      expect(kotlin, contains(word));
      expect(swift, contains(word));
    }
    for (final sound in const ['sounds/coins.wav', 'sounds/brush.wav']) {
      expect(File(sound).existsSync(), isTrue);
      expect(kotlin, contains(sound));
    }
  });

  test('About shows the version of the app', () {
    expect(read('pubspec.yaml'), contains('\nversion: $appVersion+'));
  });
}
