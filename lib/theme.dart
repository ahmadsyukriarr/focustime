import 'package:material_ui/material_ui.dart';

/// The app's own colours, for dark and light. Read them with context.colors.
class AppColors extends ThemeExtension<AppColors> {
  final Color page, card, panel, control, line, dash, text, muted;
  final Color accent; // big buttons and progress
  final Color onAccent; // text on top of the accent
  final Color accentText; // accent-coloured text that is readable on the page
  final bool dark;

  const AppColors({
    required this.page,
    required this.card,
    required this.panel,
    required this.control,
    required this.line,
    required this.dash,
    required this.text,
    required this.muted,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.dark,
  });

  @override
  AppColors copyWith() => this;
  @override
  AppColors lerp(AppColors? other, double t) => t < .5 ? this : other ?? this;
}

/// Accent choices: (fill, text on dark pages, text on light pages).
/// The first is free. The others belong to the mock Plus tier.
const accents = [
  (Color(0xFFF5A623), Color(0xFFFFB53D), Color(0xFF8A5200)), // amber
  (Color(0xFF5FC2B0), Color(0xFF72D3C1), Color(0xFF17695B)), // lake
  (Color(0xFF8FBF5A), Color(0xFFA3D26E), Color(0xFF46691A)), // meadow
  (Color(0xFFF0876A), Color(0xFFFF9C80), Color(0xFF9A3A1E)), // cliff
  (Color(0xFF7FB2F0), Color(0xFF97C3FA), Color(0xFF1F5796)), // sky
  (Color(0xFFE79AB6), Color(0xFFF4AFC8), Color(0xFF93345A)), // blossom
];

/// Colours for the subject bars.
Color subjectColor(int i, bool dark) => (dark
    ? const [
        Color(0xFFF5A623),
        Color(0xFF5FB3C9),
        Color(0xFFA99BE8),
        Color(0xFF8FBF5A),
        Color(0xFFF0876A),
      ]
    : const [
        Color(0xFFD98A0B),
        Color(0xFF2F8AA3),
        Color(0xFF7565C4),
        Color(0xFF5E8A2C),
        Color(0xFFC4553A),
      ])[i % 5];

/// Dark blue used for titles that sit on a daytime picture.
const skyInk = Color(0xFF12304A);

AppColors colorsFor(bool dark, int accent) {
  final a = accents[accent.clamp(0, accents.length - 1)];
  return dark
      ? AppColors(
          page: const Color(0xFF10182A),
          card: const Color(0xFF1B263C),
          panel: const Color(0xFF162036),
          control: const Color(0xFF26334D),
          line: const Color(0xFF2C3952),
          dash: const Color(0xFF3A4866),
          text: const Color(0xFFEEF1F6),
          muted: const Color(0xFF9AA6BC),
          accent: a.$1,
          onAccent: const Color(0xFF1A1405),
          accentText: a.$2,
          dark: true,
        )
      : AppColors(
          page: const Color(0xFFE8ECF2),
          card: const Color(0xFFF8FAFC),
          panel: const Color(0xFFF8FAFC),
          control: const Color(0xFFD5DCE7),
          line: const Color(0xFFCDD5E1),
          dash: const Color(0xFFA9B4C6),
          text: const Color(0xFF16203A),
          muted: const Color(0xFF535F78),
          accent: a.$1,
          onAccent: const Color(0xFF1A1405),
          accentText: a.$3,
          dark: false,
        );
}

ThemeData buildTheme(bool dark, int accent) {
  final c = colorsFor(dark, accent);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c.dash, width: 1.5),
  );
  return ThemeData(
    brightness: dark ? Brightness.dark : Brightness.light,
    fontFamily: 'AlbertSans',
    scaffoldBackgroundColor: c.page,
    colorScheme: ColorScheme.fromSeed(
      seedColor: c.accent,
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: c.accentText,
      onPrimary: dark ? c.onAccent : Colors.white,
      surface: c.card,
      onSurface: c.text,
      onSurfaceVariant: c.muted,
      surfaceContainerHigh: c.card,
      surfaceContainerLow: c.card,
      secondaryContainer: c.control,
      onSecondaryContainer: c.text,
    ),
    extensions: [c],
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontSize: 30,
        height: 1.25,
        fontWeight: FontWeight.w600,
        letterSpacing: -.6,
        color: c.text,
      ),
      titleMedium: TextStyle(
        letterSpacing: 0,
        fontSize: 17,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: c.text,
      ),
      bodyLarge: TextStyle(
        letterSpacing: 0,
        fontSize: 16,
        height: 1.35,
        color: c.text,
      ),
      bodyMedium: TextStyle(
        letterSpacing: 0,
        fontSize: 15,
        height: 1.35,
        color: c.text,
      ),
      bodySmall: TextStyle(
        letterSpacing: 0,
        fontSize: 14,
        height: 1.3,
        color: c.muted,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        minimumSize: const Size(64, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(
          letterSpacing: 0,
          fontFamily: 'AlbertSans',
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.text,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          letterSpacing: 0,
          fontFamily: 'AlbertSans',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.card,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: c.accentText, width: 2),
      ),
      errorMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
  );
}

extension Look on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  TextTheme get type => Theme.of(this).textTheme;

  /// The day or night version of a picture in assets/img.
  String art(String name) =>
      'assets/img/${name}_${colors.dark ? 'night' : 'day'}.webp';

  /// Colour of a title on top of a picture.
  Color get onArt => colors.dark ? Colors.white : skyInk;
}
