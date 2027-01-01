import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/scheduler.dart';

import 'device.dart';

/// Whether this is a version for the owner to test, never for a store:
/// `flutter build apk --release --dart-define=PREVIEW=true`. It shows the
/// languages that are not released yet, and says how fast it is.
///
/// Everything that only test versions have is in this file or asks this
/// constant first, so the compiler leaves it out of the others.
/// `tools/check_store_version.py` looks for [draftNotice] in what is built.
const bool isPreview = bool.fromEnvironment('PREVIEW');

/// What About says of a language under review. Like all the words here, only in
/// the owner's language: nobody has to translate them.
const String draftNotice =
    'Versão de teste. Os textos são rascunhos por rever.';

/// How fast the app is on this phone, for the owner to read in About. It goes
/// nowhere.
final class Measures {
  int? _started, _opened, _begun, _ended;
  final List<int> _frames = [];

  /// The longest that a frame may take at 60 a second, in microseconds.
  static const int _budget = 16667;

  /// Measures from now on.
  Future<void> watch(Device device) async {
    SchedulerBinding.instance.addTimingsCallback((timings) {
      for (final frame in timings) {
        drawn(
          at: frame.timestampInMicroseconds(FramePhase.rasterFinishWallTime),
          // Two threads share the work, and each has a whole frame for its part.
          took: math.max(
            frame.buildDuration.inMicroseconds,
            frame.rasterDuration.inMicroseconds,
          ),
        );
      }
    });
    _started = (await device.startedAt())?.microsecondsSinceEpoch;
  }

  /// The page of the coins opened. Only the last cast counts.
  void castBegins() {
    _begun = DateTime.now().microsecondsSinceEpoch;
    _ended = null;
    _frames.clear();
  }

  /// The page of the coins closed.
  void castEnds() => _ended = DateTime.now().microsecondsSinceEpoch;

  /// A frame was on the screen [at] this moment and [took] so long. Frames are
  /// told late, some at a time.
  void drawn({required int at, required int took}) {
    _opened ??= at;
    final begun = _begun, ended = _ended;
    if (begun == null || at < begun || ended != null && at > ended) return;
    _frames.add(took);
  }

  /// What was measured until now, in words.
  List<String> get words => [
    if ((_started, _opened) case (final started?, final opened?))
      'Neste telemóvel, a aplicação abriu em ${(opened - started) ~/ 1000} ms.',
    if (_frames.isNotEmpty)
      'O último lançamento teve ${_frames.length} imagens. Passaram de 17 ms: '
          '${_frames.where((took) => took > _budget).length}. A mais lenta: '
          '${(_frames.reduce(math.max) / 1000).round()} ms.',
  ];
}

/// The measures of this phone.
final Measures measures = Measures();
