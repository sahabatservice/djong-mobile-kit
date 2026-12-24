import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Visual style variants for [DjongButton].
enum DjongButtonVariant {
  /// High-emphasis primary action style.
  primary,

  /// Neutral bordered secondary action style.
  secondary,

  /// Destructive action style.
  danger,
}

/// Accessible button built purely on `package:flutter/widgets.dart`.
class DjongButton extends StatelessWidget {
  /// Visible text label for the button.
  final String label;

  /// Callback invoked when the button is tapped.
  final VoidCallback? onPressed;

  /// Active color palette.
  final DjongPalette palette;

  /// Visual button variant.
  final DjongButtonVariant variant;

  /// Whether the button should expand horizontally to fill available width.
  final bool expand;

  /// Creates a [DjongButton].
  const DjongButton({
    super.key,
    required this.label,
    required this.palette,
    this.onPressed,
    this.variant = DjongButtonVariant.primary,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final Color background;
    final Color foreground;
    final Color borderColor;

    switch (variant) {
      case DjongButtonVariant.primary:
        background = enabled ? palette.accent : palette.accent.withAlpha(115);
        foreground = palette.accentForeground;
        borderColor = background;
        break;
      case DjongButtonVariant.secondary:
        background = palette.surfaceMuted;
        foreground = enabled ? palette.textPrimary : palette.textSecondary;
        borderColor = palette.border;
        break;
      case DjongButtonVariant.danger:
        background = enabled ? palette.danger : palette.danger.withAlpha(115);
        foreground = palette.accentForeground;
        borderColor = background;
        break;
    }

    final child = Container(
      width: expand ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: MouseRegion(
          cursor:
              enabled ? SystemMouseCursors.click : SystemMouseCursors.forbidden,
          child: child,
        ),
      ),
    );
  }
}

/// Accessible text input built purely with [EditableText].
class DjongTextField extends StatelessWidget {
  /// Field label rendered above the input box.
  final String label;

  /// Placeholder hint displayed when the controller text is empty.
  final String placeholder;

  /// Text editing controller bound to the input.
  final TextEditingController controller;

  /// Focus node managing keyboard focus.
  final FocusNode focusNode;

  /// Active color palette.
  final DjongPalette palette;

  /// Whether input characters are obscured (for passwords).
  final bool obscureText;

  /// Keyboard input type hint.
  final TextInputType keyboardType;

  /// Optional callback invoked when the user submits the field.
  final ValueChanged<String>? onSubmitted;

  /// Creates a [DjongTextField].
  const DjongTextField({
    super.key,
    required this.label,
    required this.placeholder,
    required this.controller,
    required this.focusNode,
    required this.palette,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: focusNode.requestFocus,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: palette.border),
            ),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (
                BuildContext context,
                TextEditingValue value,
                Widget? _,
              ) {
                return Stack(
                  alignment: Alignment.centerLeft,
                  children: <Widget>[
                    if (value.text.isEmpty)
                      IgnorePointer(
                        child: Text(
                          placeholder,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    EditableText(
                      controller: controller,
                      focusNode: focusNode,
                      obscureText: obscureText,
                      keyboardType: keyboardType,
                      onSubmitted: onSubmitted,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 14,
                      ),
                      cursorColor: palette.accent,
                      backgroundCursorColor: palette.border,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Surface container with border and standard padding.
class DjongCard extends StatelessWidget {
  /// Content rendered inside the card.
  final Widget child;

  /// Active color palette.
  final DjongPalette palette;

  /// Internal spacing around [child].
  final EdgeInsetsGeometry padding;

  /// Creates a [DjongCard].
  const DjongCard({
    super.key,
    required this.child,
    required this.palette,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
  }
}

/// Compact pill badge for status labels and event categories.
class DjongBadge extends StatelessWidget {
  /// Text displayed inside the badge.
  final String label;

  /// Foreground text color.
  final Color color;

  /// Background fill color.
  final Color backgroundColor;

  /// Creates a [DjongBadge].
  const DjongBadge({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
