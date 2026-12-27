import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../language.dart';
import '../theme.dart';
import 'controls.dart';

/// The longest question, in characters as a person counts them.
const int questionLength = 500;

/// Where the question is written.
///
/// The keyboard is asked not to learn from it, and nothing of it is stored.
class QuestionField extends StatefulWidget {
  /// Edits [controller].
  const QuestionField({required this.controller, super.key});

  /// Holds the text.
  final TextEditingController controller;

  @override
  State<QuestionField> createState() => _QuestionFieldState();
}

class _QuestionFieldState extends State<QuestionField>
    implements TextSelectionGestureDetectorBuilderDelegate {
  @override
  final GlobalKey<EditableTextState> editableTextKey = GlobalKey();
  @override
  final bool forcePressEnabled = false;
  @override
  final bool selectionEnabled = true;

  final FocusNode _focus = FocusNode();
  late final _gestures = TextSelectionGestureDetectorBuilder(delegate: this);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final phrases = Texts.of(context).phrases;
    final style = ink.text(23, italic: true, height: 1.34);
    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, value, field) {
        final length = value.text.characters.length;
        return Semantics(
          label: phrases(Phrase.askField),
          textField: true,
          onTap: _focus.requestFocus,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  if (value.text.isEmpty)
                    ExcludeSemantics(
                      child: Text(
                        phrases(Phrase.askField),
                        style: style.copyWith(color: ink.soft),
                      ),
                    ),
                  field!,
                ],
              ),
              // Only when it starts to matter.
              if (length > questionLength - 100)
                Text(
                  phrases(Phrase.askLength, {'n': length}),
                  textAlign: TextAlign.end,
                  style: ink.text(15, color: ink.soft),
                ),
            ],
          ),
        );
      },
      child: _gestures.buildGestureDetector(
        behavior: HitTestBehavior.translucent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: touchTarget),
          child: EditableText(
            key: editableTextKey,
            controller: widget.controller,
            focusNode: _focus,
            style: style,
            strutStyle: StrutStyle.disabled,
            cursorColor: ink.green,
            backgroundCursorColor: ink.soft,
            selectionColor: ink.green.withValues(alpha: .28),
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.sentences,
            keyboardAppearance: ink.brightness,
            enableIMEPersonalizedLearning: false,
            autofillHints: null,
            inputFormatters: [LengthLimitingTextInputFormatter(questionLength)],
            rendererIgnoresPointer: true,
            showSelectionHandles: true,
            selectionControls: _DropHandles(ink.green),
            contextMenuBuilder: (_, editor) => _EditMenu(editor, ink),
            onTapOutside: (_) => _focus.unfocus(),
          ),
        ),
      ),
    );
  }
}

/// Selection handles: a drop of ink under each end.
class _DropHandles extends TextSelectionControls
    with TextSelectionHandleControls {
  _DropHandles(this.color);

  final Color color;

  static const double _size = 18;

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) => GestureDetector(
    onTap: onTap,
    child: DecoratedBox(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: const SizedBox.square(dimension: _size),
    ),
  );

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      const Offset(_size / 2, 0);

  @override
  Size getHandleSize(double textLineHeight) => const Size.square(_size);
}

/// Cut, copy, paste and select all, in our words. The system's other offers,
/// such as searching the web, stay out: the question goes nowhere.
class _EditMenu extends StatelessWidget {
  const _EditMenu(this.editor, this.ink);

  final EditableTextState editor;
  final Ink ink;

  @override
  Widget build(BuildContext context) {
    final phrases = Texts.of(context).phrases;
    final items = [
      for (final item in editor.contextMenuButtonItems)
        if (switch (item.type) {
              ContextMenuButtonType.cut => Phrase.cut,
              ContextMenuButtonType.copy => Phrase.copy,
              ContextMenuButtonType.paste => Phrase.paste,
              ContextMenuButtonType.selectAll => Phrase.selectAll,
              _ => null,
            }
            case final phrase?)
          (phrases(phrase), item.onPressed),
    ];
    if (items.isEmpty) return const SizedBox.shrink();
    final anchors = editor.contextMenuAnchors;
    const gap = Offset(0, 10);
    return Padding(
      padding: MediaQuery.paddingOf(context) + const EdgeInsets.all(8),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: anchors.primaryAnchor - gap,
          anchorBelow: (anchors.secondaryAnchor ?? anchors.primaryAnchor) + gap,
        ),
        child: TapRegion(
          groupId: EditableText,
          child: ColoredBox(
            color: ink.ink,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Wrap(
                children: [
                  for (final (label, onPressed) in items)
                    Press(
                      onPressed: onPressed,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          label,
                          style: ink.text(17, color: ink.paper),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
