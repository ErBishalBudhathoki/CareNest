import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

import '../constants/onboarding_app_constants.dart';

class OnboardingAppComplete extends StatefulWidget {
  final String displayName;
  final VoidCallback onEnter;

  const OnboardingAppComplete({
    super.key,
    required this.displayName,
    required this.onEnter,
  });

  @override
  State<OnboardingAppComplete> createState() => _OnboardingAppCompleteState();
}

class _OnboardingAppCompleteState extends State<OnboardingAppComplete>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _iconScale;
  late final Animation<double> _bodyOp;
  late final Animation<Offset> _bodySlide;
  late final Animation<double> _ctaOp;

  static const List<String> _telemetryRows = [
    'Account verified',
    'Role assigned',
    'Encryption active',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: OnboardingDurations.entryFadeSlide,
    );
    _iconScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.5, curve: OnboardingCurves.splashLogoEase),
      ),
    );
    _bodyOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.25, 0.85, curve: Curves.easeOut),
      ),
    );
    _bodySlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.25, 0.85, curve: Curves.easeOutCubic),
          ),
        );
    _ctaOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.5, 1.0, curve: Curves.easeOut),
      ),
    );
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final trimmedName = widget.displayName.trim();
    final statusSubtitle = trimmedName.isNotEmpty
        ? '${OnboardingContent.completeHeadlinePrefix}$trimmedName!'
        : 'WORKSPACE PROVISIONED';

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: t.panel,
                          border: Border.all(color: t.lime, width: 2),
                        ),
                        child: Column(
                          children: [
                            ScaleTransition(
                              scale: _iconScale,
                              child: Container(
                                width: 56,
                                height: 56,
                                alignment: Alignment.center,
                                color: t.lime,
                                child: Icon(
                                  Icons.check,
                                  size: 32,
                                  color: terminalInkOn(t.lime),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            SlideTransition(
                              position: _bodySlide,
                              child: FadeTransition(
                                opacity: _bodyOp,
                                child: Column(
                                  children: [
                                    Text(
                                      'SYSTEM READY',
                                      textAlign: TextAlign.center,
                                      style: t.display(
                                        size: 24,
                                        weight: FontWeight.w800,
                                        color: t.text,
                                        letterSpacing: 0.4,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      statusSubtitle.toUpperCase(),
                                      textAlign: TextAlign.center,
                                      style: t.mono(
                                        size: 11,
                                        weight: FontWeight.w700,
                                        color: t.lime,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      OnboardingContent.completeSubtext,
                                      textAlign: TextAlign.center,
                                      style: t.display(
                                        size: 12.5,
                                        weight: FontWeight.w500,
                                        color: t.muted,
                                        height: 1.45,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      FadeTransition(
                        opacity: _bodyOp,
                        child: Column(
                          children: List.generate(_telemetryRows.length, (i) {
                            final idx = (i + 1).toString().padLeft(2, '0');
                            return Padding(
                              padding: EdgeInsets.only(top: i > 0 ? 8 : 0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: t.card,
                                  border: Border.all(color: t.line, width: 1),
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      idx,
                                      style: t
                                          .mono(
                                            size: 11,
                                            weight: FontWeight.w700,
                                            color: t.muted,
                                            letterSpacing: 0.7,
                                          )
                                          .copyWith(
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _telemetryRows[i],
                                        style: t.display(
                                          size: 14,
                                          weight: FontWeight.w600,
                                          color: t.text,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    TerminalStatusChip(
                                      label: 'DONE',
                                      color: t.lime,
                                      fontSize: 10,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            FadeTransition(
              opacity: _ctaOp,
              child: TerminalBottomActionBar(
                child: TerminalActionButton(
                  label: 'Enter Terminal →',
                  onPressed: widget.onEnter,
                  height: 50,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
