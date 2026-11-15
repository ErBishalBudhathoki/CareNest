import 'package:flutter/material.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';

enum BauhausSwitchVariant { primary, secondary, neutral }

/// Painted track geometry. `56x32` is wider than the 48x48 tap-target floor, so
/// only the height needs the extra room.
const double switchTrackWidth = 56;
const double switchTrackHeight = 32;

class BauhausSwitch extends StatefulWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? activeText;
  final String? inactiveText;
  final BauhausSwitchVariant variant;
  final bool enabled;
  final String? semanticLabel;

  const BauhausSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeText,
    this.inactiveText,
    this.variant = BauhausSwitchVariant.primary,
    this.enabled = true,
    this.semanticLabel,
  });

  @override
  State<BauhausSwitch> createState() => _BauhausSwitchState();
}

class _BauhausSwitchState extends State<BauhausSwitch>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool _disableAnimations = false;
  bool _showFocusHighlight = false;

  void _toggle() {
    if (widget.enabled) widget.onChanged(!widget.value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (_disableAnimations) _controller.value = widget.value ? 1 : 0;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    if (widget.value) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(BauhausSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      if (_disableAnimations) {
        _controller.value = widget.value ? 1 : 0;
      } else if (widget.value) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeColor = switch (widget.variant) {
      BauhausSwitchVariant.primary => colorScheme.primary,
      BauhausSwitchVariant.secondary => colorScheme.secondary,
      BauhausSwitchVariant.neutral => colorScheme.inverseSurface,
    };
    final inactiveColor = colorScheme.surface;
    final trackBorderColor = widget.enabled
        ? colorScheme.outline
        : colorScheme.outline.withValues(alpha: 0.3);
    final thumbBorderColor = widget.enabled
        ? colorScheme.outline
        : colorScheme.outline.withValues(alpha: 0.5);

    // The painted track is 56x32, but 32 is below both the iOS 44pt and the
    // Android 48dp minimum, so the switch missed on the first tap in a
    // one-handed field context. Wrap it in a full-height tap target and centre
    // the track inside, so the geometry stays sharp while the hit area grows.
    return Semantics(
      button: true,
      toggled: widget.value,
      enabled: widget.enabled,
      label: widget.semanticLabel ?? widget.activeText ?? widget.inactiveText,
      onTap: widget.enabled ? _toggle : null,
      child: FocusableActionDetector(
        enabled: widget.enabled,
        mouseCursor: widget.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) =>
            setState(() => _showFocusHighlight = value),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: GestureDetector(
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          onTap: widget.enabled ? _toggle : null,
          child: SizedBox(
            width: switchTrackWidth,
            height: BauhausDesign.minTapTarget,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: _showFocusHighlight && widget.enabled
                    ? Border.all(color: colorScheme.outline, width: 2)
                    : null,
              ),
              child: Center(
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    final trackColor = Color.lerp(
                      inactiveColor,
                      activeColor,
                      _animation.value,
                    )!;
                    // The thumb must contrast with the track it sits on. A fixed
                    // `colorScheme.surface` thumb disappeared against the dark
                    // inactive track in dark mode.
                    final thumbColor = BauhausDesign.readableOnColor(
                      trackColor,
                    );

                    return Container(
                      width: switchTrackWidth,
                      height: switchTrackHeight,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: trackColor,
                        borderRadius: BorderRadius.zero,
                        border: Border.all(color: trackBorderColor, width: 2.0),
                      ),
                      child: Stack(
                        children: [
                          AnimatedAlign(
                            duration: _disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            curve: Curves.easeInOut,
                            alignment: widget.value
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: thumbColor,
                                borderRadius: BorderRadius.zero,
                                border: Border.all(
                                  color: thumbBorderColor,
                                  width: 2.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: colorScheme.shadow,
                                    offset: const Offset(2, 2),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
