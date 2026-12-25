import 'package:flutter/material.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class ButtonWidget extends StatelessWidget {
  final String buttonText;
  final VoidCallback? onPressed;
  final Color? buttonColor;
  final Color? textColor;
  final bool isLoading;

  const ButtonWidget({
    super.key,
    required this.buttonText,
    required this.onPressed,
    this.buttonColor,
    this.textColor,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveBackgroundColor = buttonColor ?? colorScheme.primary;
    final effectiveTextColor =
        textColor ??
        (buttonColor == null
            ? colorScheme.onPrimary
            : ThemeData.estimateBrightnessForColor(buttonColor!) ==
                  Brightness.dark
            ? colorScheme.surface
            : colorScheme.onSurface);
    final isDisabled = onPressed == null;

    return Semantics(
      button: true,
      enabled: !isDisabled && !isLoading,
      label: isLoading ? '$buttonText, loading' : buttonText,
      child: Container(
        decoration: BoxDecoration(
          color: isDisabled
              ? colorScheme.surfaceContainerHighest
              : effectiveBackgroundColor,
          borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
          border: Border.all(color: colorScheme.outline, width: 1.5),
          boxShadow: isDisabled ? [] : [BauhausDesign.shadowHard],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: isLoading ? null : onPressed,
            borderRadius: BorderRadius.circular(BauhausDesign.radiusMd),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              padding: const EdgeInsets.symmetric(
                horizontal: BauhausDesign.space6,
                vertical: BauhausDesign.space3,
              ),
              alignment: Alignment.center,
              child: isLoading
                  ? Semantics(
                      liveRegion: true,
                      label: 'Loading',
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            effectiveTextColor,
                          ),
                        ),
                      ),
                    )
                  : Text(
                      buttonText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TerminalTheme.display(
                        color: isDisabled
                            ? colorScheme.onSurfaceVariant
                            : effectiveTextColor,
                        weight: FontWeight.w600,
                        size: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
