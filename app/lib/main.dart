import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app.dart';
import 'device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'EB Garamond, LXGW WenKai TC, Noto',
    ], await rootBundle.loadString('fonts/OFL.txt'));
  });
  runApp(IChingApp(await Start.load(PhoneDevice())));
}
