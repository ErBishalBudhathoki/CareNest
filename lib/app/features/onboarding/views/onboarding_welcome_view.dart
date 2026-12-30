import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import '../models/onboarding_record.dart';
import '../providers/onboarding_providers.dart';

class OnboardingWelcomeView extends ConsumerStatefulWidget {
  const OnboardingWelcomeView({super.key});

  @override
  ConsumerState<OnboardingWelcomeView> createState() =>
      _OnboardingWelcomeViewState();
}

class _OnboardingWelcomeViewState extends ConsumerState<OnboardingWelcomeView> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(onboardingViewModelProvider.notifier).loadStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(onboardingViewModelProvider);
    final record = state.record;
    final stepStates = _stepStates(record);
    final completedCount = stepStates.where((done) => done).length;
    final statusBadge = _statusMeta(record, completedCount);

    final steps = <_WelcomeStepSpec>[
      _WelcomeStepSpec(
        number: '01',
        title: 'Personal Details',
        subtitle: 'Home address & emergency contact',
        asset: 'assets/icons/command_desk_3d/id-card.png',
        accent: t.lime,
        isCompleted: stepStates[0],
      ),
      _WelcomeStepSpec(
        number: '02',
        title: 'Bank Details',
        subtitle: 'BSB, account number & salary disbursement',
        asset: 'assets/icons/command_desk_3d/bank.png',
        accent: t.cobalt,
        isCompleted: stepStates[1],
      ),
      _WelcomeStepSpec(
        number: '03',
        title: 'Tax Details (TFN)',
        subtitle: 'Tax File Number & tax scale declaration',
        asset: 'assets/icons/command_desk_3d/receipt.png',
        accent: t.orange,
        isCompleted: stepStates[2],
      ),
      _WelcomeStepSpec(
        number: '04',
        title: 'Superannuation & Documents',
        subtitle: 'Super fund USI/ABN, ID checks & certificates',
        asset: 'assets/icons/command_desk_3d/shield.png',
        accent: t.lime,
        isCompleted: stepStates[3],
      ),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: t.bg,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: TerminalTheme.primary,
              child: SafeArea(
                bottom: false,
                child: _buildHeaderBar(context, colorScheme),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildIntroCard(),
                    const SizedBox(height: 14),
                    TerminalSectionBar(
                      title: '01 // Activation Sequence',
                      trailing: '4 MODULES',
                      accent: t.lime,
                    ),
                    const SizedBox(height: 10),
                    for (var i = 0; i < steps.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _WelcomeStepCard(spec: steps[i]),
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        TerminalStatusChip(
                          label: '$completedCount / 4 COMPLETED',
                          color: completedCount == 4 ? t.lime : t.text,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                        TerminalStatusChip(
                          label: 'EST. 5 MIN',
                          color: t.muted,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                        TerminalStatusChip(
                          label: 'STATUS: ${statusBadge.label}',
                          color: statusBadge.color,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TerminalNoticeBanner(
                      isError: false,
                      label: 'INFO',
                      message:
                          'Leaving mid-way returns you to this overview before continuing. Upload identity and training documents directly in-app.',
                    ),
                  ],
                ),
              ),
            ),
            TerminalBottomActionBar(
              child: TerminalActionButton(
                label: 'Start Onboarding',
                uppercase: false,
                icon: Icons.arrow_forward,
                height: 50,
                onPressed: () {
                  Navigator.pushReplacementNamed(
                    context,
                    Routes.onboardingStepper,
                    arguments: const {'restartFromBeginning': true},
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Sharp acid-lime top header bar carrying the onboarding identity.
  /// Keeps `EMPLOYEE ONBOARDING` directly inside a `Container` filled with
  /// [TerminalTheme.primary] and mode-appropriate ink for full contrast.
  Widget _buildHeaderBar(BuildContext context, ColorScheme colorScheme) {
    final headerInk = t.isLight
        ? colorScheme.onPrimaryContainer
        : colorScheme.onPrimary;

    return Container(
      height: kToolbarHeight + 2,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: TerminalTheme.primary,
        border: Border(bottom: BorderSide(color: t.line, width: 2)),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: headerInk, size: 22),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'EMPLOYEE ONBOARDING',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.display(
                size: 16,
                weight: FontWeight.w800,
                letterSpacing: 0.7,
                color: headerInk,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              'NDIS // 04',
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                letterSpacing: 0.7,
                color: headerInk.withValues(alpha: 0.78),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroCard() {
    return TerminalPanel(
      color: t.panel,
      borderColor: t.line,
      borderWidth: 1,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ONBOARDING // PAYROLL & ROSTER ACTIVATION',
            style: t.mono(
              size: 10,
              weight: FontWeight.w700,
              color: t.lime,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '04 STEPS TO ACTIVATE PAYROLL & SHIFTS',
            style: t.display(
              size: 22,
              weight: FontWeight.w800,
              color: t.text,
              letterSpacing: -0.3,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Complete statutory, banking, superannuation & NDIS compliance to unlock shift rostering.',
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  List<bool> _stepStates(OnboardingRecord? record) {
    if (record == null) {
      return const [false, false, false, false];
    }
    return [
      record.steps.personalDetails.status == 'completed',
      record.steps.bankDetails.status == 'completed',
      record.steps.taxDetails.status == 'completed',
      record.steps.superannuation.status == 'completed' &&
          record.steps.documents.status == 'completed',
    ];
  }

  ({String label, Color color}) _statusMeta(
    OnboardingRecord? record,
    int completedCount,
  ) {
    switch (record?.status) {
      case 'completed':
        return (label: 'APPROVED', color: t.lime);
      case 'submitted':
      case 'review_pending':
        return (label: 'IN REVIEW', color: t.cobalt);
      case 'rejected':
        return (label: 'ACTION REQ', color: t.error);
      default:
        if (completedCount > 0) {
          return (label: 'IN PROGRESS', color: t.lime);
        }
        return (label: 'PENDING', color: t.orange);
    }
  }
}

class _WelcomeStepSpec {
  const _WelcomeStepSpec({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.asset,
    required this.accent,
    required this.isCompleted,
  });

  final String number;
  final String title;
  final String subtitle;
  final String asset;
  final Color accent;
  final bool isCompleted;
}

class _WelcomeStepCard extends StatelessWidget {
  const _WelcomeStepCard({required this.spec});

  final _WelcomeStepSpec spec;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final labelColor = spec.accent == t.cobalt && !t.isLight
        ? const Color(0xFF7B9BFF)
        : spec.accent;

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: spec.accent,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Image.asset(
              spec.asset,
              width: 26,
              height: 26,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox(width: 26, height: 26),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'STEP ${spec.number}',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: labelColor,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      spec.isCompleted ? 'DONE' : 'REQ',
                      style: t.mono(
                        size: 10,
                        weight: FontWeight.w700,
                        color: spec.isCompleted ? t.lime : t.muted,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  spec.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  spec.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: t.muted,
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
