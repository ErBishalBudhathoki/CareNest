import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

import '../constants/onboarding_app_constants.dart';

class OnboardingAppPersonalization extends StatefulWidget {
  final VoidCallback onNext;

  const OnboardingAppPersonalization({super.key, required this.onNext});

  @override
  State<OnboardingAppPersonalization> createState() =>
      _OnboardingAppPersonalizationState();
}

class _OnboardingAppPersonalizationState
    extends State<OnboardingAppPersonalization>
    with SingleTickerProviderStateMixin {
  final _selected = <int>{};
  late final AnimationController _entryCtrl;
  late final Animation<double> _bodyOp;
  late final Animation<Offset> _bodySlide;
  late final List<Animation<double>> _staggeredOps;

  static const List<IconData> _optionIcons = [
    Icons.groups_outlined,
    Icons.volunteer_activism_outlined,
    Icons.receipt_long_outlined,
  ];

  static const List<String> _optionSubtitles = [
    'Rostering, team dispatch & compliance',
    'Shift notes, check-ins & client care',
    'NDIS invoices, claims & payroll runs',
  ];

  @override
  void initState() {
    super.initState();
    _entryCtrl = AnimationController(
      vsync: this,
      duration: OnboardingDurations.entryFadeSlide,
    );

    _bodyOp = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryCtrl,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );
    _bodySlide = Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entryCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
          ),
        );

    final count = OnboardingContent.personalizationOptions.length;
    _staggeredOps = List.generate(count, (i) {
      final start = 0.15 + (i * 0.12);
      final end = (start + 0.55).clamp(0.0, 1.0);
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _entryCtrl,
          curve: Interval(start, end, curve: Curves.easeOut),
        ),
      );
    });

    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    super.dispose();
  }

  void _toggle(int index) {
    setState(() {
      if (_selected.contains(index)) {
        _selected.remove(index);
      } else if (_selected.length < 3) {
        _selected.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final options = OnboardingContent.personalizationOptions;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'WORKSPACE SETUP // 02 OF 03',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.lime,
                            letterSpacing: 0.7,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '66%',
                              style: t
                                  .mono(
                                    size: 11,
                                    weight: FontWeight.w700,
                                    color: t.muted,
                                    letterSpacing: 0.6,
                                  )
                                  .copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            const SizedBox(width: 10),
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: widget.onNext,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(color: t.line, width: 1),
                                  ),
                                  child: Text(
                                    'SKIP →',
                                    style: t.mono(
                                      size: 10,
                                      weight: FontWeight.w700,
                                      color: t.muted,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: Container(height: 6, color: t.lime)),
                        const SizedBox(width: 4),
                        Expanded(child: Container(height: 6, color: t.lime)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: t.panel,
                              border: Border.all(color: t.line, width: 1),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    SlideTransition(
                      position: _bodySlide,
                      child: FadeTransition(
                        opacity: _bodyOp,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WHAT BRINGS YOU\nTO CARENEST?',
                              style: t.display(
                                size: 24,
                                weight: FontWeight.w800,
                                color: t.text,
                                height: 1.15,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Choose up to 3. We\'ll tailor your NDIS workspace experience.',
                              style: t.display(
                                size: 13.5,
                                weight: FontWeight.w500,
                                color: t.muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    TerminalSectionBar(
                      title: 'Operational Profile',
                      trailing: '${_selected.length} / 3 SELECTED',
                      accent: t.lime,
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(options.length, (i) {
                      final isSelected = _selected.contains(i);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AnimatedBuilder(
                          animation: _entryCtrl,
                          builder: (context, _) {
                            return Opacity(
                              opacity: _staggeredOps[i].value,
                              child: _OptionTile(
                                indexLabel: (i + 1).toString().padLeft(2, '0'),
                                icon: _optionIcons[i % _optionIcons.length],
                                label: options[i],
                                subtitle:
                                    _optionSubtitles[i %
                                        _optionSubtitles.length],
                                isSelected: isSelected,
                                onTap: () => _toggle(i),
                              ),
                            );
                          },
                        ),
                      );
                    }),
                    const SizedBox(height: 8),
                    TerminalPanel(
                      color: t.panel,
                      borderColor: t.line,
                      borderWidth: 1,
                      stripeColor: _selected.isEmpty ? t.line : t.lime,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          TerminalStatusChip(
                            label: _selected.isEmpty ? 'AWAITING' : 'READY',
                            color: _selected.isEmpty ? t.muted : t.lime,
                            showLed: true,
                            fontSize: 9.5,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _selected.isEmpty
                                  ? 'Select at least one operational focus to calibrate your terminal.'
                                  : '${_selected.length} module profile${_selected.length == 1 ? '' : 's'} queued for initial setup.',
                              style: t.mono(
                                size: 10.5,
                                weight: FontWeight.w500,
                                color: t.muted,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            TerminalBottomActionBar(
              child: TerminalActionButton(
                label: 'Continue →',
                onPressed: _selected.isNotEmpty ? widget.onNext : null,
                height: 50,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String indexLabel;
  final IconData icon;
  final String label;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.indexLabel,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final selectedBg = t.isLight
        ? t.lime.withValues(alpha: 0.12)
        : t.primaryContainer;

    return Material(
      color: isSelected ? selectedBg : t.card,
      child: InkWell(
        onTap: onTap,
        child: AnimatedContainer(
          duration: OnboardingDurations.chipSelect,
          curve: OnboardingCurves.buttonPressEase,
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? t.lime : t.line,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 4,
                  color: isSelected ? t.lime : Colors.transparent,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 13, 12, 13),
                    child: Row(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? t.lime : t.bg,
                            border: Border.all(
                              color: isSelected ? t.lime : t.line,
                              width: 1.5,
                            ),
                          ),
                          child: isSelected
                              ? Icon(
                                  Icons.check,
                                  size: 14,
                                  color: terminalInkOn(t.lime),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 42,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected ? t.bg : t.panel,
                            border: Border.all(
                              color: isSelected ? t.lime : t.line,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Icon(
                            icon,
                            size: 20,
                            color: isSelected ? t.lime : t.text,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.display(
                                  size: 15,
                                  weight: FontWeight.w800,
                                  color: t.text,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: t.mono(
                                  size: 10.5,
                                  weight: FontWeight.w500,
                                  color: t.muted,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          indexLabel,
                          style: t
                              .mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: isSelected ? t.lime : t.muted,
                                letterSpacing: 0.7,
                              )
                              .copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
