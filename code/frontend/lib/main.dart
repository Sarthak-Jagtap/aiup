import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/api_service.dart';
import 'screens/dashboard/dashboard_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ApiService()),
      ],
      child: const AIUPApp(),
    ),
  );
}

class AIUPApp extends StatelessWidget {
  const AIUPApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // --- LIGHT THEME (Clean, Minimalist) ---
    final ThemeData lightTheme = ThemeData.light().copyWith(
      scaffoldBackgroundColor: const Color(0xFFF8FAFC), // Slate 50
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF2563EB), // Blue 600
        secondary: Color(0xFF059669), // Emerald 600
        surface: Colors.white,
        error: Color(0xFFDC2626), // Red 600
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: Colors.black.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2563EB),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    );

    // --- DARK THEME (Premium Black & White) ---
    final ThemeData darkTheme = ThemeData.dark().copyWith(
      scaffoldBackgroundColor: const Color(0xFF0A0A0A), // Pitch Black
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF60A5FA), // Lighter Blue for contrast
        secondary: Color(0xFF34D399), // Emerald 400
        surface: Color(0xFF171717), // Neutral 900
        error: Color(0xFFF87171), // Red 400
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0A0A0A),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF171717),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF333333)), // Subtle grey border
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white, // Minimal white button for dark mode
          foregroundColor: Colors.black, // Black text on white button
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
        ),
      ),
    );

    return MaterialApp(
      title: 'AIUP Dashboard',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system, // Will follow system mode (light/dark)
      theme: lightTheme,
      darkTheme: darkTheme,
      home: const DashboardScreen(),
    );
  }
}
