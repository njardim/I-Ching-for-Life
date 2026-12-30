import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';

import '../app.dart';
import '../language.dart';
import '../sharing.dart';
import '../theme.dart';
import '../widgets/controls.dart';
import '../widgets/reading_card.dart';
import '../widgets/sheet.dart';

/// Shows exactly what will leave the phone, and then gives it to the system.
class ShareScreen extends StatefulWidget {
  /// Shares [reading] in the words of [texts].
  const ShareScreen({
    required this.reading,
    required this.question,
    required this.texts,
    super.key,
  });

  /// What the coins said.
  final Reading reading;

  /// The question, which stays out unless the user puts it in.
  final String question;

  /// The texts that the user was reading.
  final Library texts;

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  final GlobalKey _card = GlobalKey();
  bool _asImage = true;
  bool _withQuestion = false;
  bool _busy = false;
  bool _failed = false;

  Future<Uint8List> _picture() async {
    final card =
        _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await card.toImage(pixelRatio: ReadingCard.pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _share(String text) async {
    // A second tap while the first is on its way opens nothing twice.
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final device = AppScope.of(context, listen: false).device;
    var failed = false;
    try {
      await (_asImage
          ? device.shareImage(await _picture())
          : device.shareText(text));
    } on PlatformException {
      failed = true;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _failed = failed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final question = _withQuestion ? widget.question : null;
    final text = readingAsText(
      widget.reading,
      widget.texts,
      question: question,
    );
    return Sheet(
      children: [
        const SizedBox(height: 14),
        PageTitle(phrases(Phrase.share)),
        const SizedBox(height: 10),
        Choices(
          options: {
            true: phrases(Phrase.shareAsImage),
            false: phrases(Phrase.shareAsText),
          },
          chosen: _asImage,
          onChosen: (asImage) => setState(() => _asImage = asImage),
        ),
        if (widget.question.isNotEmpty)
          SwitchLine(
            phrases(Phrase.shareQuestion),
            value: _withQuestion,
            onChanged: (value) => setState(() => _withQuestion = value),
          ),
        Text(phrases(Phrase.shareNever), style: ink.text(17, color: ink.soft)),
        const SizedBox(height: 18),
        if (_asImage)
          // The text says the same as the image, for who cannot see it.
          Semantics(
            label: text,
            image: true,
            excludeSemantics: true,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(color: ink.soft.withValues(alpha: .35)),
              ),
              child: FittedBox(
                child: RepaintBoundary(
                  key: _card,
                  child: Texts(
                    library: widget.texts,
                    child: ReadingCard(widget.reading, question: question),
                  ),
                ),
              ),
            ),
          )
        else
          Text(text, style: ink.text(18, height: 1.42)),
        const SizedBox(height: 18),
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(phrases(Phrase.shareFailed), style: ink.text(18)),
          ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: MainAction(
            phrases(Phrase.share),
            onPressed: () => unawaited(_share(text)),
          ),
        ),
      ],
    );
  }
}
