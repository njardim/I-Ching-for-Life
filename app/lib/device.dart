import 'package:flutter/services.dart';
import 'package:iching_journal/iching_journal.dart' show BackupHeader;

/// The two sounds of the app.
enum Sound {
  /// Three coins landing.
  coins,

  /// A brush on paper.
  brush,
}

/// What the phone says when asked whether its owner is there.
enum Owner {
  /// A finger, a face or the code proved it.
  here,

  /// Nobody proved it.
  notHere,

  /// The phone has no code to ask for.
  noCode,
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

  /// Asks for a finger, a face or the code of the phone, on a page of the
  /// system that says [reason].
  Future<Owner> askForOwner(String reason);

  /// Takes away what iOS puts over the app when it goes out of sight with the
  /// lock on. Call it when what is under it may be seen.
  Future<void> uncover();

  /// This many bytes from the secure source of the phone.
  Future<Uint8List> randomBytes(int length);

  /// Encrypts [content] as [header] and [passphrase] say.
  Future<Uint8List> seal(
    BackupHeader header,
    String passphrase,
    Uint8List content,
  );

  /// What [seal] was given, or null if [passphrase] is another or if anything
  /// was changed since.
  Future<Uint8List?> unseal(
    BackupHeader header,
    String passphrase,
    Uint8List sealed,
  );

  /// Opens the page of the system where the user chooses a place for [file],
  /// with [name] as a first name. False if they gave up.
  Future<bool> keepFile(String name, Uint8List file);

  /// Opens the page of the system where the user chooses a file, and reads it.
  /// Null if they gave up. A file of more than [most] bytes fails with the code
  /// `large`.
  Future<Uint8List?> pickFile(int most);

  /// Deletes the pictures given to share, which stay a little while for the
  /// other app to read.
  Future<void> forgetShared();

  /// When the phone began to open the app. Null where it does not say: only
  /// Android does.
  Future<DateTime?> startedAt();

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
  Future<Owner> askForOwner(String reason) async => Owner.values.byName(
    (await _calls.invokeMethod<String>('askForOwner', reason))!,
  );

  @override
  Future<void> uncover() => _calls.invokeMethod('uncover');

  @override
  Future<Uint8List> randomBytes(int length) async =>
      (await _calls.invokeMethod<Uint8List>('randomBytes', length))!;

  @override
  Future<Uint8List> seal(
    BackupHeader header,
    String passphrase,
    Uint8List content,
  ) async => (await _cipher('seal', header, passphrase, content))!;

  @override
  Future<Uint8List?> unseal(
    BackupHeader header,
    String passphrase,
    Uint8List sealed,
  ) => _cipher('unseal', header, passphrase, sealed);

  static Future<Uint8List?> _cipher(
    String work,
    BackupHeader header,
    String passphrase,
    Uint8List content,
  ) => _calls.invokeMethod(work, {
    'passphrase': passphrase,
    'salt': header.salt,
    'iterations': header.iterations,
    'nonce': header.nonce,
    'header': header.bytes,
    'content': content,
  });

  @override
  Future<bool> keepFile(String name, Uint8List file) async => (await _calls
      .invokeMethod<bool>('keepFile', {'name': name, 'file': file}))!;

  @override
  Future<Uint8List?> pickFile(int most) =>
      _calls.invokeMethod('pickFile', most);

  @override
  Future<void> forgetShared() => _calls.invokeMethod('forgetShared');

  @override
  Future<DateTime?> startedAt() async {
    try {
      return DateTime.fromMillisecondsSinceEpoch(
        (await _calls.invokeMethod<int>('startedAt'))!,
      );
    } on MissingPluginException {
      return null;
    }
  }

  @override
  void play(Sound sound) => _calls
      .invokeMethod<void>('play', 'sounds/${sound.name}.wav')
      // A sound that fails must never stop a reading.
      .catchError((_) {}, test: (error) => error is PlatformException);

  @override
  Stream<void> get shakes => _shakes.receiveBroadcastStream();
}
