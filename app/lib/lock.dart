import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';

import 'app.dart';
import 'app_name.dart';
import 'device.dart';
import 'language.dart';
import 'settings.dart';
import 'widgets/controls.dart';
import 'widgets/sheet.dart';

/// Keeps the app closed to everybody but the owner of the phone, when the user
/// asked for it in the settings.
///
/// It closes when the app starts and whenever it goes out of sight. The phone
/// decides who the owner is: the app only hears the answer.
class AppLock extends ChangeNotifier with WidgetsBindingObserver {
  /// Follows [_settings] and asks [_device]. [_reason] says, in the language of
  /// the app, why the phone asks.
  ///
  /// It must exist before the pages, to hear the way back before them.
  AppLock(this._settings, this._device, this._reason)
    : _locked = _settings.lock {
    final binding = WidgetsBinding.instance..addObserver(this);
    binding.addPostFrameCallback((_) {
      final state = binding.lifecycleState ?? AppLifecycleState.resumed;
      if (state == AppLifecycleState.resumed) _askOnce();
    });
  }

  final Settings _settings;
  final Device _device;
  final String Function() _reason;

  bool _locked, _inFront = true, _asking = false;

  /// Whether to ask without waiting for a touch: once each time it closes. A
  /// user who says no is not asked again until they touch the page.
  bool _due = true;

  /// Whether nothing can be seen or done before the owner is there.
  bool get locked => _locked;

  /// Whether to hide the pages: also when the app is about to go out of sight,
  /// so that none of it is seen on the way out or back.
  bool get covered => _locked || _settings.lock && !_inFront;

  /// Asks for the owner, and opens.
  Future<void> open() async {
    switch (await _ask()) {
      case Owner.here:
      // To take away the code of a phone one must know it, so whoever did it
      // could also open the app. Without this the journal would be lost.
      case Owner.noCode:
        _locked = false;
        notifyListeners();
      case Owner.notHere:
    }
  }

  /// Turns the lock [on] or off, if the owner is there.
  Future<Owner> turn({required bool on}) async {
    final owner = await _ask();
    if (owner == Owner.here || owner == Owner.noCode && !on) {
      _settings.lock = on;
      _locked = false;
      notifyListeners();
    }
    return owner;
  }

  Future<Owner> _ask() async {
    if (_asking) return Owner.notHere;
    _asking = true;
    _due = false;
    try {
      return await _device.askForOwner(_reason());
    } on PlatformException {
      return Owner.notHere;
    } finally {
      _asking = false;
    }
  }

  void _askOnce() {
    if (_locked && _due) unawaited(open());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inFront = state == AppLifecycleState.resumed;
    // Only here: "hidden" comes on the way back too, after the answer.
    if (state == AppLifecycleState.paused && _settings.lock) {
      _locked = true;
      // On some phones the page that asks takes the place of the app.
      _due = !_asking;
    }
    notifyListeners();
    if (_inFront) {
      _askOnce();
      unawaited(_uncover());
    }
  }

  Future<void> _uncover() async {
    // When the second frame ends, the first is on the screen.
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    if (_inFront) await _device.uncover();
  }

  /// While it is closed, the way back must not move the pages behind.
  @override
  Future<bool> didPopRoute() async => _locked;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// Puts a closed page in front of [child] while the [AppLock] says so. What is
/// behind stays as it was.
class LockedDoor extends StatelessWidget {
  /// Stands before [child].
  const LockedDoor({required this.child, super.key});

  /// The pages.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final lock = AppScope.of(context, listen: false).lock;
    return ListenableBuilder(
      listenable: lock,
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          ExcludeFocus(
            excluding: lock.locked,
            child: ExcludeSemantics(excluding: lock.covered, child: child),
          ),
          if (lock.covered) SpokenPage(child: _Door(lock)),
        ],
      ),
      child: child,
    );
  }
}

class _Door extends StatelessWidget {
  const _Door(this.lock);

  final AppLock lock;

  @override
  Widget build(BuildContext context) => Sheet(
    fill: true,
    leading: const Padding(padding: EdgeInsets.all(12), child: Seal()),
    children: [
      const Spacer(),
      const PageTitle(appName),
      const Spacer(flex: 2),
      if (lock.locked)
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: MainAction(
            Texts.of(context).phrases(Phrase.unlock),
            onPressed: () => unawaited(lock.open()),
          ),
        ),
    ],
  );
}
