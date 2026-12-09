import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, ghost }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Widget child = isLoading
        ? SizedBox(
            width: compact ? 16 : 20,
            height: compact ? 16 : 20,
            child: CircularProgressIndicator(
              strokeWidth: compact ? 1.8 : 2,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 18 : 20),
                SizedBox(width: compact ? 6 : 8),
              ],
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: compact ? const TextStyle(fontSize: 12) : null,
                ),
              ),
            ],
          );

    final callback = isLoading ? null : onPressed;

    final ButtonStyle? compactStyle = compact
        ? const ButtonStyle(
            minimumSize: WidgetStatePropertyAll(Size(0, 42)),
            padding: WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          )
        : null;

    final Widget button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
          onPressed: callback,
          style: compactStyle,
          child: child,
        ),
      AppButtonVariant.secondary => OutlinedButton(
          onPressed: callback,
          style: compactStyle,
          child: child,
        ),
      AppButtonVariant.ghost => TextButton(
          onPressed: callback,
          style: compactStyle,
          child: child,
        ),
    };

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
