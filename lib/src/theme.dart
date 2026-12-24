import 'package:djong_flutter/djong_flutter.dart';
import 'package:flutter/widgets.dart';

/// Immutable color and typography tokens for the application UI.
@immutable
class DjongPalette {
  /// Primary page canvas background color.
  final Color background;

  /// Elevated card and panel surface color.
  final Color surface;

  /// Subtle recessed surface color for inputs and muted badges.
  final Color surfaceMuted;

  /// Hairline divider and container border color.
  final Color border;

  /// High-contrast foreground color for primary copy.
  final Color textPrimary;

  /// Reduced-contrast foreground color for metadata and subtitles.
  final Color textSecondary;

  /// Primary interactive accent color.
  final Color accent;

  /// Foreground color rendered on top of [accent].
  final Color accentForeground;

  /// Semantic color for successful or connected states.
  final Color success;

  /// Semantic color for warning or pending states.
  final Color warning;

  /// Semantic color for destructive or error states.
  final Color danger;

  /// Whether this palette represents dark mode.
  final bool isDark;

  /// Creates a [DjongPalette] with explicit design tokens.
  const DjongPalette({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.accent,
    required this.accentForeground,
    required this.success,
    required this.warning,
    required this.danger,
    required this.isDark,
  });

  /// Default light mode palette.
  static const DjongPalette light = DjongPalette(
    background: Color(0xFFF6F7F9),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEDF0F4),
    border: Color(0xFFD5DCE4),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF526071),
    accent: Color(0xFF1D4ED8),
    accentForeground: Color(0xFFFFFFFF),
    success: Color(0xFF15803D),
    warning: Color(0xFFB45309),
    danger: Color(0xFFB91C1C),
    isDark: false,
  );

  /// Default dark mode palette.
  static const DjongPalette dark = DjongPalette(
    background: Color(0xFF0F141B),
    surface: Color(0xFF171F2A),
    surfaceMuted: Color(0xFF202B3A),
    border: Color(0xFF2D3B4E),
    textPrimary: Color(0xFFF3F6FA),
    textSecondary: Color(0xFF9FB0C4),
    accent: Color(0xFF3B82F6),
    accentForeground: Color(0xFFFFFFFF),
    success: Color(0xFF22C55E),
    warning: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
    isDark: true,
  );
}

/// Reactive theme controller backed by [DjongSignal] and [DjongComputed].
class DjongThemeController {
  /// Reactive dark mode flag.
  final DjongSignal<bool> isDarkMode;

  /// Derived [DjongPalette] synchronized with [isDarkMode].
  late final DjongComputed<DjongPalette> palette;

  /// Creates a [DjongThemeController] with an optional initial [darkMode] state.
  DjongThemeController({bool darkMode = false})
      : isDarkMode = DjongSignal<bool>(darkMode) {
    palette = DjongComputed<DjongPalette>(
      <Listenable>[isDarkMode],
      () => isDarkMode.value ? DjongPalette.dark : DjongPalette.light,
    );
  }

  /// Toggles between light and dark mode.
  void toggle() {
    isDarkMode.value = !isDarkMode.value;
  }

  /// Sets dark mode explicitly to [enabled].
  void setDarkMode(bool enabled) {
    isDarkMode.value = enabled;
  }

  /// Releases reactive resources held by this controller.
  void dispose() {
    palette.dispose();
    isDarkMode.dispose();
  }
}
