import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_colors.dart';
import '../constants/app_gradients.dart';

enum PulseButtonVariant { primary, secondary, outline, danger, success, ghost }

class PulseButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final PulseButtonVariant variant;
  final IconData? icon;
  final bool isIconTrailing;
  final bool isLoading;
  final double? width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool enableHaptic;

  const PulseButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = PulseButtonVariant.primary,
    this.icon,
    this.isIconTrailing = false,
    this.isLoading = false,
    this.width,
    this.height = 50,
    this.borderRadius = 14,
    this.padding,
    this.enableHaptic = true,
  });

  @override
  State<PulseButton> createState() => _PulseButtonState();
}

class _PulseButtonState extends State<PulseButton> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isDisabled = widget.onPressed == null || widget.isLoading;

    // Determine decoration based on variant
    BoxDecoration decoration;
    Color textColor;

    switch (widget.variant) {
      case PulseButtonVariant.primary:
        decoration = BoxDecoration(
          gradient: isDisabled
              ? LinearGradient(
                  colors: [
                    AppColors.primary.withAlpha(120),
                    AppColors.cyan.withAlpha(120),
                  ],
                )
              : AppGradients.primaryButton,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: _isHovered && !isDisabled
              ? [
                  BoxShadow(
                    color: AppColors.primary.withAlpha(140),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : [
                  BoxShadow(
                    color: AppColors.primary.withAlpha(80),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
        );
        textColor = Colors.white;
        break;

      case PulseButtonVariant.secondary:
        decoration = BoxDecoration(
          color: isDark ? AppColors.darkCardHover : AppColors.lightCardHover,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        );
        textColor = isDark
            ? AppColors.textDarkPrimary
            : AppColors.textLightPrimary;
        break;

      case PulseButtonVariant.outline:
        decoration = BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: _isHovered ? AppColors.cyan : AppColors.primary,
            width: 1.5,
          ),
        );
        textColor = isDark ? AppColors.cyanLight : AppColors.primaryDark;
        break;

      case PulseButtonVariant.danger:
        decoration = BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: [
            BoxShadow(
              color: AppColors.error.withAlpha(90),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
        textColor = Colors.white;
        break;

      case PulseButtonVariant.success:
        decoration = BoxDecoration(
          color: AppColors.success,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          boxShadow: [
            BoxShadow(
              color: AppColors.success.withAlpha(90),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        );
        textColor = Colors.white;
        break;

      case PulseButtonVariant.ghost:
        decoration = BoxDecoration(
          color: _isHovered
              ? (isDark
                    ? Colors.white.withAlpha(15)
                    : Colors.black.withAlpha(10))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        );
        textColor = isDark
            ? AppColors.textDarkSecondary
            : AppColors.textLightSecondary;
        break;
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: isDisabled
          ? SystemMouseCursors.forbidden
          : SystemMouseCursors.click,
      child: AnimatedScale(
        scale: _isPressed && !isDisabled
            ? 0.95
            : (_isHovered && !isDisabled ? 1.02 : 1.0),
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: widget.width,
          height: widget.height,
          decoration: decoration,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isDisabled
                  ? null
                  : () {
                      if (widget.enableHaptic) {
                        HapticFeedback.lightImpact();
                      }
                      widget.onPressed?.call();
                    },
              onHighlightChanged: (highlighted) {
                if (_isPressed != highlighted) {
                  setState(() => _isPressed = highlighted);
                }
              },
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Padding(
                padding:
                    widget.padding ??
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Center(
                  child: widget.isLoading
                      ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              textColor,
                            ),
                          ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null &&
                                !widget.isIconTrailing) ...[
                              Icon(widget.icon, size: 18, color: textColor),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  widget.text,
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: textColor,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                            ),
                            if (widget.icon != null &&
                                widget.isIconTrailing) ...[
                              const SizedBox(width: 6),
                              Icon(widget.icon, size: 18, color: textColor),
                            ],
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
