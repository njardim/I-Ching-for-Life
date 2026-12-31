import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'device.dart';
import 'language.dart';
import 'measures.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'EB Garamond, LXGW WenKai TC, Noto',
    ], await rootBundle.loadString('fonts/OFL.txt'));
  });
  final phone = PhoneDevice();
  if (isPreview) unawaited(measures.watch(phone));
  runApp(IChingApp(await Start.load(phone)));
}
