import 'dart:async';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

import '../constants/onboarding_app_constants.dart';

class OnboardingAppSplash extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingAppSplash({super.key, required this.onComplete});

  @override
  State<OnboardingAppSplash> createState() => _OnboardingAppSplashState();
}

class _OnboardingAppSplashState extends State<OnboardingAppSplash>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _bootController;
  late final Animation<double> _logoScale;
  late final Animation<double> _taglineOpacity;
  late final Animation<Offset> _taglineSlide;
  Timer? _autoAdvanceTimer;

  static const int _bootSegments = 10;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: OnboardingDurations.splashLogo,
    );

    _bootController = AnimationController(
      vsync: this,
      duration: OnboardingDurations.splashAutoAdvance,
    );

    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.7, curve: OnboardingCurves.splashLogoEase),
      ),
    );

    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
      ),
    );

    _taglineSlide =
        Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
          ),
        );

    _controller.forward();
    _bootController.forward();
    _autoAdvanceTimer = Timer(OnboardingDurations.splashAutoAdvance, () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _controller.dispose();
    _bootController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Scaffold(
      backgroundColor: t.bg,
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ScaleTransition(
                      scale: _logoScale,
                      child: const _TerminalEmblem(),
                    ),
                    const SizedBox(height: 24),
                    SlideTransition(
                      position: _taglineSlide,
                      child: FadeTransition(
                        opacity: _taglineOpacity,
                        child: Column(
                          children: [
                            Text(
                              OnboardingContent.appName.toUpperCase(),
                              textAlign: TextAlign.center,
                              style: t.display(
                                size: 26,
                                weight: FontWeight.w800,
                                color: t.text,
                                letterSpacing: 1.2,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'NDIS OPERATIONS TERMINAL // v4.9',
                              textAlign: TextAlign.center,
                              style: t.mono(
                                size: 11,
                                weight: FontWeight.w700,
                                color: t.muted,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              OnboardingContent.tagline.replaceAll('\n', ' '),
                              textAlign: TextAlign.center,
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w500,
                                color: t.muted.withValues(alpha: 0.85),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: AnimatedBuilder(
                        animation: _bootController,
                        builder: (context, _) {
                          final activeCount =
                              (2 + (_bootController.value * _bootSegments))
                                  .floor()
                                  .clamp(0, _bootSegments);
                          return Row(
                            children: List.generate(_bootSegments, (i) {
                              final isActive = i < activeCount;
                              return Expanded(
                                child: Container(
                                  height: 10,
                                  margin: EdgeInsets.only(left: i > 0 ? 4 : 0),
                                  decoration: BoxDecoration(
                                    color: isActive ? t.lime : t.card,
                                    border: isActive
                                        ? null
                                        : Border.all(color: t.line, width: 1),
                                  ),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              14,
              12,
              14,
              12 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: BoxDecoration(
              color: t.panel,
              border: Border(top: BorderSide(color: t.line, width: 1.5)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 8, height: 8, color: t.lime),
                    const SizedBox(width: 8),
                    Text(
                      'ENCRYPTED • READY',
                      style: t.mono(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                TerminalStatusChip(
                  label: 'SYS_OK',
                  color: t.lime,
                  fontSize: 9.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TerminalEmblem extends StatelessWidget {
  const _TerminalEmblem();

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final innerFill = t.isLight
        ? t.lime.withValues(alpha: 0.14)
        : t.primaryContainer;

    return Container(
      width: 96,
      height: 96,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.bg,
        border: Border.all(color: t.lime, width: 2),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: innerFill,
          border: Border.all(color: t.lime, width: 1),
        ),
        child: Icon(Icons.admin_panel_settings, size: 44, color: t.lime),
      ),
    );
  }
}
