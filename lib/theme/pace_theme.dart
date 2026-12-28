import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Semantic design tokens matching the serene, minimalist Pace UI.
@immutable
class PaceColors extends ThemeExtension<PaceColors> {
  const PaceColors({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.divider,
    required this.border,
    required this.ink,
    required this.muted,
    required this.sage,
    required this.sageMist,
    required this.amber,
    required this.amberMist,
    required this.danger,
    required this.dangerMist,
    required this.ringTrack,
    required this.shadow,
    required this.isDark,
  });

  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color divider;
  final Color border;
  final Color ink;
  final Color muted;
  final Color sage;
  final Color sageMist;
  final Color amber;
  final Color amberMist;
  final Color danger;
  final Color dangerMist;
  final Color ringTrack;
  final Color shadow;
  final bool isDark;

  static const light = PaceColors(
    background: Color(0xFFFAF9F7),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF3F1EC),
    divider: Color(0xFFF0EDE7),
    border: Color(0xFFEAE6DE),
    ink: Color(0xFF1F2421),
    muted: Color(0xFF8A8984),
    sage: Color(0xFF5E8E75),
    sageMist: Color(0xFFE4EFE9),
    amber: Color(0xFFC59438),
    amberMist: Color(0xFFF5ECD7),
    danger: Color(0xFFC85F4F),
    dangerMist: Color(0xFFF7E4E0),
    ringTrack: Color(0xFFEBE8E1),
    shadow: Color(0x0D1F2421),
    isDark: false,
  );

  static const dark = PaceColors(
    background: Color(0xFF141715),
    surface: Color(0xFF1C201D),
    surfaceSubtle: Color(0xFF232824),
    divider: Color(0xFF262B27),
    border: Color(0xFF2C332E),
    ink: Color(0xFFF2F0EB),
    muted: Color(0xFF939892),
    sage: Color(0xFF7FB096),
    sageMist: Color(0xFF203028),
    amber: Color(0xFFD9AE5B),
    amberMist: Color(0xFF2F281C),
    danger: Color(0xFFDC7E6E),
    dangerMist: Color(0xFF33211E),
    ringTrack: Color(0xFF262D28),
    shadow: Color(0x33000000),
    isDark: true,
  );

  /// Derives a serene Material You palette harmonized with the Android 12+
  /// wallpaper accent while preserving Pace's crisp neutral readability.
  static PaceColors fromDynamicAccent(Color accent, {required bool isDark}) {
    final base = isDark ? dark : light;
    final hsl = HSLColor.fromColor(accent);
    final harmonized = hsl
        .withSaturation(hsl.saturation.clamp(0.22, isDark ? 0.45 : 0.48))
        .withLightness(isDark ? 0.68 : 0.42)
        .toColor();
    final mist = isDark
        ? Color.alphaBlend(
            harmonized.withValues(alpha: 0.22), const Color(0xFF1A1E1C))
        : Color.alphaBlend(
            harmonized.withValues(alpha: 0.14), const Color(0xFFFFFFFF));
    final bg = isDark
        ? Color.alphaBlend(
            harmonized.withValues(alpha: 0.03), const Color(0xFF131514))
        : Color.alphaBlend(
            harmonized.withValues(alpha: 0.025), const Color(0xFFFAF9F7));
    final subtle = isDark
        ? Color.alphaBlend(
            harmonized.withValues(alpha: 0.08), const Color(0xFF1E2220))
        : Color.alphaBlend(
            harmonized.withValues(alpha: 0.07), const Color(0xFFF3F1EC));
    final surface = isDark
        ? Color.alphaBlend(
            harmonized.withValues(alpha: 0.05), const Color(0xFF1B1F1D))
        : const Color(0xFFFFFFFF);
    final track = isDark
        ? Color.alphaBlend(
            harmonized.withValues(alpha: 0.10), const Color(0xFF222825))
        : Color.alphaBlend(
            harmonized.withValues(alpha: 0.08), const Color(0xFFEBE8E1));

    return base.copyWith(
      background: bg,
      surface: surface,
      surfaceSubtle: subtle,
      sage: harmonized,
      sageMist: mist,
      ringTrack: track,
    );
  }

  @override
  PaceColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? divider,
    Color? border,
    Color? ink,
    Color? muted,
    Color? sage,
    Color? sageMist,
    Color? amber,
    Color? amberMist,
    Color? danger,
    Color? dangerMist,
    Color? ringTrack,
    Color? shadow,
    bool? isDark,
  }) {
    return PaceColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      sage: sage ?? this.sage,
      sageMist: sageMist ?? this.sageMist,
      amber: amber ?? this.amber,
      amberMist: amberMist ?? this.amberMist,
      danger: danger ?? this.danger,
      dangerMist: dangerMist ?? this.dangerMist,
      ringTrack: ringTrack ?? this.ringTrack,
      shadow: shadow ?? this.shadow,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  PaceColors lerp(ThemeExtension<PaceColors>? other, double t) {
    if (other is! PaceColors) return this;
    return PaceColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      sageMist: Color.lerp(sageMist, other.sageMist, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberMist: Color.lerp(amberMist, other.amberMist, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerMist: Color.lerp(dangerMist, other.dangerMist, t)!,
      ringTrack: Color.lerp(ringTrack, other.ringTrack, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension PaceColorsContext on BuildContext {
  PaceColors get pace => Theme.of(this).extension<PaceColors>()!;
}

class PaceTheme {
  static const fontFamily = 'PlusJakartaSans';

  static TextStyle tabular(TextStyle base) => base.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static ThemeData build(PaceColors c) {
    final brightness = c.isDark ? Brightness.dark : Brightness.light;
    final baseText = TextTheme(
      displayLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 44,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.4,
        color: c.ink,
        height: 1.05,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      headlineMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 28,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.7,
        color: c.ink,
      ),
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        color: c.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: c.ink,
      ),
      titleSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: c.ink,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: c.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: c.ink,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: c.muted,
      ),
      labelSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: c.muted,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.divider,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.sage,
        onPrimary: c.isDark ? const Color(0xFF141715) : Colors.white,
        secondary: c.ink,
        onSecondary: c.background,
        error: c.danger,
        onError: Colors.white,
        surface: c.surface,
        onSurface: c.ink,
      ),
      textTheme: baseText,
      splashFactory: InkRipple.splashFactory,
      highlightColor: Colors.transparent,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle(c.isDark),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: c.background,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: c.sage,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return c.isDark ? const Color(0xFFB5B9B4) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.sage;
          return c.isDark ? const Color(0xFF2B312D) : const Color(0xFFE6E3DC);
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackOutlineWidth: const WidgetStatePropertyAll(0),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
    );
  }

  static SystemUiOverlayStyle overlayStyle(bool isDark) {
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }
}
