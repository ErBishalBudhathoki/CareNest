import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/features/training_compliance/providers/training_compliance_providers.dart';
import 'package:carenest/app/features/training_compliance/models/training_module.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
class _TrainingModulesViewBody extends ConsumerStatefulWidget {
  const _TrainingModulesViewBody();

  @override
  ConsumerState<_TrainingModulesViewBody> createState() =>
      _TrainingModulesViewState();
}

class _TrainingModulesViewState extends ConsumerState<_TrainingModulesViewBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(trainingViewModelProvider.notifier).loadModules();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trainingViewModelProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          AppLocalizations.of(context)!.trainingModulesTitle,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: TerminalTheme.primary),
            )
          : state.modules.isEmpty
          ? Center(
              child: Text(
                AppLocalizations.of(context)!.noTrainingModulesMessage,
                style: TerminalTheme.textTheme(context).bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(BauhausDesign.space4),
              itemCount: state.modules.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: BauhausDesign.space3),
              itemBuilder: (context, index) {
                final module = state.modules[index];
                return _buildModuleCard(context, module);
              },
            ),
    );
  }

  Widget _buildModuleCard(BuildContext context, TrainingModule module) {
    final isCompleted =
        module.userProgress?.status.toLowerCase() == 'completed';
    final progress = module.userProgress?.progressPercentage ?? 0;

    return BauhausCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  module.title,
                  style: TerminalTheme.textTheme(context).titleMedium,
                ),
              ),
              if (isCompleted)
                const Icon(
                  Icons.check_circle,
                  color: TerminalTheme.success,
                  size: 24,
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space2),
          Text(
            module.description,
            style: TerminalTheme.textTheme(context).bodyMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: BauhausDesign.space3),
          Row(
            children: [
              Icon(
                Icons.timer,
                size: 16,
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              const SizedBox(width: 4),
              Text(
                '${module.durationMinutes} min',
                style: TerminalTheme.textTheme(context).bodyMedium,
              ),
              const Spacer(),
              if (module.userProgress != null && !isCompleted)
                Text(
                  '$progress% Completed',
                  style: TerminalTheme.textTheme(
                    context,
                  ).labelLarge?.copyWith(color: TerminalTheme.primary),
                ),
            ],
          ),
          const SizedBox(height: BauhausDesign.space3),
          SizedBox(
            width: double.infinity,
            child: BauhausButton(
              text: isCompleted
                  ? AppLocalizations.of(context)!.reviewButton
                  : (module.userProgress != null
                        ? AppLocalizations.of(context)!.continueButton
                        : AppLocalizations.of(context)!.startButton),
              backgroundColor: isCompleted
                  ? TerminalTheme.secondary
                  : TerminalTheme.primary,
              onPressed: () {
                // Navigate to detail/player view
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TrainingDetailView(module: module),
                  ),
                );
              },
            ),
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
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          module.title,
          style: TerminalTheme.textTheme(context).titleLarge?.copyWith(
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
        backgroundColor: TerminalTheme.primary, // Standardized: Bauhaus primary
        foregroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary, // Standardized
        systemOverlayStyle: SystemUiOverlayStyle.light,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(
          color: Theme.of(context).colorScheme.onPrimary,
        ),
        elevation: 0,
        shape: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface,
            width: 2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(BauhausDesign.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              module.description,
              style: TerminalTheme.textTheme(context).bodyLarge,
            ),
            const SizedBox(height: BauhausDesign.space4),
            // Placeholder for content player (Video/Text)
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onPrimary,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
                boxShadow: const [BauhausDesign.shadowHardSm],
              ),
              child: Center(
                child: Icon(
                  module.contentType == AppLocalizations.of(context)!.videoType
                      ? Icons.play_circle_fill
                      : Icons.article,
                  size: 64,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ),
            const SizedBox(height: BauhausDesign.space4),
            Text(
              AppLocalizations.of(context)!.contentLabel(module.contentType),
              style: TerminalTheme.textTheme(context).titleMedium,
            ),
            if (module.contentText != null) ...[
              const SizedBox(height: BauhausDesign.space2),
              Text(
                module.contentText!,
                style: TerminalTheme.textTheme(context).bodyMedium,
              ),
            ],
            if (module.contentUrl != null) ...[
              const SizedBox(height: BauhausDesign.space2),
              GestureDetector(
                onTap: () async {
                  final uri = Uri.tryParse(module.contentUrl!);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Text(
                  AppLocalizations.of(context)!.linkLabel(module.contentUrl!),
                  style: TerminalTheme.textTheme(context).bodyMedium
                      ?.copyWith(
                        color: TerminalTheme.secondary,
                        decoration: TextDecoration.underline,
                      ),
                ),
              ),
            ],

            const SizedBox(height: BauhausDesign.space6),
            SizedBox(
              width: double.infinity,
              child: BauhausButton(
                text: AppLocalizations.of(context)!.markAsCompletedButton,
                onPressed: () {
                  ref
                      .read(trainingViewModelProvider.notifier)
                      .updateProgress(module.id!, 'completed', 100);
                  Navigator.pop(context);
                },
              ),
            ),
          ],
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
      child: _TrainingModulesViewBody(),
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
