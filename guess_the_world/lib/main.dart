import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'game_sounds.dart';
import 'home_screen.dart';
import 'splash_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Follows the phone's setting until the player picks a theme.
  ThemeMode _themeMode = ThemeMode.system;

  // One player for the whole app, so the sound setting is shared by every screen.
  final GameSounds _sounds = GameSounds();

  void _setDarkMode(bool dark) {
    setState(() => _themeMode = dark ? ThemeMode.dark : ThemeMode.light);
  }

  @override
  void dispose() {
    _sounds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Guess the Word',
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: _themeMode,
      home: SplashScreen(
        next: (context) => HomeScreen(sounds: _sounds, onDarkModeChanged: _setDarkMode),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
