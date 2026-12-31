import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/scheduler.dart';
import 'package:iching_content/iching_content.dart';

import 'device.dart';

/// How fast the app is on this phone, for the owner to read in About. Only test
/// versions measure it, and it goes nowhere: see `isPreview`.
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
  List<String> words(Phrases phrases) => [
    if ((_started, _opened) case (final started?, final opened?))
      phrases(Phrase.measuredOpening, {'n': (opened - started) ~/ 1000}),
    if (_frames.isNotEmpty)
      phrases(Phrase.measuredCast, {
        'n': _frames.length,
        'late': _frames.where((took) => took > _budget).length,
        'worst': (_frames.reduce(math.max) / 1000).round(),
      }),
  ];
}

/// The measures of this phone.
final Measures measures = Measures();
