import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

enum ButtonType { primary, secondary, danger, ghost }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final ButtonType type;
  final bool isLoading;
  final bool isFullWidth;
  final IconData? icon;
  final double? height;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.type = ButtonType.primary,
    this.isLoading = false,
    this.isFullWidth = true,
    this.icon,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color bgColor = switch (type) {
      ButtonType.primary   => AppColors.primary,
      ButtonType.secondary => AppColors.surfaceVariant,
      ButtonType.danger    => AppColors.accentRed,
      ButtonType.ghost     => Colors.transparent,
    };

    Color fgColor = switch (type) {
      ButtonType.primary   => AppColors.white,
      ButtonType.secondary => AppColors.textPrimary,
      ButtonType.danger    => AppColors.white,
      ButtonType.ghost     => AppColors.primary,
    };

    Widget child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: fgColor,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: fgColor),
                const SizedBox(width: 8),
              ],
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(color: fgColor),
              ),
            ],
          );

    final button = SizedBox(
      height: height ?? 48,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          disabledBackgroundColor: bgColor.withOpacity(0.6),
          elevation: type == ButtonType.ghost ? 0 : 0,
          side: type == ButtonType.ghost
              ? const BorderSide(color: AppColors.primary)
              : null,
        ),
        child: child,
      ),
    );

    return isFullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}