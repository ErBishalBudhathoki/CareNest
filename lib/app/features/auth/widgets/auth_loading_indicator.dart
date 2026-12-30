import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

/// Dark Kinetic Terminal loading indicator widget for authentication processes.
///
/// Preserves the public API while rendering a strictly sharp (`0px` radius)
/// telemetry modal with a mechanical sweep bar and status LED.
class AuthLoadingIndicator extends StatefulWidget {
  final String message;
  final bool isVisible;
  final VoidCallback? onCancel;
  final Duration animationDuration;

  const AuthLoadingIndicator({
    super.key,
    this.message = 'Signing you in...',
    this.isVisible = false,
    this.onCancel,
    this.animationDuration = const Duration(milliseconds: 300),
  });

  @override
  State<AuthLoadingIndicator> createState() => _AuthLoadingIndicatorState();
}

class _AuthLoadingIndicatorState extends State<AuthLoadingIndicator>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _scanController;
  late AnimationController _ledController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _fadeController = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );

    _scanController = AnimationController(
      duration: const Duration(milliseconds: 1100),
      vsync: this,
    );

    _ledController = AnimationController(
      duration: TerminalTheme.ledBlink,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: TerminalTheme.hudCurve),
    );

    if (widget.isVisible) {
      _startAnimations();
    }
  }

  @override
  void didUpdateWidget(AuthLoadingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible != oldWidget.isVisible) {
      if (widget.isVisible) {
        _startAnimations();
      } else {
        _stopAnimations();
      }
    }
  }

  void _startAnimations() {
    _fadeController.forward();
    _scanController.repeat();
    _ledController.repeat(reverse: true);
  }

  void _stopAnimations() {
    _fadeController.reverse();
    _scanController.stop();
    _ledController.stop();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _scanController.dispose();
    _ledController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) {
      return const SizedBox.shrink();
    }

    final t = TerminalTheme.forContext(context);
    final limeTint = t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16);

    return AnimatedBuilder(
      animation: _fadeAnimation,
      builder: (context, child) {
        return Opacity(
          opacity: _fadeAnimation.value,
          child: Container(
            color: t.bg.withValues(alpha: t.isLight ? 0.72 : 0.84),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: TerminalPanel(
                  margin: const EdgeInsets.symmetric(horizontal: 28),
                  color: t.panel,
                  borderColor: t.line,
                  borderWidth: 2,
                  stripeColor: t.lime,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Telemetry header strip
                      Row(
                        children: [
                          AnimatedBuilder(
                            animation: _ledController,
                            builder: (context, _) => Container(
                              width: 8,
                              height: 8,
                              color: t.lime.withValues(
                                alpha: 0.35 + (_ledController.value * 0.65),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'AUTH // VERIFYING',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TerminalStatusChip(
                            label: 'ACTIVE',
                            color: t.lime,
                            fontSize: 9,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Divider(color: t.line, height: 1, thickness: 1),
                      const SizedBox(height: 20),

                      // Sharp square security emblem frame
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: limeTint,
                            border: Border.all(color: t.lime, width: 1.5),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.security_outlined,
                            color: t.lime,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Mechanical linear scan bar (sharp 0px)
                      Container(
                        height: 6,
                        width: double.infinity,
                        color: t.card,
                        child: AnimatedBuilder(
                          animation: _scanController,
                          builder: (context, _) {
                            final alignmentX =
                                -1.0 + (_scanController.value * 2.0);
                            return Align(
                              alignment: Alignment(alignmentX, 0),
                              child: FractionallySizedBox(
                                widthFactor: 0.34,
                                heightFactor: 1.0,
                                child: Container(color: t.lime),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Mono uppercase status label
                      Text(
                        widget.message.toUpperCase(),
                        textAlign: TextAlign.center,
                        style: t.mono(
                          size: 13,
                          weight: FontWeight.w800,
                          color: t.text,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Secondary helper line
                      Text(
                        'PLEASE WAIT WHILE WE VERIFY YOUR CREDENTIALS',
                        textAlign: TextAlign.center,
                        style: t.mono(
                          size: 10,
                          weight: FontWeight.w500,
                          color: t.muted,
                          letterSpacing: 0.4,
                          height: 1.4,
                        ),
                      ),

                      if (widget.onCancel != null) ...[
                        const SizedBox(height: 20),
                        TerminalActionButton(
                          label: 'Cancel',
                          outlined: true,
                          borderColor: t.line,
                          foreground: t.text,
                          height: 40,
                          onPressed: widget.onCancel,
                        ),
                      ],
                    ],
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

/// Overlay loading indicator that can be shown on top of any widget.
class AuthLoadingOverlay extends StatelessWidget {
  final Widget child;
  final bool isLoading;
  final String loadingMessage;
  final VoidCallback? onCancel;

  const AuthLoadingOverlay({
    super.key,
    required this.child,
    this.isLoading = false,
    this.loadingMessage = 'Processing...',
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          AuthLoadingIndicator(
            message: loadingMessage,
            isVisible: isLoading,
            onCancel: onCancel,
          ),
      ],
    );
  }
}
