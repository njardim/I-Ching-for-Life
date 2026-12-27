import 'package:flutter/widgets.dart';

/// Shows [child] and takes the height of the tallest of it and [others], which
/// nobody sees or hears. What stands around it then stays still when [child]
/// changes to one of them.
class RoomFor extends StatelessWidget {
  /// Keeps room for [others] around [child].
  const RoomFor({required this.others, required this.child, super.key});

  /// What may take the place of [child].
  final List<Widget> others;

  /// What is shown, at the top.
  final Widget child;

  @override
  Widget build(BuildContext context) => IndexedStack(
    alignment: AlignmentDirectional.topStart,
    // As wide as the page, or the words would not break where they will.
    sizing: StackFit.passthrough,
    children: [child, ...others],
  );
}
