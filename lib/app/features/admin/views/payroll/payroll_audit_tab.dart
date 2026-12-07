import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:carenest/app/shared/constants/bauhaus_design.dart';
import '../../models/payroll_adjustment_state.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 1 — the audit trail: every payroll adjustment with who/when/why/what,
/// plus the revert action for applied adjustments.
class PayrollAuditTab extends ConsumerWidget {
  const PayrollAuditTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);
    final vm = ref.read(payrollAdjustmentViewModelProvider.notifier);

    if (state.isLoading && state.adjustments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.adjustments.isEmpty) {
      return RefreshIndicator(
        onRefresh: vm.loadAdjustments,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            Icon(
              Icons.history_rounded,
              size: 64,
              color: Colors.white.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                l10n.payrollNoAdjustments,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: vm.loadAdjustments,
      child: ListView.separated(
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
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: BauhausDesign.neutral,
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
                      backgroundColor: BauhausDesign.neutral,
                      title: Text(l10n.payrollConfirmApplyTitle),
                      content: Text(
                        l10n.payrollConfirmApplyBody,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                          child: Text(l10n.cancel),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: BauhausDesign.primary,
                          ),
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                          child: Text(
                            l10n.payrollApplyButton,
                            style: const TextStyle(color: Colors.black),
                          ),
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
                    SnackBar(
                      content: Text(
                        error ?? l10n.payrollApplied,
                        style: TextStyle(
                          color: error == null ? null : BauhausDesign.error,
                        ),
                      ),
                    ),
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
                    SnackBar(
                      content: Text(
                        error ?? l10n.payrollReverted,
                        style: TextStyle(
                          color: error == null ? null : BauhausDesign.error,
                        ),
                      ),
                    ),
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
        backgroundColor: BauhausDesign.neutral,
        title: Text(l10n.payrollConfirmRevertTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.payrollConfirmRevertBody,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.payrollRevertReasonLabel,
                hintText: l10n.payrollRevertReasonHint,
                labelStyle: const TextStyle(color: Colors.white70),
                hintStyle: const TextStyle(color: Colors.white38),
                enabledBorder: OutlineInputBorder(
                  borderSide: const BorderSide(color: Colors.white38),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderSide: BorderSide(color: BauhausDesign.primary),
                ),
              ),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: BauhausDesign.error),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: Text(l10n.payrollRevertButton),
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
    final date = adjustment.effectiveDate;
    return Card(
      color: Colors.white.withOpacity(0.06),
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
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
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      adjustment.reason,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white38),
            ],
          ),
        ),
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
    final (label, color) = switch (status) {
      'draft' => (l10n.payrollStatusDraft, BauhausDesign.warning),
      'applied' => (l10n.payrollStatusApplied, BauhausDesign.success),
      'reverted' => (l10n.payrollStatusReverted, Colors.white38),
      _ => (status, Colors.white38),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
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
    final a = adjustment;
    final dateFmt = DateFormat.yMMMd();
    final stampFmt = DateFormat.yMMMd().add_jm();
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
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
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
          style: const TextStyle(color: BauhausDesign.primary, fontSize: 14),
        ),
        const SizedBox(height: 16),
        _Section(title: l10n.payrollReason),
        Text(a.reason, style: const TextStyle(color: Colors.white)),
        const SizedBox(height: 16),
        _Section(title: l10n.payrollAuditTrail),
        _AuditRow(
          label: l10n.payrollCreatedByLabel,
          value:
              '${a.createdBy?.email ?? '—'}'
              '${a.createdAt != null ? '  •  ${stampFmt.format(a.createdAt!.toLocal())}' : ''}',
        ),
        if (a.appliedBy != null)
          _AuditRow(
            label: l10n.payrollAppliedByLabel,
            value:
                '${a.appliedBy?.email ?? '—'}'
                '${a.appliedAt != null ? '  •  ${stampFmt.format(a.appliedAt!.toLocal())}' : ''}',
          ),
        if (a.revertedBy != null)
          _AuditRow(
            label: l10n.payrollRevertedByLabel,
            value:
                '${a.revertedBy?.email ?? '—'}'
                '${a.revertedAt != null ? '  •  ${stampFmt.format(a.revertedAt!.toLocal())}' : ''}',
          ),
        if (a.revertReason != null && a.revertReason!.isNotEmpty)
          _AuditRow(
            label: l10n.payrollRevertReasonLabel,
            value: a.revertReason!,
          ),
        const SizedBox(height: 16),
        _Section(
          title: '${l10n.payrollAffectedEmployees} (${a.affected.length})',
        ),
        if (a.affected.isEmpty)
          const Text('—', style: TextStyle(color: Colors.white38))
        else
          ...a.affected.map(
            (e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.employeeName ?? e.employeeId,
                          style: const TextStyle(color: Colors.white),
                        ),
                        if (e.payPoint != null)
                          Text(
                            'pay point ${e.payPoint}',
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (e.status == 'applied')
                    Text(
                      e.beforePayRate != null
                          ? '\$${e.beforePayRate!.toStringAsFixed(2)} → '
                                '\$${(e.afterPayRate ?? e.newBaseRate ?? e.beforePayRate!).toStringAsFixed(2)}'
                          : '→ \$${(e.newBaseRate ?? 0).toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: BauhausDesign.primary,
                        fontSize: 12,
                      ),
                    )
                  else
                    Text(
                      e.skipReason ?? l10n.payrollSkipped,
                      style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
        if (onApply != null)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: BauhausDesign.primary,
            ),
            onPressed: onApply,
            icon: Icon(Icons.check_circle_outline_rounded, color: Colors.black),
            label: Text(
              l10n.payrollApplyButton,
              style: const TextStyle(color: Colors.black),
            ),
          ),
        if (onApply != null && onRevert != null) const SizedBox(height: 12),
        if (onRevert != null)
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: BauhausDesign.error),
            onPressed: onRevert,
            icon: const Icon(Icons.undo_rounded),
            label: Text(l10n.payrollRevertButton),
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 11,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  final String label;
  final String value;
  const _AuditRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
