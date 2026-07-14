import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const TamApp());
}

class TamApp extends StatelessWidget {
  const TamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TAM Horaires',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0E1A),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4A90D9),
          surface: Color(0xFF111827),
        ),
        useMaterial3: true,
        splashFactory: NoSplash.splashFactory,
      ),
      home: const HomeScreen(),
    );
  }
}
