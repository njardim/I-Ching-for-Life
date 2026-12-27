import 'package:flutter/widgets.dart';

import '../theme.dart';
import 'controls.dart';

/// Asks one question at the foot of the page and says whether the answer was
/// [yes].
Future<bool> askOnce(
  BuildContext context, {
  required String title,
  required String text,
  required String yes,
  required String no,
}) async {
  final ink = Ink.of(context);
  final answer = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: no,
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 160),
    transitionBuilder: (_, animation, _, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (context, _, _) => InkTheme(
      ink: ink,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: title,
          child: ColoredBox(
            color: ink.paper,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(30, 26, 30, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title, style: ink.text(25, height: 1.2)),
                    const SizedBox(height: 8),
                    Text(text, style: ink.text(18, color: ink.soft)),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        TextAction(
                          no,
                          size: 20,
                          strong: true,
                          color: ink.ink,
                          onPressed: () => Navigator.pop(context, false),
                        ),
                        TextAction(
                          yes,
                          size: 20,
                          color: ink.soft,
                          onPressed: () => Navigator.pop(context, true),
                        ),
                      ],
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
  return answer ?? false;
}
