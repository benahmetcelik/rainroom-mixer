import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';

/// Design system: Material 3 (design-packs/systems/material3), theme "rain-slate" from
/// design-packs/colors/app-themes.json, font Manrope + Noto Sans Arabic fallback, Material Symbols Rounded
/// (Icons.*_rounded). Every colour, radius and font of the app lives here; widgets read roles from the theme.
///
/// app-core v0.1.x screens (settings, parental gate) import package:flutter/material.dart, so the app stays on the
/// SDK Material 3 classes and uses FlexColorScheme 8 (the last major built on them) as the theme builder.
abstract final class AppTheme {
  static const String font = 'Manrope';
  static const List<String> fallback = <String>['NotoSansArabic'];

  /// One radius for buttons, cards, inputs and chips; sheets and dialogs use the larger one.
  static const double radius = 16;
  static const double sheetRadius = 28;

  static const FlexSubThemesData _sub = FlexSubThemesData(
    defaultRadius: radius,
    interactionEffects: true,
    tintedDisabledControls: true,
    inputDecoratorIsFilled: true,
    inputDecoratorBorderType: FlexInputBorderType.outline,
    inputDecoratorUnfocusedHasBorder: false,
    navigationBarLabelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    appBarScrolledUnderElevation: 2,
    bottomSheetRadius: sheetRadius,
    dialogRadius: sheetRadius,
    alignedDropdown: true,
    sliderTrackHeight: 6,
    sliderValueTinted: true,
  );

  // rain-slate light
  static final ColorScheme lightScheme = _scheme(
    Brightness.light,
    primary: const Color(0xFF3E63DD),
    onPrimary: const Color(0xFFFFFFFF),
    secondary: const Color(0xFF107D98),
    onSecondary: const Color(0xFFFFFFFF),
    surface: const Color(0xFFFFFFFF),
    surfaceVariant: const Color(0xFFF0F0F3),
    outline: const Color(0xFF8B8D98),
    outlineVariant: const Color(0xFFE0E1E6),
    text: const Color(0xFF18191B),
    textMuted: const Color(0xFF696E77),
    error: const Color(0xFFDC2626),
  );

  // rain-slate dark (the app's default look: it is used at bedtime)
  static final ColorScheme darkScheme = _scheme(
    Brightness.dark,
    primary: const Color(0xFF8DA4EF),
    onPrimary: const Color(0xFF111113),
    secondary: const Color(0xFF23AFD0),
    onSecondary: const Color(0xFF111113),
    surface: const Color(0xFF111113),
    surfaceVariant: const Color(0xFF18191B),
    outline: const Color(0xFF5A6169),
    outlineVariant: const Color(0xFF212225),
    text: const Color(0xFFF9F9FB),
    textMuted: const Color(0xFF80838D),
    error: const Color(0xFFF87171),
  );

  static const StatusColors lightStatus = StatusColors(success: Color(0xFF15803D), warn: Color(0xFFB45309));
  static const StatusColors darkStatus = StatusColors(success: Color(0xFF4ADE80), warn: Color(0xFFFBBF24));

  static ColorScheme _scheme(
    Brightness b, {
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color onSecondary,
    required Color surface,
    required Color surfaceVariant,
    required Color outline,
    required Color outlineVariant,
    required Color text,
    required Color textMuted,
    required Color error,
  }) {
    final seeded = ColorScheme.fromSeed(seedColor: primary, brightness: b, dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot);
    return seeded.copyWith(
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: onSecondary,
      surface: surface,
      onSurface: text,
      onSurfaceVariant: textMuted,
      surfaceContainerHighest: surfaceVariant,
      outline: outline,
      outlineVariant: outlineVariant,
      error: error,
    );
  }

  static ThemeData light() => _finish(FlexThemeData.light(
        colorScheme: lightScheme,
        subThemesData: _sub,
        fontFamily: font,
        fontFamilyFallback: fallback,
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        extensions: const <ThemeExtension<dynamic>>[lightStatus],
      ));

  static ThemeData dark() => _finish(FlexThemeData.dark(
        colorScheme: darkScheme,
        subThemesData: _sub,
        fontFamily: font,
        fontFamilyFallback: fallback,
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,
        extensions: const <ThemeExtension<dynamic>>[darkStatus],
      ));

  /// Layer sliders step in 5 % (haptic ticks) but draw no tick dots: a calm, continuous track.
  static ThemeData _finish(ThemeData t) =>
      t.copyWith(sliderTheme: t.sliderTheme.copyWith(tickMarkShape: SliderTickMarkShape.noTickMark));
}

/// Spacing scale (Material 3 guide): nothing else is used for paddings and gaps.
abstract final class Gap {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24, xxl = 32, xxxl = 48;
}

class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({required this.success, required this.warn});
  final Color success;
  final Color warn;

  @override
  StatusColors copyWith({Color? success, Color? warn}) => StatusColors(success: success ?? this.success, warn: warn ?? this.warn);

  @override
  StatusColors lerp(StatusColors? other, double t) => other == null
      ? this
      : StatusColors(success: Color.lerp(success, other.success, t)!, warn: Color.lerp(warn, other.warn, t)!);
}
