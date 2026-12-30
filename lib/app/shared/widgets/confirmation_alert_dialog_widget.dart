import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class ConfirmationAlertDialog extends StatefulWidget {
  final String title;
  final String content;
  final VoidCallback confirmAction;
  final String? cancelText;
  final String? confirmText;
  final Color? confirmColor;

  const ConfirmationAlertDialog({
    super.key,
    required this.title,
    required this.content,
    required this.confirmAction,
    this.cancelText,
    this.confirmText,
    this.confirmColor,
  });

  @override
  State<ConfirmationAlertDialog> createState() =>
      _ConfirmationAlertDialogState();
}

class _ConfirmationAlertDialogState extends State<ConfirmationAlertDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        final colorScheme = Theme.of(context).colorScheme;
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.all(BauhausDesign.space4),
              child: SafeArea(
                child: SingleChildScrollView(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 400),
                    padding: const EdgeInsets.all(BauhausDesign.space6),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(
                        BauhausDesign.radiusMd,
                      ),
                      border: Border.all(color: colorScheme.outline, width: 2),
                      boxShadow: const [],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Icon — squared Bauhaus block, no circles
                        Semantics(
                          label: 'Confirmation',
                          child: Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              // Must stay fully opaque: `shadowHardSm` is an
                              // opaque black shadow with no blur, so any
                              // translucency here lets it show through and the
                              // tile renders black in light mode.
                              color:
                                  widget.confirmColor ??
                                  TerminalTheme.primaryFor(context),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 2,
                              ),
                              boxShadow: const [],
                            ),
                            child: Icon(
                              Icons.help_outline,
                              size: 32,
                              color: BauhausDesign.readableOnColor(
                                widget.confirmColor ??
                                    TerminalTheme.primaryFor(context),
                              ),
                              semanticLabel: 'Confirmation',
                            ),
                          ),
                        ),
                        const SizedBox(height: BauhausDesign.space6),

                        // Title
                        Text(
                          widget.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: BauhausDesign.getTextTheme(context)
                              .headlineSmall
                              ?.copyWith(
                                color: colorScheme.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: BauhausDesign.space3),

                        // Content
                        Text(
                          widget.content,
                          style: BauhausDesign.getTextTheme(context).bodyLarge
                              ?.copyWith(
                                color:
                                    colorScheme.onSurface, // Requested textDark
                                height: 1.5,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: BauhausDesign.space6),

                        // Buttons
                        Row(
                          children: [
                            // Cancel button
                            Expanded(
                              child: BauhausActionButton(
                                text: widget.cancelText ?? 'Cancel',
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.of(context).pop();
                                },
                                variant: BauhausActionVariant.secondary,
                                isFullWidth: true,
                              ),
                            ),
                            const SizedBox(width: BauhausDesign.space4),
                            // Confirm button
                            Expanded(
                              child: BauhausActionButton(
                                text: widget.confirmText ?? 'Confirm',
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  widget.confirmAction();
                                },
                                backgroundColor: widget.confirmColor,
                                // If confirmColor is provided, we use it as background,
                                // otherwise variant defaults to primary in the widget logic
                                // if we don't pass backgroundColor, but passing it explicitly overrides.
                                // If widget.confirmColor is null, let's stick to primary variant logic inside BauhausActionButton
                                // by not passing it if null, but here we can pass it.
                                variant: BauhausActionVariant.primary,
                                isFullWidth: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
