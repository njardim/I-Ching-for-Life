import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_journal/iching_journal.dart';

import '../language.dart';
import '../theme.dart';
import 'controls.dart';

/// The word for a [tag].
Phrase phraseOfTag(Tag tag) => switch (tag) {
  Tag.family => Phrase.tagFamily,
  Tag.love => Phrase.tagLove,
  Tag.friendship => Phrase.tagFriendship,
  Tag.career => Phrase.tagCareer,
  Tag.finance => Phrase.tagFinance,
  Tag.business => Phrase.tagBusiness,
  Tag.studies => Phrase.tagStudies,
  Tag.home => Phrase.tagHome,
  Tag.wellbeing => Phrase.tagWellbeing,
  Tag.growth => Phrase.tagGrowth,
  Tag.decisions => Phrase.tagDecisions,
  Tag.change => Phrase.tagChange,
  Tag.conflict => Phrase.tagConflict,
  Tag.travel => Phrase.tagTravel,
  Tag.creativity => Phrase.tagCreativity,
  Tag.spirituality => Phrase.tagSpirituality,
};

/// [tags] in words, always in the same order: "Career, Decisions".
String namesOfTags(Set<Tag> tags, Phrases phrases) => [
  for (final tag in Tag.values)
    if (tags.contains(tag)) phrases(phraseOfTag(tag)),
].join(', ');

/// All 16 tags, to choose none, one or several.
class TagPicker extends StatelessWidget {
  /// Shows [chosen] and calls [onChanged] with the new choice.
  const TagPicker({required this.chosen, required this.onChanged, super.key});

  /// Those chosen.
  final Set<Tag> chosen;

  /// Called with those chosen after a touch.
  final ValueChanged<Set<Tag>> onChanged;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    return Wrap(
      spacing: 20,
      children: [
        for (final tag in Tag.values)
          Press(
            toggled: chosen.contains(tag),
            onPressed: () {
              HapticFeedback.selectionClick();
              onChanged(
                chosen.contains(tag)
                    ? chosen.difference({tag})
                    : {...chosen, tag},
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Full or hollow, so that the choice is not a colour alone.
                CustomPaint(
                  size: const Size.square(13),
                  painter: _Bead(ink, chosen.contains(tag)),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    phrases(phraseOfTag(tag)),
                    // The longest word still fits a small phone at 200%.
                    style: ink.text(
                      18,
                      height: 1.25,
                      color: chosen.contains(tag) ? ink.green : ink.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Bead extends CustomPainter {
  const _Bead(this.ink, this.full);

  final Ink ink;
  final bool full;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(
    size.center(Offset.zero),
    size.width / 2 - (full ? 0 : .8),
    Paint()
      ..color = full ? ink.green : ink.soft
      ..strokeWidth = 1.6
      ..style = full ? PaintingStyle.fill : PaintingStyle.stroke,
  );

  @override
  bool shouldRepaint(_Bead old) => old.full != full || old.ink != ink;
}
