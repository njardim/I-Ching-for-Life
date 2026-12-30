import 'package:flutter/services.dart';

/// The two sounds of the app.
enum Sound {
  /// Three coins landing.
  coins,

  /// A brush on paper.
  brush,
}

/// What the app asks of the phone. It never goes beyond it.
abstract interface class Device {
  /// The settings saved before.
  Future<Map<String, Object?>> loadSettings();

  /// Saves one setting: a [bool] or a [String], or null to forget it.
  Future<void> saveSetting(String key, Object? value);

  /// A folder that only the app can read and that no automatic backup copies.
  Future<String> journalFolder();

  /// Opens the page of the system that gives [text] to another app.
  Future<void> shareText(String text);

  /// The same with a picture, the bytes of a PNG file. Nothing of it stays on
  /// the phone afterwards.
  Future<void> shareImage(Uint8List png);

  /// Plays a sound, unless the phone is silenced.
  void play(Sound sound);

  /// An event each time the phone is shaken, while somebody listens.
  Stream<void> get shakes;
}

/// The real phone, through our own small bridge in Kotlin and Swift, so that no
/// plugin is needed.
final class PhoneDevice implements Device {
  static const _calls = MethodChannel('com.cristallumnis.iching/device');
  static const _shakes = EventChannel('com.cristallumnis.iching/shakes');

  @override
  Future<Map<String, Object?>> loadSettings() async =>
      await _calls.invokeMapMethod<String, Object?>('loadSettings') ?? const {};

  @override
  Future<void> saveSetting(String key, Object? value) =>
      _calls.invokeMethod('saveSetting', {'key': key, 'value': value});

  @override
  Future<String> journalFolder() async =>
      (await _calls.invokeMethod<String>('journalFolder'))!;

  @override
  Future<void> shareText(String text) => _calls.invokeMethod('shareText', text);

  @override
  Future<void> shareImage(Uint8List png) =>
      _calls.invokeMethod('shareImage', png);

  @override
  void play(Sound sound) => _calls
      .invokeMethod<void>('play', 'sounds/${sound.name}.wav')
      // A sound that fails must never stop a reading.
      .catchError((_) {}, test: (error) => error is PlatformException);

  @override
  Stream<void> get shakes => _shakes.receiveBroadcastStream();
}
