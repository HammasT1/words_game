import 'package:flutter/material.dart';

/// The app's fixed brand colors.
abstract final class AppColors {
  static const indigo = Color(0xFF4F46E5);
  static const violet = Color(0xFF7C3AED);
  static const amber = Color(0xFFF59E0B);
  static const correct = Color(0xFF10B981);
  static const wrong = Color(0xFFEF4444);
  static const rose = Color(0xFFE11D48);
}

/// Colors for the game's own widgets, in a light and a dark version.
@immutable
class GameColors extends ThemeExtension<GameColors> {
  const GameColors({
    required this.background,
    required this.wordPanel,
    required this.tile,
    required this.emptyTile,
    required this.tileText,
    required this.key,
    required this.keyText,
    required this.accent,
    required this.attempts,
  });

  /// The full-screen gradient behind everything.
  final List<Color> background;

  /// The gradient of the card that holds the word.
  final List<Color> wordPanel;

  /// A tile with a found letter.
  final Color tile;

  /// A tile whose letter is still hidden.
  final Color emptyTile;
  final Color tileText;
  final Color key;
  final Color keyText;

  /// Headings and labels.
  final Color accent;

  /// The attempts-left counter.
  final Color attempts;

  static const light = GameColors(
    background: [Color(0xFFF5F3FF), Color(0xFFE0E7FF)],
    wordPanel: [AppColors.indigo, AppColors.violet],
    tile: Colors.white,
    emptyTile: Color(0x33FFFFFF),
    tileText: AppColors.indigo,
    key: Colors.white,
    keyText: Color(0xFF312E81),
    accent: Color(0xFF3730A3),
    attempts: AppColors.rose,
  );

  static const dark = GameColors(
    background: [Color(0xFF0F0E1A), Color(0xFF1E1B4B)],
    wordPanel: [Color(0xFF4338CA), Color(0xFF6D28D9)],
    tile: Color(0xFF1E1B2E),
    emptyTile: Color(0x26FFFFFF),
    tileText: Color(0xFFC7D2FE),
    key: Color(0xFF2A2740),
    keyText: Color(0xFFE0E7FF),
    accent: Color(0xFFC7D2FE),
    attempts: Color(0xFFFB7185),
  );

  /// The colors of the current theme, or the default set for its brightness
  /// when the theme does not carry them (as in tests).
  static GameColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<GameColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  GameColors copyWith({
    List<Color>? background,
    List<Color>? wordPanel,
    Color? tile,
    Color? emptyTile,
    Color? tileText,
    Color? key,
    Color? keyText,
    Color? accent,
    Color? attempts,
  }) {
    return GameColors(
      background: background ?? this.background,
      wordPanel: wordPanel ?? this.wordPanel,
      tile: tile ?? this.tile,
      emptyTile: emptyTile ?? this.emptyTile,
      tileText: tileText ?? this.tileText,
      key: key ?? this.key,
      keyText: keyText ?? this.keyText,
      accent: accent ?? this.accent,
      attempts: attempts ?? this.attempts,
    );
  }

  @override
  GameColors lerp(GameColors? other, double t) {
    if (other == null) return this;
    List<Color> lerpList(List<Color> a, List<Color> b) =>
        [for (var i = 0; i < a.length; i++) Color.lerp(a[i], b[i], t)!];
    return GameColors(
      background: lerpList(background, other.background),
      wordPanel: lerpList(wordPanel, other.wordPanel),
      tile: Color.lerp(tile, other.tile, t)!,
      emptyTile: Color.lerp(emptyTile, other.emptyTile, t)!,
      tileText: Color.lerp(tileText, other.tileText, t)!,
      key: Color.lerp(key, other.key, t)!,
      keyText: Color.lerp(keyText, other.keyText, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      attempts: Color.lerp(attempts, other.attempts, t)!,
    );
  }
}

/// Builds the app's light or dark theme.
ThemeData buildAppTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final game = dark ? GameColors.dark : GameColors.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.indigo,
    brightness: brightness,
    primary: dark ? const Color(0xFFA5B4FC) : AppColors.indigo,
    secondary: AppColors.amber,
    error: AppColors.wrong,
  );
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Poppins',
    scaffoldBackgroundColor: game.background.first,
    extensions: [game],
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      foregroundColor: game.accent,
      titleTextStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.5,
        color: game.accent,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
      backgroundColor: game.key,
      selectedColor: scheme.primary,
      showCheckmark: false,
      labelStyle: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, color: game.keyText),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600),
        ),
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.primary : game.key),
        foregroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected) ? scheme.onPrimary : game.keyText),
        side: WidgetStatePropertyAll(
          BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: dark ? const Color(0xFF1E1B2E) : Colors.white,
      titleTextStyle: TextStyle(
        fontFamily: 'Poppins',
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: game.accent,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: rounded,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: rounded,
        foregroundColor: game.accent,
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.4), width: 1.5),
        textStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? const Color(0xFF1E1B2E) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700),
      ),
    ),
  );
}
