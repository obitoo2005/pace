import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic colour tokens for the Pure Swiss Minimal Pace design system.
///
/// The visual language is deliberately monochrome: pure white canvas, ink
/// typography, hairline rules and a single restrained positive-green pill.
@immutable
class PaceColors extends ThemeExtension<PaceColors> {
  const PaceColors({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.divider,
    required this.border,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.mutedSoft,
    required this.sage,
    required this.sageMist,
    required this.amber,
    required this.amberMist,
    required this.danger,
    required this.dangerMist,
    required this.positive,
    required this.positiveMist,
    required this.ringTrack,
    required this.shadow,
    required this.cardStart,
    required this.cardEnd,
    required this.cardText,
    required this.cardMuted,
    required this.isDark,
  });

  /// Page canvas.
  final Color background;

  /// Card / sheet / dialog surface.
  final Color surface;

  /// Secondary surface for segmented tracks, avatars and tiny pills.
  final Color surfaceSubtle;

  /// Hairline separators and chart grid lines.
  final Color divider;

  /// Hairline borders around flat cards and controls.
  final Color border;

  /// Primary text, active icons and ink buttons.
  final Color ink;

  /// Matte obsidian used for monochrome icon tiles and virtual cards.
  final Color inkSoft;

  /// Secondary copy, labels and inactive icons.
  final Color muted;

  /// Tertiary hints, placeholders and inactive dock icons.
  final Color mutedSoft;

  /// Legacy semantic accent kept for compatibility: maps to primary ink.
  final Color sage;

  /// Legacy soft accent: maps to the whisper-gray secondary surface.
  final Color sageMist;

  /// Warning text (kept neutral in the Swiss palette).
  final Color amber;

  final Color amberMist;

  /// Destructive / over-budget states.
  final Color danger;

  final Color dangerMist;

  /// The only chromatic accent: positive delta pills.
  final Color positive;

  final Color positiveMist;

  /// Progress tracks, disabled tracks and bar chart inactive fills.
  final Color ringTrack;

  /// Whisper-soft floating shadows.
  final Color shadow;

  /// Matte obsidian virtual card gradient start.
  final Color cardStart;

  /// Matte obsidian virtual card gradient end.
  final Color cardEnd;

  /// Crisp white/silver text on the virtual card.
  final Color cardText;

  /// Muted silver text on the virtual card.
  final Color cardMuted;

  final bool isDark;

  static const light = PaceColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF5F6F8),
    divider: Color(0xFFE5E7EB),
    border: Color(0xFFE5E7EB),
    ink: Color(0xFF111111),
    inkSoft: Color(0xFF1C1C1E),
    muted: Color(0xFF71717A),
    mutedSoft: Color(0xFF9CA3AF),
    sage: Color(0xFF111111),
    sageMist: Color(0xFFF5F6F8),
    amber: Color(0xFF52525B),
    amberMist: Color(0xFFF5F6F8),
    danger: Color(0xFFB42318),
    dangerMist: Color(0xFFFEF2F2),
    positive: Color(0xFF1B7A43),
    positiveMist: Color(0xFFE8F5EC),
    ringTrack: Color(0xFFE5E7EB),
    shadow: Color(0x14000000),
    cardStart: Color(0xFF141416),
    cardEnd: Color(0xFF232326),
    cardText: Color(0xFFFFFFFF),
    cardMuted: Color(0xFFA1A1AA),
    isDark: false,
  );

  static const dark = PaceColors(
    background: Color(0xFF0B0B0D),
    surface: Color(0xFF121214),
    surfaceSubtle: Color(0xFF1A1A1D),
    divider: Color(0xFF26262A),
    border: Color(0xFF2A2A2F),
    ink: Color(0xFFF4F4F5),
    inkSoft: Color(0xFF1C1C1E),
    muted: Color(0xFFA1A1AA),
    mutedSoft: Color(0xFF71717A),
    sage: Color(0xFFF4F4F5),
    sageMist: Color(0xFF1A1A1D),
    amber: Color(0xFFD4D4D8),
    amberMist: Color(0xFF1A1A1D),
    danger: Color(0xFFF97066),
    dangerMist: Color(0xFF2A1414),
    positive: Color(0xFF5DD39E),
    positiveMist: Color(0xFF11271A),
    ringTrack: Color(0xFF232327),
    shadow: Color(0x66000000),
    cardStart: Color(0xFF141416),
    cardEnd: Color(0xFF232326),
    cardText: Color(0xFFFFFFFF),
    cardMuted: Color(0xFFA1A1AA),
    isDark: true,
  );

  /// Dynamic colour stays parked on the Swiss monochrome palette so a
  /// wallpaper accent can never reintroduce indigo / neon into the UI.
  static PaceColors fromDynamicAccent(Color accent, {required bool isDark}) {
    return isDark ? dark : light;
  }

  @override
  PaceColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? divider,
    Color? border,
    Color? ink,
    Color? inkSoft,
    Color? muted,
    Color? mutedSoft,
    Color? sage,
    Color? sageMist,
    Color? amber,
    Color? amberMist,
    Color? danger,
    Color? dangerMist,
    Color? positive,
    Color? positiveMist,
    Color? ringTrack,
    Color? shadow,
    Color? cardStart,
    Color? cardEnd,
    Color? cardText,
    Color? cardMuted,
    bool? isDark,
  }) {
    return PaceColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      muted: muted ?? this.muted,
      mutedSoft: mutedSoft ?? this.mutedSoft,
      sage: sage ?? this.sage,
      sageMist: sageMist ?? this.sageMist,
      amber: amber ?? this.amber,
      amberMist: amberMist ?? this.amberMist,
      danger: danger ?? this.danger,
      dangerMist: dangerMist ?? this.dangerMist,
      positive: positive ?? this.positive,
      positiveMist: positiveMist ?? this.positiveMist,
      ringTrack: ringTrack ?? this.ringTrack,
      shadow: shadow ?? this.shadow,
      cardStart: cardStart ?? this.cardStart,
      cardEnd: cardEnd ?? this.cardEnd,
      cardText: cardText ?? this.cardText,
      cardMuted: cardMuted ?? this.cardMuted,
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
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      mutedSoft: Color.lerp(mutedSoft, other.mutedSoft, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      sageMist: Color.lerp(sageMist, other.sageMist, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberMist: Color.lerp(amberMist, other.amberMist, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerMist: Color.lerp(dangerMist, other.dangerMist, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      positiveMist: Color.lerp(positiveMist, other.positiveMist, t)!,
      ringTrack: Color.lerp(ringTrack, other.ringTrack, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      cardStart: Color.lerp(cardStart, other.cardStart, t)!,
      cardEnd: Color.lerp(cardEnd, other.cardEnd, t)!,
      cardText: Color.lerp(cardText, other.cardText, t)!,
      cardMuted: Color.lerp(cardMuted, other.cardMuted, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension PaceColorsContext on BuildContext {
  PaceColors get pace => Theme.of(this).extension<PaceColors>()!;
}

/// 4-pt spacing scale with a 22 px horizontal screen gutter.
class PaceSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 40;
  static const double screenH = 22;
}

/// Corner radii used across cards, sheets, pills and icon tiles.
class PaceRadii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double pill = 999;
}

/// Shadows are intentionally scarce: only the floating dock and virtual card
/// receive a whisper-soft lift.
class PaceShadows {
  static List<BoxShadow> dock(bool isDark) => isDark
      ? const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x0F111111),
            blurRadius: 28,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x0A111111),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ];

  static List<BoxShadow> card(bool isDark) => isDark
      ? const [
          BoxShadow(
            color: Color(0x40000000),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x14111111),
            blurRadius: 30,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: Color(0x08111111),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ];
}

/// Type scale and shared text helpers. Money, percentages and keypad digits
/// always use tabular figures for steady alignment.
class PaceTheme {
  static const fontFamily = 'Geist';

  static Color mint(bool isDark) =>
      isDark ? const Color(0xFF5DD39E) : const Color(0xFF1B7A43);

  static Color mintMist(bool isDark) =>
      isDark ? const Color(0xFF11271A) : const Color(0xFFE8F5EC);

  static TextStyle tabular(TextStyle? base) => (base ?? const TextStyle())
      .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextTheme textTheme(PaceColors c) {
    TextStyle style({
      required double size,
      required FontWeight weight,
      Color? color,
      double? height,
      double? letterSpacing,
      bool tabular = false,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        color: color ?? c.ink,
        height: height,
        letterSpacing: letterSpacing,
        fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
      );
    }

    return TextTheme(
      displayLarge: style(
        size: 44,
        weight: FontWeight.w700,
        height: 1.02,
        letterSpacing: -1.8,
        tabular: true,
      ),
      displayMedium: style(
        size: 36,
        weight: FontWeight.w700,
        height: 1.04,
        letterSpacing: -1.2,
        tabular: true,
      ),
      displaySmall: style(
        size: 30,
        weight: FontWeight.w700,
        height: 1.08,
        letterSpacing: -0.8,
        tabular: true,
      ),
      headlineLarge: style(
        size: 30,
        weight: FontWeight.w700,
        height: 1.12,
        letterSpacing: -0.8,
      ),
      headlineMedium: style(
        size: 28,
        weight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -0.8,
      ),
      headlineSmall: style(
        size: 22,
        weight: FontWeight.w700,
        height: 1.16,
        letterSpacing: -0.4,
      ),
      titleLarge: style(
        size: 18,
        weight: FontWeight.w600,
        height: 1.22,
        letterSpacing: -0.2,
      ),
      titleMedium: style(
        size: 16,
        weight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.15,
      ),
      titleSmall: style(
        size: 14,
        weight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.1,
      ),
      bodyLarge: style(size: 15, weight: FontWeight.w500, height: 1.35),
      bodyMedium: style(size: 14, weight: FontWeight.w400, height: 1.4),
      bodySmall: style(
        size: 12.5,
        weight: FontWeight.w500,
        height: 1.35,
        color: c.muted,
      ),
      labelLarge: style(size: 14, weight: FontWeight.w600, height: 1.2),
      labelMedium: style(
        size: 12,
        weight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.2,
      ),
      labelSmall: style(
        size: 11,
        weight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 1.0,
        color: c.muted,
      ),
    );
  }

  static ThemeData build(PaceColors c) {
    final brightness = c.isDark ? Brightness.dark : Brightness.light;
    final baseText = textTheme(c);
    final onInk = c.isDark ? const Color(0xFF0B0B0D) : Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      dividerColor: c.divider,
      splashFactory: InkRipple.splashFactory,
      highlightColor: Colors.transparent,
      splashColor: c.ink.withValues(alpha: 0.04),
      hoverColor: c.ink.withValues(alpha: 0.03),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: c.ink,
        onPrimary: onInk,
        secondary: c.ink,
        onSecondary: onInk,
        error: c.danger,
        onError: Colors.white,
        surface: c.surface,
        onSurface: c.ink,
      ),
      textTheme: baseText,
      iconTheme: IconThemeData(color: c.ink, size: 22),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: IconThemeData(color: c.ink, size: 21),
        titleTextStyle: baseText.headlineSmall,
        systemOverlayStyle: overlayStyle(c.isDark),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        modalBackgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(PaceRadii.xxl),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PaceRadii.xl),
        ),
        titleTextStyle: baseText.titleLarge,
        contentTextStyle: baseText.bodyMedium?.copyWith(color: c.muted),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.isDark
            ? const Color(0xFFF4F4F5)
            : const Color(0xFF111111),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          color: c.isDark ? const Color(0xFF111111) : Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: c.isDark ? const Color(0xFF111111) : Colors.white,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceSubtle,
        hintStyle: baseText.bodyMedium?.copyWith(color: c.mutedSoft),
        labelStyle: baseText.bodySmall,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PaceRadii.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PaceRadii.md),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(PaceRadii.md),
          borderSide: BorderSide(color: c.ink, width: 1.2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.ink,
          foregroundColor: onInk,
          disabledBackgroundColor: c.surfaceSubtle,
          disabledForegroundColor: c.mutedSoft,
          elevation: 0,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.1,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          side: BorderSide(color: c.border),
          minimumSize: const Size(64, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
          shape: const StadiumBorder(),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: c.ink),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceSubtle,
        selectedColor: c.ink,
        side: BorderSide.none,
        labelStyle: baseText.labelMedium?.copyWith(color: c.ink),
        secondaryLabelStyle: baseText.labelMedium?.copyWith(color: onInk),
        shape: const StadiumBorder(),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return c.isDark ? const Color(0xFF111111) : Colors.white;
          }
          return c.isDark ? const Color(0xFFA1A1AA) : Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.ink;
          return c.isDark ? const Color(0xFF2A2A2F) : const Color(0xFFE5E7EB);
        }),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackOutlineWidth: const WidgetStatePropertyAll(0),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.ink,
        inactiveTrackColor: c.ringTrack,
        thumbColor: c.ink,
        overlayColor: c.ink.withValues(alpha: 0.06),
        trackHeight: 2,
        disabledActiveTrackColor: c.mutedSoft,
        disabledInactiveTrackColor: c.divider,
        disabledThumbColor: c.mutedSoft,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.muted,
        textColor: c.ink,
        shape: const RoundedRectangleBorder(),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: c.surface,
        headerForegroundColor: c.ink,
        dividerColor: c.divider,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PaceRadii.xl),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: c.surface,
        dialBackgroundColor: c.surfaceSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(PaceRadii.xl),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      extensions: [c],
    );
  }

  static SystemUiOverlayStyle overlayStyle(bool isDark) {
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    );
  }
}
