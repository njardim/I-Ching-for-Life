import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:iching/app_name.dart';

const String _applicationId = 'com.cristallumnis.iching';

String _read(String path) => File(path).readAsStringSync();

void main() {
  test('Android and iOS show the name kept in app_name.dart', () {
    expect(
      _read('android/app/src/main/AndroidManifest.xml'),
      contains('android:label="$appName"'),
    );
    expect(
      _read('ios/Runner/Info.plist'),
      matches(
        RegExp('<key>CFBundleDisplayName</key>\\s*<string>$appName</string>'),
      ),
    );
  });

  test('both systems use the application ID the owner confirmed', () {
    expect(
      _read('android/app/build.gradle.kts'),
      contains('applicationId = "$_applicationId"'),
    );
    final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
        .allMatches(_read('ios/Runner.xcodeproj/project.pbxproj'))
        .map((match) => match.group(1))
        .toSet();
    expect(ids, {_applicationId, '$_applicationId.RunnerTests'});
  });
}
