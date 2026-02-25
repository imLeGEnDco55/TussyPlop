import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

class TussyPlopApp extends StatelessWidget {
  const TussyPlopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TussyPlop',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF111111),
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF6EE7B7),
          secondary: const Color(0xFF3A86FF),
          surface: const Color(0xFF1A1A1A),
          onPrimary: const Color(0xFF111111),
          onSurface: const Color(0xFFEEEEEE),
        ),
        fontFamily: 'Segoe UI',
        useMaterial3: true,
        cardTheme: CardThemeData(
          color: const Color(0xFF1A1A1A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFF2A2A2A)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1A1A1A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF2A2A2A)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF6EE7B7), width: 2),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
