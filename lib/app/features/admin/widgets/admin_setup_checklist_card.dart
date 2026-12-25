import 'package:carenest/app/features/admin/setup_checklist/admin_setup_checklist.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:carenest/app/features/home/widgets/terminal_theme.dart';

/// The "Finish setup" onboarding card on the admin home.
///
/// Bold Bauhaus card: yellow header strip with a 3D rocket and segmented
/// progress, a role-coloured "next step" call-to-action, and (on expand)
/// 3D-icon step rows. Each step deep-links to its screen via [onStepTap].
class AdminSetupChecklistCard extends StatefulWidget {
  final AdminSetupChecklist checklist;
  final void Function(AdminSetupStep step) onStepTap;

  const AdminSetupChecklistCard({
    super.key,
    required this.checklist,
    required this.onStepTap,
  });

  @override
  State<AdminSetupChecklistCard> createState() =>
      _AdminSetupChecklistCardState();
}

class _StepVisual {
  final String asset;
  final Color color;

  const _StepVisual(this.asset, this.color);
}

class _AdminSetupChecklistCardState extends State<AdminSetupChecklistCard> {
  bool _expanded = false;

  static const _rocketAsset = 'assets/icons/command_desk_3d/rocket.png';

  static _StepVisual _visualFor(String stepId) => switch (stepId) {
    'org-profile' => const _StepVisual(
      'assets/icons/command_desk_3d/business.png',
      TerminalTheme.info,
    ),
    'ndis-status' => const _StepVisual(
      'assets/icons/command_desk_3d/shield.png',
      TerminalTheme.secondary,
    ),
    'bank-details' => const _StepVisual(
      'assets/icons/command_desk_3d/bank.png',
      // Cobalt keeps the step block and its CTA legible with white ink on
      // both terminal modes (muted grey failed the contrast floor).
      TerminalTheme.secondary,
    ),
    'invoicing-email' => const _StepVisual(
      'assets/icons/command_desk_3d/mail.png',
      TerminalTheme.accent,
    ),
    'first-client' => const _StepVisual(
      'assets/icons/command_desk_3d/bust.png',
      TerminalTheme.primary,
    ),
    _ => const _StepVisual(
      'assets/icons/command_desk_3d/tools.png',
      TerminalTheme.primary,
    ),
  };

  AdminSetupStep? get _nextStep {
    for (final step in widget.checklist.steps) {
      if (step.status == AdminSetupStepStatus.todo) return step;
    }
    return null;
  }

  void _toggle() {
    HapticFeedback.lightImpact();
    setState(() => _expanded = !_expanded);
  }

  void _tapStep(AdminSetupStep step) {
    if (step.status == AdminSetupStepStatus.done) return;
    widget.onStepTap(step);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final checklist = widget.checklist;
    final next = _nextStep;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
        boxShadow: const [],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(colorScheme, checklist),
          if (_expanded)
            _buildStepList(colorScheme)
          else if (next != null)
            _buildNextCta(colorScheme, next),
        ],
      ),
    );
  }

  Widget _buildHeader(ColorScheme colorScheme, AdminSetupChecklist checklist) {
    return Container(
      decoration: const BoxDecoration(
        color: TerminalTheme.primary,
        border: Border(
          bottom: BorderSide(color: TerminalTheme.textDark, width: 2),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.all(BauhausDesign.space3),
            child: Row(
              children: [
                _buildAsset(_rocketAsset, 40),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FINISH SETUP',
                        style: TerminalTheme.display(
                          size: 18,
                          weight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: TerminalTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${checklist.completedCount} of ${checklist.total} steps done',
                        style: TerminalTheme.display(
                          size: 11,
                          weight: FontWeight.w700,
                          color: TerminalTheme.textDark.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ),
                _buildProgressBar(checklist),
                const SizedBox(width: BauhausDesign.space3),
                Icon(
                  _expanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  color: TerminalTheme.textDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Rigid segmented progress bar (DESIGN.md progress matrix): teal filled
  /// segments for done steps, paper for the rest, ink-bounded.
  Widget _buildProgressBar(AdminSetupChecklist checklist) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < checklist.total; i++)
          Container(
            width: 14,
            height: 10,
            margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
            decoration: BoxDecoration(
              color: i < checklist.completedCount
                  ? TerminalTheme.secondary
                  : TerminalTheme.surfaceWhite,
              border: Border.all(color: TerminalTheme.line, width: 1.5),
            ),
          ),
      ],
    );
  }

  Widget _buildNextCta(ColorScheme colorScheme, AdminSetupStep step) {
    final visual = _visualFor(step.id);
    final foreground = BauhausDesign.readableOnColor(visual.color);
    return Material(
      color: visual.color,
      child: InkWell(
        onTap: () => _tapStep(step),
        child: Padding(
          padding: const EdgeInsets.all(BauhausDesign.space3),
          child: Row(
            children: [
              _buildAsset(visual.asset, 40),
              const SizedBox(width: BauhausDesign.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEXT: ${step.title.toUpperCase()}',
                      style: TerminalTheme.display(
                        size: 11,
                        weight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: foreground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      step.subtitle,
                      style: TerminalTheme.display(
                        size: 11,
                        weight: FontWeight.w600,
                        color: foreground.withValues(alpha: 0.8),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: BauhausDesign.space2),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: foreground,
                  border: Border.all(color: foreground, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: visual.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepList(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.all(BauhausDesign.space3),
      child: Column(
        children: [
          for (var i = 0; i < widget.checklist.steps.length; i++) ...[
            if (i > 0) const SizedBox(height: BauhausDesign.space2),
            _buildStepRow(colorScheme, widget.checklist.steps[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildStepRow(ColorScheme colorScheme, AdminSetupStep step) {
    final done = step.status == AdminSetupStepStatus.done;
    final unknown = step.status == AdminSetupStepStatus.unknown;
    final visual = _visualFor(step.id);
    final titleColor = done
        ? colorScheme.onSurfaceVariant
        : colorScheme.onSurface;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.outline, width: 2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _tapStep(step),
          child: Padding(
            padding: const EdgeInsets.all(BauhausDesign.space2),
            child: Row(
              children: [
                Opacity(
                  opacity: done ? 0.55 : 1,
                  child: _buildAsset(visual.asset, 32),
                ),
                const SizedBox(width: BauhausDesign.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: TerminalTheme.display(
                          size: 12,
                          weight: FontWeight.w800,
                          color: titleColor,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unknown
                            ? 'Could not check — open to review'
                            : step.subtitle,
                        style: TerminalTheme.display(
                          size: 10,
                          weight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: BauhausDesign.space2),
                _buildStatusBlock(colorScheme, done: done, unknown: unknown),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBlock(
    ColorScheme colorScheme, {
    required bool done,
    required bool unknown,
  }) {
    final Color background;
    final Color foreground;
    final IconData icon;
    if (done) {
      background = TerminalTheme.secondary;
      foreground = TerminalTheme.surfaceWhite;
      icon = Icons.check_rounded;
    } else if (unknown) {
      background = TerminalTheme.warning;
      foreground = TerminalTheme.textDark;
      icon = Icons.help_outline_rounded;
    } else {
      background = TerminalTheme.card;
      foreground = TerminalTheme.surfaceWhite;
      icon = Icons.arrow_outward_rounded;
    }
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: background,
        border: Border.all(color: TerminalTheme.textDark, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 15, color: foreground),
    );
  }

  Widget _buildAsset(String asset, double size) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
    );
  }
}
