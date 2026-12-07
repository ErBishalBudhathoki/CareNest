import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import '../../models/payroll_adjustment_state.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 1 — the audit trail: every payroll adjustment with who/when/why/what,
/// plus apply (drafts) and revert (applied) actions.
///
/// People are always shown as names (first + last), never raw ids/emails.
class PayrollAuditTab extends ConsumerWidget {
  const PayrollAuditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);
    final vm = ref.read(payrollAdjustmentViewModelProvider.notifier);

    if (state.isLoading && state.adjustments.isEmpty) {
      return const BauhausLoadingState();
    }
    if (state.adjustments.isEmpty) {
      return RefreshIndicator(
        onRefresh: vm.loadAdjustments,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 60),
            BauhausEmptyState(
              title: l10n.payrollTabAudit,
              message: l10n.payrollNoAdjustments,
              icon: Icons.history_rounded,
              actionLabel: l10n.payrollRetry,
              onAction: vm.loadAdjustments,
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.loadAdjustments,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: state.adjustments.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final adjustment = state.adjustments[index];
          return _AdjustmentCard(
            adjustment: adjustment,
            onTap: () => _showDetail(context, ref, adjustment),
          );
        },
      ),
    );
  }

  Future<void> _showDetail(
    BuildContext context,
    WidgetRef ref,
    PayrollAdjustmentItem adjustment,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.surface,
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => _AdjustmentDetailSheet(
          adjustment: adjustment,
          scrollController: scrollController,
          onApply: adjustment.status == 'draft'
              ? () async {
                  final confirmed = await showDialog<bool>(
                    context: sheetContext,
                    builder: (dialogContext) => AlertDialog(
                      title: Text(l10n.payrollConfirmApplyTitle),
                      content: Text(l10n.payrollConfirmApplyBody),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: Text(l10n.cancel),
                        ),
                        BauhausActionButton(
                          text: l10n.payrollApplyButton,
                          variant: BauhausActionVariant.primary,
                          isSmall: true,
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !sheetContext.mounted) return;
                  final navigator = Navigator.of(sheetContext);
                  final messenger = ScaffoldMessenger.of(sheetContext);
                  final error = await ref
                      .read(payrollAdjustmentViewModelProvider.notifier)
                      .applyAdjustment(adjustment.id);
                  navigator.pop();
                  messenger.showSnackBar(
                    SnackBar(content: Text(error ?? l10n.payrollApplied)),
                  );
                }
              : null,
          onRevert: adjustment.status == 'applied'
              ? () async {
                  final reason = await _promptRevertReason(sheetContext);
                  if (reason == null || reason.trim().length < 10) return;
                  if (!sheetContext.mounted) return;
                  final navigator = Navigator.of(sheetContext);
                  final messenger = ScaffoldMessenger.of(sheetContext);
                  final error = await ref
                      .read(payrollAdjustmentViewModelProvider.notifier)
                      .revertAdjustment(adjustment.id, reason.trim());
                  navigator.pop();
                  messenger.showSnackBar(
                    SnackBar(content: Text(error ?? l10n.payrollReverted)),
                  );
                }
              : null,
        ),
      ),
    );
  }

  Future<String?> _promptRevertReason(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.payrollConfirmRevertTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.payrollConfirmRevertBody),
            const SizedBox(height: 12),
            BauhausTextField(
              controller: controller,
              label: l10n.payrollRevertReasonLabel,
              hintText: l10n.payrollRevertReasonHint,
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          BauhausActionButton(
            text: l10n.payrollRevertButton,
            variant: BauhausActionVariant.danger,
            isSmall: true,
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
  }
}

class _AdjustmentCard extends StatelessWidget {
  final PayrollAdjustmentItem adjustment;
  final VoidCallback onTap;

  const _AdjustmentCard({required this.adjustment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final date = adjustment.effectiveDate;
    return BauhausCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _StatusChip(status: adjustment.status),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        adjustment.name,
                        style: BauhausDesign.getTextTheme(context).titleMedium
                            ?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '+${adjustment.percentRaise.toStringAsFixed(2)}%'
                  '${date != null ? '  •  ${DateFormat.yMMMd().format(date.toLocal())}' : ''}'
                  '${adjustment.status == 'applied' ? '  •  ${adjustment.appliedCount} ${l10n.payrollAffectedEmployees}' : ''}',
                  style: BauhausDesign.neoMonoStyle(
                    context,
                    color: cs.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  adjustment.reason,
                  style: BauhausDesign.neoMonoStyle(
                    context,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (label, variant) = switch (status) {
      'draft' => (l10n.payrollStatusDraft, BauhausChipVariant.warning),
      'applied' => (l10n.payrollStatusApplied, BauhausChipVariant.success),
      'reverted' => (l10n.payrollStatusReverted, BauhausChipVariant.neutral),
      _ => (status, BauhausChipVariant.neutral),
    };
    return BauhausChip(
      label: label,
      variant: variant,
      size: BauhausChipSize.small,
    );
  }
}

class _AdjustmentDetailSheet extends StatelessWidget {
  final PayrollAdjustmentItem adjustment;
  final ScrollController scrollController;
  final Future<void> Function()? onApply;
  final Future<void> Function()? onRevert;

  const _AdjustmentDetailSheet({
    required this.adjustment,
    required this.scrollController,
    this.onApply,
    this.onRevert,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final a = adjustment;
    final dateFmt = DateFormat.yMMMd();
    final stampFmt = DateFormat.yMMMd().add_jm();

    // Names only — never ids or emails (project rule).
    String actorLabel(PayrollActor? actor) {
      final name = actor?.name;
      return (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : l10n.payrollUnknownUser;
    }

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            _StatusChip(status: a.status),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                a.name,
                style: BauhausDesign.getTextTheme(context).titleLarge?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '+${a.percentRaise.toStringAsFixed(2)}%'
          '${a.effectiveDate != null ? '  •  ${l10n.payrollEffectiveDate}: ${dateFmt.format(a.effectiveDate!.toLocal())}' : ''}'
          '${a.scopeMode == 'levels' && a.scopeLevels.isNotEmpty ? '  •  ${a.scopeLevels.join(', ')}' : ''}',
          style: BauhausDesign.neoMonoStyle(
            context,
            color: cs.primary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        BauhausSectionHeader(title: l10n.payrollReason),
        const SizedBox(height: 6),
        Text(
          a.reason,
          style: BauhausDesign.getTextTheme(
            context,
          ).bodyMedium?.copyWith(color: cs.onSurface),
        ),
        const SizedBox(height: 16),
        BauhausSectionHeader(title: l10n.payrollAuditTrail),
        const SizedBox(height: 6),
        _AuditRow(
          label: l10n.payrollCreatedByLabel,
          value:
              '${actorLabel(a.createdBy)}'
              '${a.createdAt != null ? '  •  ${stampFmt.format(a.createdAt!.toLocal())}' : ''}',
        ),
        if (a.appliedBy != null)
          _AuditRow(
            label: l10n.payrollAppliedByLabel,
            value:
                '${actorLabel(a.appliedBy)}'
                '${a.appliedAt != null ? '  •  ${stampFmt.format(a.appliedAt!.toLocal())}' : ''}',
          ),
        if (a.revertedBy != null)
          _AuditRow(
            label: l10n.payrollRevertedByLabel,
            value:
                '${actorLabel(a.revertedBy)}'
                '${a.revertedAt != null ? '  •  ${stampFmt.format(a.revertedAt!.toLocal())}' : ''}',
          ),
        if (a.revertReason != null && a.revertReason!.isNotEmpty)
          _AuditRow(
            label: l10n.payrollRevertReasonLabel,
            value: a.revertReason!,
          ),
        const SizedBox(height: 16),
        BauhausSectionHeader(
          title: '${l10n.payrollAffectedEmployees} (${a.affected.length})',
        ),
        const SizedBox(height: 6),
        if (a.affected.isEmpty)
          Text('—', style: TextStyle(color: cs.onSurfaceVariant))
        else
          ...a.affected.map((e) => _AffectedRow(entry: e)),
        const SizedBox(height: 24),
        if (onApply != null)
          BauhausActionButton(
            text: l10n.payrollApplyButton,
            icon: Icons.check_circle_outline_rounded,
            variant: BauhausActionVariant.primary,
            onPressed: onApply,
            isFullWidth: true,
          ),
        if (onApply != null && onRevert != null) const SizedBox(height: 12),
        if (onRevert != null)
          BauhausActionButton(
            text: l10n.payrollRevertButton,
            icon: Icons.undo_rounded,
            variant: BauhausActionVariant.danger,
            onPressed: onRevert,
            isFullWidth: true,
          ),
      ],
    );
  }
}

class _AuditRow extends StatelessWidget {
  final String label;
  final String value;
  const _AuditRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: BauhausDesign.neoMonoStyle(
                context,
                color: cs.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: BauhausDesign.neoMonoStyle(
                context,
                color: cs.onSurface,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AffectedRow extends StatelessWidget {
  final PayrollAffectedEntry entry;
  const _AffectedRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final e = entry;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Name (first + last) only — never the raw id.
                  e.employeeName ?? l10n.payrollEmployeeFallback,
                  style: BauhausDesign.getTextTheme(context).bodyMedium
                      ?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (e.payPoint != null)
                  Text(
                    e.payPoint!,
                    style: BauhausDesign.neoMonoStyle(
                      context,
                      color: cs.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (e.status == 'applied')
            Text(
              e.beforePayRate != null
                  ? '\$${e.beforePayRate!.toStringAsFixed(2)} → '
                        '\$${(e.afterPayRate ?? e.newBaseRate ?? e.beforePayRate!).toStringAsFixed(2)}'
                  : '→ \$${(e.newBaseRate ?? 0).toStringAsFixed(2)}',
              style: BauhausDesign.neoMonoStyle(
                context,
                color: cs.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            )
          else
            Text(
              e.skipReason ?? l10n.payrollSkipped,
              style: BauhausDesign.neoMonoStyle(
                context,
                color: cs.onSurfaceVariant,
                fontSize: 11,
              ),
              textAlign: TextAlign.right,
            ),
        ],
      ),
    );
  }
}
