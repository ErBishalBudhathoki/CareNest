import 'package:carenest/app/features/home/widgets/terminal_theme.dart';
import 'package:carenest/app/shared/widgets/app_snack_bars.dart';
import 'package:carenest/app/shared/widgets/bauhaus_widgets.dart';
import 'package:carenest/app/shared/widgets/terminal_kit.dart';
import 'package:carenest/generated/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../models/payroll_adjustment_state.dart';
import '../../viewmodels/payroll_adjustment_view_model.dart';

/// Tab 1 — the audit trail: every payroll adjustment with who/when/why/what,
/// plus apply (drafts) and revert (applied) actions.
///
/// People are always shown as names (first + last), never raw ids/emails.
class PayrollAuditTab extends ConsumerStatefulWidget {
  const PayrollAuditTab({super.key});

  @override
  ConsumerState<PayrollAuditTab> createState() => _PayrollAuditTabState();
}

class _PayrollAuditTabState extends ConsumerState<PayrollAuditTab> {
  int _filterIndex = 0; // 0 = ALL, 1 = DRAFT, 2 = APPLIED

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(payrollAdjustmentViewModelProvider);
    final vm = ref.read(payrollAdjustmentViewModelProvider.notifier);

    if (state.isLoading && state.adjustments.isEmpty) {
      return const BauhausLoadingState();
    }
    if (state.adjustments.isEmpty) {
      return RefreshIndicator(
        color: t.lime,
        backgroundColor: t.panel,
        onRefresh: vm.loadAdjustments,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(14),
          children: [
            const SizedBox(height: 40),
            TerminalPanel(
              borderColor: t.line,
              stripeColor: t.muted,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.history_sharp, size: 32, color: t.muted),
                  const SizedBox(height: 12),
                  Text(
                    l10n.payrollTabAudit.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: t.display(
                      size: 16,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.payrollNoAdjustments,
                    textAlign: TextAlign.center,
                    style: t.mono(
                      size: 11,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TerminalActionButton(
                    label: l10n.payrollRetry,
                    icon: Icons.refresh_sharp,
                    outlined: true,
                    onPressed: vm.loadAdjustments,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final all = state.adjustments;
    final draftCount = all.where((a) => a.status == 'draft').length;
    final appliedCount = all.where((a) => a.status == 'applied').length;
    final filtered = switch (_filterIndex) {
      1 => all.where((a) => a.status == 'draft').toList(),
      2 => all.where((a) => a.status == 'applied').toList(),
      _ => all,
    };

    return RefreshIndicator(
      color: t.lime,
      backgroundColor: t.panel,
      onRefresh: vm.loadAdjustments,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.payrollStatusDraft,
                  value: draftCount.toString().padLeft(2, '0'),
                  accent: t.orange,
                  valueColor: draftCount > 0 ? t.orange : t.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: l10n.payrollStatusApplied,
                  value: appliedCount.toString().padLeft(2, '0'),
                  accent: t.lime,
                  valueColor: t.text,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TerminalKpiTile(
                  label: 'Records',
                  value: all.length.toString().padLeft(2, '0'),
                  accent: t.secondary,
                  valueColor: t.lime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TerminalFilterBar(
            labels: ['ALL', l10n.payrollStatusDraft, l10n.payrollStatusApplied],
            selectedIndex: _filterIndex,
            onSelected: (index) => setState(() => _filterIndex = index),
          ),
          const SizedBox(height: 14),
          TerminalSectionBar(
            title: '01 // Audit Ledger',
            trailing: '${filtered.length} ITEMS',
            accent: t.lime,
          ),
          const SizedBox(height: 10),
          if (filtered.isEmpty)
            TerminalPanel(
              borderColor: t.line,
              padding: const EdgeInsets.all(16),
              child: Text(
                'No adjustments match this status filter.',
                style: t.mono(
                  size: 11,
                  weight: FontWeight.w500,
                  color: t.muted,
                ),
              ),
            )
          else
            for (final adjustment in filtered) ...[
              _AdjustmentCard(
                adjustment: adjustment,
                onTap: () => _showDetail(context, adjustment),
              ),
              const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }

  Future<void> _showDetail(
    BuildContext context,
    PayrollAdjustmentItem adjustment,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final t = TerminalTheme.forContext(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: t.bg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.45,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => _AdjustmentDetailSheet(
          adjustment: adjustment,
          scrollController: scrollController,
          onApply: adjustment.status == 'draft'
              ? () async {
                  final st = TerminalTheme.forContext(sheetContext);
                  final confirmed = await showDialog<bool>(
                    context: sheetContext,
                    builder: (dialogContext) => BauhausDialog(
                      tone: BauhausDialogTone.primary,
                      icon: Icons.check_circle_outline_sharp,
                      title: Text(l10n.payrollConfirmApplyTitle.toUpperCase()),
                      content: Text(
                        l10n.payrollConfirmApplyBody,
                        style: st.mono(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: st.text,
                          height: 1.4,
                        ),
                      ),
                      actions: [
                        TerminalActionButton(
                          label: l10n.cancel,
                          outlined: true,
                          expand: false,
                          height: 40,
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(false),
                        ),
                        TerminalActionButton(
                          label: l10n.payrollApplyButton,
                          expand: false,
                          height: 40,
                          onPressed: () =>
                              Navigator.of(dialogContext).pop(true),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true || !sheetContext.mounted) return;
                  final navigator = Navigator.of(sheetContext);
                  final error = await ref
                      .read(payrollAdjustmentViewModelProvider.notifier)
                      .applyAdjustment(adjustment.id);
                  if (!sheetContext.mounted) return;
                  navigator.pop();
                  if (error != null) {
                    showErrorSnack(context, error);
                  } else {
                    showSuccessSnack(context, l10n.payrollApplied);
                  }
                }
              : null,
          onRevert: adjustment.status == 'applied'
              ? () async {
                  final reason = await _promptRevertReason(sheetContext);
                  if (reason == null || reason.trim().length < 10) return;
                  if (!sheetContext.mounted) return;
                  final navigator = Navigator.of(sheetContext);
                  final error = await ref
                      .read(payrollAdjustmentViewModelProvider.notifier)
                      .revertAdjustment(adjustment.id, reason.trim());
                  if (!sheetContext.mounted) return;
                  navigator.pop();
                  if (error != null) {
                    showErrorSnack(context, error);
                  } else {
                    showSuccessSnack(context, l10n.payrollReverted);
                  }
                }
              : null,
        ),
      ),
    );
  }

  Future<String?> _promptRevertReason(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final st = TerminalTheme.forContext(context);
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => BauhausDialog(
        tone: BauhausDialogTone.danger,
        icon: Icons.undo_sharp,
        title: Text(l10n.payrollConfirmRevertTitle.toUpperCase()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.payrollConfirmRevertBody,
              style: st.mono(
                size: 11.5,
                weight: FontWeight.w500,
                color: st.text,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            BauhausTextField(
              controller: controller,
              label: l10n.payrollRevertReasonLabel.toUpperCase(),
              hintText: l10n.payrollRevertReasonHint,
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TerminalActionButton(
            label: l10n.cancel,
            outlined: true,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          TerminalActionButton(
            label: l10n.payrollRevertButton,
            background: st.error,
            expand: false,
            height: 40,
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }
}

Color _statusAccent(TerminalThemeContext t, String status) {
  return switch (status) {
    'applied' => t.lime,
    'draft' => t.orange,
    'reverted' => t.secondary,
    _ => t.muted,
  };
}

String _statusLabel(AppLocalizations l10n, String status) {
  return switch (status) {
    'draft' => l10n.payrollStatusDraft,
    'applied' => l10n.payrollStatusApplied,
    'reverted' => l10n.payrollStatusReverted,
    _ => status.toUpperCase(),
  };
}

String _actorName(PayrollActor? actor, AppLocalizations l10n) {
  final name = actor?.name?.trim();
  if (name != null && name.isNotEmpty) return name;
  return l10n.payrollUnknownUser;
}

class _AdjustmentCard extends StatelessWidget {
  final PayrollAdjustmentItem adjustment;
  final VoidCallback onTap;

  const _AdjustmentCard({required this.adjustment, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final accent = _statusAccent(t, adjustment.status);
    final stampSource =
        adjustment.appliedAt ??
        adjustment.createdAt ??
        adjustment.effectiveDate;
    final stampText = stampSource != null
        ? DateFormat(
            'dd MMM yyyy • HH:mm',
          ).format(stampSource.toLocal()).toUpperCase()
        : 'UNSCHEDULED';
    final actor = _actorName(
      adjustment.appliedBy ?? adjustment.createdBy,
      l10n,
    );
    final scopeText =
        adjustment.scopeMode == 'levels' && adjustment.scopeLevels.isNotEmpty
        ? adjustment.scopeLevels.join(', ').toUpperCase()
        : 'ALL STAFF';

    return InkWell(
      onTap: onTap,
      child: TerminalPanel(
        color: t.card,
        borderColor: t.line,
        stripeColor: accent,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    stampText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t
                        .mono(
                          size: 10,
                          weight: FontWeight.w600,
                          color: t.muted,
                          letterSpacing: 0.6,
                        )
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: '+${adjustment.percentRaise.toStringAsFixed(2)}%',
                  color: accent,
                  fontSize: 10.5,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    adjustment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.display(
                      size: 15,
                      weight: FontWeight.w800,
                      color: t.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TerminalStatusChip(
                  label: _statusLabel(l10n, adjustment.status),
                  color: accent,
                  fontSize: 9,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'ACTOR: ${actor.toUpperCase()}  |  SCOPE: $scopeText',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.mono(
                size: 10,
                weight: FontWeight.w700,
                color: t.text.withValues(alpha: 0.85),
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Expanded(
                  child: Text(
                    adjustment.reason,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 10.5,
                      weight: FontWeight.w500,
                      color: t.muted,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_sharp, color: t.muted, size: 18),
              ],
            ),
            if (adjustment.status == 'applied') ...[
              const SizedBox(height: 7),
              Divider(color: t.line, height: 1, thickness: 1),
              const SizedBox(height: 6),
              Text(
                '${adjustment.appliedCount} ${l10n.payrollAffectedEmployees.toUpperCase()}',
                style: t
                    .mono(
                      size: 9.5,
                      weight: FontWeight.w700,
                      color: t.lime,
                      letterSpacing: 0.6,
                    )
                    .copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ],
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
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final a = adjustment;
    final accent = _statusAccent(t, a.status);
    final dateFmt = DateFormat.yMMMd();
    final stampFmt = DateFormat.yMMMd().add_jm();

    return Container(
      decoration: BoxDecoration(
        color: t.bg,
        border: Border(top: BorderSide(color: t.lime, width: 2)),
      ),
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Center(child: Container(width: 44, height: 4, color: t.line)),
          const SizedBox(height: 14),
          TerminalContextBanner(
            label: _statusLabel(l10n, a.status),
            title: a.name,
            accent: accent,
            trailing: TerminalStatusChip(
              label: '+${a.percentRaise.toStringAsFixed(2)}%',
              color: accent,
              filled: true,
              fontSize: 11,
            ),
            subtitle: [
              if (a.effectiveDate != null)
                '${l10n.payrollEffectiveDate.toUpperCase()}: '
                    '${dateFmt.format(a.effectiveDate!.toLocal())}',
              if (a.scopeMode == 'levels' && a.scopeLevels.isNotEmpty)
                a.scopeLevels.join(', ').toUpperCase(),
            ].join('  •  '),
          ),
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: '01 // ${l10n.payrollReason}',
            accent: accent,
          ),
          const SizedBox(height: 8),
          TerminalPanel(
            color: t.card,
            borderColor: t.line,
            padding: const EdgeInsets.all(12),
            child: Text(
              a.reason,
              style: t.mono(
                size: 11.5,
                weight: FontWeight.w500,
                color: t.text,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: '02 // ${l10n.payrollAuditTrail}',
            accent: t.secondary,
          ),
          const SizedBox(height: 8),
          TerminalPanel(
            color: t.panel,
            borderColor: t.line,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Column(
              children: [
                _AuditRow(
                  label: l10n.payrollCreatedByLabel,
                  value:
                      '${_actorName(a.createdBy, l10n)}'
                      '${a.createdAt != null ? '  •  ${stampFmt.format(a.createdAt!.toLocal())}' : ''}',
                ),
                if (a.appliedBy != null)
                  _AuditRow(
                    label: l10n.payrollAppliedByLabel,
                    value:
                        '${_actorName(a.appliedBy, l10n)}'
                        '${a.appliedAt != null ? '  •  ${stampFmt.format(a.appliedAt!.toLocal())}' : ''}',
                  ),
                if (a.revertedBy != null)
                  _AuditRow(
                    label: l10n.payrollRevertedByLabel,
                    value:
                        '${_actorName(a.revertedBy, l10n)}'
                        '${a.revertedAt != null ? '  •  ${stampFmt.format(a.revertedAt!.toLocal())}' : ''}',
                  ),
                if (a.revertReason != null && a.revertReason!.isNotEmpty)
                  _AuditRow(
                    label: l10n.payrollRevertReasonLabel,
                    value: a.revertReason!,
                    isLast: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TerminalSectionBar(
            title: '03 // ${l10n.payrollAffectedEmployees}',
            trailing: '${a.affected.length} STAFF',
            accent: t.lime,
          ),
          const SizedBox(height: 8),
          if (a.affected.isEmpty)
            TerminalPanel(
              color: t.card,
              borderColor: t.line,
              padding: const EdgeInsets.all(12),
              child: Text('—', style: t.mono(size: 11, color: t.muted)),
            )
          else
            for (final entry in a.affected) ...[
              _AffectedRow(entry: entry),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 18),
          if (onApply != null)
            TerminalActionButton(
              label: l10n.payrollApplyButton,
              icon: Icons.check_circle_outline_sharp,
              onPressed: onApply,
            ),
          if (onApply != null && onRevert != null) const SizedBox(height: 10),
          if (onRevert != null)
            TerminalActionButton(
              label: l10n.payrollRevertButton,
              icon: Icons.undo_sharp,
              background: t.error,
              onPressed: onRevert,
            ),
        ],
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;
  const _AuditRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = TerminalTheme.forContext(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: isLast
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: t.line, width: 1)),
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label.toUpperCase(),
              style: t.mono(
                size: 9.5,
                weight: FontWeight.w700,
                color: t.muted,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: t.mono(size: 11, weight: FontWeight.w600, color: t.text),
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
    final t = TerminalTheme.forContext(context);
    final l10n = AppLocalizations.of(context)!;
    final e = entry;
    final displayName = (e.employeeName?.trim().isNotEmpty ?? false)
        ? e.employeeName!.trim()
        : l10n.payrollEmployeeFallback;
    final applied = e.status == 'applied';

    return TerminalPanel(
      color: t.card,
      borderColor: t.line,
      stripeColor: applied ? t.lime : t.muted,
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          TerminalMonogramTile(
            name: displayName,
            accent: applied ? t.lime : t.muted,
            size: 36,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.display(
                    size: 13.5,
                    weight: FontWeight.w700,
                    color: t.text,
                  ),
                ),
                if (e.payPoint != null && e.payPoint!.trim().isNotEmpty)
                  Text(
                    e.payPoint!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.mono(
                      size: 9.5,
                      weight: FontWeight.w600,
                      color: t.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (applied)
            Text(
              e.beforePayRate != null
                  ? '\$${e.beforePayRate!.toStringAsFixed(2)} → '
                        '\$${(e.afterPayRate ?? e.newBaseRate ?? e.beforePayRate!).toStringAsFixed(2)}'
                  : '→ \$${(e.newBaseRate ?? 0).toStringAsFixed(2)}',
              style: t
                  .mono(size: 11, weight: FontWeight.w800, color: t.lime)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            )
          else
            Flexible(
              child: Text(
                e.skipReason ?? l10n.payrollSkipped,
                style: t.mono(
                  size: 10,
                  weight: FontWeight.w600,
                  color: t.muted,
                ),
                textAlign: TextAlign.right,
              ),
            ),
        ],
      ),
    );
  }
}
