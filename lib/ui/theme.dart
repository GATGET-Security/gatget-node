import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Semantic colors not covered by [ColorScheme].
@immutable
class GatgetColors extends ThemeExtension<GatgetColors> {
  const GatgetColors({
    required this.background,
    required this.card,
    required this.cardBorder,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.danger,
    required this.track,
    required this.terminalBackground,
    required this.terminalForeground,
  });

  final Color background;
  final Color card;
  final Color cardBorder;
  final Color textMuted;
  final Color success;
  final Color warning;
  final Color danger;

  /// Background of progress bars.
  final Color track;
  final Color terminalBackground;
  final Color terminalForeground;

  static const dark = GatgetColors(
    background: Color(0xFF0C1218),
    card: Color(0xFF141C25),
    cardBorder: Color(0xFF222D3A),
    textMuted: Color(0xFF8D9DB0),
    success: Color(0xFF3DD668),
    warning: Color(0xFFF5B544),
    danger: Color(0xFFFF6B6B),
    track: Color(0xFF26313F),
    terminalBackground: Color(0xFF0A0F16),
    terminalForeground: Color(0xFFE6EDF3),
  );

  static const light = GatgetColors(
    background: Color(0xFFEEF2F7),
    card: Color(0xFFFFFFFF),
    cardBorder: Color(0xFFDDE3EA),
    textMuted: Color(0xFF5C6B7C),
    success: Color(0xFF1F9D48),
    warning: Color(0xFFB97D00),
    danger: Color(0xFFD13A3A),
    track: Color(0xFFDCE3EC),
    terminalBackground: Color(0xFF0E1A2E),
    terminalForeground: Color(0xFFE6EDF3),
  );

  static GatgetColors of(BuildContext context) => Theme.of(context).extension<GatgetColors>() ?? dark;

  @override
  GatgetColors copyWith() => this;

  @override
  GatgetColors lerp(GatgetColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return GatgetColors(
      background: l(background, other.background),
      card: l(card, other.card),
      cardBorder: l(cardBorder, other.cardBorder),
      textMuted: l(textMuted, other.textMuted),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      track: l(track, other.track),
      terminalBackground: l(terminalBackground, other.terminalBackground),
      terminalForeground: l(terminalForeground, other.terminalForeground),
    );
  }
}

abstract final class AppTheme {
  static const radius = 16.0;
  static const pagePadding = EdgeInsets.fromLTRB(16, 4, 16, 24);

  /// Transparent system bars with icons that contrast with the background.
  static SystemUiOverlayStyle overlayStyle(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: brightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final g = isDark ? GatgetColors.dark : GatgetColors.light;
    final primary = isDark ? const Color(0xFF4DA3FF) : const Color(0xFF1660E8);
    final onSurface = isDark ? const Color(0xFFE7EDF4) : const Color(0xFF0E1620);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? const Color(0xFF04203F) : Colors.white,
      primaryContainer: isDark ? const Color(0xFF173A63) : const Color(0xFFDCE8FD),
      onPrimaryContainer: isDark ? const Color(0xFFD4E6FF) : const Color(0xFF0A3A8C),
      secondary: primary,
      onSecondary: isDark ? const Color(0xFF04203F) : Colors.white,
      secondaryContainer: isDark ? const Color(0xFF1C3350) : const Color(0xFFDCE8FD),
      onSecondaryContainer: isDark ? const Color(0xFFD4E6FF) : const Color(0xFF0A3A8C),
      tertiary: g.success,
      onTertiary: Colors.white,
      error: g.danger,
      onError: Colors.white,
      errorContainer: isDark ? const Color(0xFF4A1F22) : const Color(0xFFFBE3E3),
      onErrorContainer: isDark ? const Color(0xFFFFDAD6) : const Color(0xFF5C1111),
      surface: g.card,
      onSurface: onSurface,
      onSurfaceVariant: g.textMuted,
      surfaceContainerLowest: g.background,
      surfaceContainerLow: g.card,
      surfaceContainer: g.card,
      surfaceContainerHigh: isDark ? const Color(0xFF1A2430) : const Color(0xFFF5F8FB),
      surfaceContainerHighest: isDark ? const Color(0xFF212C39) : const Color(0xFFE9EEF4),
      outline: isDark ? const Color(0xFF3A4757) : const Color(0xFFC3CCD6),
      outlineVariant: g.cardBorder,
      inverseSurface: isDark ? const Color(0xFFE7EDF4) : const Color(0xFF1A2430),
      onInverseSurface: isDark ? const Color(0xFF141C25) : const Color(0xFFE7EDF4),
      inversePrimary: isDark ? const Color(0xFF1660E8) : const Color(0xFF4DA3FF),
      shadow: Colors.black,
      scrim: Colors.black,
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: g.background,
      canvasColor: g.background,
      extensions: [g],
      visualDensity: VisualDensity.standard,
    );
    final text = base.textTheme.apply(bodyColor: onSurface, displayColor: onSurface);

    return base.copyWith(
      textTheme: text.copyWith(
        headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        titleSmall: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: g.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 52,
        titleTextStyle: text.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        systemOverlayStyle: overlayStyle(brightness),
      ),
      cardTheme: CardThemeData(
        color: g.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: g.cardBorder),
        ),
      ),
      dividerTheme: DividerThemeData(color: g.cardBorder, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF10171F) : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontSize: 12.5,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? primary : g.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(size: 22, color: states.contains(WidgetState.selected) ? primary : g.textMuted),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: g.card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: g.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: g.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          side: BorderSide(color: g.cardBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: g.card,
        selectedColor: scheme.primaryContainer,
        side: BorderSide(color: g.cardBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        labelStyle: text.labelLarge?.copyWith(color: onSurface, fontWeight: FontWeight.w500),
        showCheckmark: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: g.card,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: g.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary, linearTrackColor: g.cardBorder),
      listTileTheme: ListTileThemeData(
        iconColor: onSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        subtitleTextStyle: text.bodyMedium?.copyWith(color: g.textMuted, fontSize: 13.5),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primary : null),
      ),
    );
  }
}
