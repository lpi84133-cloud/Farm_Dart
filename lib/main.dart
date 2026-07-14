import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/loading_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FarmDartApp());
}

class FarmDartApp extends StatelessWidget {
  const FarmDartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Farm Dart',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF43A047),
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: const Color(0xFF8FD3F4),
      ),
      home: const LoadingScreen(),
    );
  }
}

/// Locks the application to portrait once the loading phase is finished.
Future<void> lockPortrait() async {
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
  ]);
}

/// Allows every orientation (used only while the loading screen is visible).
Future<void> allowAllOrientations() async {
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
}
