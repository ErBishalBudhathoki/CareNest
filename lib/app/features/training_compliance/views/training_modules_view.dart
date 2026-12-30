import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/features/training_compliance/models/training_module.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

class _TrainingModulesViewBody extends ConsumerStatefulWidget {
  const _TrainingModulesViewBody();

  @override
  ConsumerState<_TrainingModulesViewBody> createState() =>
      _TrainingModulesViewState();
}

class _TrainingModulesViewState
    extends ConsumerState<_TrainingModulesViewBody> {
  int _filterIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(trainingViewModelProvider.notifier).loadModules();
    });
  }

  bool _isCompleted(TrainingModule module) {
    return module.userProgress?.status.toLowerCase() == 'completed';
  }

  List<TrainingModule> _filteredModules(List<TrainingModule> modules) {
    return switch (_filterIndex) {
      1 => modules.where((m) => !_isCompleted(m)).toList(),
      2 => modules.where(_isCompleted).toList(),
      _ => modules,
    };
  }

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(trainingViewModelProvider);
    final modules = state.modules;
    final completedCount = modules.where(_isCompleted).length;
    final overallRatio = modules.isNotEmpty
        ? completedCount / modules.length
        : 0.0;
    final filtered = _filteredModules(modules);

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: l10n.trainingModulesTitle,
        subtitle: 'NDIS // TRAINING',
      ),
      body: state.isLoading
          ? Center(child: CircularProgressIndicator(color: t.lime))
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                TerminalContextBanner(
                  label: 'TRAINING TELEMETRY',
                  title: '$completedCount/${modules.length} COMPLETED',
                  accent: t.lime,
                  trailing: TerminalStatusChip(
                    label: '${(overallRatio * 100).round()}% OVERALL',
                    color: t.lime,
                  ),
                  footer: TerminalProgressBar(
                    value: overallRatio,
                    color: t.lime,
                    height: 8,
                  ),
                ),
                const SizedBox(height: 12),
                TerminalFilterBar(
                  labels: const ['ALL', 'ASSIGNED', 'DONE'],
                  selectedIndex: _filterIndex,
                  onSelected: (index) => setState(() => _filterIndex = index),
                ),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  TerminalPanel(
                    borderWidth: 1.5,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.school_outlined, size: 32, color: t.muted),
                        const SizedBox(height: 10),
                        Text(
                          l10n.noTrainingModulesMessage,
                          textAlign: TextAlign.center,
                          style: t.mono(
                            size: 12,
                            weight: FontWeight.w600,
                            color: t.muted,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < filtered.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    _buildModuleCard(context, t, l10n, filtered[i]),
                  ],
              ],
            ),
    );
  }

  Widget _buildModuleCard(
    BuildContext context,
    TerminalThemeContext t,
    AppLocalizations l10n,
    TrainingModule module,
  ) {
    final isCompleted = _isCompleted(module);
    final progress = isCompleted
        ? 100
        : (module.userProgress?.progressPercentage ?? 0);
    final hasProgress = module.userProgress != null;
    final statusLabel = isCompleted
        ? 'COMPLETED'
        : (hasProgress ? 'IN PROGRESS' : 'ASSIGNED');
    final statusColor = isCompleted
        ? t.lime
        : (hasProgress ? t.orange : t.cobalt);
    final stripeColor = isCompleted ? t.cobalt : t.lime;

    return TerminalPanel(
      borderWidth: 1.5,
      stripeColor: stripeColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  module.title,
                  style: t.display(
                    size: 15,
                    weight: FontWeight.w800,
                    color: t.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${module.durationMinutes} MIN',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: t.muted,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TerminalStatusChip(label: module.contentType, color: t.muted),
              Text(
                statusLabel,
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: statusColor,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            module.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.mono(
              size: 11,
              weight: FontWeight.w500,
              color: t.muted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'PROGRESS',
                  style: t.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: t.muted,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Text(
                '$progress%',
                style: t.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: isCompleted ? t.lime : t.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TerminalProgressBar(
            value: progress / 100.0,
            color: isCompleted ? t.lime : (hasProgress ? t.lime : t.cobalt),
            height: 6,
          ),
          const SizedBox(height: 12),
          TerminalActionButton(
            label: isCompleted
                ? l10n.reviewButton
                : (hasProgress ? l10n.continueButton : l10n.startButton),
            icon: isCompleted ? null : Icons.arrow_forward,
            outlined: isCompleted,
            background: isCompleted ? null : t.lime,
            height: 42,
            uppercase: false,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TrainingDetailView(module: module),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TrainingDetailViewBody extends ConsumerWidget {
  final TrainingModule module;

  const _TrainingDetailViewBody({required this.module});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final isVideo = module.contentType == l10n.videoType;

    return Scaffold(
      backgroundColor: t.bg,
      appBar: TerminalAppBar(
        title: module.title,
        subtitle: '${module.durationMinutes} MIN // ${module.contentType}',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TerminalPanel(
              borderWidth: 1.5,
              stripeColor: t.lime,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      TerminalStatusChip(
                        label: module.contentType,
                        color: t.cobalt,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${module.durationMinutes} MIN',
                        style: t.mono(
                          size: 10.5,
                          weight: FontWeight.w700,
                          color: t.muted,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    module.description,
                    style: t.mono(
                      size: 12,
                      weight: FontWeight.w500,
                      color: t.text,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              height: 196,
              width: double.infinity,
              decoration: BoxDecoration(
                color: t.panel,
                border: Border.all(color: t.line, width: 1.5),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.card,
                      border: Border.all(color: t.lime, width: 2),
                    ),
                    child: Icon(
                      isVideo ? Icons.play_arrow : Icons.article_outlined,
                      size: 36,
                      color: t.lime,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    module.contentType.toUpperCase(),
                    style: t.mono(
                      size: 10,
                      weight: FontWeight.w700,
                      color: t.muted,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TerminalSectionBar(title: l10n.contentLabel(module.contentType)),
            if (module.contentText != null) ...[
              const SizedBox(height: 10),
              TerminalPanel(
                padding: const EdgeInsets.all(14),
                child: Text(
                  module.contentText!,
                  style: t.mono(
                    size: 12,
                    weight: FontWeight.w500,
                    color: t.text,
                    height: 1.5,
                  ),
                ),
              ),
            ],
            if (module.contentUrl != null) ...[
              const SizedBox(height: 10),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () async {
                    final uri = Uri.tryParse(module.contentUrl!);
                    if (uri != null) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  child: TerminalPanel(
                    borderColor: t.cobalt,
                    borderWidth: 1.5,
                    stripeColor: t.cobalt,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(Icons.open_in_new, size: 18, color: t.cobalt),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l10n.linkLabel(module.contentUrl!),
                            style: t.mono(
                              size: 11.5,
                              weight: FontWeight.w700,
                              color: t.cobalt,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: TerminalBottomActionBar(
        child: TerminalActionButton(
          label: l10n.markAsCompletedButton,
          icon: Icons.check,
          uppercase: false,
          onPressed: () {
            ref
                .read(trainingViewModelProvider.notifier)
                .updateProgress(module.id!, 'completed', 100);
            Navigator.pop(context);
          },
        ),
      ),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [TrainingModulesView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class TrainingModulesView extends StatelessWidget {
  const TrainingModulesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: const _TrainingModulesViewBody(),
    );
  }
}

/// Dark Kinetic Terminal wrapper: applies the employee app theme above
/// [TrainingDetailView] so the screen and anything it opens (dialogs, sheets) render in
/// the terminal palette.
class TrainingDetailView extends StatelessWidget {
  final TrainingModule module;

  const TrainingDetailView({super.key, required this.module});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: TerminalTheme.ambient(context),
      child: _TrainingDetailViewBody(module: module),
    );
  }
}
