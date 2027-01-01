import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../app_name.dart';
import '../language.dart';
import '../paint/baked.dart';
import '../paint/paper.dart';
import '../prevailing.dart';
import '../theme.dart';
import 'controls.dart';
import 'hexagram.dart';
import 'passage.dart';
import 'rendering_text.dart';

/// A reading on a sheet of its own, to share as an image.
///
/// It is always [width] wide, whatever the phone and its size of text, so that
/// the image is the same for everybody. It has the question only when one is
/// given, and never the topics or the notes.
class ReadingCard extends StatelessWidget {
  /// The card of [reading].
  const ReadingCard(this.reading, {this.question, super.key});

  /// What the coins said.
  final Reading reading;

  /// The question, when the user wants it there.
  final String? question;

  /// Its width in points.
  static const double width = 360;

  /// How many pixels the image has for each point: 1080 across.
  static const double pixelRatio = 3;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final transformed = reading.transformed;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.noScaling,
        boldText: false,
        devicePixelRatio: pixelRatio,
      ),
      child: SizedBox(
        width: width,
        child: Baked(
          painter: PaperPainter(ink.paper, ink.fibre),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 34, 32, 26),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (question case final question?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 22),
                    child: Text(
                      question,
                      style: ink.text(
                        18,
                        color: ink.soft,
                        italic: true,
                        height: 1.3,
                      ),
                    ),
                  ),
                HexagramHeading(hexagram: reading.cast, lines: reading.lines),
                const SizedBox(height: 22),
                for (final passage in reading.prevailing) ...[
                  if (prevailingText(passage, reading, texts) case (
                    :final title,
                    :final chinese,
                    :final rendering,
                    place: _,
                    essence: _,
                  )) ...[
                    Text(title, style: ink.text(17, strong: true)),
                    const SizedBox(height: 4),
                    if (rendering != null)
                      RenderingText(rendering, size: 26, height: 1.24)
                    else
                      Text(chinese, style: ink.chinese(23)),
                  ],
                  const SizedBox(height: 16),
                ],
                if (texts.edition case final edition?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      edition.name,
                      style: ink.text(15, color: ink.soft, height: 1.3),
                    ),
                  ),
                const Rule(),
                const SizedBox(height: 14),
                if (!reading.isStable) ...[
                  Text(
                    phrases(Phrase.transformedHexagram),
                    style: ink.text(15, color: ink.soft, height: 1.3),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      SmallHexagram(transformed.pattern, size: 26),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          nameOf(transformed, texts),
                          style: ink.text(19, height: 1.2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                Row(
                  children: [
                    const Seal(size: 22),
                    const SizedBox(width: 10),
                    Text(
                      appName,
                      style: ink.text(15, color: ink.soft, height: 1.2),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
