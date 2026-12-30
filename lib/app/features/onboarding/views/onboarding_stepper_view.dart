import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import '../providers/onboarding_providers.dart';
import 'document_upload_view.dart';
import 'widgets/bank_details_form.dart';
import 'widgets/onboarding_success_view.dart';
import 'widgets/personal_details_form.dart';
import 'widgets/superannuation_form.dart';
import 'widgets/tax_details_form.dart';

class OnboardingStepperView extends ConsumerStatefulWidget {
  const OnboardingStepperView({super.key});

  @override
  ConsumerState<OnboardingStepperView> createState() =>
      _OnboardingStepperViewState();
}

class _OnboardingStepperViewState extends ConsumerState<OnboardingStepperView> {
  TerminalThemeContext get t => TerminalTheme.forContext(context);

  bool _isReviewing = false;
  bool _restartFromBeginning = false;
  bool _didReadRouteArgs = false;
  int? _currentStep;

  final Map<int, ValueNotifier<int>> _submitTriggers = {
    for (var i = 0; i < 4; i++) i: ValueNotifier<int>(0),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(onboardingViewModelProvider.notifier).loadStatus();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didReadRouteArgs) {
      final arguments =
          ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      _restartFromBeginning =
          arguments?['restartFromBeginning'] as bool? ?? false;
      _didReadRouteArgs = true;
    }
  }

  @override
  void dispose() {
    for (final trigger in _submitTriggers.values) {
      trigger.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(onboardingViewModelProvider);
    final record = state.record;
    final l10n = AppLocalizations.of(context)!;

    final isSuccessState =
        record != null &&
        !_isReviewing &&
        const {
          'submitted',
          'review_pending',
          'completed',
          'rejected',
        }.contains(record.status);

    if (isSuccessState) {
      return OnboardingSuccessView(
        key: const ValueKey('success'),
        status: record.status,
        onReviewPressed: () {
          setState(() {
            _isReviewing = true;
          });
        },
      );
    }

    int? activeStep;
    List<_OnboardingStageConfig> stepConfigs = const [];

    if (record != null) {
      if (_currentStep == null) {
        _currentStep = _restartFromBeginning ? 0 : _resolveInitialStep(record);
        if (_currentStep! < 0) _currentStep = 0;
        if (_currentStep! > 5) _currentStep = 5;
      }
      activeStep = _currentStep!;

      stepConfigs = [
        _OnboardingStageConfig(
          label: 'Personal details',
          title: 'Tell us about you',
          subtitle:
              'Address and emergency contact details for rostering and compliance.',
          iconAsset: 'assets/icons/command_desk_3d/id-card.png',
          color: t.lime,
        ),
        _OnboardingStageConfig(
          label: 'Bank details',
          title: 'Set up payroll details',
          subtitle:
              'Bank account where your fortnightly wages will be deposited.',
          iconAsset: 'assets/icons/command_desk_3d/bank.png',
          color: t.cobalt,
        ),
        _OnboardingStageConfig(
          label: 'Tax details',
          title: 'Add your tax information',
          subtitle:
              'Tax File Number and withholding tax scale for payroll setup.',
          iconAsset: 'assets/icons/command_desk_3d/receipt.png',
          color: t.orange,
        ),
        _OnboardingStageConfig(
          label: 'Superannuation',
          title: 'Add your super fund details',
          subtitle:
              'Super fund details required for statutory employer contributions.',
          iconAsset: 'assets/icons/command_desk_3d/money-bag.png',
          color: t.lime,
        ),
        _OnboardingStageConfig(
          label: 'Identity documents',
          title: 'Identity & verification',
          subtitle:
              'Upload proof of identity and background-check documents for review.',
          iconAsset: 'assets/icons/command_desk_3d/scroll.png',
          color: t.cobalt,
        ),
        _OnboardingStageConfig(
          label: 'Compliance docs',
          title: 'Training & compliance',
          subtitle:
              'Upload required certificates before submitting your onboarding.',
          iconAsset: 'assets/icons/command_desk_3d/graduation-cap.png',
          color: t.orange,
        ),
      ];
    }

    Widget bodyContent;
    if (state.isLoading && record == null) {
      bodyContent = Center(
        key: const ValueKey('loading'),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            borderWidth: 1.5,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: t.lime,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'LOADING ONBOARDING STATUS...',
                  style: t.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.7,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (record == null) {
      bodyContent = Center(
        key: const ValueKey('error'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TerminalNoticeBanner(
                isError: true,
                label: 'ERROR',
                message: l10n.failedToLoadOnboardingStatus,
              ),
              const SizedBox(height: 12),
              TerminalActionButton(
                label: l10n.retryButton,
                icon: Icons.refresh,
                onPressed: () =>
                    ref.read(onboardingViewModelProvider.notifier).loadStatus(),
              ),
            ],
          ),
        ),
      );
    } else {
      final currentStep = activeStep!;
      final config = stepConfigs[currentStep];
      bodyContent = _OnboardingStageFrame(
        key: ValueKey(currentStep),
        stepIndex: currentStep,
        totalSteps: stepConfigs.length,
        config: config,
        child: _buildStageBody(currentStep, record, context),
      );
    }

    final showFormSubmit = activeStep != null && activeStep < 4;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: 'Onboarding Stepper',
        centerTitle: false,
        onBack: () => Navigator.maybePop(context),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  border: Border.all(color: t.onPrimary, width: 1.5),
                ),
                child: Text(
                  'CN-NDIS',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w800,
                    color: t.onPrimary,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (activeStep != null)
            _SegmentedStepHeader(
              stepIndex: activeStep,
              totalSteps: stepConfigs.length,
              label: stepConfigs[activeStep].label,
            ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final offsetAnimation = Tween<Offset>(
                  begin: const Offset(0.06, 0),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: offsetAnimation,
                    child: child,
                  ),
                );
              },
              child: bodyContent,
            ),
          ),
          if (activeStep != null)
            TerminalBottomActionBar(
              child: showFormSubmit
                  ? Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: TerminalActionButton(
                            label: '← Back',
                            outlined: true,
                            borderColor: t.line,
                            background: t.card,
                            height: 48,
                            onPressed: state.isLoading ? null : _goBack,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 7,
                          child: TerminalActionButton(
                            label: activeStep == 3
                                ? 'Save & Next →'
                                : 'Save & Continue →',
                            isLoading: state.isLoading,
                            height: 48,
                            onPressed: state.isLoading
                                ? null
                                : () {
                                    final trigger = _submitTriggers[activeStep];
                                    if (trigger != null) {
                                      trigger.value++;
                                    }
                                  },
                          ),
                        ),
                      ],
                    )
                  : TerminalActionButton(
                      label: '← Back to Previous Step',
                      outlined: true,
                      borderColor: t.line,
                      height: 46,
                      onPressed: state.isLoading ? null : _goBack,
                    ),
            ),
        ],
      ),
    );
  }

  void _goBack() {
    if (_currentStep != null && _currentStep! > 0) {
      setState(() {
        _currentStep = _currentStep! - 1;
      });
    } else {
      Navigator.maybePop(context);
    }
  }

  void _updateStep() {
    if (_restartFromBeginning) {
      _restartFromBeginning = false;
    }

    if (_currentStep != null && _currentStep! < 5) {
      setState(() {
        _currentStep = _currentStep! + 1;
      });
    }

    ref.read(onboardingViewModelProvider.notifier).loadStatus();
  }

  Widget _buildStageBody(
    int currentStep,
    dynamic record,
    BuildContext context,
  ) {
    switch (currentStep) {
      case 0:
        return PersonalDetailsForm(
          initialStatus: record.steps.personalDetails.status,
          onComplete: _updateStep,
          showInlineActions: false,
          submitTrigger: _submitTriggers[0],
        );
      case 1:
        return BankDetailsForm(
          status: record.steps.bankDetails.status,
          bankName: record.steps.bankDetails.bankName,
          accountName: record.steps.bankDetails.accountName,
          bsb: record.steps.bankDetails.bsb,
          accountNumber: record.steps.bankDetails.accountNumber,
          onComplete: _updateStep,
          showInlineActions: false,
          submitTrigger: _submitTriggers[1],
        );
      case 2:
        return TaxDetailsForm(
          taxStatus: record.steps.taxDetails.status,
          tfn: record.steps.taxDetails.tfn,
          taxScale: record.steps.taxDetails.taxScale,
          onComplete: _updateStep,
          showInlineActions: false,
          submitTrigger: _submitTriggers[2],
        );
      case 3:
        return SuperannuationForm(
          superStatus: record.steps.superannuation.status,
          fundName: record.steps.superannuation.fundName,
          memberNumber: record.steps.superannuation.memberNumber,
          usi: record.steps.superannuation.usi,
          onComplete: _updateStep,
          showInlineActions: false,
          submitTrigger: _submitTriggers[3],
        );
      case 4:
        return DocumentUploadView(
          title: 'Identity and background checks',
          description:
              'Upload your proof of identity and the checks we need before you can be cleared to work.',
          documentTypes: const [
            'Passport / ID',
            'Visa Grant (if applicable)',
            'Police Check',
          ],
          optionalDocumentTypes: const {'Visa Grant (if applicable)'},
          buttonText: 'Continue',
          onComplete: _updateStep,
        );
      default:
        return DocumentUploadView(
          title: 'Training and compliance',
          description:
              'Upload the rest of your required certificates and compliance documents to finish onboarding.',
          documentTypes: const [
            'Qualifications / Certifications',
            'WWCC (Working With Children Check)',
            'NDIS Worker Screening',
            'First Aid Certificate',
          ],
          buttonText: 'Finish Onboarding',
          onComplete: () => _submitOnboarding(context),
        );
    }
  }

  void _submitOnboarding(BuildContext context) async {
    await ref.read(onboardingViewModelProvider.notifier).submitOnboarding();

    if (context.mounted) {
      final state = ref.read(onboardingViewModelProvider);
      if (state.error != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error: ${state.error}',
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: terminalInkOn(t.error),
              ),
            ),
            backgroundColor: t.error,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.onboardingSubmitted,
              style: t.mono(
                size: 11,
                weight: FontWeight.w700,
                color: terminalInkOn(t.lime),
              ),
            ),
            backgroundColor: t.lime,
          ),
        );
      }
    }
  }

  int _resolveInitialStep(dynamic record) {
    if (record.steps.personalDetails.status != 'completed') return 0;
    if (record.steps.bankDetails.status != 'completed') return 1;
    if (record.steps.taxDetails.status != 'completed') return 2;
    if (record.steps.superannuation.status != 'completed') return 3;

    final uploadedTypes = record.steps.documents.count > 0
        ? ref
              .read(onboardingViewModelProvider)
              .documents
              .map((doc) => doc.type)
              .toSet()
        : <String>{};

    const firstDocumentGroup = {'passport', 'police_check'};
    final firstGroupComplete = firstDocumentGroup.every(
      (doc) => uploadedTypes.contains(doc),
    );

    return firstGroupComplete ? 5 : 4;
  }
}

class _OnboardingStageConfig {
  const _OnboardingStageConfig({
    required this.label,
    required this.title,
    required this.subtitle,
    required this.iconAsset,
    required this.color,
  });

  final String label;
  final String title;
  final String subtitle;
  final String iconAsset;
  final Color color;
}

class _SegmentedStepHeader extends StatelessWidget {
  const _SegmentedStepHeader({
    required this.stepIndex,
    required this.totalSteps,
    required this.label,
  });

  final int stepIndex;
  final int totalSteps;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final pct = (((stepIndex + 1) / totalSteps) * 100).round();
    final stepNum = (stepIndex + 1).toString().padLeft(2, '0');
    final totalStr = totalSteps.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: t.panel,
        border: Border(bottom: BorderSide(color: t.line, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'STEP $stepNum / $totalStr • ${label.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: t.text,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$pct%',
                style: t
                    .mono(
                      size: 11,
                      weight: FontWeight.w800,
                      color: t.lime,
                      letterSpacing: 0.6,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < totalSteps; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: _StepSegmentTile(
                    number: i + 1,
                    isActive: i == stepIndex,
                    isCompleted: i < stepIndex,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StepSegmentTile extends StatelessWidget {
  const _StepSegmentTile({
    required this.number,
    required this.isActive,
    required this.isCompleted,
  });

  final int number;
  final bool isActive;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final numLabel = number.toString().padLeft(2, '0');

    final Color bg;
    final Color fg;
    final Color borderColor;
    final Color stripeColor;

    if (isActive) {
      bg = t.lime;
      fg = t.onPrimary;
      borderColor = t.lime;
      stripeColor = t.onPrimary;
    } else if (isCompleted) {
      bg = t.lime.withValues(alpha: t.isLight ? 0.14 : 0.16);
      fg = t.lime;
      borderColor = t.lime;
      stripeColor = t.lime;
    } else {
      bg = t.card;
      fg = t.muted;
      borderColor = t.line;
      stripeColor = t.line;
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: borderColor, width: isActive ? 1.5 : 1),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text(
              numLabel,
              style: t
                  .mono(
                    size: 9.5,
                    weight: FontWeight.w800,
                    color: fg,
                    letterSpacing: 0.4,
                  )
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          Container(height: 3, width: double.infinity, color: stripeColor),
        ],
      ),
    );
  }
}

class _OnboardingStageFrame extends StatelessWidget {
  const _OnboardingStageFrame({
    super.key,
    required this.stepIndex,
    required this.totalSteps,
    required this.config,
    required this.child,
  });

  final int stepIndex;
  final int totalSteps;
  final _OnboardingStageConfig config;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final isDocumentStep = stepIndex >= 4;

    final headerCard = TerminalPanel(
      color: t.card,
      borderColor: t.line,
      borderWidth: 1,
      stripeColor: config.color,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.panel,
              border: Border.all(color: t.line, width: 1),
            ),
            child: Image.asset(
              config.iconAsset,
              width: 24,
              height: 24,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox(width: 24, height: 24),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  config.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 14,
                    weight: FontWeight.w800,
                    color: t.text,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  config.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w500,
                    color: t.muted,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isDocumentStep) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            headerCard,
            const SizedBox(height: 12),
            Expanded(
              child: TerminalPanel(
                color: t.panel,
                borderColor: t.line,
                borderWidth: 1.5,
                padding: const EdgeInsets.all(14),
                child: child,
              ),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [headerCard, const SizedBox(height: 12), child],
      ),
    );
  }
}
