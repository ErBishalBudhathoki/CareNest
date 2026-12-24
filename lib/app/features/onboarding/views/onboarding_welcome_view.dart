import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:carenest/app/routes/app_pages.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/button_widget.dart';
import '../providers/onboarding_providers.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

class OnboardingWelcomeView extends ConsumerStatefulWidget {
  const OnboardingWelcomeView({super.key});

  @override
  ConsumerState<OnboardingWelcomeView> createState() =>
      _OnboardingWelcomeViewState();
}

class _OnboardingWelcomeViewState extends ConsumerState<OnboardingWelcomeView> {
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

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeaderCard(),
                      const SizedBox(height: BauhausDesign.space3),
                      _buildIllustrationCard(colorScheme),
                      const SizedBox(height: BauhausDesign.space4),
                      Text(
                        'Add your payroll, tax, superannuation, and compliance details so your account can be approved and ready for work.',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          height: 1.45,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: BauhausDesign.space4),
                      const _WelcomePoint(
                        asset: 'assets/icons/command_desk_3d/memo.png',
                        title: 'One screen at a time',
                        body:
                            'Work through your profile in clear steps without jumping across tabs.',
                      ),
                      const SizedBox(height: BauhausDesign.space2),
                      const _WelcomePoint(
                        asset: 'assets/icons/command_desk_3d/scroll.png',
                        title: 'Restart from the beginning',
                        body:
                            'If you leave mid-way, you will still see this welcome screen again before continuing.',
                      ),
                      const SizedBox(height: BauhausDesign.space2),
                      const _WelcomePoint(
                        asset: 'assets/icons/command_desk_3d/cloud.png',
                        title: 'Submit everything in app',
                        body:
                            'Upload identity and training documents directly from your device.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: BauhausDesign.space3),
              ButtonWidget(
                buttonText: 'Start Onboarding',
                onPressed: () {
                  Navigator.pushReplacementNamed(
                    context,
                    Routes.onboardingStepper,
                    arguments: const {'restartFromBeginning': true},
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Hazard-yellow banner card: the onboarding identity in ink on the bold
  /// Bauhaus plane, with a 3D ID-card icon.
  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: TerminalTheme.primary,
        border: Border.all(color: TerminalTheme.textDark, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/icons/command_desk_3d/id-card.png',
            width: 44,
            height: 44,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox(width: 44, height: 44),
          ),
          const SizedBox(width: BauhausDesign.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EMPLOYEE ONBOARDING',
                  style: GoogleFonts.oswald(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: TerminalTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Complete your profile before your first shift',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: TerminalTheme.textDark.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIllustrationCard(ColorScheme colorScheme) {
    return Container(
      height: 220,
      padding: const EdgeInsets.all(BauhausDesign.space3),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [BauhausDesign.shadowHardSm],
      ),
      child: SvgPicture.asset(
        'assets/ui_assets_svg/onboarding_welcome.svg',
        fit: BoxFit.contain,
      ),
    );
  }
}

class _WelcomePoint extends StatelessWidget {
  const _WelcomePoint({
    required this.asset,
    required this.title,
    required this.body,
  });

  final String asset;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(BauhausDesign.space2),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            asset,
            width: 28,
            height: 28,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox(width: 28, height: 28),
          ),
          const SizedBox(width: BauhausDesign.space2),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
                children: [
                  TextSpan(
                    text: '$title. ',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  TextSpan(text: body),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
