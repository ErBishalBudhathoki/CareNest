import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:flutter/material.dart';

import '../constants/onboarding_app_constants.dart';

class OnboardingAppCarousel extends StatefulWidget {
  final VoidCallback onNext;

  const OnboardingAppCarousel({super.key, required this.onNext});

  @override
  State<OnboardingAppCarousel> createState() => _OnboardingAppCarouselState();
}

class _OnboardingAppCarouselState extends State<OnboardingAppCarousel>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _progressAnimator;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _progressAnimator = AnimationController(
      vsync: this,
      duration: OnboardingDurations.progressFill,
      value: _segEnd(0),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressAnimator.dispose();
    super.dispose();
  }

  double _segEnd(int page) => (page + 1) / carouselSlideCount;

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
    _progressAnimator.animateTo(
      _segEnd(page),
      duration: OnboardingDurations.progressFill,
      curve: OnboardingCurves.progressEase,
    );
  }

  void _jumpTo(int page) {
    if (page == _currentPage) return;
    _pageController.animateToPage(
      page,
      duration: OnboardingDurations.pageTransition,
      curve: OnboardingCurves.pageEase,
    );
  }

  void _advance() {
    if (_currentPage < carouselSlideCount - 1) {
      _pageController.nextPage(
        duration: OnboardingDurations.pageTransition,
        curve: OnboardingCurves.pageEase,
      );
    } else {
      widget.onNext();
    }
  }

  String _formatIndex(int index) {
    final current = (index + 1).toString().padLeft(2, '0');
    final total = carouselSlideCount.toString().padLeft(2, '0');
    return '$current / $total';
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final isLast = _currentPage == carouselSlideCount - 1;

    return Scaffold(
      backgroundColor: t.bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatIndex(_currentPage),
                    style: t
                        .mono(
                          size: 12,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.9,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: widget.onNext,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: t.line, width: 1),
                        ),
                        child: Text(
                          'SKIP →',
                          style: t.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: t.text,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemCount: carouselSlideCount,
                itemBuilder: (context, index) {
                  return _CarouselSlide(
                    index: index,
                    total: carouselSlideCount,
                    icon: carouselIcon(index),
                    headline: carouselHeadline(index),
                    subtext: carouselSubtext(index),
                  );
                },
              ),
            ),
            TerminalBottomActionBar(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedBuilder(
                    animation: _progressAnimator,
                    builder: (context, _) {
                      final p = _progressAnimator.value;
                      return Row(
                        children: List.generate(carouselSlideCount, (i) {
                          final segStart = i > 0 ? _segEnd(i - 1) : 0.0;
                          final segLen = _segEnd(i) - segStart;
                          final raw = segLen > 0
                              ? ((p - segStart) / segLen).clamp(0.0, 1.0)
                              : 0.0;
                          final fill = i < _currentPage ? 1.0 : raw;
                          final isActive = i == _currentPage;
                          return Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _jumpTo(i),
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: i > 0 ? 6 : 0,
                                  top: 4,
                                  bottom: 12,
                                ),
                                child: Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: t.card,
                                    border: Border.all(
                                      color: isActive || fill > 0.0
                                          ? t.lime
                                          : t.line,
                                      width: 1,
                                    ),
                                  ),
                                  child: FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: fill.clamp(0.0, 1.0),
                                    child: Container(color: t.lime),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                  TerminalActionButton(
                    label: isLast ? 'Get Started →' : 'Next →',
                    onPressed: _advance,
                    height: 50,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideMeta {
  final String tag;
  final List<String> bullets;
  final List<String> chips;
  final List<IconData> matrixIcons;

  const _SlideMeta({
    required this.tag,
    required this.bullets,
    required this.chips,
    required this.matrixIcons,
  });
}

const List<_SlideMeta> _slideMetas = [
  _SlideMeta(
    tag: 'BILLING',
    bullets: [
      'AUTO NDIS PRICING & CAP CHECKS',
      'BULK ACTIONS & ONE-TAP SHARING',
    ],
    chips: ['AUTO-PRICE', 'NDIS COMPLIANT', 'LIVE SYNC'],
    matrixIcons: [
      Icons.receipt_long_outlined,
      Icons.calculate_outlined,
      Icons.verified_user_outlined,
      Icons.sync,
      Icons.attach_money,
      Icons.receipt_long,
      Icons.description_outlined,
      Icons.assignment_turned_in_outlined,
      Icons.picture_as_pdf_outlined,
      Icons.payments_outlined,
      Icons.send_outlined,
      Icons.check_box_outlined,
    ],
  ),
  _SlideMeta(
    tag: 'ROSTERING',
    bullets: [
      'REAL-TIME WORKER AVAILABILITY',
      'CONFLICT DETECTION & CALENDAR SYNC',
    ],
    chips: ['AUTO-MATCH', 'ZERO GAPS', 'FIELD MODE'],
    matrixIcons: [
      Icons.calendar_month_outlined,
      Icons.schedule,
      Icons.admin_panel_settings_outlined,
      Icons.sync,
      Icons.groups_outlined,
      Icons.calendar_month,
      Icons.verified_user_outlined,
      Icons.assignment_turned_in_outlined,
      Icons.sensors,
      Icons.view_in_ar_outlined,
      Icons.hub_outlined,
      Icons.check_box_outlined,
    ],
  ),
  _SlideMeta(
    tag: 'ANALYTICS',
    bullets: [
      'REVENUE & CASH FLOW FORECASTS',
      'UNIFIED PAYROLL TELEMETRY DECK',
    ],
    chips: ['FORECASTS', 'AUDIT READY', 'REAL-TIME'],
    matrixIcons: [
      Icons.bar_chart,
      Icons.trending_up,
      Icons.account_balance_wallet_outlined,
      Icons.sync,
      Icons.pie_chart_outline,
      Icons.insights,
      Icons.assessment_outlined,
      Icons.assignment_turned_in_outlined,
      Icons.timeline,
      Icons.show_chart,
      Icons.monetization_on_outlined,
      Icons.check_box_outlined,
    ],
  ),
];

class _CarouselSlide extends StatefulWidget {
  final int index;
  final int total;
  final IconData icon;
  final String headline;
  final String subtext;

  const _CarouselSlide({
    required this.index,
    required this.total,
    required this.icon,
    required this.headline,
    required this.subtext,
  });

  @override
  State<_CarouselSlide> createState() => _CarouselSlideState();
}

class _CarouselSlideState extends State<_CarouselSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _matrixScale;
  late final Animation<double> _bodyOpacity;
  late final Animation<Offset> _bodySlide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: OnboardingDurations.entryFadeSlide,
    );
    _matrixScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.0, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    _bodyOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOut),
      ),
    );
    _bodySlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _ctrl,
            curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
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
    final meta = _slideMetas[widget.index % _slideMetas.length];
    final badgeIndex =
        '${(widget.index + 1).toString().padLeft(2, '0')}/${widget.total.toString().padLeft(2, '0')}';
    final limeTint = t.isLight
        ? t.lime.withValues(alpha: 0.14)
        : t.primaryContainer;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Container(
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(height: 4, color: t.lime),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TerminalStatusChip(
                          label: badgeIndex,
                          color: t.lime,
                          showLed: true,
                          fontSize: 10,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                        ),
                        Text(
                          '${badgeIndex.split('/').first} // ${meta.tag}',
                          style: t.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: t.muted,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ScaleTransition(
                      scale: _matrixScale,
                      child: _IconMatrixGrid(
                        icons: meta.matrixIcons,
                        heroIcon: widget.icon,
                        highlightIndex: 5,
                        limeTint: limeTint,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SlideTransition(
                      position: _bodySlide,
                      child: FadeTransition(
                        opacity: _bodyOpacity,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.headline.toUpperCase(),
                              style: t.display(
                                size: 24,
                                weight: FontWeight.w800,
                                color: t.text,
                                height: 1.12,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.subtext,
                              style: t.display(
                                size: 13.5,
                                weight: FontWeight.w500,
                                color: t.muted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(height: 1, color: t.line),
                            const SizedBox(height: 12),
                            for (var i = 0; i < meta.bullets.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    margin: const EdgeInsets.only(top: 4),
                                    color: t.lime,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      meta.bullets[i],
                                      style: t.mono(
                                        size: 10.5,
                                        weight: FontWeight.w700,
                                        color: t.text,
                                        letterSpacing: 0.4,
                                        height: 1.3,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (var i = 0; i < meta.chips.length; i++)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i == 0 ? limeTint : t.card,
                                      border: Border.all(
                                        color: i == 0 ? t.lime : t.line,
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      meta.chips[i],
                                      style: t.mono(
                                        size: 9.5,
                                        weight: FontWeight.w700,
                                        color: i == 0 ? t.lime : t.text,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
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
    );
  }
}

class _IconMatrixGrid extends StatelessWidget {
  final List<IconData> icons;
  final IconData heroIcon;
  final int highlightIndex;
  final Color limeTint;

  const _IconMatrixGrid({
    required this.icons,
    required this.heroIcon,
    required this.highlightIndex,
    required this.limeTint,
  });

  Color _accentFor(TerminalThemeContext t, int idx) {
    if (idx == highlightIndex) return t.lime;
    if (idx == 0 || idx == 3 || idx == 9) return t.lime;
    if (idx == 2 || idx == 4 || idx == 10) return t.cobalt;
    return t.text;
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (row) {
        return Padding(
          padding: EdgeInsets.only(top: row > 0 ? 4 : 0),
          child: Row(
            children: List.generate(4, (col) {
              final idx = row * 4 + col;
              final isHero = idx == highlightIndex;
              final iconData = isHero ? heroIcon : icons[idx];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: col > 0 ? 4 : 0),
                  child: AspectRatio(
                    aspectRatio: 1.15,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isHero ? limeTint : t.card,
                        border: Border.all(
                          color: isHero ? t.lime : t.line,
                          width: isHero ? 1.5 : 1,
                        ),
                      ),
                      child: Icon(
                        iconData,
                        size: isHero ? 26 : 20,
                        color: _accentFor(t, idx),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }
}
