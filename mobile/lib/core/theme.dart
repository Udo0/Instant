import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Light or dark look, chosen by the user in the profile settings.
enum AppThemeMode { light, dark }

/// One full set of colours. [AppColors] reads from the active one.
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.primary,
    required this.primaryDeep,
    required this.primarySoft,
    required this.ink,
    required this.muted,
    required this.line,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.shadow,
  });

  final Brightness brightness;
  final Color primary;
  final Color primaryDeep;
  final Color primarySoft;
  final Color ink;
  final Color muted;
  final Color line;
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color shadow;

  /// White background, violet accent.
  static const light = AppPalette(
    brightness: Brightness.light,
    primary: Color(0xFF6D4AFF),
    primaryDeep: Color(0xFF4B2FD6),
    primarySoft: Color(0x1A6D4AFF),
    ink: Color(0xFF14142B),
    muted: Color(0xFF7A7F9A),
    line: Color(0xFFE7E8F1),
    bg: Color(0xFFF5F6FB),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEFF0F7),
    shadow: Color(0x0F14142B),
  );

  /// Near-black background, lighter violet so it stays readable.
  static const dark = AppPalette(
    brightness: Brightness.dark,
    primary: Color(0xFF8B6CFF),
    primaryDeep: Color(0xFF6D4AFF),
    primarySoft: Color(0x2E8B6CFF),
    ink: Color(0xFFF3F4F8),
    muted: Color(0xFF9097AD),
    line: Color(0xFF2A2F3D),
    bg: Color(0xFF0E1016),
    surface: Color(0xFF181B24),
    surface2: Color(0xFF232734),
    shadow: Color(0x66000000),
  );

  static AppPalette of(AppThemeMode mode) =>
      mode == AppThemeMode.dark ? dark : light;
}

/// App colours. These are getters over the active [AppPalette], so they are
/// not compile-time constants: don't use them inside `const` expressions.
class AppColors {
  static AppPalette _p = AppPalette.light;

  /// Switches the active palette. Call [buildTheme] afterwards.
  static void use(AppPalette palette) => _p = palette;

  static bool get isDark => _p.brightness == Brightness.dark;

  static Color get primary => _p.primary;
  static Color get primaryDeep => _p.primaryDeep;
  static const onPrimary = Color(0xFFFFFFFF); // white text/icons on violet
  static const onPrimaryMuted = Color(0xCCFFFFFF);
  static const onPrimaryFaint = Color(0x40FFFFFF);
  static Color get primarySoft => _p.primarySoft;
  static const bolt = Color(0xFFFFB400);
  static Color get ink => _p.ink;
  static Color get muted => _p.muted;
  static Color get line => _p.line;
  static Color get bg => _p.bg;
  static Color get surface => _p.surface;
  static Color get surface2 => _p.surface2;
  static const danger = Color(0xFFEF4444);
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);

  static LinearGradient get brandGradient => LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: [_p.primaryDeep, const Color(0xFFA855F7)],
      );

  /// Soft shadow used under cards and floating bars.
  static List<BoxShadow> get softShadow => [
        BoxShadow(color: _p.shadow, blurRadius: 20, offset: const Offset(0, 8)),
      ];

  /// Status / navigation bar icons that match the active palette.
  static SystemUiOverlayStyle get systemUi => SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: _p.surface,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      );
}

const kRadius = 22.0;

/// Builds the Material theme from the active palette (see [AppColors.use]).
ThemeData buildTheme() {
  final brightness = AppColors.isDark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: brightness,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    secondary: AppColors.bolt,
    onSecondary: AppColors.ink,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerHighest: AppColors.surface2,
    outline: AppColors.line,
    outlineVariant: AppColors.line,
    error: AppColors.danger,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
  );

  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: c, width: w),
      );

  final font = GoogleFonts.tajawalTextTheme(base.textTheme)
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

  return base.copyWith(
    textTheme: font,
    dividerTheme: DividerThemeData(color: AppColors.line, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: AppColors.primary),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: AppColors.muted, width: 1.5),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      foregroundColor: AppColors.ink,
      systemOverlayStyle: AppColors.systemUi,
      titleTextStyle: GoogleFonts.tajawal(
          fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.ink),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadius),
        side: BorderSide(color: AppColors.line),
      ),
    ),
    listTileTheme: ListTileThemeData(iconColor: AppColors.muted),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: TextStyle(color: AppColors.muted),
      prefixIconColor: AppColors.muted,
      border: border(AppColors.line),
      enabledBorder: border(AppColors.line),
      focusedBorder: border(AppColors.primary, 1.8),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger, 1.8),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        disabledBackgroundColor: AppColors.surface2,
        disabledForegroundColor: AppColors.muted,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: GoogleFonts.tajawal(fontWeight: FontWeight.w800, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        side: BorderSide(color: AppColors.line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      elevation: 0,
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.primarySoft,
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.primary
              : AppColors.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => GoogleFonts.tajawal(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: states.contains(WidgetState.selected) ? AppColors.primary : AppColors.muted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      contentTextStyle: GoogleFonts.tajawal(color: AppColors.surface, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
