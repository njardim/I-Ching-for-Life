/// The only place in Dart that holds the name of the app.
///
/// The Android manifest and the iOS Info.plist need their own copy; a test
/// (`test/app_name_test.dart`) fails when they differ from this one.
const String appName = 'I Ching for Life';
