import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import 'app_name.dart';
import 'prevailing.dart';
import 'widgets/passage.dart';
import 'widgets/rendering_text.dart';

/// [reading] as text for another app, in the words of [texts].
///
/// Words of another edition carry its name. It has the [question] only when one
/// is given. There is no way to give it the topics or the notes: they are never
/// shared.
String readingAsText(Reading reading, Library texts, {String? question}) {
  final phrases = texts.phrases;
  final cast = reading.cast;
  String labelled(Phrase label, String value) => '${phrases(label)}: $value';
  return [
    ?question,
    '${nameOf(cast, texts)} (${cast.chinese}, ${cast.pinyin})',
    for (final passage in reading.prevailing)
      ...switch (prevailingText(passage, reading, texts)) {
        (
          :final title,
          :final chinese,
          :final rendering,
          :final essence,
          place: _,
        ) =>
          [
            '$title\n${rendering == null ? chinese : unmarked(rendering)}',
            ?essence,
          ],
      },
    ?texts.edition?.name,
    if (reading.isStable)
      phrases(Phrase.stable)
    else
      [
        labelled(Phrase.changingLines, phrases.list(reading.changingLines)),
        labelled(
          Phrase.transformedHexagram,
          nameOf(reading.transformed, texts),
        ),
      ].join('\n'),
    appName,
  ].join('\n\n');
}
