import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/cadence_app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Fraunces',
      'Instrument Sans',
    ], await rootBundle.loadString('assets/fonts/Lavendays-OFL.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'DM Sans',
    ], await rootBundle.loadString('assets/fonts/DM-Sans-OFL.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'Source Serif 4',
    ], await rootBundle.loadString('assets/fonts/SourceSerif4-OFL.md'));
  });
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return const CadenceApp();
  }
}
