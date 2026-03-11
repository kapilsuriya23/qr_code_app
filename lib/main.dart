import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const QRStudioApp());
}

class QRStudioApp extends StatelessWidget {
  const QRStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR Studio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF2A2A2A),
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFFCCFF00),
          surface: const Color(0xFF303030),
        ),
        fontFamily: 'sans-serif',
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
