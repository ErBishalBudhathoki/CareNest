import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/training_compliance/views/certifications_view.dart';
import 'package:carenest/app/features/training_compliance/views/training_modules_view.dart';
import 'package:carenest/app/features/training_compliance/views/compliance_checklist_view.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _TrainingComplianceHubViewBody extends ConsumerWidget {
  const _TrainingComplianceHubViewBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        title: Text(
          AppLocalizations.of(context)!.trainingComplianceTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary, // Standardized
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(BauhausDesign.space4),
        children: [
          _buildNavCard(
            context,
            title: AppLocalizations.of(context)!.certificationsTitle,
            subtitle: AppLocalizations.of(context)!.certificationsSubtitle,
            icon: Icons.card_membership,
            color: TerminalTheme.primary,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CertificationsView()),
            ),
          ),
          const SizedBox(height: BauhausDesign.space4),
          _buildNavCard(
            context,
            title: AppLocalizations.of(context)!.trainingModulesTitle,
            subtitle: AppLocalizations.of(context)!.trainingModulesSubtitle,
            icon: Icons.school,
            color: TerminalTheme.secondary,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TrainingModulesView()),
            ),
          ),
          const SizedBox(height: BauhausDesign.space4),
          _buildNavCard(
            context,
            title: AppLocalizations.of(context)!.complianceChecklistsTitle,
            subtitle: AppLocalizations.of(
              context,
            )!.complianceChecklistsSubtitle,
            icon: Icons.checklist,
            color: TerminalTheme.accent,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ComplianceChecklistView(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: Theme.of(context).colorScheme.outline,
            width: 2,
          ),
          color: Theme.of(context).colorScheme.surface,
          boxShadow: const [BauhausDesign.shadowHard],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              Container(width: 10, color: color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(BauhausDesign.space4),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          border: Border.all(color: color, width: 2),
                        ),
                        child: Icon(icon, size: 22, color: color),
                      ),
                      const SizedBox(width: BauhausDesign.space3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title.toUpperCase(),
                              style: TerminalTheme.textTheme(context)
                                  .labelLarge
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurface,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: BauhausDesign.space1),
                            Text(
                              subtitle,
                              style: TerminalTheme.textTheme(context)
                                  .bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: BauhausDesign.space2),
                      Icon(
                        Icons.chevron_right,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [TrainingComplianceHubView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class TrainingComplianceHubView extends StatelessWidget {


  const TrainingComplianceHubView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _TrainingComplianceHubViewBody(),
    );
  }
}
