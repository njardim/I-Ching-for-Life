import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import '../language.dart';
import '../paint/baked.dart';
import '../paint/paper.dart';
import '../theme.dart';
import 'controls.dart';
import 'rendering_text.dart';

/// Makes the paper once and lends it to every page below.
class PaperMill extends StatefulWidget {
  /// Provides paper to [child].
  const PaperMill({required this.child, super.key});

  /// The app.
  final Widget child;

  @override
  State<PaperMill> createState() => _PaperMillState();
}

class _PaperMillState extends State<PaperMill> {
  final Oven _oven = Oven();
  Size _size = Size.zero;

  @override
  void dispose() {
    _oven.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final size = MediaQuery.sizeOf(context);
    // Room for both orientations, so that turning the phone costs nothing.
    final side = math.max(size.width, size.height);
    if (side > _size.width) _size = Size.square(side);
    return _Paper(
      image: _size.isEmpty
          ? null
          // The fibres are fine enough at twice the size of a point.
          : _oven.bake(
              PaperPainter(ink.paper, ink.fibre),
              _size,
              math.min(2, MediaQuery.devicePixelRatioOf(context)),
            ),
      size: _size,
      child: widget.child,
    );
  }
}

class _Paper extends InheritedWidget {
  const _Paper({required this.image, required this.size, required super.child});

  final ui.Image? image;
  final Size size;

  @override
  bool updateShouldNotify(_Paper old) => old.image != image;
}

class _PaperBackground extends CustomPainter {
  const _PaperBackground(this.color, this.image, this.size);

  final Color color;
  final ui.Image? image;
  final Size size;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRect(area, Paint()..color = color);
    if (image case final image?) {
      canvas
        ..save()
        ..clipRect(area)
        ..drawImageRect(
          image,
          Offset.zero & Size(image.width + 0.0, image.height + 0.0),
          Offset.zero & this.size,
          Paint()..filterQuality = FilterQuality.low,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_PaperBackground old) =>
      old.image != image || old.color != color;
}

/// One page: paper, a line of controls at the top and content that scrolls.
class Sheet extends StatelessWidget {
  /// A page with [children] from top to bottom.
  const Sheet({
    required this.children,
    this.leading,
    this.title,
    this.trailing,
    this.fill = false,
    this.rowCount = 0,
    this.row,
    this.foot,
    super.key,
  });

  /// The content.
  final List<Widget> children;

  /// At the start of the top line: the way back, when not given.
  final Widget? leading;

  /// What the page is, in the middle of the top line, where it stays while the
  /// rest scrolls: beside the arrow it would seem to say where the arrow goes.
  /// For pages that could be taken for one another.
  final String? title;

  /// At the end of the top line.
  final Widget? trailing;

  /// Whether the content takes at least the whole page, so that a [Spacer] can
  /// push the last children to the foot.
  final bool fill;

  /// How many times [row] is built.
  final int rowCount;

  /// Builds the rows of a long list below [children], only when they come into
  /// sight.
  final IndexedWidgetBuilder? row;

  /// Below the last row.
  final Widget? foot;

  /// The margin at both sides.
  static const double margin = 30;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final paper = context.dependOnInheritedWidgetOfExactType<_Paper>()!;
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    const padding = EdgeInsets.fromLTRB(margin, 8, margin, 32);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: const Color(0x00000000),
        systemNavigationBarColor: const Color(0x00000000),
        systemNavigationBarContrastEnforced: false,
        // Android names the colour of the icons, iOS that of the background.
        statusBarBrightness: ink.brightness,
        statusBarIconBrightness: ink.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarIconBrightness: ink.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      ),
      child: CustomPaint(
        painter: _PaperBackground(ink.paper, paper.image, paper.size),
        child: _EdgeSwipe(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Row(
                              children: [
                                leading ?? const BackArrow(),
                                const Spacer(),
                                ?trailing,
                              ],
                            ),
                            if (title case final title?) _TopTitle(title),
                          ],
                        ),
                      ),
                      Expanded(
                        child: row != null
                            ? CustomScrollView(
                                slivers: [
                                  SliverPadding(
                                    padding: padding.copyWith(bottom: 0),
                                    sliver: SliverToBoxAdapter(child: column),
                                  ),
                                  SliverPadding(
                                    padding: padding.copyWith(
                                      top: 0,
                                      bottom: 0,
                                    ),
                                    sliver: SliverList.builder(
                                      itemCount: rowCount,
                                      itemBuilder: row!,
                                    ),
                                  ),
                                  SliverPadding(
                                    padding: padding.copyWith(top: 0),
                                    sliver: SliverToBoxAdapter(child: foot),
                                  ),
                                ],
                              )
                            : fill
                            ? CustomScrollView(
                                slivers: [
                                  SliverFillRemaining(
                                    hasScrollBody: false,
                                    child: Padding(
                                      padding: padding,
                                      child: column,
                                    ),
                                  ),
                                ],
                              )
                            : SingleChildScrollView(
                                padding: padding,
                                child: column,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// On an iPhone, a finger drawn in from the edge goes back, as the arrow does.
/// Android has this gesture by itself.
class _EdgeSwipe extends StatefulWidget {
  const _EdgeSwipe({required this.child});

  final Widget child;

  @override
  State<_EdgeSwipe> createState() => _EdgeSwipeState();
}

class _EdgeSwipeState extends State<_EdgeSwipe> {
  /// How far the finger must go, and how fast it must leave otherwise.
  static const double _far = 80, _fast = 400;

  double _moved = 0;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return widget.child;
    final onwards = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        PositionedDirectional(
          start: 0,
          top: 0,
          bottom: 0,
          width: 20,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            excludeFromSemantics: true,
            onHorizontalDragStart: (_) => _moved = 0,
            onHorizontalDragUpdate: (drag) => _moved += drag.delta.dx * onwards,
            onHorizontalDragEnd: (drag) {
              final speed = (drag.primaryVelocity ?? 0) * onwards;
              if (_moved > _far && speed > -_fast || speed > _fast) {
                Navigator.maybeOf(context)?.maybePop();
              }
            },
          ),
        ),
      ],
    );
  }
}

/// The way back.
class BackArrow extends StatelessWidget {
  /// Goes back when pressed.
  const BackArrow({super.key});

  /// The width of its target.
  static const double width = 26 + 2 * 12;

  @override
  Widget build(BuildContext context) => Press(
    label: Texts.of(context).phrases(Phrase.back),
    onPressed: () => Navigator.maybePop(context),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: InkArrow(color: Ink.of(context).ink, back: true),
    ),
  );
}

/// Tells a screen reader that [child] is a page. Without this it does not notice
/// that another one opened.
class SpokenPage extends StatelessWidget {
  /// The page that [child] shows. It is called by its title, or by [name] when
  /// it shows none.
  const SpokenPage({required this.child, this.name, super.key});

  /// What is on it.
  final Widget child;

  /// What it is called, if it shows no title.
  final String? name;

  @override
  Widget build(BuildContext context) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    namesRoute: name == null ? null : true,
    label: name,
    child: child,
  );
}

/// The title that TalkBack says when the page opens. VoiceOver goes to the first
/// thing on the page instead, as in the system's own apps.
class _NameOfPage extends StatelessWidget {
  const _NameOfPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    namesRoute: defaultTargetPlatform == TargetPlatform.iOS ? null : true,
    child: child,
  );
}

/// The title of a page in its top line. Like the arrow, it is there to find the
/// way, so it grows less than what is there to be read.
class _TopTitle extends StatelessWidget {
  const _TopTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => _NameOfPage(
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.35,
      child: Padding(
        // The arrow is as wide as this, and the title never covers it.
        padding: const EdgeInsets.symmetric(horizontal: BackArrow.width),
        child: WholeWords(text, Ink.of(context).text(26, height: 1.1)),
      ),
    ),
  );
}

/// The title of a page. It grows less than the text when the user asks for
/// large letters, because it starts large.
class PageTitle extends StatelessWidget {
  /// Shows [text].
  const PageTitle(this.text, {this.size = 42, super.key});

  /// The title.
  final String text;

  /// Its size.
  final double size;

  @override
  Widget build(BuildContext context) => _NameOfPage(
    child: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.35,
      child: Text(
        unbroken(text),
        style: Ink.of(context)
            .text(size, height: 1.08)
            .copyWith(letterSpacing: -.4),
      ),
    ),
  );
}

/// The title of one part of a page.
class PartTitle extends StatelessWidget {
  /// Shows [text].
  const PartTitle(this.text, {this.color, super.key});

  /// The title, which may have a name with the marks of an edition.
  final String text;

  /// Its colour: soft, unless given.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    return Semantics(
      header: true,
      child: WholeWords(
        text,
        ink.text(18, color: color ?? ink.soft, strong: true),
      ),
    );
  }
}

/// Whether the user asked the phone for less movement: "Remove animations" on
/// Android, "Reduce Motion" on iOS, which Flutter keeps apart.
bool wantsStillness(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.reduceMotionOf(context);

/// Opens [page] on top of the others, and gives what it closes with.
Future<T?> openPage<T>(BuildContext context, Widget page) =>
    Navigator.push(context, SheetRoute<T>((_) => page));

/// A page that comes in by fading, as paper has no direction to slide from.
class SheetRoute<T> extends PageRouteBuilder<T> {
  /// A route to the page that [builder] makes.
  SheetRoute(WidgetBuilder builder, {super.settings})
    : super(
        pageBuilder: (context, _, _) => SpokenPage(child: builder(context)),
        transitionDuration: const Duration(milliseconds: 260),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (context, animation, _, child) =>
            wantsStillness(context)
            ? child
            : FadeTransition(
                opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
                child: child,
              ),
      );
}
