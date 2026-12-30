import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../language.dart';
import '../theme.dart';
import 'controls.dart';

/// Where the user writes. The keyboard is asked not to learn from it.
class InkField extends StatefulWidget {
  /// Edits [controller].
  const InkField({
    required this.controller,
    required this.hint,
    required this.longest,
    this.label,
    this.size = 20,
    this.italic = false,
    this.oneLine = false,
    super.key,
  }) : hidden = null;

  /// The question of a consultation.
  const InkField.question({
    required this.controller,
    required this.hint,
    this.label,
    this.size = 23,
    super.key,
  }) : longest = 500,
       italic = true,
       oneLine = false,
       hidden = null;

  /// A passphrase, seen only when it is not [hidden].
  const InkField.passphrase({
    required this.controller,
    required this.hint,
    required bool this.hidden,
    super.key,
  }) : label = null,
       longest = 500,
       size = 20,
       italic = false,
       oneLine = true;

  /// Holds the text.
  final TextEditingController controller;

  /// What stands there while it is empty.
  final String hint;

  /// What a screen reader calls it: the [hint], unless given.
  final String? label;

  /// How many characters it takes, as a person counts them.
  final int longest;

  /// The size of the text.
  final double size;

  /// Whether the text is in italics.
  final bool italic;

  /// Whether it has only one line, to search with.
  final bool oneLine;

  /// For a passphrase, whether it shows dots instead of letters. The keyboard
  /// never corrects one, and never learns it.
  final bool? hidden;

  @override
  State<InkField> createState() => _InkFieldState();
}

class _InkFieldState extends State<InkField>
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
    final style = ink.text(widget.size, italic: widget.italic, height: 1.34);
    final isPassphrase = widget.hidden != null;
    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, value, field) {
        final length = value.text.characters.length;
        return Semantics(
          label: widget.label ?? widget.hint,
          onTap: _focus.requestFocus,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                children: [
                  if (value.text.isEmpty)
                    ExcludeSemantics(
                      child: Text(
                        widget.hint,
                        style: style.copyWith(color: ink.soft),
                      ),
                    ),
                  field!,
                ],
              ),
              // Only when it starts to matter.
              if (length > widget.longest - 100)
                Text(
                  phrases(Phrase.askLength, {
                    'n': length,
                    'max': widget.longest,
                  }),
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
            maxLines: widget.oneLine ? 1 : null,
            obscureText: widget.hidden ?? false,
            autocorrect: !isPassphrase,
            enableSuggestions: !isPassphrase,
            keyboardType: isPassphrase
                ? TextInputType.visiblePassword
                : widget.oneLine
                ? TextInputType.text
                : TextInputType.multiline,
            textInputAction: isPassphrase
                ? TextInputAction.done
                : widget.oneLine
                ? TextInputAction.search
                : TextInputAction.newline,
            textCapitalization: isPassphrase
                ? TextCapitalization.none
                : TextCapitalization.sentences,
            keyboardAppearance: ink.brightness,
            enableIMEPersonalizedLearning: false,
            autofillHints: null,
            inputFormatters: [LengthLimitingTextInputFormatter(widget.longest)],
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
