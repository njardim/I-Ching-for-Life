import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:iching_journal/iching_journal.dart' show Day;

import 'device.dart';

/// Which paper to use.
enum PaperChoice {
  /// As the system says.
  system,

  /// Day paper.
  day,

  /// Night paper.
  night,
}

/// What the user chose.
class Settings extends ChangeNotifier {
  Settings._(this._device, Map<String, Object?> saved) {
    _use(saved);
  }

  void _use(Map<String, Object?> saved) {
    T read<T>(String key, T otherwise) => switch (saved[key]) {
      final T value => value,
      _ => otherwise,
    };
    _language = read<String?>('language', null);
    _paper =
        PaperChoice.values.asNameMap()[saved['paper']] ?? PaperChoice.system;
    _sound = read('sound', true);
    _touch = read('touch', true);
    _faster = read('faster', false);
    _shake = read('shake', true);
    _sourceNotes = read('sourceNotes', true);
    _realCoins = read('realCoins', false);
    _welcomed = read('welcomed', false);
    _lock = read('lock', false);
    _lastBackup = _dayIn(read('lastBackup', ''));
    _backupExplained = read('backupExplained', false);
  }

  static Day? _dayIn(String text) {
    try {
      return Day.parse(text);
    } on FormatException {
      return null;
    }
  }

  /// Reads what was saved on [device]. Anything damaged falls back to its first
  /// value.
  static Future<Settings> load(Device device) async =>
      Settings._(device, await device.loadSettings());

  final Device _device;

  late String? _language;
  late PaperChoice _paper;
  late bool _sound, _touch, _faster, _shake, _sourceNotes;
  late bool _realCoins, _welcomed, _lock, _backupExplained;
  late Day? _lastBackup;

  /// The code of the language chosen, or null to follow the system.
  String? get language => _language;
  set language(String? value) => _save('language', _language = value);

  /// Which paper to use.
  PaperChoice get paper => _paper;
  set paper(PaperChoice value) => _save('paper', (_paper = value).name);

  /// Whether the coins and the brush are heard.
  bool get sound => _sound;
  set sound(bool value) => _save('sound', _sound = value);

  /// Whether the coins are felt.
  bool get touch => _touch;
  set touch(bool value) => _save('touch', _touch = value);

  /// Whether the throws are shorter.
  bool get faster => _faster;
  set faster(bool value) => _save('faster', _faster = value);

  /// Whether shaking the phone throws the coins.
  bool get shake => _shake;
  set shake(bool value) => _save('shake', _shake = value);

  /// Whether to show the notes where the old Chinese copies differ.
  bool get sourceNotes => _sourceNotes;
  set sourceNotes(bool value) => _save('sourceNotes', _sourceNotes = value);

  /// Whether the last consultation used the user's own coins.
  bool get realCoins => _realCoins;
  set realCoins(bool value) => _save('realCoins', _realCoins = value);

  /// Whether the first screens were already seen.
  bool get welcomed => _welcomed;
  set welcomed(bool value) => _save('welcomed', _welcomed = value);

  /// Whether only the owner of the phone opens the app. Change it through
  /// `AppLock`, which asks first. Kotlin and Swift read it too.
  bool get lock => _lock;
  set lock(bool value) => _save('lock', _lock = value);

  /// When the user last kept a backup of the journal, or null if never.
  Day? get lastBackup => _lastBackup;
  set lastBackup(Day? value) =>
      _save('lastBackup', (_lastBackup = value)?.toString());

  /// Whether the user was told what losing the phone without a backup means.
  bool get backupExplained => _backupExplained;
  set backupExplained(bool value) =>
      _save('backupExplained', _backupExplained = value);

  /// Forgets everything, as if the app had just been installed.
  Future<void> forget() async {
    await _device.forgetEverything();
    _use(const {});
    notifyListeners();
  }

  void _save(String key, Object? value) {
    unawaited(_device.saveSetting(key, value));
    notifyListeners();
  }
}
