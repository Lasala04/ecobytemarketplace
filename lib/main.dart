import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/splash_screen.dart';
import 'screens/auth_gate.dart';
import 'screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://obeycfcuotweaxsgpevi.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im9iZXljZmN1b3R3ZWF4c2dwZXZpIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI2MDcyMjAsImV4cCI6MjA3ODE4MzIyMH0.pyEoRfQ7EaaFa8DX8Rogl6Rs1hOsLqdvG0B-wAV9D9A',
  );
  runApp(const EWasteMarketplaceApp());
}

class EWasteMarketplaceApp extends StatelessWidget {
  const EWasteMarketplaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoByte Marketplace',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme(
          brightness: Brightness.dark,
          primary: Color(0xFF1DB954),         // Spotify Green
          onPrimary: Colors.black,
          secondary: Color(0xFF222831),       // Muted blue-dark
          onSecondary: Colors.white,
          background: Color(0xFF121212),      // Spotify near-black
          onBackground: Colors.white70,
          surface: Color(0xFF18191F),         // Card backgrounds
          onSurface: Colors.white70,
          error: Colors.redAccent,
          onError: Colors.black,
        ),
        scaffoldBackgroundColor: Color(0xFF121212),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFF1DB954)),
          titleTextStyle: TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 24),
        ),
        useMaterial3: true,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1DB954),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            foregroundColor: Colors.black,
            shadowColor: Color(0xAA1DB954),
            elevation: 5,
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: Color(0xFF1DB954),
            textStyle: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF222831),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Color(0xFF38404C)),
          ),
          labelStyle: const TextStyle(color: Color(0xFFB3B3B3)),
          hintStyle: const TextStyle(color: Color(0xFF666666)),
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(
              fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
          displayMedium: TextStyle(
              fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          bodyLarge: TextStyle(fontSize: 17, color: Colors.white70),
          bodyMedium: TextStyle(fontSize: 15, color: Colors.white60),
          labelLarge: TextStyle(fontSize: 16, color: Color(0xFF1DB954)),
        ),
      ),
      home: const SplashScreenWrapper(), // ← Changed to show splash first
      routes: {
        '/home': (context) => const MainNavigationScreen(),
      },
    );
  }
}

// Splash Screen Wrapper that handles navigation to AuthGate
class SplashScreenWrapper extends StatefulWidget {
  const SplashScreenWrapper({Key? key}) : super(key: key);

  @override
  State<SplashScreenWrapper> createState() => _SplashScreenWrapperState();
}

class _SplashScreenWrapperState extends State<SplashScreenWrapper> {
  @override
  void initState() {
    super.initState();
    _navigateToAuthGate();
  }

  Future<void> _navigateToAuthGate() async {
    // Wait for splash screen animations to complete
    await Future.delayed(const Duration(milliseconds: 3000));

    if (mounted) {
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => const AuthGate(),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          transitionDuration: const Duration(milliseconds: 500),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}