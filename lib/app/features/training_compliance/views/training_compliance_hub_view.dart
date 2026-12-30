import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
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
        backgroundColor: TerminalTheme.primaryFor(
          context,
        ), // Standardized: Bauhaus primary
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
      body: const _HubBody(),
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
          boxShadow: const [],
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
                              style: TerminalTheme.textTheme(context).labelLarge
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
                              style: TerminalTheme.textTheme(context).bodySmall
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

/// Stitch compliance hub: telemetry hero + module/certification readouts.
class _HubBody extends ConsumerStatefulWidget {
  const _HubBody();

  @override
  ConsumerState<_HubBody> createState() => _HubBodyState();
}

class _HubBodyState extends ConsumerState<_HubBody> {
  @override
  void initState() {
    super.initState();
    final trainingNotifier = ref.read(trainingViewModelProvider.notifier);
    final certsNotifier = ref.read(certificationsViewModelProvider.notifier);
    Future.microtask(() {
      if (!mounted) return;
      trainingNotifier.loadModules();
      certsNotifier.loadCertifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final modules = ref.watch(trainingViewModelProvider).modules;
    final certs = ref.watch(certificationsViewModelProvider).certifications;

    final completed = modules
        .where((m) => m.userProgress?.status.toLowerCase() == 'completed')
        .length;
    final pending = modules.length - completed;
    final totalMinutes = modules.fold<int>(
      0,
      (sum, m) => sum + m.durationMinutes,
    );

    return ListView(
      padding: const EdgeInsets.all(BauhausDesign.space4),
      children: [
        // SECURE strip
        Container(
          decoration: BoxDecoration(
            color: t.card,
            border: Border.all(color: t.line),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(Icons.shield_outlined, size: 16, color: t.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'CARENEST // COMPLIANCE',
                  style: t.mono(size: 11, letterSpacing: 1.0),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: t.primaryContainer,
                  border: Border.all(color: t.line),
                ),
                child: Text(
                  'SECURE',
                  style: t.mono(
                    size: 10,
                    color: t.onPrimaryContainer,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BauhausDesign.space4),
        // Telemetry hero 2x2
        Row(
          children: [
            Expanded(
              child: _HubStatTile(
                label: 'MODULES',
                value: '$completed/${modules.length}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HubStatTile(
                label: 'PENDING',
                value: '$pending',
                color: t.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _HubStatTile(
                label: 'CERTS',
                value: '${certs.length}',
                color: t.cobalt,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _HubStatTile(
                label: 'TRAINING',
                value: '${(totalMinutes / 60).toStringAsFixed(1)}h',
              ),
            ),
          ],
        ),
        const SizedBox(height: BauhausDesign.space4),
        _HubSection(
          title: 'MANDATORY MODULES',
          child: modules.isEmpty
              ? Text(
                  'No training modules assigned.',
                  style: t.mono(size: 11, color: t.muted),
                )
              : Column(
                  children: modules
                      .take(4)
                      .map(
                        (m) => _HubListRow(
                          title: m.title,
                          subtitle:
                              '${m.durationMinutes} MIN • ${m.userProgress?.status.toUpperCase() ?? 'PENDING'}',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TrainingModulesView(),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: BauhausDesign.space4),
        _HubSection(
          title: 'STAFF CERTIFICATIONS',
          child: certs.isEmpty
              ? Text(
                  'No certifications on file.',
                  style: t.mono(size: 11, color: t.muted),
                )
              : Column(
                  children: certs
                      .take(4)
                      .map(
                        (c) => _HubListRow(
                          title: c.name,
                          subtitle:
                              '${c.issuer} • EXP ${c.expiryDate.toIso8601String().substring(0, 10)}',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const CertificationsView(),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: BauhausDesign.space4),
        _HubSection(
          title: 'COMPLIANCE CHECKLISTS',
          child: _HubListRow(
            title: AppLocalizations.of(context)!.complianceChecklistsTitle,
            subtitle: AppLocalizations.of(
              context,
            )!.complianceChecklistsSubtitle,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ComplianceChecklistView(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HubStatTile extends StatelessWidget {
  const _HubStatTile({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: t.mono(size: 10, color: t.muted, letterSpacing: 0.8),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: t
                .mono(size: 20, color: color ?? t.lime)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

class _HubSection extends StatelessWidget {
  const _HubSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        border: Border.all(color: t.line),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: t.display(
              size: 13,
              weight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _HubListRow extends StatelessWidget {
  const _HubListRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: t.panel,
            border: Border.all(color: t.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: t.display(size: 13, weight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: t.mono(size: 10, color: t.muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, size: 18, color: t.muted),
            ],
          ),
        ),
      ),
    );
  }
}
